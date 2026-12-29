import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class GaugeMeter extends StatelessWidget {
  final double normalizedValue; // 0.0 to 1.0
  final String primaryReading;
  final String statusLabel;
  final Color statusColor;

  const GaugeMeter({
    super.key,
    required this.normalizedValue,
    required this.primaryReading,
    required this.statusLabel,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = normalizedValue.clamp(0.0, 1.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 220,
          height: 126,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: clamped),
            duration: const Duration(milliseconds: 850),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return CustomPaint(
                painter: _GaugePainter(
                  value: value,
                  needleColor: Theme.of(context).colorScheme.onSurface,
                ),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        primaryReading,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            statusLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double value;
  final Color needleColor;

  _GaugePainter({required this.value, required this.needleColor});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    const stroke = 14.0;
    final radius = math.min(size.width / 2 - stroke, size.height - stroke);
    if (radius <= 0) return;

    final center = Offset(size.width / 2, size.height - 14);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final segments = [
      (AppColors.success, 0.35),
      (AppColors.warning, 0.25),
      (const Color(0xFFF97316), 0.20),
      (AppColors.danger, 0.20),
    ];

    double startAngle = math.pi;
    for (final seg in segments) {
      final sweep = math.pi * seg.$2;
      final paint = Paint()
        ..color = seg.$1
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, startAngle + 0.03, sweep - 0.06, false, paint);
      startAngle += sweep;
    }

    final needleAngle = math.pi + (math.pi * value);
    final needleEnd = Offset(
      center.dx + (radius - 20) * math.cos(needleAngle),
      center.dy + (radius - 20) * math.sin(needleAngle),
    );
    final needlePaint = Paint()
      ..color = needleColor
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(center, needleEnd, needlePaint);
    canvas.drawCircle(center, 6.5, Paint()..color = needleColor);
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) {
    return oldDelegate.value != value || oldDelegate.needleColor != needleColor;
  }
}
