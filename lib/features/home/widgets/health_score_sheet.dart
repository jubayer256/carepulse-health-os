import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import 'badges_sheet.dart';
import 'health_wrapped_sheet.dart';

class HealthScoreSheet extends ConsumerWidget {
  final int score;
  final double waterRatio;
  final double stepsRatio;
  final double sleepRatio;
  final double medsRatio;

  const HealthScoreSheet({
    super.key,
    required this.score,
    required this.waterRatio,
    required this.stepsRatio,
    required this.sleepRatio,
    required this.medsRatio,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBn = ref.watch(appSettingsProvider).isBengali;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isBn ? 'দৈনিক হেলথ স্কোর' : 'Daily Health Score',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '$score / 100',
                  style: const TextStyle(
                    color: AppColors.success,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isBn
                ? 'প্রতিটি ক্যাটাগরিতে ২৫ পয়েন্ট করে মোট ১০০ পয়েন্টের হিসাব।'
                : 'Weighted equally across Hydration (25), Steps (25), Sleep (25), and Meds (25).',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          _row(isBn ? 'পানি পান (২৫%)' : 'Hydration (25%)', waterRatio, AppColors.info),
          const SizedBox(height: 12),
          _row(isBn ? 'হাঁটা (২৫%)' : 'Steps (25%)', stepsRatio, AppColors.success),
          const SizedBox(height: 12),
          _row(isBn ? 'ঘুম (২৫%)' : 'Sleep (25%)', sleepRatio, AppColors.purple),
          const SizedBox(height: 12),
          _row(isBn ? 'ওষুধ (২৫%)' : 'Medicines (25%)', medsRatio, AppColors.primary),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                  label: Text(isBn ? 'হেলথ র‍্যাপড' : 'Health Wrapped',
                      style: const TextStyle(fontSize: 12.5)),
                  onPressed: () {
                    Navigator.of(context).pop();
                    openHealthWrappedViewer(context);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonalIcon(
                  icon: const Icon(Icons.emoji_events_rounded,
                      size: 17, color: AppColors.warning),
                  label: Text(isBn ? 'ব্যাজ ও অর্জন' : 'Badges Wall',
                      style: const TextStyle(fontSize: 12.5)),
                  onPressed: () {
                    Navigator.of(context).pop();
                    openBadgesWallSheet(context);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(String label, double ratio, Color color) {
    final pts = (ratio.clamp(0.0, 1.0) * 25).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(
              '$pts / 25 pts',
              style: TextStyle(color: color, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            minHeight: 8,
            color: color,
            backgroundColor: color.withValues(alpha: 0.14),
          ),
        ),
      ],
    );
  }
}
