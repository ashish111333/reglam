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
    final innerR = (r - 1).clamp(0.0, double.infinity);
    final fillGradient = widget.backgroundColor != null
        ? null
        : (widget.gradient ??
            const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFEFE8D6), Color(0xFFEADFCD)],
            ));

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
                    color: widget.borderColor ??
                        const Color(0xFFFFFFFF).withValues(alpha: _isPressed ? 0.35 : 0.75),
                    width: widget.borderWidth ?? 0.8,
                  )
                : null,
            boxShadow: widget.hasShadow
                ? [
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
                  ]
                : null,
          ),
          child: Padding(
            padding: widget.hasBorder ? const EdgeInsets.all(1) : EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.hasBorder ? innerR : r),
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
