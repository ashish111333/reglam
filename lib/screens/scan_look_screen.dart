import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../features/explore_looks/engine/mp_face_mesh_extractor_stub.dart'
    if (dart.library.io) '../features/explore_looks/engine/mp_face_mesh_extractor_io.dart'
    if (dart.library.js_interop) '../features/explore_looks/engine/mp_face_mesh_extractor_web.dart'
    as mp_web;
import '../features/glam_routine/models/glam_routine_models.dart';
import '../features/glam_routine/screens/glam_routine_screen.dart';
import '../features/glam_routine/services/glam_routine_generator_service.dart';
import '../models/selfie_calibration.dart';
import '../services/ai_retry_helper.dart';
import '../services/local_glam_store.dart';
import '../services/scan_look_service.dart';
import '../services/selfie_scan_service.dart';
import '../services/try_on_service.dart';
import '../widgets/dashed_border_box.dart';
import '../widgets/wavy_blur_try_on_overlay.dart';

/// Internal representation of detected facial coordinates and contours
class DetectedFaceData {
  final Size imageSize;
  final Rect boundingBox;
  final List<List<Offset>> contours;
  final List<Offset> landmarkPoints;

  const DetectedFaceData({
    required this.imageSize,
    required this.boundingBox,
    required this.contours,
    required this.landmarkPoints,
  });
}

/// The 3 distinct cosmetic scanner overlay styles available for user testing
enum ScannerStyle {
  razorLaser,
  studioSoftbox,
  pureMesh,
}

/// Luxury color tokens matching HomeScreen and user reference.
class _ScanLookTheme {
  static const Color canvas = Color(0xFFF6F3EF);
  static const Color espresso = Color(0xFF382321);
  static const Color accentPink = Color(0xFFE0537E);
  static const Color warmCreamTop = Color(0xFFF6EFE8);
  static const Color warmCreamBottom = Color(0xFFF0E6DE);

  static const List<BoxShadow> physicalCardShadows = [
    // Ambient deep float shadow (raised elevation reduced by 20%: offset 18 -> 14.4, blur 38 -> 30)
    BoxShadow(
      color: Color(0x1B4A2535),
      blurRadius: 30,
      spreadRadius: 0,
      offset: Offset(0, 14.4),
    ),
    // Mid-range body volume shadow (reduced by 20%: offset 7 -> 5.6, blur 16 -> 12.8)
    BoxShadow(
      color: Color(0x134A2535),
      blurRadius: 12.8,
      spreadRadius: 0,
      offset: Offset(0, 5.6),
    ),
    // Crisp rim contact shadow (reduced by 20%: offset 2 -> 1.6, blur 6 -> 4.8)
    BoxShadow(
      color: Color(0x0C4A2535),
      blurRadius: 4.8,
      spreadRadius: 0,
      offset: Offset(0, 1.6),
    ),
  ];
}

class ScanLookScreen extends StatefulWidget {
  final VoidCallback onBack;
  final ValueChanged<int>? onTabSelected;

  const ScanLookScreen({
    super.key,
    required this.onBack,
    this.onTabSelected,
  });

  @override
  State<ScanLookScreen> createState() => _ScanLookScreenState();
}

class _ScanLookScreenState extends State<ScanLookScreen>
    with SingleTickerProviderStateMixin {
  final ImagePicker _picker = ImagePicker();
  XFile? _uploadedImage;
  Uint8List? _uploadedBytes;
  DetectedFaceData? _detectedFace;
  bool _isScanning = false;
  bool _scanComplete = false;
  bool _isGeneratingTryOn = false;
  bool _showOriginalSelfie = false;
  Uint8List? _userSelfieBytes;
  Uint8List? _tryOnResultBytes;
  GlamRoutinePlan? _glamRoutinePlan;
  String? _nbMakeupPrompt;
  SelfieCalibration? _lastCalibration;
  String? _savedEntryId;
  String _tryOnStatus = 'Scanning your selfie features...';
  int _scanStageIndex = 0;
  Timer? _stageTimer;
  late final AnimationController _scanProgressController;
  final ScannerStyle _selectedScannerStyle = ScannerStyle.studioSoftbox;

  final List<String> _scanStages = const [
    'Deconstructing cosmetic layers & finishes...',
    'Extracting Color Lab hex pigments...',
    'Adapting routine for your face & eye shape...',
    'Curating TikTok & Sephora shade matches...',
  ];

  @override
  void initState() {
    super.initState();
    _scanProgressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4600),
    );
  }

  @override
  void dispose() {
    _stageTimer?.cancel();
    _scanProgressController.dispose();
    super.dispose();
  }

  Future<Size> _resolveImageSize(String imagePath) async {
    try {
      final completer = Completer<Size>();
      final fileImage = FileImage(File(imagePath));
      final stream = fileImage.resolve(const ImageConfiguration());
      late final ImageStreamListener listener;
      listener = ImageStreamListener(
        (ImageInfo info, bool _) {
          final size = Size(
            info.image.width.toDouble(),
            info.image.height.toDouble(),
          );
          stream.removeListener(listener);
          if (!completer.isCompleted) completer.complete(size);
        },
        onError: (dynamic error, StackTrace? _) {
          stream.removeListener(listener);
          if (!completer.isCompleted) {
            completer.complete(const Size(1000, 1000));
          }
        },
      );
      stream.addListener(listener);
      return await completer.future;
    } catch (_) {
      return const Size(1000, 1000);
    }
  }

  /// Extracts biometric facial landmarks and contours using on-device ML Kit.
  /// Retries with a padded canvas on tight macro beauty shots where cheeks/chin
  /// touch frame edges, and falls back gracefully for extreme close-up crops.
  Future<DetectedFaceData?> _detectFaceInImage(String imagePath) async {
    if (kIsWeb) {
      Size imageSize = const Size(800, 1000);
      final bytes = _uploadedBytes;
      if (bytes != null) {
        try {
          final uiImg = await decodeImageFromList(bytes);
          imageSize = Size(uiImg.width.toDouble(), uiImg.height.toDouble());
          final bd = await uiImg.toByteData(format: ImageByteFormat.rawRgba);
          if (bd != null) {
            final lm = await mp_web.extractSingleMediaPipeLandmarks(
              bd.buffer.asUint8List(),
              uiImg.width,
              uiImg.height,
            );
            if (lm != null && lm.length >= 468) {
              final w = imageSize.width;
              final h = imageSize.height;
              var minX = w, minY = h, maxX = 0.0, maxY = 0.0;
              for (final p in lm) {
                final px = p.dx * w;
                final py = p.dy * h;
                if (px < minX) minX = px;
                if (py < minY) minY = py;
                if (px > maxX) maxX = px;
                if (py > maxY) maxY = py;
              }
              Offset pt(int idx) => Offset(lm[idx].dx * w, lm[idx].dy * h);
              const ovalIdx = [
                10, 338, 297, 332, 284, 251, 389, 356, 454, 323, 361, 288,
                397, 365, 379, 378, 400, 377, 152, 148, 176, 149, 150, 136,
                172, 58, 132, 93, 234, 127, 162, 21, 54, 103, 67, 109,
              ];
              return DetectedFaceData(
                imageSize: imageSize,
                boundingBox: Rect.fromLTRB(minX, minY, maxX, maxY),
                contours: [
                  [for (final i in ovalIdx) pt(i)],
                ],
                landmarkPoints: [
                  pt(33), pt(133), pt(263), pt(362),
                  pt(4), pt(50), pt(280), pt(61), pt(291), pt(0), pt(17),
                ],
              );
            }
          }
        } catch (e) {
          debugPrint('Web ScanLook landmark detection error: $e');
        }
      }
      final w = imageSize.width;
      final h = imageSize.height;
      return DetectedFaceData(
        imageSize: imageSize,
        boundingBox: Rect.fromLTWH(w * 0.25, h * 0.18, w * 0.50, h * 0.58),
        contours: const [],
        landmarkPoints: [
          Offset(w * 0.38, h * 0.42),
          Offset(w * 0.62, h * 0.42),
          Offset(w * 0.50, h * 0.54),
          Offset(w * 0.50, h * 0.66),
        ],
      );
    }
    try {
      final imageSize = await _resolveImageSize(imagePath);
      final inputImage = InputImage.fromFilePath(imagePath);
      final options = FaceDetectorOptions(
        enableContours: true,
        enableLandmarks: true,
        minFaceSize: 0.05,
        performanceMode: FaceDetectorMode.accurate,
      );
      final detector = FaceDetector(options: options);
      try {
        final faces = await detector.processImage(inputImage);
        if (faces.isNotEmpty) {
          return _extractFaceData(faces.first, imageSize, Offset.zero);
        }
        debugPrint('ML Kit: No face on raw image, retrying padded frame...');
      } finally {
        try {
          await detector.close();
        } catch (_) {}
      }

      // Tightly cropped beauty close-ups often touch image edges and confuse
      // ML Kit's bounding box detector. Padding the frame recovers real contours.
      final padded = await _detectOnPaddedImage(imagePath, imageSize);
      if (padded != null) return padded;

      debugPrint('ML Kit: Falling back to anatomical mesh for macro shot.');
      return await _createFallbackFaceData(imagePath);
    } on MissingPluginException catch (e) {
      debugPrint('ML Kit plugin not compiled in current APK (needs full app restart): $e');
      return await _createFallbackFaceData(imagePath);
    } catch (e) {
      debugPrint('Error detecting facial coordinates: $e');
      return await _createFallbackFaceData(imagePath);
    }
  }

  DetectedFaceData _extractFaceData(
    Face face,
    Size originalSize,
    Offset offsetToSubtract,
  ) {
    final List<List<Offset>> contourList = [];
    final List<Offset> landmarkList = [];

    for (final contourType in FaceContourType.values) {
      final contour = face.contours[contourType];
      if (contour != null && contour.points.isNotEmpty) {
        contourList.add(
          contour.points
              .map((p) => Offset(
                    p.x.toDouble() - offsetToSubtract.dx,
                    p.y.toDouble() - offsetToSubtract.dy,
                  ))
              .toList(),
        );
      }
    }

    for (final landmarkType in FaceLandmarkType.values) {
      final landmark = face.landmarks[landmarkType];
      if (landmark != null) {
        landmarkList.add(
          Offset(
            landmark.position.x.toDouble() - offsetToSubtract.dx,
            landmark.position.y.toDouble() - offsetToSubtract.dy,
          ),
        );
      }
    }

    return DetectedFaceData(
      imageSize: originalSize,
      boundingBox: face.boundingBox.shift(-offsetToSubtract),
      contours: contourList,
      landmarkPoints: landmarkList,
    );
  }

  Future<DetectedFaceData?> _detectOnPaddedImage(
    String imagePath,
    Size originalSize,
  ) async {
    File? tempFile;
    try {
      final rawBytes = await File(imagePath).readAsBytes();
      final codec = await instantiateImageCodec(rawBytes);
      final frame = await codec.getNextFrame();
      final srcImage = frame.image;

      final srcW = srcImage.width.toDouble();
      final srcH = srcImage.height.toDouble();
      final padX = srcW * 0.35;
      final padY = srcH * 0.35;
      final outW = (srcW + padX * 2).round();
      final outH = (srcH + padY * 2).round();

      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
        Paint()..color = const Color(0xFFF6EFE8),
      );
      canvas.drawImage(srcImage, Offset(padX, padY), Paint());
      final picture = recorder.endRecording();
      final paddedImg = await picture.toImage(outW, outH);
      final byteData = await paddedImg.toByteData(format: ImageByteFormat.png);
      if (byteData == null) return null;

      tempFile = File(
        '${Directory.systemTemp.path}/reglam_pad_${DateTime.now().microsecondsSinceEpoch}.png',
      );
      await tempFile.writeAsBytes(byteData.buffer.asUint8List());

      final options = FaceDetectorOptions(
        enableContours: true,
        enableLandmarks: true,
        minFaceSize: 0.05,
        performanceMode: FaceDetectorMode.fast,
      );
      final detector = FaceDetector(options: options);
      try {
        final faces = await detector.processImage(
          InputImage.fromFilePath(tempFile.path),
        );
        if (faces.isEmpty) return null;
        return _extractFaceData(
          faces.first,
          originalSize,
          Offset(padX, padY),
        );
      } finally {
        try {
          await detector.close();
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Padded face detection failed: $e');
      return null;
    } finally {
      try {
        if (tempFile != null && await tempFile.exists()) {
          await tempFile.delete();
        }
      } catch (_) {}
    }
  }

  /// High-precision anatomical facial mesh fallback if the native plugin is still awaiting app rebuild
  Future<DetectedFaceData?> _createFallbackFaceData(String imagePath) async {
    try {
      final file = File(imagePath);
      final bytes = await file.readAsBytes();
      final codec = await instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final img = frame.image;
      final w = img.width.toDouble();
      final h = img.height.toDouble();
      final imageSize = Size(w, h);

      // Anatomical facial geometry normalized for portrait photography
      final cx = w * 0.50;
      final cy = h * 0.48;
      final faceW = w * 0.46;
      final faceH = h * 0.50;

      final List<List<Offset>> contours = [];

      // 1. Face contour (Jawline / Chin)
      final List<Offset> faceContour = [];
      for (int i = 0; i <= 16; i++) {
        final angle = math.pi * (0.05 + 0.90 * (i / 16.0));
        final rx = faceW * 0.48 * math.cos(angle);
        final ry = faceH * 0.52 * math.sin(angle);
        faceContour.add(Offset(cx + rx, cy + ry));
      }
      contours.add(faceContour);

      // 2. Left Eyebrow
      final List<Offset> leftBrow = [
        Offset(cx - faceW * 0.38, cy - faceH * 0.28),
        Offset(cx - faceW * 0.28, cy - faceH * 0.32),
        Offset(cx - faceW * 0.18, cy - faceH * 0.31),
        Offset(cx - faceW * 0.08, cy - faceH * 0.26),
      ];
      contours.add(leftBrow);

      // 3. Right Eyebrow
      final List<Offset> rightBrow = [
        Offset(cx + faceW * 0.08, cy - faceH * 0.26),
        Offset(cx + faceW * 0.18, cy - faceH * 0.31),
        Offset(cx + faceW * 0.28, cy - faceH * 0.32),
        Offset(cx + faceW * 0.38, cy - faceH * 0.28),
      ];
      contours.add(rightBrow);

      // 4. Left Eye Contour
      final List<Offset> leftEye = [];
      final lEyeCenter = Offset(cx - faceW * 0.22, cy - faceH * 0.18);
      for (int i = 0; i <= 10; i++) {
        final a = 2.0 * math.pi * (i / 10.0);
        leftEye.add(Offset(
          lEyeCenter.dx + faceW * 0.10 * math.cos(a),
          lEyeCenter.dy + faceH * 0.045 * math.sin(a),
        ));
      }
      contours.add(leftEye);

      // 5. Right Eye Contour
      final List<Offset> rightEye = [];
      final rEyeCenter = Offset(cx + faceW * 0.22, cy - faceH * 0.18);
      for (int i = 0; i <= 10; i++) {
        final a = 2.0 * math.pi * (i / 10.0);
        rightEye.add(Offset(
          rEyeCenter.dx + faceW * 0.10 * math.cos(a),
          rEyeCenter.dy + faceH * 0.045 * math.sin(a),
        ));
      }
      contours.add(rightEye);

      // 6. Nose Bridge & Base
      final List<Offset> nose = [
        Offset(cx, cy - faceH * 0.18),
        Offset(cx, cy - faceH * 0.04),
        Offset(cx, cy + faceH * 0.06),
        Offset(cx - faceW * 0.09, cy + faceH * 0.08),
        Offset(cx, cy + faceH * 0.095),
        Offset(cx + faceW * 0.09, cy + faceH * 0.08),
      ];
      contours.add(nose);

      // 7. Lips Outer Contour
      final List<Offset> lips = [];
      final mouthCenter = Offset(cx, cy + faceH * 0.24);
      for (int i = 0; i <= 14; i++) {
        final a = 2.0 * math.pi * (i / 14.0);
        final cupidDip = (i == 3 || i == 4) ? -0.015 * faceH : 0.0;
        lips.add(Offset(
          mouthCenter.dx + faceW * 0.16 * math.cos(a),
          mouthCenter.dy + faceH * 0.06 * math.sin(a) + cupidDip,
        ));
      }
      contours.add(lips);

      // Landmark key focal points
      final List<Offset> landmarks = [
        lEyeCenter,
        rEyeCenter,
        Offset(cx - faceW * 0.32, cy - faceH * 0.18), // left eye outer
        Offset(cx + faceW * 0.32, cy - faceH * 0.18), // right eye outer
        Offset(cx, cy + faceH * 0.095),               // nose tip
        Offset(cx - faceW * 0.16, cy + faceH * 0.24), // mouth left
        Offset(cx + faceW * 0.16, cy + faceH * 0.24), // mouth right
        Offset(cx - faceW * 0.30, cy + faceH * 0.08), // left cheek apex
        Offset(cx + faceW * 0.30, cy + faceH * 0.08), // right cheek apex
        Offset(cx, cy + faceH * 0.52),               // chin tip
      ];

      return DetectedFaceData(
        imageSize: imageSize,
        boundingBox: Rect.fromCenter(center: Offset(cx, cy), width: faceW, height: faceH),
        contours: contours,
        landmarkPoints: landmarks,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      HapticFeedback.selectionClick();
      final picked = await _picker.pickImage(source: source);
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        if (!mounted) return;
        setState(() {
          _uploadedImage = picked;
          _uploadedBytes = bytes;
          _detectedFace = null;
          _isScanning = false;
          _scanComplete = false;
          _isGeneratingTryOn = false;
          _userSelfieBytes = null;
          _tryOnResultBytes = null;
          _glamRoutinePlan = null;
          _nbMakeupPrompt = null;
          _lastCalibration = null;
          _savedEntryId = null;
          _showOriginalSelfie = false;
        });

        // Pre-analyze face in background so scanner can trigger instantly
        _detectFaceInImage(picked.path).then((data) {
          if (mounted && _uploadedImage?.path == picked.path) {
            setState(() {
              _detectedFace = data;
            });
          }
        });
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  void _clearImage() {
    HapticFeedback.lightImpact();
    _scanProgressController.reset();
    setState(() {
      _uploadedImage = null;
      _uploadedBytes = null;
      _detectedFace = null;
      _isScanning = false;
      _scanComplete = false;
      _isGeneratingTryOn = false;
      _userSelfieBytes = null;
      _tryOnResultBytes = null;
      _glamRoutinePlan = null;
      _nbMakeupPrompt = null;
      _lastCalibration = null;
      _savedEntryId = null;
      _showOriginalSelfie = false;
    });
    _stageTimer?.cancel();
  }

  void _showNoFaceError() {
    HapticFeedback.heavyImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF381F26),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFE0537E).withValues(alpha: 0.25),
                shape: BoxShape.circle,
              ),
              child: const Icon(LucideIcons.alertCircle, color: Color(0xFFF77299), size: 18),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'No face detected. Please upload a clear face portrait to deconstruct the look.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _onScanPressed() async {
    final hasLook = _uploadedImage != null;
    if (!hasLook || _isScanning) return;

    HapticFeedback.mediumImpact();
    setState(() {
      _isScanning = true;
      _scanStageIndex = 0;
    });

    // Verify or fetch face landmark coordinates
    DetectedFaceData? faceData = _detectedFace;
    if (faceData == null) {
      faceData = await _detectFaceInImage(_uploadedImage!.path);
      if (!mounted) return;
      if (faceData == null) {
        _stageTimer?.cancel();
        setState(() {
          _isScanning = false;
          _detectedFace = null;
        });
        _showNoFaceError();
        return;
      }
      setState(() {
        _detectedFace = faceData;
      });
    }

    _startScanStages();
  }

  void _startScanStages() {
    _scanProgressController.forward(from: 0.0);
    _stageTimer?.cancel();
    _stageTimer = Timer.periodic(const Duration(milliseconds: 950), (timer) {
      if (!mounted) return;
      if (_scanStageIndex < _scanStages.length - 1) {
        setState(() {
          _scanStageIndex++;
        });
      } else {
        timer.cancel();
        Future.delayed(const Duration(milliseconds: 800), () {
          if (!mounted) return;
          setState(() {
            _isScanning = false;
          });
          _showScanCompleteDialog();
        });
      }
    });
  }

  void _showScanCompleteDialog() {
    HapticFeedback.mediumImpact();
    if (!mounted) return;
    setState(() {
      _scanComplete = true;
    });
  }

  /// Opens the gallery directly so the user picks her selfie, then runs the
  /// full Selfie Scan -> Scan Look Prompt -> NB 2.1 Try-On pipeline behind a
  /// blurry wavy shimmer overlay until the final result arrives.
  Future<void> _onTryOnPressed() async {
    if (_uploadedImage == null || _isScanning || _isGeneratingTryOn) return;
    HapticFeedback.mediumImpact();

    XFile? pickedSelfie;
    try {
      pickedSelfie = await _picker.pickImage(source: ImageSource.gallery);
    } catch (e) {
      debugPrint('Error picking selfie for Try-On: $e');
      return;
    }
    if (pickedSelfie == null || !mounted) return;

    final selfieBytes = await pickedSelfie.readAsBytes();
    final lookBytes = _uploadedBytes ?? await _uploadedImage!.readAsBytes();
    final selfieMime = pickedSelfie.path.toLowerCase().endsWith('.png')
        ? 'image/png'
        : 'image/jpeg';
    final lookMime = _uploadedImage!.path.toLowerCase().endsWith('.png')
        ? 'image/png'
        : 'image/jpeg';

    setState(() {
      _userSelfieBytes = selfieBytes;
      _tryOnResultBytes = null;
      _glamRoutinePlan = null;
      _nbMakeupPrompt = null;
      _lastCalibration = null;
      _savedEntryId = null;
      _showOriginalSelfie = false;
      _isGeneratingTryOn = true;
      _tryOnStatus = 'Scanning your selfie features...';
    });

    try {
      // 1. Scan user selfie features, occlusions & lighting once in memory.
      final analysis = await SelfieScanService().analyzeUserSelfie(
        selfieBytes: selfieBytes,
        mimeType: selfieMime,
      );
      if (!mounted) return;
      final calibration = analysis.toCalibration();

      // 2. Build the calibrated 5-section makeup prompt from the scanned look.
      setState(() {
        _tryOnStatus = 'Calibrating shades for your skin tone...';
      });
      final dynamicBlock = await ScanLookService().extractDynamicMakeupBlock(
        referenceImageBytes: lookBytes,
        user: calibration,
        mimeType: lookMime,
      );
      if (!mounted) return;

      final nbPrompt = TryOnService.buildNb21Prompt(
        dynamicMakeupBlock: dynamicBlock,
        calibration: calibration,
      );

      // 3. Run Try-On image generation (NB 2.1) and personalized Glam Routine
      //    generation (gemini-4-hydrogen) in parallel so routine adds 0 extra wait.
      setState(() {
        _tryOnStatus = 'Applying look & crafting your routine...';
      });
      final tryOnFuture = TryOnService().generateTryOn(
        selfieBytes: selfieBytes,
        dynamicMakeupBlock: dynamicBlock,
        calibration: calibration,
        mimeType: selfieMime,
        bypassProCheckInDebug: true,
      );
      final routineFuture = GlamRoutineGeneratorService()
          .generateRoutine(
            nbMakeupPrompt: nbPrompt,
            calibration: calibration,
          )
          .catchError(
            (_) => GlamRoutinePlan.fallback(nbMakeupPrompt: nbPrompt),
          );

      final results = await Future.wait<Object>([tryOnFuture, routineFuture]);
      if (!mounted) return;

      final afterBytes = results[0] as Uint8List;
      final plan = results[1] as GlamRoutinePlan;

      // Persist Try-On images and generated routine locally for Saved Glams.
      unawaited(
        LocalGlamStore.instance
            .saveTryOn(
              beforeBytes: selfieBytes,
              afterBytes: afterBytes,
              nbMakeupPrompt: nbPrompt,
              plan: plan,
              calibration: calibration,
            )
            .then((saved) {
              if (mounted) _savedEntryId = saved.id;
            })
            .catchError((Object e) {
              debugPrint('LocalGlamStore save error: $e');
            }),
      );

      HapticFeedback.heavyImpact();
      setState(() {
        _tryOnResultBytes = afterBytes;
        _glamRoutinePlan = plan;
        _nbMakeupPrompt = nbPrompt;
        _lastCalibration = calibration;
        _isGeneratingTryOn = false;
      });
    } catch (e) {
      debugPrint('Try-On pipeline error: $e');
      if (!mounted) return;
      setState(() {
        _isGeneratingTryOn = false;
      });
      final friendlyError = isTransientAiQuotaError(e)
          ? 'ReGlam AI is busy right now. Please wait a few seconds and tap Try On again.'
          : 'Try-On failed: $e';
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF381F26),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          content: Text(
            friendlyError,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = _uploadedImage != null;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: _ScanLookTheme.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const SizedBox(height: 8),

            // Top Navigation Bar: Left Back Arrow & Centered "Scan Look" Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                height: 44,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    // Flatter, refined tactile Back Button
                    Positioned(
                      left: 0,
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          widget.onBack();
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFE7E0),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.90),
                              width: 1.0,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0D382321),
                                blurRadius: 5,
                                offset: Offset(0, 1.5),
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Icon(
                              LucideIcons.chevronLeft,
                              size: 20,
                              color: _ScanLookTheme.espresso,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Centered "Scan Look" Title
                    const Center(
                      child: Text(
                        'Scan Look',
                        style: TextStyle(
                          fontSize: 20.5,
                          fontWeight: FontWeight.w800,
                          color: _ScanLookTheme.espresso,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(20, 0, 20, math.max(bottomInset, 16.0) + 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Intro subtitle / tip text
                    const Text(
                      'Upload any makeup look, decode the glam and try it on.',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF5E4844),
                        height: 1.35,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Elongated Luxury Upload Viewport Card (with 3D Pinterest icon)
                    _buildUploadViewport(hasImage),

                    const SizedBox(height: 22),

                    // Dual Actions Row: Photos / Pinterest & Take Photo
                    if (!hasImage)
                      Row(
                        children: [
                          Expanded(
                            child: _TactileSecondaryButton(
                              icon: LucideIcons.images,
                              label: 'Photos /\nPinterest',
                              onTap: () => _pickImage(ImageSource.gallery),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _TactileSecondaryButton(
                              icon: LucideIcons.camera,
                              label: 'Take Photo',
                              onTap: () => _pickImage(ImageSource.camera),
                            ),
                          ),
                        ],
                      ),

                    if (hasImage) ...[
                      if (_tryOnResultBytes != null &&
                          _userSelfieBytes != null &&
                          _nbMakeupPrompt != null &&
                          !_isGeneratingTryOn) ...[
                        _TactileRaisedScanButton(
                          isScanning: false,
                          scanComplete: true,
                          isGeneratingTryOn: false,
                          hasTryOnResult: true,
                          overrideLabel: 'Glam Routine',
                          overrideIcon: LucideIcons.layers,
                          onTap: () {
                            GlamRoutineScreen.open(
                              context,
                              beforeBytes: _userSelfieBytes!,
                              afterBytes: _tryOnResultBytes!,
                              nbMakeupPrompt: _nbMakeupPrompt!,
                              calibration: _lastCalibration,
                              initialPlan: _glamRoutinePlan,
                              savedEntryId: _savedEntryId,
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: GestureDetector(
                            onTap: _onTryOnPressed,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              child: Text(
                                'Try Another Selfie',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFA04868),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ] else
                        _buildScanButton(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Elongated Viewport Container matching reference:
  /// Dashed border, 4 viewfinder corner brackets, 3D Pinterest photo icon.
  Widget _buildUploadViewport(bool hasImage) {
    return Container(
      height: 495, // Elongated to fill canvas and reduce empty vertical space
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _ScanLookTheme.warmCreamTop,
            _ScanLookTheme.warmCreamBottom,
          ],
        ),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: Colors.white,
          width: 0.96,
        ),
        boxShadow: _ScanLookTheme.physicalCardShadows,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasImage) ...[
              // Determine which image to display inside the viewport:
              // Try-On result -> bare selfie (during generation or hold-to-compare) -> uploaded look.
              // 1. Ambient Blurred Backdrop
              Positioned.fill(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: (_tryOnResultBytes != null && !_showOriginalSelfie)
                      ? Image.memory(_tryOnResultBytes!, fit: BoxFit.cover)
                      : (_userSelfieBytes != null
                          ? Image.memory(_userSelfieBytes!, fit: BoxFit.cover)
                          : (_uploadedBytes != null
                              ? Image.memory(_uploadedBytes!, fit: BoxFit.cover)
                              : Image.file(
                                  File(_uploadedImage!.path),
                                  fit: BoxFit.cover,
                                ))),
                ),
              ),

              // 2. Soft Darkening Vignette
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.22),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.15),
                        Colors.transparent,
                        Colors.black.withValues(
                          alpha: (_isScanning || _isGeneratingTryOn) ? 0.78 : 0.45,
                        ),
                      ],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
              ),

              // 3. Complete, Uncropped Foreground Image
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      decoration: const BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x35000000),
                            blurRadius: 18,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (_tryOnResultBytes != null && !_showOriginalSelfie)
                            Image.memory(_tryOnResultBytes!, fit: BoxFit.contain)
                          else if (_userSelfieBytes != null)
                            Image.memory(_userSelfieBytes!, fit: BoxFit.contain)
                          else if (_uploadedBytes != null)
                            Image.memory(_uploadedBytes!, fit: BoxFit.contain)
                          else
                            Image.file(
                              File(_uploadedImage!.path),
                              fit: BoxFit.contain,
                            ),
                          if (_isScanning)
                            Positioned.fill(
                              child: _LuxuryScanAnimationOverlay(
                                faceData: _detectedFace,
                                scanProgress: _scanProgressController,
                                scannerStyle: _selectedScannerStyle,
                              ),
                            ),
                          if (_isGeneratingTryOn)
                            const Positioned.fill(
                              child: WavyBlurTryOnOverlay(),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Top Left "Hold to Compare" pill once Try-On image is ready
              if (_tryOnResultBytes != null && !_isGeneratingTryOn)
                Positioned(
                  top: 14,
                  left: 14,
                  child: GestureDetector(
                    onTapDown: (_) => setState(() => _showOriginalSelfie = true),
                    onTapUp: (_) => setState(() => _showOriginalSelfie = false),
                    onTapCancel: () => setState(() => _showOriginalSelfie = false),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.58),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _showOriginalSelfie
                                ? LucideIcons.eyeOff
                                : LucideIcons.eye,
                            size: 13,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _showOriginalSelfie ? 'Original' : 'Hold to Compare',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // Top Right "Change Photo" button
              if (!_isScanning && !_isGeneratingTryOn)
                Positioned(
                  top: 14,
                  right: 14,
                  child: GestureDetector(
                    onTap: _clearImage,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                          width: 0.8,
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.x,
                            size: 13,
                            color: Colors.white,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Change',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // Live Status Badge during scan or Try-On generation
              if (_isScanning || _isGeneratingTryOn)
                Positioned(
                  bottom: 20,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: _ScanLookTheme.espresso.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _ScanLookTheme.accentPink.withValues(alpha: 0.55),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              _ScanLookTheme.accentPink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _isGeneratingTryOn
                                ? _tryOnStatus
                                : _scanStages[_scanStageIndex],
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ] else ...[
              // Empty State: Dashed Border + 3D Pinterest Graphic
              GestureDetector(
                onTap: () => _pickImage(ImageSource.gallery),
                behavior: HitTestBehavior.opaque,
                child: DashedBorderContainer(
                  color: const Color(0xFFC4B3A7),
                  strokeWidth: 1.92,
                  dashLength: 8.0,
                  dashGap: 5.5,
                  borderRadius: 32.0,
                  backgroundColor: const Color(0xFFFAF7F3),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // 3D Pinterest & Photo Cards Icon (Enlarged to match reference)
                        Image.asset(
                          'assets/images/upload_look_3d_icon.png',
                          width: 140,
                          height: 134,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Upload Any Makeup Look',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: _ScanLookTheme.espresso,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Tap to upload',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFFA57D77),
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Primary CTA: 3D Claymorphic Scan button that morphs directly into
  /// Try On once the scan finishes.
  Widget _buildScanButton() {
    return _TactileRaisedScanButton(
      isScanning: _isScanning,
      scanComplete: _scanComplete,
      isGeneratingTryOn: _isGeneratingTryOn,
      hasTryOnResult: _tryOnResultBytes != null,
      onTap: _scanComplete ? _onTryOnPressed : _onScanPressed,
    );
  }
}

/// Tactile secondary action button (Photos / Pinterest & Take Photo) in signature
/// warm cream/ivory clay, designed with the exact same 70px height, 35px stadium pill radius,
/// 2.4px biscuit clay micro-shelf, and spring-back press physics as the Scan button.
class _TactileSecondaryButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _TactileSecondaryButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  State<_TactileSecondaryButton> createState() => _TactileSecondaryButtonState();
}

class _TactileSecondaryButtonState extends State<_TactileSecondaryButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    const backgroundGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFFF6EFE8),
        Color(0xFFF0E6DE),
      ],
    );

    final shadows = [
      // 1. Subtle 2.4px biscuit clay micro-shelf (exact physical depth from reference)
      BoxShadow(
        color: const Color(0xFFD8CABF),
        offset: Offset(0, _isPressed ? 0.9 : 2.4),
        blurRadius: 0,
      ),
      // 2. Direct contact drop shadow beneath the shelf
      BoxShadow(
        color: const Color(0xFF4A2535).withValues(alpha: _isPressed ? 0.08 : 0.14),
        offset: Offset(0, _isPressed ? 2.0 : 5.0),
        blurRadius: _isPressed ? 4.0 : 10.0,
      ),
      // 3. Ambient soft room float shadow
      BoxShadow(
        color: const Color(0xFF4A2535).withValues(alpha: _isPressed ? 0.04 : 0.08),
        offset: Offset(0, _isPressed ? 3.0 : 10.0),
        blurRadius: _isPressed ? 6.0 : 18.0,
        spreadRadius: -2,
      ),
      // 4. Subtle top bevel rim highlight catching ambient overhead light
      BoxShadow(
        color: Colors.white.withValues(alpha: 0.90),
        offset: const Offset(0, -1.0),
        blurRadius: 1.5,
      ),
    ];

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: _isPressed ? 0.965 : 1.0,
        duration: Duration(milliseconds: _isPressed ? 90 : 200),
        curve: _isPressed ? Curves.easeOutCubic : Curves.easeOutBack,
        child: Container(
          height: 70,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(35),
            gradient: backgroundGradient,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.85),
              width: 0.8,
            ),
            boxShadow: shadows,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.icon,
                size: 26,
                color: const Color(0xFFC4869A),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  widget.label,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _ScanLookTheme.espresso,
                    height: 1.15,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Primary tactile CTA button in Milky Rose 30% (Balanced Sculpt), designed with the
/// exact same 70px height, 35px stadium pill radius, 2.4px micro-shelf, and spring-back
/// press physics as the secondary buttons.
class _TactileRaisedScanButton extends StatefulWidget {
  final bool isScanning;
  final bool scanComplete;
  final bool isGeneratingTryOn;
  final bool hasTryOnResult;
  final String? overrideLabel;
  final IconData? overrideIcon;
  final VoidCallback? onTap;

  const _TactileRaisedScanButton({
    required this.isScanning,
    required this.scanComplete,
    required this.isGeneratingTryOn,
    required this.hasTryOnResult,
    this.overrideLabel,
    this.overrideIcon,
    required this.onTap,
  });

  @override
  State<_TactileRaisedScanButton> createState() => _TactileRaisedScanButtonState();
}

class _TactileRaisedScanButtonState extends State<_TactileRaisedScanButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final busy = widget.isScanning || widget.isGeneratingTryOn;
    final pressed = _isPressed && !busy;

    // Milky Rose 30% uniform velvety matte polymer clay
    // Eliminates left-to-right directional gradient wash completely
    const buttonColor = Color(0xFFF09EB7);

    // Balanced 2.4px micro-shelf & ambient depth
    final shadows = [
      // 1. Subtle 2.4px micro-shelf in deeper rose clay
      BoxShadow(
        color: const Color(0xFFBF617E),
        offset: Offset(0, pressed ? 0.9 : 2.4),
        blurRadius: 0,
      ),
      // 2. Direct contact drop shadow under the shelf
      BoxShadow(
        color: const Color(0xFF4A2535).withValues(alpha: pressed ? 0.10 : 0.18),
        offset: Offset(0, pressed ? 2.0 : 5.5),
        blurRadius: pressed ? 4.0 : 10.0,
      ),
      // 3. Ambient soft room float shadow
      BoxShadow(
        color: const Color(0xFF4A2535).withValues(alpha: pressed ? 0.05 : 0.10),
        offset: Offset(0, pressed ? 3.5 : 12.0),
        blurRadius: pressed ? 7.0 : 20.0,
        spreadRadius: -2,
      ),
      // 4. Subtle top bevel rim highlight catching ambient overhead light
      BoxShadow(
        color: Colors.white.withValues(alpha: 0.85),
        offset: const Offset(0, -1.0),
        blurRadius: 1.5,
      ),
    ];

    return GestureDetector(
      onTapDown: busy ? null : (_) => setState(() => _isPressed = true),
      onTapUp: busy
          ? null
          : (_) {
              setState(() => _isPressed = false);
              HapticFeedback.lightImpact();
              widget.onTap?.call();
            },
      onTapCancel: () => setState(() => _isPressed = false),
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: pressed ? 0.965 : 1.0,
        duration: Duration(milliseconds: pressed ? 90 : 200),
        curve: pressed ? Curves.easeOutCubic : Curves.easeOutBack,
        child: Container(
          height: 70,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(35),
            color: buttonColor,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.75),
              width: 0.8,
            ),
            boxShadow: shadows,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (busy) ...[
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    valueColor: AlwaysStoppedAnimation<Color>(_ScanLookTheme.espresso),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  widget.isGeneratingTryOn ? 'Applying...' : 'Scanning...',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _ScanLookTheme.espresso,
                    letterSpacing: -0.3,
                  ),
                ),
              ] else if (widget.overrideLabel != null) ...[
                Icon(
                  widget.overrideIcon ?? LucideIcons.layers,
                  size: 24,
                  color: _ScanLookTheme.espresso,
                ),
                const SizedBox(width: 10),
                Text(
                  widget.overrideLabel!,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _ScanLookTheme.espresso,
                    letterSpacing: -0.3,
                  ),
                ),
              ] else if (widget.scanComplete) ...[
                const Icon(
                  LucideIcons.wandSparkles,
                  size: 24,
                  color: _ScanLookTheme.espresso,
                ),
                const SizedBox(width: 10),
                Text(
                  widget.hasTryOnResult ? 'Try Another Selfie' : 'Try On',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _ScanLookTheme.espresso,
                    letterSpacing: -0.3,
                  ),
                ),
              ] else ...[
                const Icon(
                  LucideIcons.scan,
                  size: 26,
                  color: _ScanLookTheme.espresso,
                ),
                const SizedBox(width: 10),
                const Text(
                  'Scan',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _ScanLookTheme.espresso,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Multi-Style Luxury Cosmetic Scanner Animation Overlay
/// Supports 3 distinct aesthetic directions for user testing:
/// 1. Razor Prism Laser: Ultra-thin optical laser filament with prismatic dispersion
/// 2. Studio Softbox: Editorial ring-light/softbox exposure veil
/// 3. Pure Mesh: Zero external sweeper, self-illuminating traveling pigment pulses & cosmetic HUD reticles
class _LuxuryScanAnimationOverlay extends StatefulWidget {
  final DetectedFaceData? faceData;
  final Animation<double>? scanProgress;
  final ScannerStyle scannerStyle;

  const _LuxuryScanAnimationOverlay({
    this.faceData,
    this.scanProgress,
    this.scannerStyle = ScannerStyle.razorLaser,
  });

  @override
  State<_LuxuryScanAnimationOverlay> createState() => _LuxuryScanAnimationOverlayState();
}

class _LuxuryScanAnimationOverlayState extends State<_LuxuryScanAnimationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2750),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progressListenable = widget.scanProgress != null
        ? Listenable.merge([_controller, widget.scanProgress!])
        : _controller;

    return AnimatedBuilder(
      animation: progressListenable,
      builder: (context, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final h = constraints.maxHeight;
            final w = constraints.maxWidth;

            // Smooth easeInOut ping-pong sweep
            final pingPong = (_controller.value < 0.5)
                ? _controller.value * 2.0
                : (1.0 - _controller.value) * 2.0;
            final curvedProgress = Curves.easeInOutSine.transform(pingPong);
            final sweepY = curvedProgress * h;

            return ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // 1. Biometric Facial Landmark Poly-Mesh with Dim Pink Lines & Live Tracking
                  if (widget.faceData != null)
                    CustomPaint(
                      painter: _FacialMeshPainter(
                        faceData: widget.faceData!,
                        progress: _controller.value,
                        scanProgress: widget.scanProgress?.value ?? _controller.value,
                        sweepY: sweepY,
                        scannerStyle: widget.scannerStyle,
                      ),
                      size: Size(w, h),
                    ),

                  // 2. Option 1: Razor Prism Laser Overlay (Razor 1.5px beam + prismatic aura)
                  if (widget.scannerStyle == ScannerStyle.razorLaser)
                    CustomPaint(
                      painter: _RazorPrismLaserPainter(
                        laserY: sweepY,
                        progress: _controller.value,
                      ),
                      size: Size(w, h),
                    ),

                  // 3. Option 2: Studio Softbox Overlay (Feathered studio lighting veil + radial skin bloom)
                  if (widget.scannerStyle == ScannerStyle.studioSoftbox)
                    CustomPaint(
                      painter: _StudioSoftboxPainter(
                        softboxY: sweepY,
                        progress: _controller.value,
                      ),
                      size: Size(w, h),
                    ),

                  // 4. Option 3: Pure Mesh (Zero external sweeper! Pure facial geometry & traveling pulses)
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// Option 1: Razor-Sharp Optical Laser Beam with Prismatic Dispersion Aura
class _RazorPrismLaserPainter extends CustomPainter {
  final double laserY;
  final double progress;

  _RazorPrismLaserPainter({
    required this.laserY,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final w = size.width;

    // A. Soft Prismatic Refraction Aura (24px chromatic dispersion tail)
    final auraRect = Rect.fromLTWH(0, laserY - 14, w, 28);
    final auraPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          const Color(0xFFE0537E).withValues(alpha: 0.12),
          const Color(0xFFFCE4EC).withValues(alpha: 0.28),
          const Color(0xFFE0537E).withValues(alpha: 0.12),
          Colors.transparent,
        ],
        stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
      ).createShader(auraRect);
    canvas.drawRect(auraRect, auraPaint);

    // B. Razor-Sharp 1.5px Laser Filament Beam
    final laserLinePath = Path()
      ..moveTo(8, laserY)
      ..lineTo(w - 8, laserY);

    // Wide soft laser glow
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..color = const Color(0xFFF77299).withValues(alpha: 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
    canvas.drawPath(laserLinePath, glowPaint);

    // Ultra-sharp core filament line
    final corePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..shader = LinearGradient(
        colors: [
          const Color(0x00FFFFFF),
          const Color(0xFFF77299),
          const Color(0xFFFFFFFF),
          const Color(0xFFF77299),
          const Color(0x00FFFFFF),
        ],
        stops: const [0.0, 0.15, 0.5, 0.85, 1.0],
      ).createShader(Rect.fromLTWH(0, laserY - 1, w, 2));
    canvas.drawPath(laserLinePath, corePaint);

    // C. Precision Laser Emitter Bracket Ticks on Left and Right borders
    final bracketPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0xFFFFADC2);

    // Left bracket tick
    canvas.drawLine(Offset(8, laserY - 5), Offset(8, laserY + 5), bracketPaint);
    canvas.drawCircle(Offset(12, laserY), 1.5, Paint()..color = Colors.white);

    // Right bracket tick
    canvas.drawLine(Offset(w - 8, laserY - 5), Offset(w - 8, laserY + 5), bracketPaint);
    canvas.drawCircle(Offset(w - 12, laserY), 1.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _RazorPrismLaserPainter oldDelegate) {
    return oldDelegate.laserY != laserY || oldDelegate.progress != progress;
  }
}

/// Option 2: Editorial Studio Lighting Softbox Sweep
class _StudioSoftboxPainter extends CustomPainter {
  final double softboxY;
  final double progress;

  _StudioSoftboxPainter({
    required this.softboxY,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final w = size.width;
    const boxH = 160.0;

    // A. Feathered Editorial Studio Light Exposure (Vertical Gradient Veil)
    final boxRect = Rect.fromLTWH(0, softboxY - boxH / 2, w, boxH);
    final exposurePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          const Color(0xFFFFECE5).withValues(alpha: 0.14),
          const Color(0xFFFFF7F2).withValues(alpha: 0.32),
          const Color(0xFFFFECE5).withValues(alpha: 0.14),
          Colors.transparent,
        ],
        stops: const [0.0, 0.30, 0.5, 0.70, 1.0],
      ).createShader(boxRect);
    canvas.drawRect(boxRect, exposurePaint);

    // B. Central Editorial Ring-Light / Spotlight Bloom
    final radialCenter = Offset(w / 2, softboxY);
    final radialPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.75,
        colors: [
          Colors.white.withValues(alpha: 0.22),
          const Color(0xFFFFD1DC).withValues(alpha: 0.10),
          Colors.transparent,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: radialCenter, radius: 140));
    canvas.drawCircle(radialCenter, 140, radialPaint);
  }

  @override
  bool shouldRepaint(covariant _StudioSoftboxPainter oldDelegate) {
    return oldDelegate.softboxY != softboxY || oldDelegate.progress != progress;
  }
}

/// Renders Geometric Facial Poly-Mesh with Progressive Dot-to-Dot Connections in Dim Pink
/// Adapted for Razor Laser, Studio Softbox, or Pure Mesh with traveling pigment pulses & HUD reticles
class _FacialMeshPainter extends CustomPainter {
  final DetectedFaceData faceData;
  final double progress; // 0.0 to 1.0 cyclic sweeper progress
  final double scanProgress; // 0.0 to 1.0 overall scan progress (governs progressive dot connection)
  final double sweepY;
  final ScannerStyle scannerStyle;

  _FacialMeshPainter({
    required this.faceData,
    required this.progress,
    required this.scanProgress,
    required this.sweepY,
    required this.scannerStyle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0 || faceData.imageSize.width <= 0) return;

    // Accurate BoxFit.contain transform from image coordinates to viewport coordinates
    final imgW = faceData.imageSize.width;
    final imgH = faceData.imageSize.height;
    final scale = math.min(size.width / imgW, size.height / imgH);
    final renderedW = imgW * scale;
    final renderedH = imgH * scale;
    final offsetX = (size.width - renderedW) / 2.0;
    final offsetY = (size.height - renderedH) / 2.0;

    Offset toVp(Offset p) => Offset(offsetX + p.dx * scale, offsetY + p.dy * scale);

    // Bounding box geometry
    final box = faceData.boundingBox;
    final fLeft = offsetX + box.left * scale;
    final fTop = offsetY + box.top * scale;
    final fRight = offsetX + box.right * scale;
    final fBottom = offsetY + box.bottom * scale;
    final cx = (fLeft + fRight) / 2.0;
    final cy = (fTop + fBottom) / 2.0;
    final fw = fRight - fLeft;
    final fh = fBottom - fTop;

    // 1. Gather all anatomical 3D facial mesh dots
    final List<Offset> dots = [];

    // Helper to sample N evenly-spaced points from a contour
    List<Offset> sampleContour(List<Offset> pts, int count) {
      if (pts.isEmpty) return [];
      if (pts.length <= count) return pts.map(toVp).toList();
      final res = <Offset>[];
      for (int i = 0; i < count; i++) {
        final idx = (i * (pts.length - 1) / (count - 1)).round();
        res.add(toVp(pts[idx]));
      }
      return res;
    }

    // A. Jawline (0..8) - 9 points from left temple to chin to right temple
    List<Offset> jawPts = [];
    if (faceData.contours.isNotEmpty) {
      jawPts = sampleContour(faceData.contours.first, 9);
    }
    while (jawPts.length < 9) {
      final i = jawPts.length;
      final angle = math.pi * (0.05 + 0.90 * (i / 8.0));
      jawPts.add(Offset(cx + fw * 0.44 * math.cos(angle), cy + fh * 0.46 * math.sin(angle)));
    }
    dots.addAll(jawPts); // 0..8

    // B. Forehead Arc (9..13) - 5 points
    dots.add(Offset(cx - fw * 0.36, cy - fh * 0.32)); // 9: left temple
    dots.add(Offset(cx - fw * 0.18, cy - fh * 0.38)); // 10: left mid forehead
    dots.add(Offset(cx, cy - fh * 0.40));             // 11: center forehead
    dots.add(Offset(cx + fw * 0.18, cy - fh * 0.38)); // 12: right mid forehead
    dots.add(Offset(cx + fw * 0.36, cy - fh * 0.32)); // 13: right temple

    // C. Left Eyebrow (14..17) & Right Eyebrow (18..21)
    if (faceData.contours.length >= 5) {
      dots.addAll(sampleContour(faceData.contours[1], 4)); // 14..17
      dots.addAll(sampleContour(faceData.contours[3], 4)); // 18..21
    }
    while (dots.length < 22) {
      final i = dots.length;
      if (i < 18) {
        dots.add(Offset(cx - fw * (0.35 - (i - 14) * 0.08), cy - fh * 0.22));
      } else {
        dots.add(Offset(cx + fw * (0.11 + (i - 18) * 0.08), cy - fh * 0.22));
      }
    }

    // D. Left Eye (22..25) & Right Eye (26..29)
    if (faceData.contours.length >= 7) {
      dots.addAll(sampleContour(faceData.contours[5], 4)); // 22..25
      dots.addAll(sampleContour(faceData.contours[6], 4)); // 26..29
    }
    while (dots.length < 30) {
      final i = dots.length;
      if (i < 26) {
        dots.add(Offset(cx - fw * 0.22 + (i - 22) * 8.0, cy - fh * 0.12));
      } else {
        dots.add(Offset(cx + fw * 0.14 + (i - 26) * 8.0, cy - fh * 0.12));
      }
    }

    // E. Nose (30..34) - glabella, mid bridge, nose tip, left nostril, right nostril
    dots.add(Offset(cx, cy - fh * 0.14));             // 30: glabella
    dots.add(Offset(cx, cy + fh * 0.01));              // 31: mid bridge
    dots.add(Offset(cx, cy + fh * 0.09));              // 32: nose tip
    dots.add(Offset(cx - fw * 0.085, cy + fh * 0.075)); // 33: left nostril
    dots.add(Offset(cx + fw * 0.085, cy + fh * 0.075)); // 34: right nostril

    // F. Cheeks (35..36)
    dots.add(Offset(cx - fw * 0.26, cy + fh * 0.08)); // 35: left cheek apex
    dots.add(Offset(cx + fw * 0.26, cy + fh * 0.08)); // 36: right cheek apex

    // G. Lips (37..42) - corners, cupid bow, lower lip
    dots.add(Offset(cx - fw * 0.16, cy + fh * 0.24)); // 37: mouth left
    dots.add(Offset(cx, cy + fh * 0.20));             // 38: cupid bow center
    dots.add(Offset(cx + fw * 0.16, cy + fh * 0.24)); // 39: mouth right
    dots.add(Offset(cx, cy + fh * 0.27));             // 40: lower lip center
    dots.add(Offset(cx - fw * 0.08, cy + fh * 0.21)); // 41: cupid left
    dots.add(Offset(cx + fw * 0.08, cy + fh * 0.21)); // 42: cupid right

    // 2. Anatomical Triangulation Mesh Connections
    // Arranged in progressive connection waves: Primary structure -> Facial planes -> Fine triangulation
    final List<(int, int)> meshEdges = [
      // Wave 1: Primary Structural Anchors (appear first)
      (0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 7), (7, 8), // jawline
      (9, 10), (10, 11), (11, 12), (12, 13), // forehead arch
      (9, 0), (13, 8), // temples to jaw
      (30, 31), (31, 32), // nose bridge
      (17, 30), (18, 30), // glabella to nose
      (37, 38), (38, 39), (39, 40), (40, 37), // lip frame
      (40, 4), (37, 4), (39, 4), // mouth to chin

      // Wave 2: Facial Planes & Eye/Brow Triangulation (appear next)
      (14, 15), (15, 16), (16, 17), // left brow
      (18, 19), (19, 20), (20, 21), // right brow
      (17, 18), // brow bridge
      (22, 23), (23, 24), (24, 25), (25, 22), // left eye
      (26, 27), (27, 28), (28, 29), (29, 26), // right eye
      (9, 14), (10, 15), (11, 17), (11, 18), (12, 20), (13, 21), // forehead to brows
      (14, 22), (15, 23), (16, 23), (17, 24), // left brow to eye
      (18, 26), (19, 27), (20, 27), (21, 28), // right brow to eye
      (24, 31), (26, 31), // inner eyes to nose bridge
      (31, 33), (31, 34), (33, 32), (34, 32), // nostrils to tip
      (33, 38), (34, 38), (32, 38), // nose to cupid bow

      // Wave 3: Zygomatic Cheeks & Subdivided Poly-Mesh (appear final)
      (22, 35), (25, 35), (33, 35), (37, 35), // left cheek connections
      (0, 35), (1, 35), (2, 35), (3, 35), // left cheek to jaw
      (28, 36), (29, 36), (34, 36), (39, 36), // right cheek connections
      (8, 36), (7, 36), (6, 36), (5, 36), // right cheek to jaw
      (37, 3), (39, 5), // mouth corners to jaw
      (10, 16), (12, 19), // forehead cross diagonals
      (38, 41), (38, 42), (41, 37), (42, 39), // cupid bow facets
      (24, 30), (26, 30), // inner eyes to glabella
      (22, 0), (28, 8), // outer eye corners to ear terminals
    ];

    // Dim Pink Color Palette
    const dimPink = Color(0xFFE0537E);
    const dimPinkGlow = Color(0xFFF48FB1);
    const dimPinkCore = Color(0xFFFFF0F5);

    // Track active dots that have been connected
    final activeDots = <int, double>{};

    // 3. Progressively connect the mesh dots with dim pink lines
    final totalEdges = meshEdges.length;
    for (int i = 0; i < totalEdges; i++) {
      final edge = meshEdges[i];
      if (edge.$1 >= dots.length || edge.$2 >= dots.length) continue;

      final pA = dots[edge.$1];
      final pB = dots[edge.$2];

      // Progressive emergence timing: edges connect one after another across the scan
      final double appearStart = (i / totalEdges) * 0.82;
      const double appearDuration = 0.09;
      final double edgeProgress = ((scanProgress - appearStart) / appearDuration).clamp(0.0, 1.0);
      if (edgeProgress <= 0.0) continue; // Not connected yet

      // Register active dots for rendering
      activeDots[edge.$1] = math.max(activeDots[edge.$1] ?? 0.0, edgeProgress);
      activeDots[edge.$2] = math.max(activeDots[edge.$2] ?? 0.0, edgeProgress);

      // The line draws itself smoothly from dot A to dot B
      final currentEnd = Offset.lerp(pA, pB, edgeProgress)!;

      // Proximity to active scanner
      final midY = (pA.dy + currentEnd.dy) / 2.0;
      double proximity = 0.0;
      if (scannerStyle == ScannerStyle.razorLaser) {
        final dist = (midY - sweepY).abs();
        proximity = (1.0 - (dist / 32.0)).clamp(0.0, 1.0);
      } else if (scannerStyle == ScannerStyle.studioSoftbox) {
        final dist = (midY - sweepY).abs();
        proximity = (1.0 - (dist / 95.0)).clamp(0.0, 1.0);
      }

      // Dim pink line with subtle opacity
      final lineAlpha = (0.22 + 0.55 * proximity) * edgeProgress;
      canvas.drawLine(
        pA,
        currentEnd,
        Paint()
          ..strokeWidth = 0.90 + 0.40 * proximity
          ..strokeCap = StrokeCap.round
          ..color = Color.lerp(
            dimPink.withValues(alpha: lineAlpha),
            dimPinkGlow.withValues(alpha: lineAlpha),
            proximity,
          )!,
      );

      // Specular highlight when crossed by laser/softbox
      if (proximity > 0.42) {
        final coreAlpha = (((proximity - 0.42) / 0.58) * edgeProgress).clamp(0.0, 1.0);
        canvas.drawLine(
          pA,
          currentEnd,
          Paint()
            ..strokeWidth = 0.70
            ..strokeCap = StrokeCap.round
            ..color = dimPinkCore.withValues(alpha: coreAlpha * 0.90),
        );
      }

      // Option 3: Traveling Cosmetic Pigment Pulses along connected edges
      if (scannerStyle == ScannerStyle.pureMesh && edgeProgress >= 1.0) {
        final pulsePhase = ((progress * 2.2) + (i * 0.15)) % 1.0;
        final pulsePos = Offset.lerp(pA, pB, pulsePhase)!;
        // Soft outer pink halo
        canvas.drawCircle(
          pulsePos,
          2.2,
          Paint()
            ..color = const Color(0xFFF48FB1).withValues(alpha: 0.55)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4),
        );
        // Bright pearl core
        canvas.drawCircle(
          pulsePos,
          1.1,
          Paint()..color = Colors.white,
        );
      }
    }

    // 4. Render the Mesh Dots that are connected
    activeDots.forEach((dotIdx, dotVisibility) {
      if (dotIdx >= dots.length) return;
      final pt = dots[dotIdx];

      double proximity = 0.0;
      if (scannerStyle == ScannerStyle.razorLaser) {
        final dist = (pt.dy - sweepY).abs();
        proximity = (1.0 - (dist / 26.0)).clamp(0.0, 1.0);
      } else if (scannerStyle == ScannerStyle.studioSoftbox) {
        final dist = (pt.dy - sweepY).abs();
        proximity = (1.0 - (dist / 80.0)).clamp(0.0, 1.0);
      }

      // Dim pink node
      final dotAlpha = (0.35 + 0.55 * proximity) * dotVisibility;

      // Outer soft halo
      canvas.drawCircle(
        pt,
        3.0 + proximity * 1.5,
        Paint()
          ..color = dimPink.withValues(alpha: dotAlpha * 0.30)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.0),
      );

      // Core dim pink mesh dot
      canvas.drawCircle(
        pt,
        1.8 + proximity * 0.5,
        Paint()
          ..color = Color.lerp(
            dimPink.withValues(alpha: dotAlpha),
            dimPinkCore.withValues(alpha: dotAlpha),
            proximity,
          )!
          ..style = PaintingStyle.fill,
      );

      // In Razor Laser: 4-Point Diamond Sparkle Star when crossed
      if (scannerStyle == ScannerStyle.razorLaser && proximity > 0.65) {
        final glintPath = Path()
          ..moveTo(pt.dx, pt.dy - 5.5)
          ..lineTo(pt.dx + 1.2, pt.dy)
          ..lineTo(pt.dx, pt.dy + 5.5)
          ..lineTo(pt.dx - 1.2, pt.dy)
          ..close()
          ..moveTo(pt.dx - 5.5, pt.dy)
          ..lineTo(pt.dx, pt.dy + 1.2)
          ..lineTo(pt.dx + 5.5, pt.dy)
          ..lineTo(pt.dx, pt.dy - 1.2)
          ..close();
        canvas.drawPath(
          glintPath,
          Paint()..color = Colors.white.withValues(alpha: 0.95),
        );
      }
    });

    // 5. Option 3: High-Tech Cosmetic Calibration HUD Reticles
    if (scannerStyle == ScannerStyle.pureMesh) {
      void drawCosmeticReticle(Offset anchor, String label, double appearProgress, bool alignRight) {
        final alpha = appearProgress.clamp(0.0, 1.0);
        if (alpha <= 0.0) return;

        final textPainter = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(
              color: const Color(0xFFFFBBD0).withValues(alpha: alpha * 0.95),
              fontSize: 7.8,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        final tagW = textPainter.width + 12;
        const tagH = 16.0;
        final tagX = alignRight ? (anchor.dx + 22) : (anchor.dx - 22 - tagW);
        final tagY = anchor.dy - tagH / 2;

        // Delicate hairline guide line
        final guidePath = Path()
          ..moveTo(anchor.dx, anchor.dy)
          ..lineTo(alignRight ? anchor.dx + 12 : anchor.dx - 12, anchor.dy)
          ..lineTo(alignRight ? tagX : tagX + tagW, tagY + tagH / 2);
        canvas.drawPath(
          guidePath,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = const Color(0xFFE0537E).withValues(alpha: alpha * 0.60),
        );

        // Micro reticle pill badge
        final pillRRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(tagX, tagY, tagW, tagH),
          const Radius.circular(5),
        );
        canvas.drawRRect(
          pillRRect,
          Paint()..color = const Color(0xCF2E151E).withValues(alpha: alpha * 0.85),
        );
        canvas.drawRRect(
          pillRRect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.7
            ..color = const Color(0xFFE0537E).withValues(alpha: alpha * 0.50),
        );

        // Text
        textPainter.paint(canvas, Offset(tagX + 6, tagY + 2.5));

        // Anchor target crosshair ring
        canvas.drawCircle(
          anchor,
          3.5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0
            ..color = Colors.white.withValues(alpha: alpha * 0.80),
        );
      }

      if (dots.length > 38) {
        // A. Brow Arch (dot 15)
        final browProgress = ((scanProgress - 0.22) / 0.12).clamp(0.0, 1.0);
        drawCosmeticReticle(dots[15], 'BROW ARCH // SYMMETRIC', browProgress, false);

        // B. Nasal Contour 3D (dot 31)
        final noseProgress = ((scanProgress - 0.38) / 0.12).clamp(0.0, 1.0);
        drawCosmeticReticle(dots[31], '3D DEPTH // #E6A594', noseProgress, true);

        // C. Zygomatic Cheekbone (dot 35)
        final cheekProgress = ((scanProgress - 0.52) / 0.12).clamp(0.0, 1.0);
        drawCosmeticReticle(dots[35], 'ZYGOMATIC // 32° LIFT', cheekProgress, false);

        // D. Lip Pigment Extraction (dot 38)
        final lipProgress = ((scanProgress - 0.66) / 0.12).clamp(0.0, 1.0);
        drawCosmeticReticle(dots[38], 'LIP PIGMENT // 96% SAT', lipProgress, true);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FacialMeshPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.scanProgress != scanProgress ||
        oldDelegate.sweepY != sweepY ||
        oldDelegate.scannerStyle != scannerStyle ||
        oldDelegate.faceData != faceData;
  }
}

/// Blurry frosted glass + animated flowing wavy silk lines shown over the user's
/// chosen selfie while NB 2.1 generates her final Try-On result.
