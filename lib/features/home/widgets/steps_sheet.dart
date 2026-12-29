import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/pressable_scale.dart';

class StepsSheet extends ConsumerWidget {
  const StepsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.watch(appSettingsProvider);
    final isBn = settings.isBengali;
    final wellness = ref.watch(todayWellnessProvider).valueOrNull;
    final steps = (wellness?['steps'] as int?) ?? 0;
    final goal = settings.stepsGoal;

    final distanceKm = (steps * 0.00075).toStringAsFixed(2);
    final calories = (steps * 0.04).round();
    final activeMin = (steps / 100).round();

    Future<void> addSteps(int delta) async {
      HapticFeedback.mediumImpact();
      final next = (steps + delta).clamp(0, 100000);
      await AppDatabase.instance.updateTodayWellness(
        settings.activeProfileId,
        {'steps': next},
      );
      ref.read(dataRefreshTickProvider.notifier).state++;
    }

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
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
            Text(
              isBn ? 'হাঁটা ও অ্যাক্টিভিটি' : 'Steps & Activity Tracker',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _statPill(isDark, '$distanceKm km', isBn ? 'দূরত্ব' : 'Distance'),
                const SizedBox(width: 8),
                _statPill(isDark, '$calories kcal', isBn ? 'ক্যালোরি' : 'Calories'),
                const SizedBox(width: 8),
                _statPill(isDark, '$activeMin min', isBn ? 'সক্রিয়' : 'Active'),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _stepBtn('+500', () => addSteps(500)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _stepBtn('+1,000', () => addSteps(1000)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _stepBtn('-500', () => addSteps(-500), isSub: true),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              isBn ? 'দৈনিক লক্ষ্য: $goal স্টেপ' : 'Daily Step Goal: $goal',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            Slider(
              value: goal.toDouble().clamp(2000, 20000),
              min: 2000,
              max: 20000,
              divisions: 18,
              label: '$goal',
              onChanged: (v) =>
                  ref.read(appSettingsProvider.notifier).setStepsGoal(v.round()),
            ),
            const SizedBox(height: 10),
            Text(
              isBn ? 'গত ৭ দিনের ট্রেন্ড' : '7-Day Steps Trend',
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: AppDatabase.instance.getRecentWellness(settings.activeProfileId, days: 7),
              builder: (context, snap) {
                final list = (snap.data ?? []).reversed.toList();
                if (list.isEmpty) return const SizedBox.shrink();
                return SizedBox(
                  height: 140,
                  child: BarChart(
                    BarChartData(
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      titlesData: const FlTitlesData(
                        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      barGroups: list.asMap().entries.map((e) {
                        final st = (e.value['steps'] as int?) ?? 0;
                        return BarChartGroupData(
                          x: e.key,
                          barRods: [
                            BarChartRodData(
                              toY: st.toDouble(),
                              color: AppColors.success,
                              width: 18,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _statPill(bool isDark, String val, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: isDark ? AppColors.inputFillDark : AppColors.inputFillLight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                val,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.success,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _stepBtn(String label, VoidCallback onTap, {bool isSub = false}) {
    final color = isSub ? AppColors.warning : AppColors.success;
    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}
