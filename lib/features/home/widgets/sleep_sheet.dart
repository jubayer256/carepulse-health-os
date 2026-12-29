import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/pressable_scale.dart';

class SleepSheet extends ConsumerStatefulWidget {
  const SleepSheet({super.key});

  @override
  ConsumerState<SleepSheet> createState() => _SleepSheetState();
}

class _SleepSheetState extends ConsumerState<SleepSheet> {
  TimeOfDay _bedtime = const TimeOfDay(hour: 23, minute: 0);
  TimeOfDay _wakeTime = const TimeOfDay(hour: 6, minute: 30);
  String _quality = 'Good';

  double _computeHours() {
    final bedMin = _bedtime.hour * 60 + _bedtime.minute;
    var wakeMin = _wakeTime.hour * 60 + _wakeTime.minute;
    if (wakeMin <= bedMin) wakeMin += 24 * 60;
    return (wakeMin - bedMin) / 60.0;
  }

  List<String> _cycleSuggestions() {
    final bedMin = _bedtime.hour * 60 + _bedtime.minute + 15; // 15m fall asleep
    return [4, 5, 6].map((cycles) {
      final total = (bedMin + cycles * 90) % (24 * 60);
      final h = total ~/ 60;
      final m = total % 60;
      final tod = TimeOfDay(hour: h, minute: m);
      return '${tod.format(context)} (${cycles * 1.5}h)';
    }).toList();
  }

  Future<void> _saveSleep() async {
    HapticFeedback.mediumImpact();
    final hours = double.parse(_computeHours().toStringAsFixed(1));
    final profileId = ref.read(appSettingsProvider).activeProfileId;
    await AppDatabase.instance.updateTodayWellness(profileId, {'sleep_hours': hours});
    ref.read(dataRefreshTickProvider.notifier).state++;
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Sleep logged: ${hours}h ($_quality) ✓')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.watch(appSettingsProvider);
    final isBn = settings.isBengali;
    final duration = _computeHours();
    final goal = settings.sleepGoalHours;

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
                  isBn ? 'ঘুম ও সাইকেল' : 'Sleep Logger & Goal',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.purple.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '${duration.toStringAsFixed(1)} hrs',
                    style: const TextStyle(
                      color: AppColors.purple,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _timeCard(
                    isDark: isDark,
                    label: isBn ? 'ঘুমানোর সময়' : 'Bedtime',
                    time: _bedtime.format(context),
                    onTap: () async {
                      final p = await showTimePicker(
                          context: context, initialTime: _bedtime);
                      if (p != null && mounted) setState(() => _bedtime = p);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _timeCard(
                    isDark: isDark,
                    label: isBn ? 'জেগে ওঠার সময়' : 'Wake Time',
                    time: _wakeTime.format(context),
                    onTap: () async {
                      final p = await showTimePicker(
                          context: context, initialTime: _wakeTime);
                      if (p != null && mounted) setState(() => _wakeTime = p);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              isBn ? 'ঘুমের মান' : 'Sleep Quality',
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: ['Poor', 'Fair', 'Good', 'Great'].map((q) {
                final active = _quality == q;
                return PressableScale(
                  onTap: () => setState(() => _quality = q),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.purple
                          : (isDark ? AppColors.inputFillDark : AppColors.inputFillLight),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      q,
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
            Text(
              isBn ? '৯০-মিনিট স্লিপ সাইকেল পরামর্শ' : '90-Min Sleep Cycle Wake Suggestions',
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _cycleSuggestions()
                  .map((s) => Chip(label: Text(s, style: const TextStyle(fontSize: 12))))
                  .toList(),
            ),
            const SizedBox(height: 12),
            Text(
              isBn ? 'দৈনিক লক্ষ্য: ${goal.toStringAsFixed(1)} ঘণ্টা' : 'Daily Sleep Goal: ${goal.toStringAsFixed(1)} hrs',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            Slider(
              value: goal.clamp(5.0, 10.0),
              min: 5.0,
              max: 10.0,
              divisions: 10,
              label: '${goal.toStringAsFixed(1)}h',
              onChanged: (v) =>
                  ref.read(appSettingsProvider.notifier).setSleepGoal(v),
            ),
            const SizedBox(height: 10),
            PressableScale(
              onTap: _saveSleep,
              child: Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.purple,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(
                    isBn ? 'ঘুম সেভ করুন' : 'Save Sleep Log',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _timeCard({
    required bool isDark,
    required String label,
    required String time,
    required VoidCallback onTap,
  }) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.inputFillDark : AppColors.inputFillLight,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 4),
            Text(
              time,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: AppColors.purple,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
