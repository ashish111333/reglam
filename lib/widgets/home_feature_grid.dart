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
        final bottomCardHeight = (columnWidth * (compact ? 0.67 : 0.72))
            .clamp(compact ? 96.0 : 104.0, compact ? 120.0 : 130.0)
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
            SizedBox(
              height: bottomCardHeight,
              width: double.infinity,
              child: _MyGlamsCard(onTap: onSavedLooksTap),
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
      child: Stack(
        children: [
          const Positioned(
            left: 15,
            top: 14,
            child: Icon(
              Icons.bookmark_border_rounded,
              color: Color(0xFFD96B8A),
              size: 26,
            ),
          ),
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
        scale: _isPressed ? 0.965 : 1.0,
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
              // Ambient elevation shadow (creates generous lifted 3D float)
              BoxShadow(
                color: const Color(0xFF4A2535).withValues(alpha: _isPressed ? 0.03 : 0.085),
                blurRadius: _isPressed ? 10 : 28,
                spreadRadius: _isPressed ? -3 : -1,
                offset: Offset(0, _isPressed ? 4 : 13),
              ),
              // Mid-range body shadow (sculpts the physical raised card depth)
              BoxShadow(
                color: const Color(0xFF4A2535).withValues(alpha: _isPressed ? 0.03 : 0.075),
                blurRadius: _isPressed ? 5 : 12,
                spreadRadius: 0,
                offset: Offset(0, _isPressed ? 2 : 5),
              ),
              // Crisp contact shadow (grounds the bottom rim with high-end definition)
              BoxShadow(
                color: const Color(0xFF4A2535).withValues(alpha: _isPressed ? 0.02 : 0.045),
                blurRadius: _isPressed ? 2 : 4,
                spreadRadius: 0,
                offset: Offset(0, _isPressed ? 1 : 1.5),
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
