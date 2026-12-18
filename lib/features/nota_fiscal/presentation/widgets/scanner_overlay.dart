import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Máscara escura com janela transparente e linha de leitura animada.
class ScannerOverlay extends StatefulWidget {
  const ScannerOverlay({super.key, required this.scanning});

  final bool scanning;

  @override
  State<ScannerOverlay> createState() => _ScannerOverlayState();
}

class _ScannerOverlayState extends State<ScannerOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.scanning) {
      _animation.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(ScannerOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.scanning == oldWidget.scanning) {
      return;
    }

    if (widget.scanning) {
      _animation.repeat(reverse: true);
    } else {
      _animation.stop();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = math.min(constraints.maxWidth * 0.76, 320.0);
          final center = Offset(constraints.maxWidth / 2, constraints.maxHeight * 0.43);
          final window = Rect.fromCenter(center: center, width: side, height: side);

          return AnimatedBuilder(
            animation: _animation,
            builder: (context, _) {
              return CustomPaint(
                painter: _ScannerOverlayPainter(
                  window: window,
                  progress: _animation.value,
                  scanning: widget.scanning,
                ),
                child: const SizedBox.expand(),
              );
            },
          );
        },
      ),
    );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  _ScannerOverlayPainter({required this.window, required this.progress, required this.scanning});

  static const Color _accent = Color(0xFF6EF2B7);

  final Rect window;
  final double progress;
  final bool scanning;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(window, const Radius.circular(28));

    // Escurece toda a tela, exceto a janela central.
    final mask = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addRRect(rrect),
    );
    canvas.drawPath(mask, Paint()..color = const Color(0xB3000000));

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.28);
    canvas.drawRRect(rrect, borderPaint);

    _paintCorners(canvas, window.deflate(1));

    if (scanning) {
      _paintScanLine(canvas);
    }
  }

  void _paintCorners(Canvas canvas, Rect rect) {
    const corner = 28.0;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = _accent;

    final path = Path()
      // superior esquerdo
      ..moveTo(rect.left, rect.top + corner)
      ..lineTo(rect.left, rect.top)
      ..lineTo(rect.left + corner, rect.top)
      // superior direito
      ..moveTo(rect.right - corner, rect.top)
      ..lineTo(rect.right, rect.top)
      ..lineTo(rect.right, rect.top + corner)
      // inferior direito
      ..moveTo(rect.right, rect.bottom - corner)
      ..lineTo(rect.right, rect.bottom)
      ..lineTo(rect.right - corner, rect.bottom)
      // inferior esquerdo
      ..moveTo(rect.left + corner, rect.bottom)
      ..lineTo(rect.left, rect.bottom)
      ..lineTo(rect.left, rect.bottom - corner);

    canvas.drawPath(path, paint);
  }

  void _paintScanLine(Canvas canvas) {
    final y = window.top + window.height * progress;
    final lineRect = Rect.fromLTWH(window.left + 14, y - 1, window.width - 28, 2);
    final shader = LinearGradient(
      colors: [_accent.withValues(alpha: 0), _accent, _accent.withValues(alpha: 0)],
    ).createShader(lineRect);

    final line = RRect.fromRectAndRadius(lineRect, const Radius.circular(2));

    canvas.drawRRect(
      line,
      Paint()
        ..shader = shader
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawRRect(line, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _ScannerOverlayPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.window != window ||
        oldDelegate.scanning != scanning;
  }
}
