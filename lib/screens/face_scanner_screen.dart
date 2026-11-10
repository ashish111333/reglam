import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';

class FaceScannerScreen extends StatefulWidget {
  const FaceScannerScreen({super.key});

  @override
  State<FaceScannerScreen> createState() => _FaceScannerScreenState();
}

class _FaceScannerScreenState extends State<FaceScannerScreen>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  bool _isCameraInitialized = false;
  bool _isTakingPhoto = false;
  bool _isScanning = false;
  bool _showShutterFlash = false;
  XFile? _capturedImage;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cameraController = _cameraController;
    if (cameraController == null || !cameraController.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive) {
      cameraController.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  Future<void> _initializeCamera() async {
    try {
      // Avoid initializing hardware camera on iOS Simulator where camera_avfoundation crashes
      final bool isSimulator = Platform.isIOS &&
          (Platform.environment.containsKey('SIMULATOR_DEVICE_NAME') ||
           Platform.environment.containsKey('SIMULATOR_ROOT') ||
           Platform.environment.containsKey('SIMULATOR_MODEL_IDENTIFIER') ||
           Platform.environment.containsKey('SIMULATOR_SHARED_RESOURCES_DIRECTORY') ||
           Platform.resolvedExecutable.contains('CoreSimulator') ||
           Platform.resolvedExecutable.contains('/Simulator/'));
      if (isSimulator) {
        debugPrint('iOS Simulator detected: skipping hardware camera initialization to prevent crash.');
        return;
      }

      _cameras = await availableCameras();
      if (_cameras.isEmpty) return;

      // Prefer front camera for selfies
      final frontCamera = _cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => _cameras.first,
      );

      final controller = CameraController(
        frontCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      _cameraController = controller;
      await controller.initialize();

      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      debugPrint('Camera initialization error: $e');
    }
  }

  Future<void> _takePhoto() async {
    setState(() {
      _isTakingPhoto = true;
      _showShutterFlash = true;
    });

    // Camera flash animation
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) {
        setState(() {
          _showShutterFlash = false;
        });
      }
    });

    try {
      if (_cameraController != null && _cameraController!.value.isInitialized) {
        final image = await _cameraController!.takePicture();
        if (mounted) {
          setState(() {
            _capturedImage = image;
            _isTakingPhoto = false;
          });
        }
      } else {
        // Fallback for emulator / mock camera
        await Future.delayed(const Duration(milliseconds: 300));
        if (mounted) {
          setState(() {
            _capturedImage = XFile('assets/looks/model_selfie.png');
            _isTakingPhoto = false;
          });
        }
      }
    } catch (e) {
      debugPrint('Error taking photo: $e');
      if (mounted) {
        setState(() {
          _isTakingPhoto = false;
        });
      }
    }
  }

  void _retakePhoto() {
    setState(() {
      _capturedImage = null;
      _isScanning = false;
    });
  }

  void _scanPhoto() {
    setState(() {
      _isScanning = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.accentPink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: const Row(
          children: [
            Icon(LucideIcons.scanFace, color: Colors.white, size: 20),
            SizedBox(width: 12),
            Text(
              'Scanning face features & symmetry...',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
      }
    });
  }

  Future<void> _chooseFromGallery() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked != null) {
        setState(() {
          _capturedImage = picked;
        });
      }
    } catch (e) {
      debugPrint('Error picking from gallery: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final hasCaptured = _capturedImage != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            children: [
              const SizedBox(height: 8),

              // Viewfinder Container
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0E351B2E),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(32),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // 1. Live camera preview OR captured photo OR clean model placeholder
                        if (hasCaptured)
                          File(_capturedImage!.path).existsSync()
                              ? Image.file(
                                  File(_capturedImage!.path),
                                  fit: BoxFit.cover,
                                )
                              : Image.asset(
                                  'assets/looks/model_selfie.png',
                                  fit: BoxFit.cover,
                                )
                        else if (_isCameraInitialized && _cameraController != null)
                          CameraPreview(_cameraController!)
                        else
                          Image.asset(
                            'assets/looks/model_selfie.png',
                            fit: BoxFit.cover,
                          ),

                        // 2. Shutter flash effect
                        if (_showShutterFlash)
                          AnimatedOpacity(
                            opacity: _showShutterFlash ? 0.75 : 0.0,
                            duration: const Duration(milliseconds: 120),
                            child: Container(color: Colors.white),
                          ),

                        // 3. Viewfinder Corner Brackets Overlay (4 identical, consistent vector corners)
                        const Positioned.fill(
                          child: Padding(
                            padding: EdgeInsets.all(26),
                            child: _ViewfinderOverlay(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Action Buttons Row (Take Photo & Choose from Gallery OR Scan & Retake)
              Row(
                children: [
                  if (hasCaptured) ...[
                    // Scan Action Button
                    Expanded(
                      child: _buildActionButton(
                        icon: LucideIcons.scanFace,
                        label: _isScanning ? 'Scanning...' : 'Scan',
                        onTap: _isScanning ? () {} : _scanPhoto,
                        backgroundColor: AppColors.accentPink,
                        textColor: Colors.white,
                        iconColor: Colors.white,
                        hasShadow: true,
                      ),
                    ),
                    const SizedBox(width: 14),
                    // Retake Action Button
                    Expanded(
                      child: _buildActionButton(
                        icon: LucideIcons.rotateCcw,
                        label: 'Retake',
                        onTap: _isScanning ? () {} : _retakePhoto,
                        backgroundColor: AppColors.buttonBg,
                        textColor: AppColors.textPrimary,
                        iconColor: AppColors.textPrimary,
                      ),
                    ),
                  ] else ...[
                    // Take Photo Button
                    Expanded(
                      child: _buildActionButton(
                        icon: LucideIcons.camera,
                        label: _isTakingPhoto ? 'Capturing...' : 'Take Photo',
                        onTap: _isTakingPhoto ? () {} : _takePhoto,
                      ),
                    ),
                    const SizedBox(width: 14),
                    // Choose from Gallery Button
                    Expanded(
                      child: _buildActionButton(
                        icon: LucideIcons.image,
                        label: 'Choose from Gallery',
                        onTap: _chooseFromGallery,
                      ),
                    ),
                  ],
                ],
              ),

              // Bottom clearance above floating navbar
              SizedBox(height: 98 + bottomInset),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? backgroundColor,
    Color? textColor,
    Color? iconColor,
    bool hasShadow = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: backgroundColor ?? AppColors.buttonBg,
          borderRadius: BorderRadius.circular(26),
          boxShadow: hasShadow
              ? const [
                  BoxShadow(
                    color: Color(0x33E0537E),
                    blurRadius: 14,
                    offset: Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 19,
              color: iconColor ?? AppColors.textPrimary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: textColor ?? AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ViewfinderOverlay extends StatelessWidget {
  const _ViewfinderOverlay();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ViewfinderCornersPainter(
        color: Colors.white.withValues(alpha: 0.95),
        strokeWidth: 3.2,
        cornerLength: 40,
        radius: 16,
      ),
    );
  }
}

class _ViewfinderCornersPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double cornerLength;
  final double radius;

  _ViewfinderCornersPainter({
    required this.color,
    required this.strokeWidth,
    required this.cornerLength,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final w = size.width;
    final h = size.height;

    // 1. Top-Left corner: starts vertical, curves right
    final tlPath = Path()
      ..moveTo(0, cornerLength)
      ..lineTo(0, radius)
      ..arcToPoint(Offset(radius, 0), radius: Radius.circular(radius), clockwise: true)
      ..lineTo(cornerLength, 0);
    canvas.drawPath(tlPath, paint);

    // 2. Top-Right corner: starts horizontal, curves down
    final trPath = Path()
      ..moveTo(w - cornerLength, 0)
      ..lineTo(w - radius, 0)
      ..arcToPoint(Offset(w, radius), radius: Radius.circular(radius), clockwise: true)
      ..lineTo(w, cornerLength);
    canvas.drawPath(trPath, paint);

    // 3. Bottom-Left corner: starts horizontal, curves up
    final blPath = Path()
      ..moveTo(cornerLength, h)
      ..lineTo(radius, h)
      ..arcToPoint(Offset(0, h - radius), radius: Radius.circular(radius), clockwise: true)
      ..lineTo(0, h - cornerLength);
    canvas.drawPath(blPath, paint);

    // 4. Bottom-Right corner: starts vertical, curves left
    final brPath = Path()
      ..moveTo(w, h - cornerLength)
      ..lineTo(w, h - radius)
      ..arcToPoint(Offset(w - radius, h), radius: Radius.circular(radius), clockwise: true)
      ..lineTo(w - cornerLength, h);
    canvas.drawPath(brPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
