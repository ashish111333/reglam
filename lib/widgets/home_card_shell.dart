import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Reusable tactile card shell used across Home screen cards and the hero banner.
/// Delivers the signature ReGlam cream-ivory luxury gradient, white frosted rim,
/// and multi-tier physical volume shadows.
class HomeCardShell extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double borderRadius;

  const HomeCardShell({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = 24.0,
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
              borderRadius: BorderRadius.circular(innerR),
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
