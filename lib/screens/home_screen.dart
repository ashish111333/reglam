import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../config/home_card_assets.dart';
import '../theme/app_theme.dart';
import '../widgets/home_card_shell.dart';
import '../widgets/home_feature_grid.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onScanLookTap;
  final VoidCallback onSavedLooksTap;
  final VoidCallback? onSeeAllTap;
  final VoidCallback onProfileTap;
  final VoidCallback? onFaceScanTap;

  const HomeScreen({
    super.key,
    required this.onScanLookTap,
    required this.onSavedLooksTap,
    this.onSeeAllTap,
    required this.onProfileTap,
    this.onFaceScanTap,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _didPrecache = false;
  bool _isStretching = false;
  double _stretchDistance = 0;

  double get _stretchScale => (1 + _stretchDistance / 1800).clamp(0.985, 1.025);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didPrecache) return;
    _didPrecache = true;
    for (final asset in HomeCardAssets.precache) {
      unawaited(precacheImage(AssetImage(asset), context));
    }
  }

  @override
  Widget build(BuildContext context) {
    const horizontalPadding = 20.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F3EF),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: horizontalPadding,
              ),
              child: SizedBox(
                height: 42,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Center(
                      child: Image.asset(
                        HomeCardAssets.logo,
                        height: 42,
                        fit: BoxFit.contain,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      child: GestureDetector(
                        onTap: widget.onProfileTap,
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: AppColors.buttonBg,
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Icon(
                              LucideIcons.user,
                              size: 18,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Padding(
                // Keep the content above the parent-owned floating nav bar.
                padding: const EdgeInsets.only(bottom: 104),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragStart: (_) {
                        setState(() {
                          _isStretching = true;
                          _stretchDistance = 0;
                        });
                      },
                      onVerticalDragUpdate: (details) {
                        setState(() {
                          _stretchDistance += details.delta.dy;
                        });
                      },
                      onVerticalDragEnd: (_) {
                        setState(() {
                          _isStretching = false;
                          _stretchDistance = 0;
                        });
                      },
                      onVerticalDragCancel: () {
                        setState(() {
                          _isStretching = false;
                          _stretchDistance = 0;
                        });
                      },
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topCenter,
                          child: AnimatedContainer(
                            width: constraints.maxWidth,
                            // Follow the finger directly while dragging, then
                            // ease back gently when the gesture ends.
                            duration: Duration(
                              milliseconds: _isStretching ? 0 : 420,
                            ),
                            curve: Curves.easeOutCubic,
                            transform: Matrix4.diagonal3Values(
                              1,
                              _stretchScale,
                              1,
                            ),
                            transformAlignment: Alignment.topCenter,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: horizontalPadding,
                                  ),
                                  child: _buildHeroBanner(),
                                ),
                                const SizedBox(height: 20),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: horizontalPadding,
                                  ),
                                  child: HomeFeatureGrid(
                                    onScanLookTap: widget.onScanLookTap,
                                    onSavedLooksTap: widget.onSavedLooksTap,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroBanner() {
    return AspectRatio(
      aspectRatio: 350 / 144,
      child: HomeCardShell(
        onTap: widget.onScanLookTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Headline: "Get" + Refined "Your Glam Routine." capsule
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Text(
                            'Get',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF240E1B),
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF25484),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x38F25484),
                                  blurRadius: 8,
                                  offset: Offset(0, 2.5),
                                ),
                              ],
                            ),
                            child: const Text(
                              'Your Glam Routine.',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Supporting copy: TikTok-native invitation to explore & try on looks
                    Text(
                      'Explore viral makeup looks, try them on your face,\nand unlock your custom routine.',
                      style: GoogleFonts.nunitoSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF6B4658),
                        height: 1.3,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(
                  LucideIcons.chevronRight,
                  size: 20,
                  color: Color(0xFFD96B8A),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
