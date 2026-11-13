import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../config/home_card_assets.dart';
import '../theme/app_theme.dart';

/// Asymmetric Home feature layout from the ReGlam style 2 reference.
class HomeFeatureGrid extends StatelessWidget {
  final VoidCallback onScanLookTap;
  final VoidCallback onSavedLooksTap;

  const HomeFeatureGrid({
    super.key,
    required this.onScanLookTap,
    required this.onSavedLooksTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final columnWidth = (constraints.maxWidth - gap) / 2;
        final smallCardHeight = (columnWidth * 0.94)
            .clamp(138.0, 184.0)
            .toDouble();
        final tallCardHeight = smallCardHeight * 2 + gap;
        final bottomCardHeight = (columnWidth * 0.72)
            .clamp(104.0, 130.0)
            .toDouble();

        return Column(
          children: [
            SizedBox(
              height: tallCardHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _ScanLookCard(onTap: onScanLookTap)),
                  const SizedBox(width: gap),
                  Expanded(
                    child: Column(
                      children: [
                        const Expanded(child: _ProductCheckCard()),
                        const SizedBox(height: gap),
                        const Expanded(child: _FixMakeupCard()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: gap),
            SizedBox(
              height: bottomCardHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _MyGlamsCard(onTap: onSavedLooksTap)),
                  const SizedBox(width: gap),
                  const Expanded(child: _ColorPaletteCard()),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ScanLookCard extends StatelessWidget {
  final VoidCallback onTap;

  const _ScanLookCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                HomeCardAssets.scanLookPortrait,
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.08),
                filterQuality: FilterQuality.high,
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.40, 0.72, 1.0],
                    colors: [
                      Colors.transparent,
                      const Color(0xAA351B2E),
                      const Color(0xE5C63F6A),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      LucideIcons.scanFace,
                      size: 27,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Scan a Look',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.35,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE94F7E),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33351B2E),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              'Try a Look',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            LucideIcons.chevronRight,
                            size: 15,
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
      ),
    );
  }
}

class _ProductCheckCard extends StatelessWidget {
  const _ProductCheckCard();

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      child: Stack(
        children: [
          Positioned(
            top: 10,
            right: 8,
            width: 76,
            height: 76,
            child: Image.asset(
              HomeCardAssets.productCheckImage,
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
              'Product\nCheck',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                height: 1.08,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                letterSpacing: -0.4,
              ),
            ),
          ),
          const Positioned(
            right: 13,
            bottom: 17,
            child: Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: AppColors.accentPink,
            ),
          ),
        ],
      ),
    );
  }
}

class _FixMakeupCard extends StatelessWidget {
  const _FixMakeupCard();

  @override
  Widget build(BuildContext context) {
    final imagePath = HomeCardAssets.fixMakeupImage;
    return _CardShell(
      child: Stack(
        children: [
          Positioned(
            top: 10,
            right: 10,
            width: 98,
            height: 82,
            child: imagePath == null
                ? const _FixMakeupIllustration()
                : Image.asset(
                    imagePath,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                  ),
          ),
          const Positioned(
            left: 15,
            right: 30,
            bottom: 15,
            child: Text(
              'Fix My\nMakeup',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                height: 1.08,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                letterSpacing: -0.4,
              ),
            ),
          ),
          const Positioned(
            right: 13,
            bottom: 16,
            child: Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: AppColors.accentPink,
            ),
          ),
        ],
      ),
    );
  }
}

class _FixMakeupIllustration extends StatelessWidget {
  const _FixMakeupIllustration();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 76,
          height: 58,
          decoration: BoxDecoration(
            color: const Color(0xFFF8E2DF),
            borderRadius: BorderRadius.circular(40),
          ),
        ),
        const Icon(
          Icons.remove_red_eye_outlined,
          size: 54,
          color: Color(0xFF9B596E),
        ),
        Positioned(
          right: 9,
          top: 4,
          child: Transform.rotate(
            angle: -0.68,
            child: const Icon(
              Icons.brush_rounded,
              size: 30,
              color: Color(0xFFB07A78),
            ),
          ),
        ),
        const Positioned(
          right: 20,
          top: 12,
          child: Icon(
            LucideIcons.sparkles,
            size: 15,
            color: AppColors.accentPink,
          ),
        ),
      ],
    );
  }
}

class _MyGlamsCard extends StatelessWidget {
  final VoidCallback onTap;

  const _MyGlamsCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              Positioned(
                top: 12,
                right: 12,
                child: SizedBox(
                  width: 100,
                  height: 40,
                  child: Stack(
                    children: [
                      _LookPreview(
                        asset: HomeCardAssets.myGlamsPreview1,
                        left: 0,
                      ),
                      _LookPreview(
                        asset: HomeCardAssets.myGlamsPreview2,
                        left: 28,
                      ),
                      _LookPreview(
                        asset: HomeCardAssets.myGlamsPreview3,
                        left: 56,
                      ),
                    ],
                  ),
                ),
              ),
              const Positioned(
                left: 15,
                bottom: 15,
                child: Text(
                  'My Glams',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.35,
                  ),
                ),
              ),
              const Positioned(
                right: 13,
                bottom: 16,
                child: Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: AppColors.accentPink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LookPreview extends StatelessWidget {
  final String asset;
  final double left;

  const _LookPreview({required this.asset, required this.left});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x16351B2E),
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: ClipOval(
          child: Image.asset(
            asset,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
          ),
        ),
      ),
    );
  }
}

class _ColorPaletteCard extends StatelessWidget {
  const _ColorPaletteCard();

  static const swatches = [
    Color(0xFFE58E8D),
    Color(0xFFD98778),
    Color(0xFFB96D78),
    Color(0xFFF0B2A1),
    Color(0xFFC85F78),
  ];

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      child: Stack(
        children: [
          Positioned(
            top: 15,
            left: 14,
            right: 14,
            child: HomeCardAssets.colorPaletteImage == null
                ? Row(
                    children: [
                      for (var index = 0; index < swatches.length; index++) ...[
                        if (index > 0) const SizedBox(width: 5),
                        Expanded(
                          child: _PaletteSwatch(
                            color: swatches[index],
                            wide: index == 4,
                          ),
                        ),
                      ],
                    ],
                  )
                : Image.asset(
                    HomeCardAssets.colorPaletteImage!,
                    height: 45,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                  ),
          ),
          const Positioned(
            left: 15,
            bottom: 15,
            child: Text(
              'Color Palette',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                letterSpacing: -0.4,
              ),
            ),
          ),
          const Positioned(
            right: 13,
            bottom: 16,
            child: Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: AppColors.accentPink,
            ),
          ),
        ],
      ),
    );
  }
}

class _PaletteSwatch extends StatelessWidget {
  final Color color;
  final bool wide;

  const _PaletteSwatch({required this.color, required this.wide});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: wide ? 1.7 : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          shape: wide ? BoxShape.rectangle : BoxShape.circle,
          borderRadius: wide ? BorderRadius.circular(12) : null,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color.withValues(alpha: 0.65), color],
          ),
        ),
      ),
    );
  }
}

class _CardShell extends StatelessWidget {
  final Widget child;

  const _CardShell({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12351B2E),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: ColoredBox(color: AppColors.cardCreamBg, child: child),
      ),
    );
  }
}
