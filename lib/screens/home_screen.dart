import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback onScanLookTap;
  final VoidCallback onSavedLooksTap;
  final VoidCallback? onSeeAllTap;
  final VoidCallback onProfileTap;
  final VoidCallback? onFaceScanTap;
  final VoidCallback? onProductCheckTap;
  final VoidCallback? onFixMakeupTap;

  const HomeScreen({
    super.key,
    required this.onScanLookTap,
    required this.onSavedLooksTap,
    this.onSeeAllTap,
    required this.onProfileTap,
    this.onFaceScanTap,
    this.onProductCheckTap,
    this.onFixMakeupTap,
  });

  // Tactile elevation shadow applied across all Bento cards
  static final List<BoxShadow> tactileElevationShadow = [
    BoxShadow(
      color: const Color(0xFF4A1C32).withOpacity(0.08),
      blurRadius: 18,
      spreadRadius: -2,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: const Color(0xFF4A1C32).withOpacity(0.04),
      blurRadius: 5,
      offset: const Offset(0, 2),
    ),
  ];

  static const Color screenBackground = Color(0xFFFAF7F5);
  static const Color secondaryCardSurface = Color(0xFFF6EFEA);
  static const Color primaryTypography = Color(0xFF26111B);
  static const Color accentPink = Color(0xFFE85D88);

  @override
  Widget build(BuildContext context) {
    const horizontalPadding = 20.0;

    return Scaffold(
      backgroundColor: screenBackground,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          key: const PageStorageKey<String>('home_scroll'),
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 112),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),

              // Top Header: Centered Cursive ReGlam Logo with Profile Avatar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Center(
                      child: Image.asset(
                        'assets/images/reglam_logo.png',
                        height: 42,
                        fit: BoxFit.contain,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        onTap: onProfileTap,
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8ECE2),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF240E1B).withOpacity(0.06),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            color: primaryTypography,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // 1. ReGlam Hero Banner (Get Your Glam Routine) - Completely Untouched
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: _buildHeroBanner(),
              ),
              const SizedBox(height: 18),

              // 2. Asymmetric Bento Grid Section
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: Column(
                  children: [
                    // Main 2-Column Bento Row (height: 316)
                    SizedBox(
                      height: 316,
                      child: Row(
                        children: [
                          // Left Column: Full-Height Scan a Look Photo Card
                          Expanded(
                            child: buildScanLookCard(context),
                          ),
                          const SizedBox(width: 14),

                          // Right Column: 2 Stacked Cards (Product Check & Fix My Makeup)
                          Expanded(
                            child: Column(
                              children: [
                                Expanded(
                                  child: buildSecondaryActionCard(
                                    title: 'Product\nCheck',
                                    illustrationAsset: 'assets/images/product_bottles_3d.png',
                                    illustrationHeight: 82,
                                    illustrationPosition: const Positioned(
                                      top: -2,
                                      right: 0,
                                      child: _CardIllustration(
                                        asset: 'assets/images/product_bottles_3d.png',
                                        height: 82,
                                      ),
                                    ),
                                    onTap: onProductCheckTap ?? onScanLookTap,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Expanded(
                                  child: buildSecondaryActionCard(
                                    title: 'Fix My\nMakeup',
                                    illustrationAsset: 'assets/images/fix_makeup_wand.png',
                                    illustrationHeight: 76,
                                    illustrationPosition: const Positioned(
                                      top: 0,
                                      left: 4,
                                      right: 0,
                                      child: _CardIllustration(
                                        asset: 'assets/images/fix_makeup_wand.png',
                                        height: 76,
                                      ),
                                    ),
                                    onTap: onFixMakeupTap ?? onScanLookTap,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Section B: Bottom Full-Width Strip (My Glams)
                    buildMyGlamsStrip(context),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 1. Scan a Look (Left Full-Height Card)
  Widget buildScanLookCard(BuildContext context) {
    return _BentoCardWrapper(
      onTap: onScanLookTap,
      borderRadius: BorderRadius.circular(24),
      shadows: tactileElevationShadow,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Full-bleed portrait photo
            Image.asset(
              'assets/images/scan_look_portrait.png',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),

            // Bottom Soft Pink/Warm Gradient Overlay
            DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.0, 0.48, 0.78, 1.0],
                  colors: [
                    Colors.transparent,
                    Color(0x4D5C2B29),
                    Color(0xB39E4758),
                    Color(0xE6E57C9C),
                  ],
                ),
              ),
            ),

            // Foreground Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // White outlined scan reticle icon
                  Image.asset(
                    'assets/images/ic_scan_white.png',
                    width: 32,
                    height: 32,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 8),

                  // Title: Scan a Look
                  const Text(
                    'Scan a Look',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Full-width Pill CTA Button (Try a Look >)
                  Container(
                    height: 40,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFF47FA4),
                          Color(0xFFE85D88),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.35),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF8A254B).withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Try a Look',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 2. Secondary Stacked Bento Card (Product Check / Fix My Makeup)
  Widget buildSecondaryActionCard({
    required String title,
    required String illustrationAsset,
    required double illustrationHeight,
    required Widget illustrationPosition,
    required VoidCallback onTap,
  }) {
    return _BentoCardWrapper(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      shadows: tactileElevationShadow,
      child: Container(
        decoration: BoxDecoration(
          color: secondaryCardSurface,
          borderRadius: BorderRadius.circular(24),
        ),
        padding: const EdgeInsets.all(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Top Illustration
            illustrationPosition,

            // Bottom-Left Title
            Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: primaryTypography,
                  height: 1.15,
                  letterSpacing: -0.2,
                ),
              ),
            ),

            // Bottom-Right Circular Chevron Button (matching final UI)
            Align(
              alignment: Alignment.bottomRight,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF4A1C32).withOpacity(0.08),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.chevron_right_rounded,
                  color: accentPink,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 3. Bottom Full-Width Strip: My Glams
  Widget buildMyGlamsStrip(BuildContext context) {
    return _BentoCardWrapper(
      onTap: onSavedLooksTap,
      borderRadius: BorderRadius.circular(24),
      shadows: tactileElevationShadow,
      child: Container(
        height: 78,
        decoration: BoxDecoration(
          color: secondaryCardSurface,
          borderRadius: BorderRadius.circular(24),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Outlined ribbon bookmark icon
            const Icon(
              Icons.bookmark_border_rounded,
              color: accentPink,
              size: 26,
            ),
            const SizedBox(width: 12),

            // Text: My Glams
            const Text(
              'My Glams',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: primaryTypography,
                letterSpacing: -0.2,
              ),
            ),
            const Spacer(),

            // Overlapping 3-Avatar Stack (width: 104, height: 46)
            SizedBox(
              width: 104,
              height: 46,
              child: Stack(
                children: [
                  for (int i = 0; i < 3; i++)
                    Positioned(
                      left: i * 28.0,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: 2.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF4A1C32).withOpacity(0.08),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/glam_avatar_${i + 1}.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),

            // Standalone pink chevron
            const Icon(
              Icons.chevron_right_rounded,
              color: accentPink,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  // Hero Banner: Completely Untouched
  Widget _buildHeroBanner() {
    return AspectRatio(
      aspectRatio: 350 / 154,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF8E9D9),
              Color(0xFFFBE9DC),
              Color(0xFFF4DDCA),
            ],
            stops: [0.0, 0.52, 1.0],
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left: Title + subtitle
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(
                  left: 18,
                  top: 14,
                  bottom: 12,
                  right: 4,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'Get',
                          style: GoogleFonts.nunitoSans(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF240E1B),
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentPink,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Your Glam Routine.',
                            style: GoogleFonts.nunitoSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.1,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'See the makeup look, try it on,\nand get your personalized routine.',
                      style: GoogleFonts.nunitoSans(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF6B4658),
                        height: 1.25,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Right: Neatly proportioned cosmetics
            Padding(
              padding: const EdgeInsets.only(
                top: 10,
                bottom: 8,
                right: 14,
              ),
              child: SizedBox(
                width: 78,
                child: Image.asset(
                  'assets/images/banner_cosmetics.png',
                  fit: BoxFit.contain,
                  alignment: Alignment.centerRight,
                  filterQuality: FilterQuality.high,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardIllustration extends StatelessWidget {
  final String asset;
  final double height;

  const _CardIllustration({
    required this.asset,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      height: height,
      fit: BoxFit.contain,
    );
  }
}

class _BentoCardWrapper extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final BorderRadius borderRadius;
  final List<BoxShadow> shadows;

  const _BentoCardWrapper({
    required this.child,
    required this.onTap,
    required this.borderRadius,
    required this.shadows,
  });

  @override
  State<_BentoCardWrapper> createState() => _BentoCardWrapperState();
}

class _BentoCardWrapperState extends State<_BentoCardWrapper> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: _isPressed ? 0.975 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOutCubic,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            boxShadow: widget.shadows,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
