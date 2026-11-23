import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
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

/// Native beauty animation styles rooted in real cosmetics & luxury vanity rituals.
enum ScanAnimationStyle {
  liquidGlass,   // Liquid Glass Scanner (Refractive optical frosted crystal bar with caustics)
  swatchCards,   // Palette Swatch Cards (Tactile cosmetic shade cards & droplets slide out)
  vanityHalo,    // Vanity Halo Mirror (Warm ring-light vanity mirror + candlelight glow)
  lipGlossWave,  // Viscous Lip Gloss Ripple (Curved organic liquid gloss wave with specular highlight)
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
  ScanAnimationStyle _selectedAnimationStyle = ScanAnimationStyle.liquidGlass;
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

  void _selectAnimationStyle(ScanAnimationStyle style) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedAnimationStyle = style;
      _isPreviewing = true;
    });
    _previewTimer?.cancel();
    _previewTimer = Timer(const Duration(milliseconds: 3200), () {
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
                                style: _selectedAnimationStyle,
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

  /// Interactive Animation Style Picker to try all 4 native beauty directions.
  Widget _buildAnimationStylePicker() {
    final styles = [
      (ScanAnimationStyle.liquidGlass, 'Liquid Glass'),
      (ScanAnimationStyle.swatchCards, 'Swatches'),
      (ScanAnimationStyle.vanityHalo, 'Vanity Halo'),
      (ScanAnimationStyle.lipGlossWave, 'Gloss Wave'),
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
          final isSelected = _selectedAnimationStyle == s.$1;
          return Expanded(
            child: GestureDetector(
              onTap: () => _selectAnimationStyle(s.$1),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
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
                      fontSize: 11.0,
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

/// Dynamic luxury scan animation overlay supporting 4 native beauty design system alternatives:
/// 1. Palette Swatch Cards (Tactile cosmetic shade cards & droplets slide out)
/// 2. Vanity Halo Mirror (Warm ring-light vanity mirror + candlelight glow)
/// 3. Viscous Lip Gloss Ripple (Curved organic liquid gloss wave with specular highlight)
/// 4. Editorial Camera Bokeh (Studio optical bokeh orbs + golden hour depth)
class _LuxuryScanAnimationOverlay extends StatefulWidget {
  final ScanAnimationStyle style;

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
      duration: const Duration(milliseconds: 2600),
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
        if (widget.style == ScanAnimationStyle.liquidGlass) {
          return LayoutBuilder(
            builder: (context, constraints) {
              final h = constraints.maxHeight;
              final w = constraints.maxWidth;
              const glassH = 74.0;
              final travelDist = h + glassH * 1.3;
              final sweepY = -glassH * 0.65 + _controller.value * travelDist;

              return ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Moving BackdropFilter bar that refracts & frosted-blurs the underlying photo
                    Positioned(
                      top: sweepY,
                      left: 0,
                      right: 0,
                      height: glassH,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 7.5, sigmaY: 7.5),
                          child: Container(
                            decoration: BoxDecoration(
                              // Semi-translucent rose-tinted frosted crystal
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withValues(alpha: 0.32),
                                  const Color(0xFFFDE8EF).withValues(alpha: 0.16),
                                  const Color(0xFFE0537E).withValues(alpha: 0.22),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.60),
                                width: 1.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // High-fidelity liquid meniscus, caustics, and lens flare painter
                    CustomPaint(
                      painter: _LuxuryScanPainter(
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
        }

        return CustomPaint(
          painter: _LuxuryScanPainter(
            progress: _controller.value,
            style: widget.style,
          ),
          size: Size.infinite,
        );
      },
    );
  }
}

class _LuxuryScanPainter extends CustomPainter {
  final double progress;
  final ScanAnimationStyle style;
  final double? sweepY;
  final double? glassHeight;

  _LuxuryScanPainter({
    required this.progress,
    required this.style,
    this.sweepY,
    this.glassHeight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(22));

    canvas.save();
    canvas.clipRRect(rrect);

    switch (style) {
      case ScanAnimationStyle.liquidGlass:
        _paintLiquidGlass(canvas, size, rect, rrect);
        break;
      case ScanAnimationStyle.swatchCards:
        _paintSwatchCards(canvas, size, rect, rrect);
        break;
      case ScanAnimationStyle.vanityHalo:
        _paintVanityHalo(canvas, size, rect, rrect);
        break;
      case ScanAnimationStyle.lipGlossWave:
        _paintLipGlossWave(canvas, size, rect, rrect);
        break;
    }

    canvas.restore();
  }

  // --- 1. Palette Swatch Cards (Option B: Physical Cosmetic Extraction) ---
  void _paintSwatchCards(Canvas canvas, Size size, Rect rect, RRect rrect) {
    // Subtle, high-end ambient vignette so the photo darkens just a touch (12%)
    canvas.drawRect(
      rect,
      Paint()..color = const Color(0xFF382321).withValues(alpha: 0.15),
    );

    final cardW = size.width * 0.76;
    const cardH = 48.0;

    final cards = [
      (
        zone: 'LIP PIGMENT',
        name: 'Rose Dust Velvet',
        color: const Color(0xFFD96B8A),
        startT: 0.08,
        yRatio: 0.15,
        fromLeft: true,
      ),
      (
        zone: 'CHEEK BLUSH',
        name: 'Sunset Peach Glow',
        color: const Color(0xFFE89A8D),
        startT: 0.32,
        yRatio: 0.45,
        fromLeft: false,
      ),
      (
        zone: 'EYE SHADE',
        name: 'Espresso Cocoa Line',
        color: const Color(0xFF5A3832),
        startT: 0.56,
        yRatio: 0.74,
        fromLeft: true,
      ),
    ];

    for (int i = 0; i < cards.length; i++) {
      final item = cards[i];
      final localP = (progress - item.startT) / 0.35;
      if (localP <= 0.0) continue;

      final clampedP = localP.clamp(0.0, 1.0);
      final curvedP = Curves.easeOutBack.transform(clampedP);
      final fade = (localP * 2.5).clamp(0.0, 1.0);

      final targetX = (size.width - cardW) / 2;
      final startX = item.fromLeft ? (targetX - 70) : (targetX + 70);
      final currentX = startX + (targetX - startX) * curvedP;
      final currentY = size.height * item.yRatio;

      final cardRect = Rect.fromLTWH(currentX, currentY, cardW, cardH);
      final cardRRect = RRect.fromRectAndRadius(cardRect, const Radius.circular(14));

      // 1. Physical Drop Shadow
      final shadowPaint = Paint()
        ..color = const Color(0xFF382321).withValues(alpha: 0.22 * fade)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10.0);
      canvas.drawRRect(
        RRect.fromRectAndRadius(cardRect.translate(0, 4), const Radius.circular(14)),
        shadowPaint,
      );

      // 2. Card Background (Cream Ivory)
      final cardBgPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFDFB), Color(0xFFF7F0E8)],
        ).createShader(cardRect);
      canvas.drawRRect(cardRRect, cardBgPaint);

      // 3. Card Crisp White Rim Border
      final borderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.9 * fade);
      canvas.drawRRect(cardRRect, borderPaint);

      // 4. Glossy Cosmetic Pigment Droplet
      const dropletSize = 30.0;
      final dropX = currentX + 9;
      final dropY = currentY + (cardH - dropletSize) / 2;

      // Droplet shadow
      canvas.drawCircle(
        Offset(dropX + dropletSize / 2, dropY + dropletSize / 2 + 1.5),
        dropletSize / 2,
        Paint()..color = const Color(0x35000000),
      );

      // Droplet pigment color
      canvas.drawCircle(
        Offset(dropX + dropletSize / 2, dropY + dropletSize / 2),
        dropletSize / 2,
        Paint()..color = item.color,
      );

      // Glossy highlight dome on droplet
      final domePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.55 * fade);
      canvas.drawOval(
        Rect.fromLTWH(dropX + 5, dropY + 4, 11, 7),
        domePaint,
      );

      // 5. Zone tag & Shade Name
      final tagPainter = TextPainter(
        text: TextSpan(
          text: item.zone,
          style: TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w800,
            color: const Color(0xFFA57D77).withValues(alpha: fade),
            letterSpacing: 0.6,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tagPainter.paint(canvas, Offset(dropX + dropletSize + 10, currentY + 9));

      final namePainter = TextPainter(
        text: TextSpan(
          text: item.name,
          style: TextStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.w700,
            color: _ScanLookTheme.espresso.withValues(alpha: fade),
            letterSpacing: -0.2,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      namePainter.paint(canvas, Offset(dropX + dropletSize + 10, currentY + 23));
    }
  }

  // --- 2. Vanity Halo Mirror (Option A: Tactile Ring Light) ---
  void _paintVanityHalo(Canvas canvas, Size size, Rect rect, RRect rrect) {
    final pulse = (math.sin(progress * 2 * math.pi) + 1.0) / 2.0;

    // 1. Warm Candlelight Ambient Atmosphere
    final candlePaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.85,
        colors: [
          Color(0xFFFFA07A).withValues(alpha: 0.12 + 0.08 * pulse),
          Color(0xFFE0537E).withValues(alpha: 0.06 + 0.04 * pulse),
          Colors.transparent,
        ],
        stops: const [0.0, 0.65, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, candlePaint);

    // 2. Lighted Vanity Ring Frame (Expanding luminous frame along the edge)
    final ringThickness = 3.5 + 1.5 * pulse;
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringThickness
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFFFF0EA).withValues(alpha: 0.70 + 0.25 * pulse),
          Color(0xFFFFD1DC).withValues(alpha: 0.90),
          Color(0xFFFFB6C1).withValues(alpha: 0.70 + 0.25 * pulse),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(ringThickness / 2), ringPaint);

    // 3. Diffused Vanity Light Bulbs along the perimeter
    const bulbCount = 10;
    final bulbPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85 + 0.15 * pulse);
    final bulbGlow = Paint()
      ..color = const Color(0xFFFFD1DC).withValues(alpha: 0.6)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.0);

    for (int i = 0; i < bulbCount; i++) {
      final bulbP = (progress + i / bulbCount) % 1.0;
      final bulbPulse = math.sin(bulbP * math.pi);
      if (bulbPulse <= 0.1) continue;

      double bx, by;
      final side = (i * 4) ~/ bulbCount;
      final tAlong = (i * 4 % bulbCount) / (bulbCount / 4.0);
      if (side == 0) {
        bx = size.width * (0.15 + 0.7 * tAlong);
        by = 12.0;
      } else if (side == 1) {
        bx = size.width - 12.0;
        by = size.height * (0.15 + 0.7 * tAlong);
      } else if (side == 2) {
        bx = size.width * (0.85 - 0.7 * tAlong);
        by = size.height - 12.0;
      } else {
        bx = 12.0;
        by = size.height * (0.85 - 0.7 * tAlong);
      }

      final bCenter = Offset(bx, by);
      canvas.drawCircle(bCenter, 4.0 * bulbPulse, bulbGlow);
      canvas.drawCircle(bCenter, 2.0 * bulbPulse, bulbPaint);
    }
  }

  // --- 3. Viscous Lip Gloss Ripple (Option D: Organic Liquid Cosmetic) ---
  void _paintLipGlossWave(Canvas canvas, Size size, Rect rect, RRect rrect) {
    final sweepY = (progress * (size.height + 140)) - 70;

    final wavePath = Path();
    wavePath.moveTo(0, sweepY);
    wavePath.cubicTo(
      size.width * 0.30, sweepY + 38,
      size.width * 0.65, sweepY - 26,
      size.width, sweepY + 22,
    );
    wavePath.lineTo(size.width, size.height);
    wavePath.lineTo(0, size.height);
    wavePath.close();

    // 1. Translucent Gloss Fill (Sheer tinted lip oil)
    final liquidShader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0x55E0537E),
        Color(0x35E0537E),
        Color(0x18F48FB1),
      ],
    ).createShader(rect);
    canvas.drawPath(wavePath, Paint()..shader = liquidShader);

    // 2. Glossy Specular Crest Meniscus
    final crestPath = Path();
    crestPath.moveTo(0, sweepY);
    crestPath.cubicTo(
      size.width * 0.30, sweepY + 38,
      size.width * 0.65, sweepY - 26,
      size.width, sweepY + 22,
    );

    final crestPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(crestPath, crestPaint);

    // 3. Ambient Specular Sheen Oval
    final sheenX = size.width * (0.45 + 0.15 * math.sin(progress * 2 * math.pi));
    final sheenPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.40)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(sheenX, sweepY + 16), width: 65, height: 18),
      sheenPaint,
    );
  }

  // --- 4. Liquid Glass Scanner (Refractive Frosted Crystal with Caustics) ---
  void _paintLiquidGlass(Canvas canvas, Size size, Rect rect, RRect rrect) {
    final gH = glassHeight ?? 74.0;
    final travelDist = size.height + gH * 1.3;
    final currentY = sweepY ?? (-gH * 0.65 + progress * travelDist);

    // Fade in/out at the outer bounds to prevent sharp pop-in
    double edgeFade = 1.0;
    if (progress < 0.08) {
      edgeFade = (progress / 0.08).clamp(0.0, 1.0);
    } else if (progress > 0.92) {
      edgeFade = ((1.0 - progress) / 0.08).clamp(0.0, 1.0);
    }

    final barRect = Rect.fromLTWH(0, currentY, size.width, gH);

    // 1. Ambient Volumetric Scanner Glow Beam (champagne-rose dispersion)
    final beamRect = Rect.fromLTWH(0, currentY - 35, size.width, gH + 70);
    final beamPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          const Color(0xFFE0537E).withValues(alpha: 0.12 * edgeFade),
          const Color(0xFFFFF4E8).withValues(alpha: 0.18 * edgeFade),
          const Color(0xFFE0537E).withValues(alpha: 0.14 * edgeFade),
          Colors.transparent,
        ],
        stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
      ).createShader(beamRect);
    canvas.drawRect(beamRect, beamPaint);

    // 2. Liquid Meniscus Curvature (top & bottom liquid arcs)
    const bow = 6.0;

    // 3. Top Specular Bevel Line (Crisp white refractive glass reflection)
    final topHighlight = Path();
    topHighlight.moveTo(0, currentY);
    topHighlight.quadraticBezierTo(size.width * 0.5, currentY - bow, size.width, currentY);

    final topPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..shader = LinearGradient(
        colors: [
          Colors.white.withValues(alpha: 0.25 * edgeFade),
          Colors.white.withValues(alpha: 0.95 * edgeFade),
          Colors.white.withValues(alpha: 0.35 * edgeFade),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(barRect);
    canvas.drawPath(topHighlight, topPaint);

    // 4. Bottom Caustic Dispersion Rim (Warm rose-gold optic refraction)
    final bottomCaustic = Path();
    bottomCaustic.moveTo(0, currentY + gH);
    bottomCaustic.quadraticBezierTo(size.width * 0.5, currentY + gH + bow, size.width, currentY + gH);

    // Soft blurred caustic bloom
    final causticGlow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..color = const Color(0xFFE0537E).withValues(alpha: 0.45 * edgeFade)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0);
    canvas.drawPath(bottomCaustic, causticGlow);

    // Sharp rose-gold caustic core
    final causticCore = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..shader = LinearGradient(
        colors: [
          const Color(0xFFFFB2C9).withValues(alpha: 0.4 * edgeFade),
          const Color(0xFFE0537E).withValues(alpha: 0.95 * edgeFade),
          const Color(0xFFFFD1DC).withValues(alpha: 0.5 * edgeFade),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(barRect);
    canvas.drawPath(bottomCaustic, causticCore);

    // 5. Traveling Optical Lens Glint
    final glintT = (progress * 2.2) % 1.0;
    final glintX = size.width * (0.15 + 0.70 * glintT);
    final glintY = currentY + (math.sin(glintT * math.pi) * -bow * 0.6);

    // Halo
    canvas.drawCircle(
      Offset(glintX, glintY),
      14.0,
      Paint()
        ..color = const Color(0xFFFFE8EF).withValues(alpha: 0.40 * edgeFade)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0),
    );
    // Pinpoint
    canvas.drawCircle(
      Offset(glintX, glintY),
      2.8,
      Paint()..color = Colors.white.withValues(alpha: 0.95 * edgeFade),
    );
    // Cross flare
    final flarePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85 * edgeFade)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(glintX - 10, glintY), Offset(glintX + 10, glintY), flarePaint);
    canvas.drawLine(Offset(glintX, glintY - 10), Offset(glintX, glintY + 10), flarePaint);

    // 6. Luxury Micro HUD Tag ("OPTIC LIQUID GLASS" subtle badge)
    final hudPainter = TextPainter(
      text: TextSpan(
        text: 'OPTIC LIQUID GLASS',
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: Colors.white.withValues(alpha: 0.80 * edgeFade),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    hudPainter.paint(
      canvas,
      Offset(size.width - hudPainter.width - 16, currentY + gH - 18),
    );
  }

  @override
  bool shouldRepaint(covariant _LuxuryScanPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.style != style ||
        oldDelegate.sweepY != sweepY ||
        oldDelegate.glassHeight != glassHeight;
  }
}
