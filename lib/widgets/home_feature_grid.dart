import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../config/home_card_assets.dart';
import '../theme/app_theme.dart';

/// Asymmetric Home feature layout from the ReGlam style 2 reference.
class HomeFeatureGrid extends StatelessWidget {
  final VoidCallback onScanLookTap;
  final VoidCallback onSavedLooksTap;
  final VoidCallback? onProductCheckTap;
  final VoidCallback? onColorPaletteTap;

  const HomeFeatureGrid({
    super.key,
    required this.onScanLookTap,
    required this.onSavedLooksTap,
    this.onProductCheckTap,
    this.onColorPaletteTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 9.0;
        final columnWidth = (constraints.maxWidth - gap) / 2;
        final compact = MediaQuery.sizeOf(context).height < 900;
        final smallCardHeight = (columnWidth * (compact ? 0.86 : 0.94))
            .clamp(compact ? 126.0 : 138.0, compact ? 170.0 : 184.0)
            .toDouble();
        final tallCardHeight = smallCardHeight * 2 + gap;
        final bottomCardWidth = constraints.maxWidth;
        final bottomCardHeight = (bottomCardWidth / 2.69 * 0.97 * 0.98)
            .clamp(105.0, 146.0)
            .toDouble();

        return Column(
          children: [
            SizedBox(
              height: tallCardHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _CopyLookCard(onTap: onScanLookTap)),
                  const SizedBox(width: gap),
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(
                          child: _ProductCheckCard(onTap: onProductCheckTap),
                        ),
                        const SizedBox(height: gap),
                        Expanded(
                          child: _ColorPaletteCard(onTap: onColorPaletteTap),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: gap),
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

  const _CopyLookCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      onTap: onTap,
      child: Stack(
        children: [
          Positioned(
            left: 15,
            top: 16,
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: const Color(0xFFF7E6EE),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.65),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF4A2535).withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  LucideIcons.copy,
                  size: 22,
                  color: Color(0xFFD96B8A),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 15,
            right: 32,
            bottom: 16,
            child: Text(
              'Copy Look',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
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

class _ProductCheckCard extends StatelessWidget {
  final VoidCallback? onTap;

  const _ProductCheckCard({this.onTap});

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      onTap: onTap,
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
                fontSize: 20,
                height: 1.08,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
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
    return _CardShell(
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final iconWidth = constraints.maxWidth * 0.23;
          final iconHeight = constraints.maxHeight * 0.70;
          final titleSize = constraints.maxWidth < 320 ? 24.0 : 27.0;
          return Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: constraints.maxWidth * 0.055,
                    right: constraints.maxWidth * 0.10,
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
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'My ',
                                    style: TextStyle(
                                      color: Color(0xFFD96B8A),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  TextSpan(
                                    text: 'Glams',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: titleSize,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Saved looks & try-ons',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary,
                                letterSpacing: -0.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Positioned(
                right: 16,
                bottom: 16,
                child: Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: Color(0xFFD96B8A),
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
      onTap: onTap,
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
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const Positioned(
            right: 13,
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

class _CardShell extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  const _CardShell({
    required this.child,
    this.onTap,
  });

  @override
  State<_CardShell> createState() => _CardShellState();
}

class _CardShellState extends State<_CardShell> {
  bool _isPressed = false;

  void _handleTapDown(TapDownDetails _) {
    setState(() => _isPressed = true);
  }

  void _handleTapUp(TapUpDetails _) {
    setState(() => _isPressed = false);
    HapticFeedback.lightImpact();
    widget.onTap?.call();
  }

  void _handleTapCancel() {
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: _isPressed ? 0.960 : 1.0,
        duration: Duration(milliseconds: _isPressed ? 90 : 220),
        curve: _isPressed ? Curves.easeOutCubic : Curves.easeOutBack,
        child: AnimatedContainer(
          duration: Duration(milliseconds: _isPressed ? 90 : 220),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFF5EDE5), Color(0xFFF1E7DD)],
            ),
            border: Border.all(
              color: const Color(0xFFFFFFFF).withValues(alpha: _isPressed ? 0.35 : 0.75),
              width: 0.8,
            ),
            boxShadow: [
              // Ambient elevation shadow (creates bold, lifted 3D float)
              BoxShadow(
                color: const Color(0xFF4A2535).withValues(alpha: _isPressed ? 0.035 : 0.115),
                blurRadius: _isPressed ? 10 : 34,
                spreadRadius: _isPressed ? -3 : 0,
                offset: Offset(0, _isPressed ? 4 : 16),
              ),
              // Mid-range body shadow (sculpts rich physical card volume)
              BoxShadow(
                color: const Color(0xFF4A2535).withValues(alpha: _isPressed ? 0.03 : 0.09),
                blurRadius: _isPressed ? 5 : 15,
                spreadRadius: 0,
                offset: Offset(0, _isPressed ? 2 : 6),
              ),
              // Crisp contact shadow (grounds bottom rim with high-end definition)
              BoxShadow(
                color: const Color(0xFF4A2535).withValues(alpha: _isPressed ? 0.02 : 0.06),
                blurRadius: _isPressed ? 2 : 5,
                spreadRadius: 0,
                offset: Offset(0, _isPressed ? 1 : 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(1),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(23),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFF5EDE5), Color(0xFFF1E7DD)],
                  ),
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
