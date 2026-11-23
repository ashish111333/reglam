import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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

/// Champagne Liquid Glass Slab styles (Real physical refractive optical glass in luxury champagne tones).
enum ChampagneGlassStyle {
  brutCrystal,     // Brut Crystal (Sparkling ultra-clear champagne, crisp diamond bevels)
  silkFrost,       // Silk Frost (Velvety satin cream champagne, soft deep diffusion)
  vintageGold,     // Vintage Gold (Rich warm honey-amber champagne, deep golden caustics)
  auraPrism,       // Aura Prism (Luminous champagne with iridescent pearl-gold prism flares)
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
  bool _isPreviewing = false;
  ChampagneGlassStyle _selectedGlassStyle = ChampagneGlassStyle.vintageGold;
  int _scanStageIndex = 0;
  Timer? _stageTimer;
  Timer? _previewTimer;

  final List<String> _scanStages = const [
    'Deconstructing cosmetic layers & finishes...',
    'Extracting Color Lab hex pigments...',
    'Adapting routine for your face & eye shape...',
    'Curating TikTok & Sephora shade matches...',
  ];

  @override
  void dispose() {
    _stageTimer?.cancel();
    _previewTimer?.cancel();
    super.dispose();
  }

  void _selectGlassStyle(ChampagneGlassStyle style) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedGlassStyle = style;
      _isPreviewing = true;
    });
    _previewTimer?.cancel();
    _previewTimer = Timer(const Duration(milliseconds: 3900), () {
      if (!mounted) return;
      setState(() {
        _isPreviewing = false;
      });
    });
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
      _isPreviewing = false;
    });
    _stageTimer?.cancel();
    _previewTimer?.cancel();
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
                      // Animation Style Selector to preview and try all kinds
                      _buildAnimationStylePicker(),
                      const SizedBox(height: 14),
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
                          if (_isScanning || _isPreviewing)
                            Positioned.fill(
                              child: _LuxuryScanAnimationOverlay(
                                style: _selectedGlassStyle,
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

  /// Interactive Champagne Liquid Glass Picker to compare luxury champagne treatments.
  Widget _buildAnimationStylePicker() {
    final styles = [
      (ChampagneGlassStyle.brutCrystal, 'Brut Crystal'),
      (ChampagneGlassStyle.silkFrost, 'Silk Frost'),
      (ChampagneGlassStyle.vintageGold, 'Vintage Gold'),
      (ChampagneGlassStyle.auraPrism, 'Aura Prism'),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFECE3DB),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.8),
          width: 1,
        ),
      ),
      child: Row(
        children: styles.map((s) {
          final isSelected = _selectedGlassStyle == s.$1;
          return Expanded(
            child: GestureDetector(
              onTap: () => _selectGlassStyle(s.$1),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 1),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: const Color(0xFF4A2535).withValues(alpha: 0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    s.$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: isSelected ? _ScanLookTheme.espresso : const Color(0xFF8A6E6A),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Refractive Champagne Liquid Glass Slab Scanner Overlay
/// Simulates a thick, raised champagne optical glass slab hovering and gliding over the makeup photo.
class _LuxuryScanAnimationOverlay extends StatefulWidget {
  final ChampagneGlassStyle style;

  const _LuxuryScanAnimationOverlay({required this.style});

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
      duration: const Duration(milliseconds: 3400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final h = constraints.maxHeight;
            final w = constraints.maxWidth;
            const glassH = 92.0; // Thick raised glass slab
            final travelDist = h + glassH * 1.35;
            final sweepY = -glassH * 0.70 + _controller.value * travelDist;

            // Optical configuration per champagne glass slab style
            // Tuned to the exact subtle cream-ivory & espresso palette of HomeCardShell
            final double blurSigma;
            final LinearGradient slabTint;
            final Color slabBorder;
            final Color shadowColor;

            switch (widget.style) {
              case ChampagneGlassStyle.vintageGold:
                blurSigma = 11.0;
                slabTint = LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.36),
                    const Color(0xFFF6EFE8).withValues(alpha: 0.22),
                    const Color(0xFFF0E6DE).withValues(alpha: 0.28),
                  ],
                );
                slabBorder = Colors.white.withValues(alpha: 0.88);
                shadowColor = const Color(0xFF4A2535).withValues(alpha: 0.24);
                break;
              case ChampagneGlassStyle.brutCrystal:
                blurSigma = 9.0;
                slabTint = LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.38),
                    const Color(0xFFFCF9F5).withValues(alpha: 0.14),
                    const Color(0xFFF4ECE4).withValues(alpha: 0.22),
                  ],
                );
                slabBorder = Colors.white.withValues(alpha: 0.88);
                shadowColor = const Color(0xFF4A2535).withValues(alpha: 0.22);
                break;
              case ChampagneGlassStyle.silkFrost:
                blurSigma = 16.0;
                slabTint = LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.44),
                    const Color(0xFFF8F2EC).withValues(alpha: 0.26),
                    const Color(0xFFEFE6DE).withValues(alpha: 0.34),
                  ],
                );
                slabBorder = Colors.white.withValues(alpha: 0.92);
                shadowColor = const Color(0xFF4A2535).withValues(alpha: 0.20);
                break;
              case ChampagneGlassStyle.auraPrism:
                blurSigma = 11.5;
                slabTint = LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.34),
                    const Color(0xFFFAF5EE).withValues(alpha: 0.16),
                    const Color(0xFFEEE3D7).withValues(alpha: 0.25),
                  ],
                );
                slabBorder = Colors.white.withValues(alpha: 0.85);
                shadowColor = const Color(0xFF4A2535).withValues(alpha: 0.22);
                break;
            }

            return ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                fit: StackFit.expand,
                children: [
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

                  // 2. Optical BackdropFilter frosted glass slab (Real-time refraction)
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
                      style: widget.style,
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
  final ChampagneGlassStyle style;
  final double sweepY;
  final double glassHeight;

  _LiquidGlassSlabPainter({
    required this.progress,
    required this.style,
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
    final Color beamColor;
    switch (style) {
      case ChampagneGlassStyle.vintageGold:
        beamColor = const Color(0xFFF6EFE8);
        break;
      case ChampagneGlassStyle.brutCrystal:
        beamColor = const Color(0xFFFAF5EF);
        break;
      case ChampagneGlassStyle.silkFrost:
        beamColor = const Color(0xFFF7F0E8);
        break;
      case ChampagneGlassStyle.auraPrism:
        beamColor = const Color(0xFFF8F1E8);
        break;
    }

    final beamPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          beamColor.withValues(alpha: 0.10 * edgeFade),
          Colors.white.withValues(alpha: 0.16 * edgeFade),
          beamColor.withValues(alpha: 0.12 * edgeFade),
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
      ..color = Colors.white.withValues(
        alpha: (style == ChampagneGlassStyle.silkFrost ? 0.40 : 0.28) * edgeFade,
      );
    canvas.drawRRect(innerBevelRRect, innerBevelPaint);

    // 3. Top Specular Bevel Line (Direct incident light reflection)
    final topHighlight = Path();
    topHighlight.moveTo(18, sweepY);
    topHighlight.lineTo(size.width - 18, sweepY);

    final topSpecularPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: [
          Colors.white.withValues(alpha: 0.25 * edgeFade),
          Colors.white.withValues(alpha: 0.98 * edgeFade),
          Colors.white.withValues(alpha: 0.35 * edgeFade),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(barRect);
    canvas.drawPath(topHighlight, topSpecularPaint);

    // 4. Bottom Total Internal Reflection Rim (Total internal refraction shelf)
    final bottomRim = Path();
    bottomRim.moveTo(18, sweepY + glassHeight);
    bottomRim.lineTo(size.width - 18, sweepY + glassHeight);

    final Color bottomColor;
    final double bottomBloomAlpha;
    switch (style) {
      case ChampagneGlassStyle.vintageGold:
        bottomColor = const Color(0xFFE8DACF);
        bottomBloomAlpha = 0.26;
        break;
      case ChampagneGlassStyle.brutCrystal:
        bottomColor = const Color(0xFFEDE0D5);
        bottomBloomAlpha = 0.24;
        break;
      case ChampagneGlassStyle.silkFrost:
        bottomColor = const Color(0xFFEADBCE);
        bottomBloomAlpha = 0.32;
        break;
      case ChampagneGlassStyle.auraPrism:
        bottomColor = const Color(0xFFEBDCD0);
        bottomBloomAlpha = 0.28;
        break;
    }

    // Soft blurred bloom under the bottom edge
    final bottomGlow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (style == ChampagneGlassStyle.silkFrost ? 5.5 : 4.5)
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
          bottomColor.withValues(alpha: 0.30 * edgeFade),
          bottomColor.withValues(alpha: 0.95 * edgeFade),
          bottomColor.withValues(alpha: 0.35 * edgeFade),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(barRect);
    canvas.drawPath(bottomRim, bottomCore);

    // 5. Traveling Optical Star Glint on Top Bevel
    final glintT = (progress * 2.0) % 1.0;
    final glintX = 28 + (size.width - 56) * glintT;
    final glintY = sweepY + 1.2;

    // Glint halo
    canvas.drawCircle(
      Offset(glintX, glintY),
      style == ChampagneGlassStyle.auraPrism ? 15.0 : 12.0,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.38 * edgeFade)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7.0),
    );
    // Pinpoint center
    canvas.drawCircle(
      Offset(glintX, glintY),
      2.5,
      Paint()..color = Colors.white.withValues(alpha: 0.98 * edgeFade),
    );
    // Diamond cross flare
    final flarePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.88 * edgeFade)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(glintX - 9, glintY), Offset(glintX + 9, glintY), flarePaint);
    canvas.drawLine(Offset(glintX, glintY - 9), Offset(glintX, glintY + 9), flarePaint);

    // Extra secondary glintlet for Aura Prism
    if (style == ChampagneGlassStyle.auraPrism) {
      final subX = glintX - 16;
      final subY = glintY + 3;
      if (subX > 18) {
        canvas.drawCircle(
          Offset(subX, subY),
          1.4,
          Paint()..color = const Color(0xFFFFF2D9).withValues(alpha: 0.75 * edgeFade),
        );
      }
    }

    // 6. Micro Engraved Watermark Badge
    final String hudText;
    switch (style) {
      case ChampagneGlassStyle.vintageGold:
        hudText = 'VINTAGE GOLD // REGLAM SLAB';
        break;
      case ChampagneGlassStyle.brutCrystal:
        hudText = 'CHAMPAGNE BRUT // CRISTAL SLAB';
        break;
      case ChampagneGlassStyle.silkFrost:
        hudText = 'CHAMPAGNE SILK // SATIN FROST';
        break;
      case ChampagneGlassStyle.auraPrism:
        hudText = 'AURA PRISM // SPECTRAL CAUSTIC';
        break;
    }

    final hudPainter = TextPainter(
      text: TextSpan(
        text: hudText,
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: Colors.white.withValues(alpha: 0.75 * edgeFade),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    hudPainter.paint(
      canvas,
      Offset(size.width - hudPainter.width - 20, sweepY + glassHeight - 19),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassSlabPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.style != style ||
        oldDelegate.sweepY != sweepY ||
        oldDelegate.glassHeight != glassHeight;
  }
}
