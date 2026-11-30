import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../config/home_card_assets.dart';
import 'home_card_shell.dart';

/// Asymmetric Home feature layout from the ReGlam style 2 reference.
class HomeFeatureGrid extends StatelessWidget {
  final VoidCallback onScanLookTap;
  final VoidCallback onSavedLooksTap;
  final VoidCallback? onProductMatchTap;
  final VoidCallback? onProductCheckTap;
  final VoidCallback? onColorPaletteTap;

  const HomeFeatureGrid({
    super.key,
    required this.onScanLookTap,
    required this.onSavedLooksTap,
    this.onProductMatchTap,
    this.onProductCheckTap,
    this.onColorPaletteTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 680;
        final gap = isDesktop ? 14.0 : 9.0;
        final columnWidth = (constraints.maxWidth - gap) / 2;
        final compact = MediaQuery.sizeOf(context).height < 900;
        final smallCardHeight = isDesktop
            ? (columnWidth * 0.27).clamp(124.0, 148.0).toDouble()
            : (columnWidth * (compact ? 0.86 : 0.94))
                .clamp(compact ? 126.0 : 138.0, compact ? 170.0 : 184.0)
                .toDouble();
        final tallCardHeight = smallCardHeight * 2 + gap;
        final bottomCardWidth = constraints.maxWidth;
        final bottomCardHeight = isDesktop
            ? 148.0
            : (bottomCardWidth / 2.69 * 0.97 * 0.98)
                .clamp(105.0, 146.0)
                .toDouble();

        return Column(
          children: [
            SizedBox(
              height: tallCardHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _CopyLookCard(
                      onTap: onScanLookTap,
                      isDesktop: isDesktop,
                    ),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(
                          child: _ProductMatchCard(
                            onTap: onProductMatchTap ?? onProductCheckTap,
                          ),
                        ),
                        SizedBox(height: gap),
                        Expanded(
                          child: _ColorPaletteCard(onTap: onColorPaletteTap),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: gap),
            Center(
              child: SizedBox(
                height: bottomCardHeight,
                width: bottomCardWidth,
                child: _MyGlamsCard(onTap: onSavedLooksTap),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CopyLookCard extends StatelessWidget {
  final VoidCallback onTap;
  final bool isDesktop;

  const _CopyLookCard({required this.onTap, this.isDesktop = false});

  @override
  Widget build(BuildContext context) {
    return HomeCardShell(
      onTap: onTap,
      child: Stack(
        children: [
          Positioned(
            top: isDesktop ? 14 : 4,
            left: isDesktop ? 16 : 2,
            right: isDesktop ? 16 : 2,
            bottom: isDesktop ? 56 : 56,
            child: Transform.scale(
              scaleX: isDesktop ? 1.0 : 1.08,
              scaleY: isDesktop ? 1.0 : 1.18,
              child: Image.asset(
                HomeCardAssets.copyLookImage,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
              ),
            ),
          ),
          const Positioned(
            left: 15,
            right: 30,
            bottom: 16,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'Scan Look',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF382321),
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ),
          const Positioned(
            right: 13,
            bottom: 17,
            child: Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: Color(0xFFD96B8A),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductMatchCard extends StatelessWidget {
  final VoidCallback? onTap;

  const _ProductMatchCard({this.onTap});

  @override
  Widget build(BuildContext context) {
    return HomeCardShell(
      onTap: onTap,
      child: Stack(
        children: [
          Positioned(
            top: 6,
            right: 18,
            width: 82,
            height: 96,
            child: Image.asset(
              HomeCardAssets.productMatchImage,
              fit: BoxFit.contain,
              alignment: Alignment.topRight,
              filterQuality: FilterQuality.high,
            ),
          ),
          const Positioned(
            left: 15,
            right: 30,
            bottom: 16,
            child: Text(
              'Product\nMatch',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 24,
                height: 1.08,
                fontWeight: FontWeight.w700,
                color: Color(0xFF382321),
                letterSpacing: -0.3,
              ),
            ),
          ),
          const Positioned(
            right: 13,
            bottom: 17,
            child: Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: Color(0xFFD96B8A),
            ),
          ),
        ],
      ),
    );
  }
}

class _MyGlamsCard extends StatelessWidget {
  final VoidCallback onTap;

  const _MyGlamsCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return HomeCardShell(
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final iconWidth = constraints.maxWidth * 0.2536;
          final iconHeight = constraints.maxHeight * 0.7718;
          final titleSize = constraints.maxWidth >= 680
              ? 32.0
              : (constraints.maxWidth < 320 ? 24.0 : 28.0);
          return Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: constraints.maxWidth * 0.055,
                    right: 40.0,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: iconWidth,
                        height: iconHeight,
                        child: Image.asset(
                          HomeCardAssets.myGlamsBookmarkIcon,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                      SizedBox(width: constraints.maxWidth * 0.05),
                      Expanded(
                        child: Text(
                          'Saved Glams',
                          style: TextStyle(
                            fontSize: titleSize,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF382321), // Dark espresso
                            letterSpacing: -0.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 14.0),
                    child: const Icon(
                      LucideIcons.chevronRight,
                      size: 20,
                      color: Color(0xFFD96B8A),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ColorPaletteCard extends StatelessWidget {
  final VoidCallback? onTap;

  const _ColorPaletteCard({this.onTap});

  @override
  Widget build(BuildContext context) {
    return HomeCardShell(
      onTap: onTap,
      child: Stack(
        children: [
          Positioned(
            top: 8,
            left: 11,
            right: 11,
            bottom: 52,
            child: Align(
              alignment: const Alignment(0, -0.42),
              child: Transform.scale(
                scale: 1.05,
                child: Image.asset(
                  HomeCardAssets.colorPaletteImage,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                ),
              ),
            ),
          ),
          const Positioned(
            left: 15,
            right: 32,
            bottom: 15,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'Color Lab',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF382321),
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ),
          const Positioned(
            right: 8,
            bottom: 16,
            child: Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: Color(0xFFD96B8A),
            ),
          ),
        ],
      ),
    );
  }
}
