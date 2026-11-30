import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

/// Frosted blurred overlay with continuous silky wavy light ribbons used while
/// generating a virtual makeup try-on.
class WavyBlurTryOnOverlay extends StatefulWidget {
  const WavyBlurTryOnOverlay({super.key});

  @override
  State<WavyBlurTryOnOverlay> createState() => _WavyBlurTryOnOverlayState();
}

class _WavyBlurTryOnOverlayState extends State<WavyBlurTryOnOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: ColoredBox(
          color: const Color(0x28382321),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _WavyLinesPainter(phase: _controller.value * 2 * math.pi),
                size: Size.infinite,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WavyLinesPainter extends CustomPainter {
  final double phase;

  const _WavyLinesPainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final colors = [
      const Color(0xB8F9A8C4),
      const Color(0x99FFFFFF),
      const Color(0xAAE0537E),
      const Color(0x88FCE4EC),
      const Color(0x99F7C5D5),
    ];

    for (int i = 0; i < 5; i++) {
      final baseY = h * (0.24 + i * 0.13);
      final amplitude = 16.0 + (i % 2) * 8.0;
      final offset = i * 0.9;

      final path = Path();
      for (double x = 0; x <= w; x += 6) {
        final t = x / w;
        // Integer multiples of `phase` (0 -> 2*pi) guarantee a seamless,
        // continuous loop with zero jump on cycle wrap.
        final y = baseY +
            math.sin(t * 2.4 * math.pi + phase + offset) * amplitude +
            math.cos(t * 1.3 * math.pi - phase - offset * 0.7) *
                (amplitude * 0.45);
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }

      // Soft blurry glow halo behind each flowing ribbon line.
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10.0
          ..color = colors[i].withValues(alpha: 0.30)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      );

      // Crisp silky inner wave filament.
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = colors[i],
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WavyLinesPainter oldDelegate) =>
      oldDelegate.phase != phase;
}
