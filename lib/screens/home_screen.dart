import 'dart:async';

import 'package:flutter/material.dart';
import '../config/home_card_assets.dart';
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
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = screenWidth >= 840;

    if (isDesktop) {
      return Scaffold(
        backgroundColor: const Color(0xFFF6F3EF),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 22, 28, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildDesktopHeroBanner(),
                const SizedBox(height: 16),
                HomeFeatureGrid(
                  onScanLookTap: widget.onScanLookTap,
                  onSavedLooksTap: widget.onSavedLooksTap,
                ),
              ],
            ),
          ),
        ),
      );
    }

    const horizontalPadding = 20.0;
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;
    // On iOS, the floating navbar sits higher due to the home indicator safe area.
    // An extra 14px padding (118 vs 104) ensures an elegant, small margin between My Glams
    // and the navbar on iOS, while preserving Android's layout untouched.
    final bottomNavPadding = isIOS ? 118.0 : 104.0;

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
                child: Center(
                  child: Image.asset(
                    HomeCardAssets.logo,
                    height: 42,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Padding(
                // Keep the content above the parent-owned floating nav bar.
                padding: EdgeInsets.only(bottom: bottomNavPadding),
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
                                const SizedBox(height: 16),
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

  Widget _buildDesktopHeroBanner() {
    return SizedBox(
      height: 230,
      child: HomeCardShell(
        borderRadius: 24.0,
        hasShadow: false,
        hasBorder: true,
        borderColor: Colors.white,
        borderWidth: 1.4,
        hasInnerHighlight: false,
        onTap: widget.onExploreTap ?? widget.onSeeAllTap ?? widget.onScanLookTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Base warm cream-sand backdrop matching the flatlay left edge
            const ColoredBox(color: Color(0xFFEEE0D2)),
            // Right-aligned cosmetics flatlay image
            Align(
              alignment: Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: 0.60,
                heightFactor: 1.0,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/images/desktop_hero_flatlay.jpg',
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      filterQuality: FilterQuality.high,
                    ),
                    // Soft horizontal fade so image blends seamlessly into left text zone
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              const Color(0xFFEEE0D2),
                              const Color(0xFFEEE0D2).withValues(alpha: 0.0),
                            ],
                            stops: const [0.0, 0.28],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Left Flutter text + Try Now CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(36, 28, 24, 24),
              child: Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Get Your Glam Routine',
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF382321),
                          letterSpacing: -0.7,
                          height: 1.12,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Browse makeup looks, try on, and get your glam',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF533B38),
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF382321),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Try Now',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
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
      aspectRatio: 350 / 168,
      child: HomeCardShell(
        borderRadius: 22.0,
        hasShadow: false,
        hasBorder: true,
        borderColor: Colors.white,
        borderWidth: 1.4,
        hasInnerHighlight: false,
        onTap: widget.onExploreTap ?? widget.onSeeAllTap ?? widget.onScanLookTap,
        child: Semantics(
          button: true,
          label: 'Get Your Glam Routine',
          child: Image.asset(
            HomeCardAssets.exploreMakeupBanner,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
          ),
        ),
      ),
    );
  }
}
