import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';

/// 1. Smooth rolling odometer counter with tabular numerals.
class AnimatedCounterText extends StatelessWidget {
  final double value;
  final int decimals;
  final String prefix;
  final String suffix;
  final TextStyle? style;
  final Duration duration;

  const AnimatedCounterText({
    super.key,
    required this.value,
    this.decimals = 0,
    this.prefix = '',
    this.suffix = '',
    this.style,
    this.duration = const Duration(milliseconds: 650),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, val, _) {
        final formatted =
            decimals == 0 ? val.round().toString() : val.toStringAsFixed(decimals);
        return Text(
          '$prefix$formatted$suffix',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: (style ?? const TextStyle()).copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        );
      },
    );
  }
}

/// 2. Living Time-of-Day Ambient Header Aura inside a RepaintBoundary.
class AmbientHeaderAura extends StatefulWidget {
  final Widget child;
  final bool reduceAnimations;

  const AmbientHeaderAura({
    super.key,
    required this.child,
    this.reduceAnimations = false,
  });

  @override
  State<AmbientHeaderAura> createState() => _AmbientHeaderAuraState();
}

class _AmbientHeaderAuraState extends State<AmbientHeaderAura>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    );
    if (!widget.reduceAnimations) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant AmbientHeaderAura oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceAnimations && _ctrl.isAnimating) {
      _ctrl.stop();
    } else if (!widget.reduceAnimations && !_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  List<Color> _timeColors(bool isDark) {
    final h = DateTime.now().hour;
    if (h < 12) {
      // Morning: soft gold-mint
      return isDark
          ? [const Color(0xFF1E293B), const Color(0xFF115E59)]
          : [const Color(0xFFFEF3C7), const Color(0xFFCCFBF1)];
    } else if (h < 17) {
      // Afternoon: crisp aqua
      return isDark
          ? [const Color(0xFF0F172A), const Color(0xFF0F766E)]
          : [const Color(0xFFE0F2FE), const Color(0xFFCCFBF1)];
    } else if (h < 21) {
      // Evening: warm peach-teal
      return isDark
          ? [const Color(0xFF271F2E), const Color(0xFF134E4A)]
          : [const Color(0xFFFFEDD5), const Color(0xFFD1FAE5)];
    }
    // Night: calm indigo-teal
    return isDark
        ? [const Color(0xFF1E1B4B), const Color(0xFF042F2E)]
        : [const Color(0xFFE0E7FF), const Color(0xFFCCFBF1)];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = _timeColors(isDark);

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          final t = _ctrl.value;
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment(-1.0 + t * 0.6, -1.0),
                end: Alignment(1.0, 1.0 - t * 0.6),
                colors: [
                  colors[0].withValues(alpha: isDark ? 0.55 : 0.7),
                  colors[1].withValues(alpha: isDark ? 0.45 : 0.6),
                ],
              ),
            ),
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// 3. Dual-layered Liquid Wave Hydration Visualizer.
class LiquidWaveWidget extends StatefulWidget {
  final double progress; // 0.0 to 1.0
  final double height;
  final Color color;
  final bool reduceAnimations;

  const LiquidWaveWidget({
    super.key,
    required this.progress,
    this.height = 56,
    this.color = AppColors.info,
    this.reduceAnimations = false,
  });

  @override
  State<LiquidWaveWidget> createState() => _LiquidWaveWidgetState();
}

class _LiquidWaveWidgetState extends State<LiquidWaveWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    if (!widget.reduceAnimations) {
      _waveCtrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant LiquidWaveWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceAnimations && _waveCtrl.isAnimating) {
      _waveCtrl.stop();
    } else if (!widget.reduceAnimations && !_waveCtrl.isAnimating) {
      _waveCtrl.repeat();
    }
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: double.infinity,
          height: widget.height,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: widget.progress.clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, animatedProgress, _) {
              return AnimatedBuilder(
                animation: _waveCtrl,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _LiquidWavePainter(
                      phase: _waveCtrl.value * 2 * math.pi,
                      progress: animatedProgress,
                      color: widget.color,
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LiquidWavePainter extends CustomPainter {
  final double phase;
  final double progress;
  final Color color;

  _LiquidWavePainter({
    required this.phase,
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = color.withValues(alpha: 0.10),
    );

    if (progress <= 0.01) return;

    final baseY = size.height * (1.0 - progress.clamp(0.08, 0.96));

    // Back wave
    final pathBack = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 4) {
      final y = baseY + math.sin((x / size.width * 2 * math.pi) + phase + 1.4) * 4.0;
      pathBack.lineTo(x, y);
    }
    pathBack
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(pathBack, Paint()..color = color.withValues(alpha: 0.28));

    // Front wave
    final pathFront = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 4) {
      final y = baseY + math.sin((x / size.width * 2 * math.pi) + phase) * 4.5;
      pathFront.lineTo(x, y);
    }
    pathFront
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(pathFront, Paint()..color = color.withValues(alpha: 0.45));
  }

  @override
  bool shouldRepaint(covariant _LiquidWavePainter oldDelegate) {
    return oldDelegate.phase != phase || oldDelegate.progress != progress;
  }
}

/// 4. Live Glowing ECG Pulse Waveform Banner inside a RepaintBoundary.
class LiveEcgBanner extends StatefulWidget {
  final Color color;
  final bool reduceAnimations;

  const LiveEcgBanner({
    super.key,
    this.color = AppColors.danger,
    this.reduceAnimations = false,
  });

  @override
  State<LiveEcgBanner> createState() => _LiveEcgBannerState();
}

class _LiveEcgBannerState extends State<LiveEcgBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    if (!widget.reduceAnimations) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant LiveEcgBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceAnimations && _ctrl.isAnimating) {
      _ctrl.stop();
    } else if (!widget.reduceAnimations && !_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: double.infinity,
        height: 44,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            return CustomPaint(
              painter: _EcgPainter(
                progress: _ctrl.value,
                color: widget.color,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EcgPainter extends CustomPainter {
  final double progress;
  final Color color;

  _EcgPainter({required this.progress, required this.color});

  double _ecgSample(double t) {
    // t in [0, 1) one heartbeat cycle
    final m = t % 0.5;
    if (m < 0.14) return 0;
    if (m < 0.18) return -0.15; // P wave
    if (m < 0.22) return 0;
    if (m < 0.24) return 0.18; // Q
    if (m < 0.27) return -0.85; // R spike
    if (m < 0.30) return 0.30; // S
    if (m < 0.36) return 0;
    if (m < 0.42) return -0.22; // T wave
    return 0;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final midY = size.height * 0.56;
    final amp = size.height * 0.42;

    final bgPath = Path();
    for (double x = 0; x <= size.width; x += 3) {
      final y = midY + _ecgSample(x / size.width) * amp;
      if (x == 0) {
        bgPath.moveTo(x, y);
      } else {
        bgPath.lineTo(x, y);
      }
    }
    canvas.drawPath(
      bgPath,
      Paint()
        ..color = color.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Glowing active sweep
    final headX = progress * size.width;
    final trailStart = (headX - size.width * 0.35).clamp(0.0, size.width);
    final activePath = Path();
    bool started = false;
    for (double x = trailStart; x <= headX; x += 2.5) {
      final y = midY + _ecgSample(x / size.width) * amp;
      if (!started) {
        activePath.moveTo(x, y);
        started = true;
      } else {
        activePath.lineTo(x, y);
      }
    }
    canvas.drawPath(
      activePath,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    final dotY = midY + _ecgSample(headX / size.width) * amp;
    canvas.drawCircle(Offset(headX, dotY), 3.8, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _EcgPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// 5. Micro-Celebration Confetti Burst Overlay (900ms, auto-disposed).
class ConfettiBurstOverlay {
  ConfettiBurstOverlay._();

  static void show(BuildContext context) {
    final overlay = Overlay.of(context, rootOverlay: true);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ConfettiWidget(
        onDone: () => entry.remove(),
      ),
    );
    overlay.insert(entry);
  }
}

class _ConfettiWidget extends StatefulWidget {
  final VoidCallback onDone;
  const _ConfettiWidget({required this.onDone});

  @override
  State<_ConfettiWidget> createState() => _ConfettiWidgetState();
}

class _ConfettiWidgetState extends State<_ConfettiWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final List<({double angle, double speed, Color color, double size})>
      _particles;

  @override
  void initState() {
    super.initState();
    final rng = math.Random();
    final palette = [
      AppColors.primary,
      AppColors.success,
      AppColors.info,
      AppColors.warning,
      AppColors.purple,
      AppColors.danger,
    ];
    _particles = List.generate(30, (i) {
      return (
        angle: rng.nextDouble() * 2 * math.pi,
        speed: 90 + rng.nextDouble() * 190,
        color: palette[i % palette.length],
        size: 5 + rng.nextDouble() * 5,
      );
    });

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.onDone();
      })
      ..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            return CustomPaint(
              size: MediaQuery.sizeOf(context),
              painter: _ConfettiPainter(_ctrl.value, _particles),
            );
          },
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final double t;
  final List<({double angle, double speed, Color color, double size})> particles;

  _ConfettiPainter(this.t, this.particles);

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height * 0.35);
    final opacity = (1.0 - t).clamp(0.0, 1.0);
    for (final p in particles) {
      final dx = math.cos(p.angle) * p.speed * t;
      final dy = math.sin(p.angle) * p.speed * t + (160 * t * t);
      final pos = origin + Offset(dx, dy);
      canvas.drawCircle(
        pos,
        p.size * (1.0 - t * 0.3),
        Paint()..color = p.color.withValues(alpha: opacity),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.t != t;
}

/// 6. Multi-layered Concentric Breathing Lotus Painter.
class BreathingLotusWidget extends StatelessWidget {
  final double progress; // 0.0 to 1.0
  final Color color;
  final String phaseLabel;

  const BreathingLotusWidget({
    super.key,
    required this.progress,
    required this.color,
    required this.phaseLabel,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: 150,
        height: 150,
        child: CustomPaint(
          painter: _LotusPainter(progress: progress, color: color),
          child: Center(
            child: Text(
              phaseLabel,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: color,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LotusPainter extends CustomPainter {
  final double progress;
  final Color color;

  _LotusPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final baseR = size.width * 0.24 + (progress * size.width * 0.14);

    for (int i = 0; i < 6; i++) {
      final angle = (i * math.pi / 3) + (progress * 0.45);
      final offset = Offset(
        center.dx + math.cos(angle) * (baseR * 0.42),
        center.dy + math.sin(angle) * (baseR * 0.42),
      );
      canvas.drawCircle(
        offset,
        baseR * 0.72,
        Paint()..color = color.withValues(alpha: 0.14),
      );
    }

    canvas.drawCircle(
      center,
      baseR * 0.85,
      Paint()
        ..color = color.withValues(alpha: 0.22)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      center,
      baseR * 0.85,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
  }

  @override
  bool shouldRepaint(covariant _LotusPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// 7. 4-Quadrant Oral Brushing Ring.
class DentalQuadrantRing extends StatelessWidget {
  final int activeQuadrant; // 0..3
  final bool isRunning;
  final int secondsLeft;

  const DentalQuadrantRing({
    super.key,
    required this.activeQuadrant,
    required this.isRunning,
    required this.secondsLeft,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: 72,
        height: 72,
        child: CustomPaint(
          painter: _QuadrantPainter(
            activeQuadrant: activeQuadrant,
            isRunning: isRunning,
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                isRunning ? '${secondsLeft}s' : '2:00',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: AppColors.primary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuadrantPainter extends CustomPainter {
  final int activeQuadrant;
  final bool isRunning;

  _QuadrantPainter({required this.activeQuadrant, required this.isRunning});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final rect = Rect.fromLTWH(5, 5, size.width - 10, size.height - 10);
    for (int i = 0; i < 4; i++) {
      final isActive = isRunning && i == activeQuadrant;
      final paint = Paint()
        ..color = isActive
            ? AppColors.primary
            : AppColors.primary.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isActive ? 7.5 : 5.5
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        -math.pi / 2 + (i * math.pi / 2) + 0.12,
        (math.pi / 2) - 0.24,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _QuadrantPainter oldDelegate) =>
      oldDelegate.activeQuadrant != activeQuadrant ||
      oldDelegate.isRunning != isRunning;
}

/// 8. 3D Perspective Flip Emergency ICE Card.
class FlipIceCard extends StatefulWidget {
  final Widget front;
  final Widget back;

  const FlipIceCard({
    super.key,
    required this.front,
    required this.back,
  });

  @override
  State<FlipIceCard> createState() => _FlipIceCardState();
}

class _FlipIceCardState extends State<FlipIceCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _isFront = true;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _flip() {
    HapticFeedback.selectionClick();
    if (_isFront) {
      _ctrl.forward();
    } else {
      _ctrl.reverse();
    }
    _isFront = !_isFront;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _flip,
      child: AnimatedBuilder(
        animation: CurvedAnimation(parent: _ctrl, curve: Curves.easeInOutCubic),
        builder: (context, _) {
          final angle = _ctrl.value * math.pi;
          final showFront = angle <= math.pi / 2;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: showFront
                ? widget.front
                : Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(math.pi),
                    child: widget.back,
                  ),
          );
        },
      ),
    );
  }
}
