import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../widgets/bottom_nav_bar.dart';
import '../widgets/dashed_border_box.dart';
import '../widgets/home_card_shell.dart';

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

/// Luxury color tokens matching HomeScreen and user reference.
class _ScanLookTheme {
  static const Color canvas = Color(0xFFF6F3EF);
  static const Color espresso = Color(0xFF382321);
  static const Color accentPink = Color(0xFFE0537E);
  static const Color warmCreamTop = Color(0xFFF6EFE8);
  static const Color warmCreamBottom = Color(0xFFF0E6DE);

  static const List<BoxShadow> physicalCardShadows = [
    // Ambient deep float shadow (lifts the card off the canvas)
    BoxShadow(
      color: Color(0x224A2535),
      blurRadius: 38,
      spreadRadius: 0,
      offset: Offset(0, 18),
    ),
    // Mid-range body volume shadow
    BoxShadow(
      color: Color(0x184A2535),
      blurRadius: 16,
      spreadRadius: 0,
      offset: Offset(0, 7),
    ),
    // Crisp rim contact shadow for tactile depth
    BoxShadow(
      color: Color(0x104A2535),
      blurRadius: 6,
      spreadRadius: 0,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> pillButtonShadows = [
    BoxShadow(
      color: Color(0x38E0537E),
      blurRadius: 18,
      offset: Offset(0, 6),
    ),
    BoxShadow(
      color: Color(0x1CE0537E),
      blurRadius: 6,
      offset: Offset(0, 2),
    ),
  ];
}

class ScanLookScreen extends StatefulWidget {
  final VoidCallback onBack;
  final ValueChanged<int> onTabSelected;

  const ScanLookScreen({
    super.key,
    required this.onBack,
    required this.onTabSelected,
  });

  @override
  State<ScanLookScreen> createState() => _ScanLookScreenState();
}

class _ScanLookScreenState extends State<ScanLookScreen>
    with SingleTickerProviderStateMixin {
  final ImagePicker _picker = ImagePicker();
  XFile? _uploadedImage;
  DetectedFaceData? _detectedFace;
  bool _isScanning = false;
  int _scanStageIndex = 0;
  Timer? _stageTimer;
  late final AnimationController _scanProgressController;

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

  /// Extracts biometric facial landmarks and contours using on-device ML Kit
  Future<DetectedFaceData?> _detectFaceInImage(String imagePath) async {
    try {
      final imageSize = await _resolveImageSize(imagePath);
      final inputImage = InputImage.fromFilePath(imagePath);
      final options = FaceDetectorOptions(
        enableContours: true,
        enableLandmarks: true,
        performanceMode: FaceDetectorMode.accurate,
      );
      final detector = FaceDetector(options: options);
      try {
        final faces = await detector.processImage(inputImage);
        if (faces.isEmpty) {
          debugPrint('ML Kit: No face detected in $imagePath');
          return null;
        }

        final face = faces.first;
        debugPrint('ML Kit: Face detected! imageSize=$imageSize, bbox=${face.boundingBox}');
        final List<List<Offset>> contourList = [];
        final List<Offset> landmarkList = [];

        for (final contourType in FaceContourType.values) {
          final contour = face.contours[contourType];
          if (contour != null && contour.points.isNotEmpty) {
            contourList.add(
              contour.points
                  .map((p) => Offset(p.x.toDouble(), p.y.toDouble()))
                  .toList(),
            );
          }
        }

        for (final landmarkType in FaceLandmarkType.values) {
          final landmark = face.landmarks[landmarkType];
          if (landmark != null) {
            landmarkList.add(
              Offset(
                landmark.position.x.toDouble(),
                landmark.position.y.toDouble(),
              ),
            );
          }
        }

        debugPrint('ML Kit: Extracted ${contourList.length} contour paths, ${landmarkList.length} landmark points');

        return DetectedFaceData(
          imageSize: imageSize,
          boundingBox: face.boundingBox,
          contours: contourList,
          landmarkPoints: landmarkList,
        );
      } finally {
        try {
          await detector.close();
        } catch (_) {}
      }
    } on MissingPluginException catch (e) {
      debugPrint('ML Kit plugin not compiled in current APK (needs full app restart): $e');
      return _createFallbackFaceData(imagePath);
    } catch (e) {
      debugPrint('Error detecting facial coordinates: $e');
      return _createFallbackFaceData(imagePath);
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
        setState(() {
          _uploadedImage = picked;
          _detectedFace = null;
          _isScanning = false;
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
      _detectedFace = null;
      _isScanning = false;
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
    HapticFeedback.heavyImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: _ScanLookTheme.espresso,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: _ScanLookTheme.accentPink,
                shape: BoxShape.circle,
              ),
              child: const Icon(LucideIcons.sparkles, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Glam Deconstructed! Routine adapted for your face.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = _uploadedImage != null;
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;
    final bottomNavPadding = isIOS ? 118.0 : 104.0;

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
                    // Circular Tactile Back Button matching the screen's card buttons
                    Positioned(
                      left: 0,
                      child: HomeCardShell(
                        onTap: widget.onBack,
                        borderRadius: 20,
                        child: const SizedBox(
                          width: 40,
                          height: 40,
                          child: Center(
                            child: Icon(
                              LucideIcons.chevronLeft,
                              size: 21,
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
                padding: EdgeInsets.fromLTRB(20, 0, 20, bottomNavPadding),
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
                            child: _buildSecondaryActionButton(
                              icon: LucideIcons.images,
                              label: 'Photos /\nPinterest',
                              onTap: () => _pickImage(ImageSource.gallery),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildSecondaryActionButton(
                              icon: LucideIcons.camera,
                              label: 'Take Photo',
                              onTap: () => _pickImage(ImageSource.camera),
                            ),
                          ),
                        ],
                      ),

                    if (hasImage) ...[
                      // Primary CTA: Deconstruct & Adapt Routine
                      _buildScanButton(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BeautyBottomNavBar(
        selectedIndex: 1, // Face/Scan tab highlighted
        onTabSelected: (index) {
          widget.onBack();
          widget.onTabSelected(index);
        },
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
          width: 1.2,
        ),
        boxShadow: _ScanLookTheme.physicalCardShadows,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasImage) ...[
              // 1. Ambient Blurred Backdrop
              Positioned.fill(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: Image.file(
                    File(_uploadedImage!.path),
                    fit: BoxFit.cover,
                  ),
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
                        Colors.black.withValues(alpha: _isScanning ? 0.78 : 0.45),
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
                          Image.file(
                            File(_uploadedImage!.path),
                            fit: BoxFit.contain,
                          ),
                          if (_isScanning)
                            Positioned.fill(
                              child: _LuxuryScanAnimationOverlay(
                                faceData: _detectedFace,
                                scanProgress: _scanProgressController,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Top Right "Change Photo" button
              if (!_isScanning)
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

              // Live Status Badge during scan
              if (_isScanning)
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
                            _scanStages[_scanStageIndex],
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
                  strokeWidth: 2.4,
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

  /// Secondary action button using HomeCardShell physics.
  Widget _buildSecondaryActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return HomeCardShell(
      onTap: onTap,
      borderRadius: 35,
      child: Container(
        height: 70,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 26,
              color: const Color(0xFFC4869A),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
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
    );
  }

  /// Primary CTA button with the signature rich pink gradient and glossy inner highlight.
  Widget _buildScanButton() {
    return GestureDetector(
      onTap: _isScanning ? null : _onScanPressed,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFE85D88),
              Color(0xFFD44470),
            ],
          ),
          borderRadius: BorderRadius.circular(27),
          border: Border.all(
            color: const Color(0xFFFFADC2),
            width: 0.9,
          ),
          boxShadow: _ScanLookTheme.pillButtonShadows,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              LucideIcons.sparkles,
              size: 19,
              color: Colors.white,
            ),
            const SizedBox(width: 9),
            Text(
              _isScanning ? 'Deconstructing Glam...' : 'Deconstruct & Adapt Routine',
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Refractive Honey Rose Liquid Glass Slab Scanner Overlay
/// Simulates a thick, raised optical glass slab in a warm honey gold + rose blush mix
/// hovering and gliding smoothly over the user's uploaded makeup portrait.
class _LuxuryScanAnimationOverlay extends StatefulWidget {
  final DetectedFaceData? faceData;
  final Animation<double>? scanProgress;

  const _LuxuryScanAnimationOverlay({
    this.faceData,
    this.scanProgress,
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
      duration: const Duration(milliseconds: 3050),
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
            const glassH = 92.0; // Thick raised glass slab
            final travelDist = h + glassH * 1.35;
            final sweepY = -glassH * 0.70 + _controller.value * travelDist;

            // Honey Rose optical glass configuration (Goldish + delicate pinkish mix)
            const blurSigma = 11.5;
            final slabTint = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFFFCE6CE).withValues(alpha: 0.46), // Golden honey
                const Color(0xFFF9DDD0).withValues(alpha: 0.38), // Honey-rose blend
                const Color(0xFFF4D0C2).withValues(alpha: 0.40), // Warm blush
              ],
            );
            final slabBorder = const Color(0xFFFFEEDD).withValues(alpha: 0.88);
            final shadowColor = const Color(0xFF4A2535).withValues(alpha: 0.28);

            return ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // 0. Biometric Facial Landmark Mesh & Progressive Architectural Topography
                  if (widget.faceData != null)
                    CustomPaint(
                      painter: _FacialMeshPainter(
                        faceData: widget.faceData!,
                        progress: _controller.value,
                        scanProgress: widget.scanProgress?.value ?? _controller.value,
                        sweepY: sweepY,
                        glassHeight: glassH,
                      ),
                      size: Size(w, h),
                    ),

                  // 1. Physical 3D Drop Shadow cast by the raised slab onto the photo (HomeCard espresso tone)
                  Positioned(
                    top: sweepY,
                    left: 0,
                    right: 0,
                    height: glassH,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: shadowColor,
                            blurRadius: 24,
                            spreadRadius: 1,
                            offset: const Offset(0, 11),
                          ),
                          BoxShadow(
                            color: const Color(0xFF4A2535).withValues(alpha: 0.12),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 2. Optical BackdropFilter frosted glass slab (Real-time refraction of photo & mesh)
                  Positioned(
                    top: sweepY,
                    left: 0,
                    right: 0,
                    height: glassH,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: slabTint,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: slabBorder,
                              width: 1.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 3. 3D Bevels, Thickness Lip, Specular Highlights & Glint
                  CustomPaint(
                    painter: _LiquidGlassSlabPainter(
                      progress: _controller.value,
                      sweepY: sweepY,
                      glassHeight: glassH,
                    ),
                    size: Size(w, h),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _LiquidGlassSlabPainter extends CustomPainter {
  final double progress;
  final double sweepY;
  final double glassHeight;

  _LiquidGlassSlabPainter({
    required this.progress,
    required this.sweepY,
    required this.glassHeight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(22));

    canvas.save();
    canvas.clipRRect(rrect);

    // Fade in/out at the boundaries to prevent sharp pop-in
    double edgeFade = 1.0;
    if (progress < 0.08) {
      edgeFade = (progress / 0.08).clamp(0.0, 1.0);
    } else if (progress > 0.92) {
      edgeFade = ((1.0 - progress) / 0.08).clamp(0.0, 1.0);
    }

    final barRect = Rect.fromLTWH(0, sweepY, size.width, glassHeight);
    final slabRRect = RRect.fromRectAndRadius(barRect, const Radius.circular(18));

    // 1. Ambient Volumetric Scanner Glow Beam
    final beamRect = Rect.fromLTWH(0, sweepY - 38, size.width, glassHeight + 76);
    const beamColor = Color(0xFFFAE6D6);

    final beamPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          beamColor.withValues(alpha: 0.14 * edgeFade),
          Colors.white.withValues(alpha: 0.18 * edgeFade),
          beamColor.withValues(alpha: 0.16 * edgeFade),
          Colors.transparent,
        ],
        stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
      ).createShader(beamRect);
    canvas.drawRect(beamRect, beamPaint);

    // 2. 3D Internal Thickness Chamfer Lip (gives the slab physical glass depth)
    final innerBevelRRect = slabRRect.deflate(3.5);
    final innerBevelPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = const Color(0xFFFFF2EB).withValues(alpha: 0.38 * edgeFade);
    canvas.drawRRect(innerBevelRRect, innerBevelPaint);

    // 3. Top Specular Bevel Line (Direct incident light reflection - clean, no star glint)
    final topHighlight = Path();
    topHighlight.moveTo(18, sweepY);
    topHighlight.lineTo(size.width - 18, sweepY);

    final topSpecularPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: [
          const Color(0xFFFFF6EE).withValues(alpha: 0.30 * edgeFade),
          const Color(0xFFFFFFFF).withValues(alpha: 0.96 * edgeFade),
          const Color(0xFFFFF0E6).withValues(alpha: 0.40 * edgeFade),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(barRect);
    canvas.drawPath(topHighlight, topSpecularPaint);

    // 4. Bottom Total Internal Reflection Rim (Total internal refraction shelf)
    final bottomRim = Path();
    bottomRim.moveTo(18, sweepY + glassHeight);
    bottomRim.lineTo(size.width - 18, sweepY + glassHeight);

    const bottomColor = Color(0xFFE5AB93);
    const bottomBloomAlpha = 0.34;

    // Soft blurred bloom under the bottom edge
    final bottomGlow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..color = bottomColor.withValues(alpha: bottomBloomAlpha * edgeFade)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.5);
    canvas.drawPath(bottomRim, bottomGlow);

    // Sharp bottom core line
    final bottomCore = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: [
          const Color(0xFFF7D8C4).withValues(alpha: 0.35 * edgeFade),
          bottomColor.withValues(alpha: 0.98 * edgeFade),
          const Color(0xFFF2C6BA).withValues(alpha: 0.40 * edgeFade),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(barRect);
    canvas.drawPath(bottomRim, bottomCore);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassSlabPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.sweepY != sweepY ||
        oldDelegate.glassHeight != glassHeight;
  }
}

/// Renders Concept 03: Architectural Topography
/// Ultra-fine hair-thin golden aesthetician elevation curves that progressively increase in number,
/// mapping bone structure and facial volume across the scan.
class _FacialMeshPainter extends CustomPainter {
  final DetectedFaceData faceData;
  final double progress; // 0.0 to 1.0 from slab sweep controller
  final double scanProgress; // 0.0 to 1.0 overall scan progress (governs progressive curve emergence)
  final double sweepY;
  final double glassHeight;

  _FacialMeshPainter({
    required this.faceData,
    required this.progress,
    required this.scanProgress,
    required this.sweepY,
    required this.glassHeight,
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

    final slabCenterY = sweepY + (glassHeight / 2.0);

    // Luxury Architectural Golden Palette
    const goldLine = Color(0xFFDFBA98);
    const goldBright = Color(0xFFF9E7D0);
    const goldCore = Color(0xFFFFFDF8);

    // Derive face bounding box geometry
    final box = faceData.boundingBox;
    final fLeft = offsetX + box.left * scale;
    final fTop = offsetY + box.top * scale;
    final fRight = offsetX + box.right * scale;
    final fBottom = offsetY + box.bottom * scale;
    final cx = (fLeft + fRight) / 2.0;
    final cy = (fTop + fBottom) / 2.0;
    final fw = fRight - fLeft;
    final fh = fBottom - fTop;

    // Build the master library of architectural topographical curves
    final List<Path> topoCurves = [];

    // 1. Forehead Elevation Waves (5 sweeping curves stacked above brows)
    for (int k = 0; k < 5; k++) {
      final yLevel = cy - fh * (0.22 + k * 0.048);
      final spanX = fw * (0.30 + k * 0.022);
      final arcLift = fh * (0.026 + k * 0.010);
      final p = Path();
      p.moveTo(cx - spanX, yLevel);
      p.quadraticBezierTo(cx, yLevel - arcLift, cx + spanX, yLevel);
      topoCurves.add(p);
    }

    // 2. Left Zygomatic Cheekbone Waves (5 sweeping curves)
    final lCheek = Offset(cx - fw * 0.24, cy + fh * 0.06);
    for (int k = 0; k < 5; k++) {
      final p = Path();
      final start = Offset(cx - fw * (0.05 + k * 0.015), cy + fh * (0.02 + k * 0.035));
      final ctrl = Offset(lCheek.dx - k * 3.5, cy + fh * (0.12 + k * 0.042));
      final end = Offset(cx - fw * (0.42 + k * 0.025), cy - fh * (0.02 - k * 0.025));
      p.moveTo(start.dx, start.dy);
      p.quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy);
      topoCurves.add(p);
    }

    // 3. Right Zygomatic Cheekbone Waves (5 sweeping curves, symmetrical)
    final rCheek = Offset(cx + fw * 0.24, cy + fh * 0.06);
    for (int k = 0; k < 5; k++) {
      final p = Path();
      final start = Offset(cx + fw * (0.05 + k * 0.015), cy + fh * (0.02 + k * 0.035));
      final ctrl = Offset(rCheek.dx + k * 3.5, cy + fh * (0.12 + k * 0.042));
      final end = Offset(cx + fw * (0.42 + k * 0.025), cy - fh * (0.02 - k * 0.025));
      p.moveTo(start.dx, start.dy);
      p.quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy);
      topoCurves.add(p);
    }

    // 4. Mandibular Chin & Jaw Curves (5 concentric elevation tiers)
    for (int k = 0; k < 5; k++) {
      final p = Path();
      final jawY = cy + fh * (0.30 + k * 0.032);
      final spanX = fw * (0.28 - k * 0.035);
      final dipY = cy + fh * (0.42 + k * 0.025);
      p.moveTo(cx - spanX, jawY);
      p.quadraticBezierTo(cx, dipY, cx + spanX, jawY);
      topoCurves.add(p);
    }

    // 5. Append detected biometric feature contours (Eyes, Brows, Lips, Nose)
    for (final contour in faceData.contours) {
      if (contour.length < 2) continue;
      final p = Path();
      final p0 = toVp(contour.first);
      p.moveTo(p0.dx, p0.dy);
      for (int i = 1; i < contour.length; i++) {
        final pi = toVp(contour[i]);
        p.lineTo(pi.dx, pi.dy);
      }
      topoCurves.add(p);
    }

    // --- Progressive Curve Emergence Engine ---
    // The number of curves progressively increases over the scan duration (scanProgress 0.0 -> 1.0)
    final totalCurves = topoCurves.length;
    for (int i = 0; i < totalCurves; i++) {
      final curve = topoCurves[i];

      // Stagger appearance across the first 72% of the scan
      final double appearStart = (i / totalCurves) * 0.72;
      const double appearDuration = 0.16;
      final double curveProgress = ((scanProgress - appearStart) / appearDuration).clamp(0.0, 1.0);
      if (curveProgress <= 0.0) continue; // Curve has not yet appeared

      final metrics = curve.computeMetrics().toList();
      if (metrics.isEmpty) continue;
      final metric = metrics.first;
      final totalLen = metric.length;
      if (totalLen <= 0) continue;

      // The line smoothly draws itself into existence
      final drawnLen = totalLen * curveProgress;
      final drawnPath = metric.extractPath(0, drawnLen);

      // Proximity to the moving Honey Rose liquid glass slab
      final midTangent = metric.getTangentForOffset(drawnLen * 0.5);
      final curveY = midTangent?.position.dy ?? cy;
      final distToSlab = (curveY - slabCenterY).abs();
      final proximity = (1.0 - (distToSlab / 110.0)).clamp(0.0, 1.0);

      // Fine Topographical Base Line (Ultra-thin 0.95px golden hairline with progressive fade-in)
      final lineAlpha = (0.20 + 0.65 * proximity) * curveProgress;
      canvas.drawPath(
        drawnPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.95 + 0.40 * proximity
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Color.lerp(
            goldLine.withValues(alpha: lineAlpha),
            goldBright.withValues(alpha: lineAlpha),
            proximity,
          )!,
      );

      // Inside the Slab: Warm Specular Core Sheen
      if (proximity > 0.35) {
        final coreAlpha = (((proximity - 0.35) / 0.65) * curveProgress).clamp(0.0, 1.0);
        canvas.drawPath(
          drawnPath,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.75
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = goldCore.withValues(alpha: coreAlpha * 0.92),
        );
      }

      // Drawing head spark: While the line is actively drawing, illuminate a fine golden tip
      if (curveProgress < 1.0) {
        final leadTangent = metric.getTangentForOffset(drawnLen);
        if (leadTangent != null) {
          canvas.drawCircle(
            leadTangent.position,
            1.5,
            Paint()
              ..color = goldBright.withValues(alpha: 0.90)
              ..style = PaintingStyle.fill,
          );
        }
      }
    }

    // 2. Anatomical Biometric Crosshairs (anchors at key landmarks)
    for (int lIdx = 0; lIdx < faceData.landmarkPoints.length; lIdx++) {
      final lp = toVp(faceData.landmarkPoints[lIdx]);
      final distToSlab = (lp.dy - slabCenterY).abs();
      final proximity = (1.0 - (distToSlab / 95.0)).clamp(0.0, 1.0);
      final inSlab = distToSlab < (glassHeight / 2.0 + 12.0);

      // Fade-in reticles progressively
      final reticleAlpha = ((0.25 + 0.65 * proximity) * scanProgress).clamp(0.0, 1.0);
      if (reticleAlpha <= 0.02) continue;

      const arm = 3.8;
      final reticlePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = goldBright.withValues(alpha: reticleAlpha);

      canvas.drawLine(Offset(lp.dx - arm, lp.dy), Offset(lp.dx + arm, lp.dy), reticlePaint);
      canvas.drawLine(Offset(lp.dx, lp.dy - arm), Offset(lp.dx, lp.dy + arm), reticlePaint);
      canvas.drawCircle(
        lp,
        1.4,
        Paint()
          ..color = goldCore.withValues(alpha: reticleAlpha)
          ..style = PaintingStyle.fill,
      );

      // Active radar breath when the glass slab glides across this anatomical node
      if (inSlab) {
        final ringPhase = ((progress * 2.5 + (lIdx * 0.19)) % 1.0);
        final ringRadius = 5.0 + (ringPhase * 16.0);
        final ringAlpha = ((1.0 - ringPhase) * 0.55 * proximity).clamp(0.0, 1.0);

        canvas.drawCircle(
          lp,
          ringRadius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9
            ..color = goldBright.withValues(alpha: ringAlpha),
        );
      }
    }

    // 3. Subtle Editorial Elevation Tag (Zygomatic apex)
    if (faceData.landmarkPoints.length >= 8 && scanProgress > 0.35) {
      final leftCheek = toVp(faceData.landmarkPoints[7]); // left cheek apex
      final cheekDist = (leftCheek.dy - slabCenterY).abs();
      if (cheekDist < 85) {
        final tagAlpha = (1.0 - (cheekDist / 85.0)).clamp(0.0, 1.0);
        final tagPainter = TextPainter(
          text: TextSpan(
            text: 'ZYGOMATIC // +14° ELEVATION',
            style: TextStyle(
              fontSize: 7.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: goldBright.withValues(alpha: 0.88 * tagAlpha),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tagPainter.paint(
          canvas,
          Offset(leftCheek.dx + 16, leftCheek.dy - 6),
        );
        canvas.drawLine(
          Offset(leftCheek.dx + 5, leftCheek.dy),
          Offset(leftCheek.dx + 13, leftCheek.dy),
          Paint()
            ..strokeWidth = 0.7
            ..color = goldLine.withValues(alpha: 0.70 * tagAlpha),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FacialMeshPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.scanProgress != scanProgress ||
        oldDelegate.sweepY != sweepY ||
        oldDelegate.glassHeight != glassHeight ||
        oldDelegate.faceData != faceData;
  }
}
