import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../config/home_card_assets.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/dashed_border_box.dart';
import '../widgets/home_card_shell.dart';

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

class _ScanLookScreenState extends State<ScanLookScreen> {
  final ImagePicker _picker = ImagePicker();
  XFile? _uploadedImage;
  bool _isScanning = false;
  int _scanStageIndex = 0;
  Timer? _stageTimer;

  final List<String> _scanStages = const [
    'Deconstructing cosmetic layers & finishes...',
    'Extracting Color Lab hex pigments...',
    'Adapting routine for your face & eye shape...',
    'Curating TikTok & Sephora shade matches...',
  ];

  @override
  void dispose() {
    _stageTimer?.cancel();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      HapticFeedback.selectionClick();
      final picked = await _picker.pickImage(source: source);
      if (picked != null) {
        setState(() {
          _uploadedImage = picked;
        });
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  void _clearImage() {
    HapticFeedback.lightImpact();
    setState(() {
      _uploadedImage = null;
      _isScanning = false;
    });
    _stageTimer?.cancel();
  }

  void _onScanPressed() {
    final hasLook = _uploadedImage != null;
    if (!hasLook || _isScanning) return;

    HapticFeedback.mediumImpact();
    setState(() {
      _isScanning = true;
      _scanStageIndex = 0;
    });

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

            // Top Navigation Bar matching reference: Left Arrow, Center Logo, Right Profile
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                height: 42,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Back Button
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
                          decoration: const BoxDecoration(
                            color: Colors.transparent,
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Icon(
                              LucideIcons.chevronLeft,
                              size: 24,
                              color: _ScanLookTheme.espresso,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Centered ReGlam Logo
                    Center(
                      child: Image.asset(
                        HomeCardAssets.logo,
                        height: 38,
                        fit: BoxFit.contain,
                      ),
                    ),

                    // Right Profile Button
                    Positioned(
                      right: 0,
                      child: GestureDetector(
                        onTap: () => widget.onTabSelected(3),
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFDECEF),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Icon(
                              LucideIcons.user,
                              size: 17,
                              color: _ScanLookTheme.espresso,
                            ),
                          ),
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
                    // Intro subtitle
                    const Text(
                      'Upload any makeup look from Pinterest, Instagram, or Photos to decode its pigments and adapt the steps to your face.',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF6E5652),
                        height: 1.4,
                        letterSpacing: -0.1,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Elongated Luxury Upload Viewport Card (with 3D Pinterest icon)
                    _buildUploadViewport(hasImage),

                    const SizedBox(height: 16),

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
      height: 420, // Elongated to fill canvas gracefully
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
                      child: Image.file(
                        File(_uploadedImage!.path),
                        fit: BoxFit.contain,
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
      borderRadius: 32,
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 24,
              color: const Color(0xFFC4869A),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 16.5,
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
