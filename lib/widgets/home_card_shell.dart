import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Reusable tactile card shell used across Home screen cards and the hero banner.
/// Delivers the signature ReGlam cream-ivory luxury gradient, white frosted rim,
/// and multi-tier physical volume shadows.
class HomeCardShell extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double borderRadius;
  final Color? backgroundColor;
  final Gradient? gradient;
  final bool hasShadow;
  final bool hasBorder;
  final Color? borderColor;
  final double? borderWidth;
  final bool hasInnerHighlight;
  final Color? innerHighlightColor;
  final double? innerHighlightWidth;

  const HomeCardShell({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = 24.0,
    this.backgroundColor,
    this.gradient,
    this.hasShadow = true,
    this.hasBorder = true,
    this.borderColor,
    this.borderWidth,
    this.hasInnerHighlight = true,
    this.innerHighlightColor,
    this.innerHighlightWidth,
  });

  @override
  State<HomeCardShell> createState() => _HomeCardShellState();
}

class _HomeCardShellState extends State<HomeCardShell> {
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
    final r = widget.borderRadius;
    final fillGradient = widget.backgroundColor != null
        ? null
        : (widget.gradient ??
            const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFF6EFE8), Color(0xFFF0E6DE)],
            ));

    final effectiveHighlightWidth = widget.innerHighlightWidth ?? 1.0;
    final effectiveHighlightColor = widget.innerHighlightColor ??
        const Color(0xFFFFFFFF).withValues(alpha: _isPressed ? 0.45 : 0.85);
    final effectiveOuterBorderColor = widget.borderColor ??
        const Color(0xFFE2D3C8).withValues(alpha: _isPressed ? 0.85 : 1.0);
    final effectiveOuterBorderWidth = widget.borderWidth ?? 1.15;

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
            borderRadius: BorderRadius.circular(r),
            color: widget.backgroundColor,
            gradient: fillGradient,
            border: widget.hasBorder
                ? Border.all(
                    color: effectiveOuterBorderColor,
                    width: effectiveOuterBorderWidth,
                  )
                : null,
            boxShadow: widget.hasShadow
                ? [
                    // Ambient elevation shadow (creates bold, lifted 3D float)
                    BoxShadow(
                      color: const Color(0xFF4A2535).withValues(alpha: _isPressed ? 0.04 : 0.135),
                      blurRadius: _isPressed ? 10 : 32,
                      spreadRadius: _isPressed ? -3 : 0,
                      offset: Offset(0, _isPressed ? 4 : 15),
                    ),
                    // Mid-range body shadow (sculpts rich physical card volume)
                    BoxShadow(
                      color: const Color(0xFF4A2535).withValues(alpha: _isPressed ? 0.03 : 0.095),
                      blurRadius: _isPressed ? 5 : 14,
                      spreadRadius: 0,
                      offset: Offset(0, _isPressed ? 2 : 6),
                    ),
                    // Crisp contact shadow (grounds rim with clean separation)
                    BoxShadow(
                      color: const Color(0xFF4A2535).withValues(alpha: _isPressed ? 0.025 : 0.085),
                      blurRadius: _isPressed ? 2 : 6,
                      spreadRadius: 0,
                      offset: Offset(0, _isPressed ? 1 : 2),
                    ),
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(r),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: widget.hasInnerHighlight
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(r),
                      border: Border.all(
                        color: effectiveHighlightColor,
                        width: effectiveHighlightWidth,
                      ),
                    )
                  : const BoxDecoration(),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: widget.backgroundColor,
                  gradient: fillGradient,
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
