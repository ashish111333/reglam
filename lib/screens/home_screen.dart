import 'dart:async';

import 'package:flutter/material.dart';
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
  final VoidCallback? onExploreTap;

  const HomeScreen({
    super.key,
    required this.onScanLookTap,
    required this.onSavedLooksTap,
    this.onSeeAllTap,
    required this.onProfileTap,
    this.onFaceScanTap,
    this.onExploreTap,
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
                                const SizedBox(height: 10),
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
      aspectRatio: 350 / 170,
      child: HomeCardShell(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFAF4EB), Color(0xFFEFE2CF)],
        ),
        onTap: widget.onExploreTap ?? widget.onSeeAllTap ?? widget.onScanLookTap,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final iconHeight = constraints.maxHeight - 8.0;
            final iconWidth = iconHeight * (330 / 320);
            final titleSize = constraints.maxWidth < 340 ? 25.0 : 28.0;
            return Padding(
              padding: const EdgeInsets.only(
                left: 4.0,
                right: 12.0,
                top: 4.0,
                bottom: 4.0,
              ),
              child: Row(
                children: [
                  // Left image enlarged to sit close to top, left, and bottom edges
                  SizedBox(
                    width: iconWidth,
                    height: iconHeight,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.asset(
                        HomeCardAssets.exploreMakeupBrushes,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Explore',
                            style: TextStyle(
                              fontSize: titleSize,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFD96B8A),
                              height: 1.05,
                              letterSpacing: -0.6,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Makeup',
                            style: TextStyle(
                              fontSize: titleSize,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              height: 1.05,
                              letterSpacing: -0.6,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Looks',
                            style: TextStyle(
                              fontSize: titleSize,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              height: 1.05,
                              letterSpacing: -0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    LucideIcons.chevronRight,
                    size: 20,
                    color: Color(0xFFD96B8A),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
