import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// Pure-Flutter animated CarePulse emblem with concentric pulsing teal rings.
class CarePulseEmblem extends StatefulWidget {
  const CarePulseEmblem({super.key});

  @override
  State<CarePulseEmblem> createState() => _CarePulseEmblemState();
}

class _CarePulseEmblemState extends State<CarePulseEmblem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primary;

    return SizedBox(
      width: 164,
      height: 164,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          final t = Curves.easeInOutSine.transform(_ctrl.value);
          return Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: 0.92 + (t * 0.14),
                child: Container(
                  width: 148,
                  height: 148,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: primary.withValues(alpha: 0.08 + (1 - t) * 0.05),
                  ),
                ),
              ),
              Transform.scale(
                scale: 0.95 + (t * 0.08),
                child: Container(
                  width: 114,
                  height: 114,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: primary.withValues(alpha: 0.15),
                  ),
                ),
              ),
              child!,
            ],
          );
        },
        child: Container(
          width: 82,
          height: 82,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: primary,
            boxShadow: [
              BoxShadow(
                color: primary.withValues(alpha: 0.35),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Icon(
            Icons.favorite_rounded,
            size: 40,
            color: isDark ? const Color(0xFF042F2E) : Colors.white,
          ),
        ),
      ),
    );
  }
}
