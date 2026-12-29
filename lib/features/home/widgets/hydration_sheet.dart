import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/pressable_scale.dart';

class HydrationSheet extends ConsumerStatefulWidget {
  const HydrationSheet({super.key});

  @override
  ConsumerState<HydrationSheet> createState() => _HydrationSheetState();
}

class _HydrationSheetState extends ConsumerState<HydrationSheet> {
  String _drinkType = 'Water';
  double _customAmount = 200;

  Future<void> _addWater(int ml) async {
    HapticFeedback.mediumImpact();
    final profileId = ref.read(appSettingsProvider).activeProfileId;
    await AppDatabase.instance.addWater(profileId, ml, drinkType: _drinkType);
    ref.read(dataRefreshTickProvider.notifier).state++;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.watch(appSettingsProvider);
    final isBn = settings.isBengali;
    final wellness = ref.watch(todayWellnessProvider).valueOrNull;
    final logsAsync = ref.watch(todayWaterLogsProvider);
    final profile = ref.watch(activeProfileProvider).valueOrNull;

    final water = (wellness?['water_ml'] as int?) ?? 0;
    final goal = settings.waterGoalMl;
    final progress = (water / goal).clamp(0.0, 1.0);
    final weightKg = (profile?['weight_kg'] as num?)?.toDouble() ?? 68.0;
    final suggestedGoal = ((weightKg * 35).round() / 100).round() * 100;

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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isBn ? 'হাইড্রেশন ও লক্ষ্য' : 'Hydration & Goal',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '$water / $goal ml',
                    style: const TextStyle(
                      color: AppColors.info,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 12,
                color: AppColors.info,
                backgroundColor: AppColors.info.withValues(alpha: 0.14),
              ),
            ),
            const SizedBox(height: 16),

            // Drink Type Chips
            Text(
              isBn ? 'পানীয়ের ধরন' : 'Drink Type',
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['Water', 'Tea', 'Coffee', 'Juice', 'ORS'].map((d) {
                final active = _drinkType == d;
                return PressableScale(
                  onTap: () => setState(() => _drinkType = d),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.info
                          : (isDark ? AppColors.inputFillDark : AppColors.inputFillLight),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      d,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: active ? Colors.white : null,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // Quick Add + Undo
            Row(
              children: [150, 250, 500].map((ml) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: PressableScale(
                      onTap: () => _addWater(ml),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.info.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            '+${ml}ml',
                            style: const TextStyle(
                              color: AppColors.info,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            // Custom Amount Slider + Add
            Row(
              children: [
                Expanded(
                  child: Slider(
                    value: _customAmount,
                    min: 50,
                    max: 1000,
                    divisions: 19,
                    label: '${_customAmount.round()} ml',
                    onChanged: (v) => setState(() => _customAmount = v),
                  ),
                ),
                PressableScale(
                  onTap: () => _addWater(_customAmount.round()),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.info,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '+${_customAmount.round()} ml',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 22),

            // Daily Goal Slider + Auto-Suggest
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isBn ? 'দৈনিক লক্ষ্য: $goal ml' : 'Daily Goal: $goal ml',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                TextButton(
                  onPressed: () =>
                      ref.read(appSettingsProvider.notifier).setWaterGoal(suggestedGoal.clamp(1500, 4500)),
                  child: Text('Auto (${suggestedGoal}ml)'),
                ),
              ],
            ),
            Slider(
              value: goal.toDouble().clamp(1000, 5000),
              min: 1000,
              max: 5000,
              divisions: 40,
              label: '$goal ml',
              onChanged: (v) =>
                  ref.read(appSettingsProvider.notifier).setWaterGoal(v.round()),
            ),

            // Today's Logs
            const SizedBox(height: 8),
            Text(
              isBn ? 'আজকের লগ' : "Today's Hydration Log",
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            logsAsync.when(
              data: (logs) {
                if (logs.isEmpty) {
                  return Text(
                    isBn ? 'আজ এখনো কোনো লগ নেই' : 'No entries logged today',
                    style: Theme.of(context).textTheme.bodySmall,
                  );
                }
                return Column(
                  children: logs.take(5).map((item) {
                    final timeStr = item['recorded_at'].toString().substring(11, 16);
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.water_drop_rounded,
                          size: 18, color: AppColors.info),
                      title: Text(
                        '${item['drink_type']} • +${item['amount_ml']} ml',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(timeStr),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded,
                            size: 18, color: AppColors.danger),
                        onPressed: () async {
                          await AppDatabase.instance.deleteWaterLog(
                            item['id'] as int,
                            settings.activeProfileId,
                            item['amount_ml'] as int,
                          );
                          ref.read(dataRefreshTickProvider.notifier).state++;
                        },
                      ),
                    );
                  }).toList(),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
