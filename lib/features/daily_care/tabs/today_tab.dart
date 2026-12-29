import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_popup.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/premium_animations.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../home/widgets/hydration_sheet.dart';
import '../../tools/widgets/food_detail_sheets.dart';

class TodayTab extends ConsumerStatefulWidget {
  const TodayTab({super.key});

  @override
  ConsumerState<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends ConsumerState<TodayTab>
    with AutomaticKeepAliveClientMixin {
  final _noteCtrl = TextEditingController();
  final _drinkTypeVN = ValueNotifier<String>('Water');

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _noteCtrl.dispose();
    _drinkTypeVN.dispose();
    super.dispose();
  }

  void _openAddRoutineSheet() {
    final titleCtrl = TextEditingController();
    final todVN = ValueNotifier<String>('Morning');
    final isBn = ref.read(appSettingsProvider).isBengali;

    AppSheet.show<void>(
      context,
      title: isBn ? 'নতুন রুটিন যোগ করুন' : 'Add Daily Routine',
      subtitle: isBn ? 'প্রতিদিনের স্বাস্থ্যকর অভ্যাস' : 'Track daily wellness habits',
      icon: Icons.check_circle_outline_rounded,
      bodyBuilder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              label: isBn ? 'রুটিনের নাম' : 'Routine Name',
              controller: titleCtrl,
              hintText: 'e.g., 10 min Morning Walk',
            ),
            const SizedBox(height: 14),
            Text(
              isBn ? 'সময়' : 'Time of Day',
              style: Theme.of(ctx)
                  .textTheme
                  .labelMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<String>(
              valueListenable: todVN,
              builder: (context, tod, _) {
                return Wrap(
                  spacing: 8,
                  children: ['Morning', 'Daytime', 'Night'].map((t) {
                    return ChoiceChip(
                      label: Text(t),
                      selected: tod == t,
                      onSelected: (_) => todVN.value = t,
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 18),
            PressableScale(
              onTap: () async {
                final t = titleCtrl.text.trim();
                if (t.isEmpty) return;
                final profileId = ref.read(appSettingsProvider).activeProfileId;
                await AppDatabase.instance.insertDailyRoutine({
                  'profile_id': profileId,
                  'title': t,
                  'time_of_day': todVN.value,
                  'done_date': '',
                  'streak': 0,
                });
                ref.read(dataRefreshTickProvider.notifier).state++;
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                  AppToast.show(ctx, 'Added "$t" ✓');
                }
              },
              child: Container(
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.primaryDark : AppColors.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    isBn ? 'সেভ করুন' : 'Save Routine',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: isDark ? const Color(0xFF042F2E) : Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ).then((_) {
      titleCtrl.dispose();
      todVN.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.watch(appSettingsProvider);
    final isBn = settings.isBengali;
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);

    final wellnessAsync = ref.watch(todayWellnessProvider);
    final waterLogsAsync = ref.watch(todayWaterLogsProvider);
    final foodLogsAsync = ref.watch(todayFoodLogsProvider);
    final routinesAsync = ref.watch(dailyRoutinesProvider);
    final moodAsync = ref.watch(moodJournalProvider);

    final todayMoodRow = (moodAsync.valueOrNull ?? [])
        .where((m) => m['date']?.toString() == todayStr)
        .firstOrNull;
    final currentMood = todayMoodRow?['mood']?.toString() ?? 'Good';

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 136),
      children: [
        // 1. 5-Second Daily Check-In Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppColors.softCardShadow(isDark),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isBn ? '৫-সেকেন্ডের ডেইলি চেক-ইন' : '5-Second Daily Check-In',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ('Great', Icons.sentiment_very_satisfied_rounded, AppColors.success),
                  ('Good', Icons.sentiment_satisfied_rounded, AppColors.primary),
                  ('Okay', Icons.sentiment_neutral_rounded, AppColors.info),
                  ('Tired', Icons.bedtime_rounded, AppColors.purple),
                  ('Stressed', Icons.bolt_rounded, AppColors.warning),
                ].map((m) {
                  final active = currentMood == m.$1;
                  return PressableScale(
                    onTap: () async {
                      HapticFeedback.selectionClick();
                      await AppDatabase.instance.upsertMoodJournal(
                        settings.activeProfileId,
                        todayStr,
                        {'mood': m.$1},
                      );
                      ref.read(dataRefreshTickProvider.notifier).state++;
                      if (context.mounted) {
                        AppToast.show(context, 'Mood logged: ${m.$1} ✓');
                      }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: active
                            ? m.$3
                            : (isDark
                                ? AppColors.inputFillDark
                                : AppColors.inputFillLight),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(m.$2,
                              size: 16, color: active ? Colors.white : m.$3),
                          const SizedBox(width: 5),
                          Text(
                            m.$1,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: active ? Colors.white : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Upgraded Hydration Tracker Card (Synced with Home Ring)
        wellnessAsync.when(
          data: (w) {
            final water = (w['water_ml'] as int?) ?? 0;
            final goal = settings.waterGoalMl;
            final progress = (water / goal).clamp(0.0, 1.0);
            final logs = waterLogsAsync.valueOrNull ?? [];

            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: AppColors.softCardShadow(isDark),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: AppColors.info.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.water_drop_rounded,
                                  size: 18, color: AppColors.info),
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                isBn ? 'পানি ট্র্যাকার' : 'Hydration Tracker',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          showModalBottomSheet<void>(
                            context: context,
                            useRootNavigator: true,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (_) => const HydrationSheet(),
                          );
                        },
                        child: Text('$water / $goal ml'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LiquidWaveWidget(
                    progress: progress,
                    height: 52,
                    reduceAnimations: settings.reduceAnimations,
                  ),
                  const SizedBox(height: 12),
                  ValueListenableBuilder<String>(
                    valueListenable: _drinkTypeVN,
                    builder: (context, drink, _) {
                      return Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: ['Water', 'ORS', 'Juice', 'Tea/Coffee'].map((d) {
                          final active = drink == d;
                          return ChoiceChip(
                            label: Text(d, style: const TextStyle(fontSize: 11.5)),
                            selected: active,
                            onSelected: (_) => _drinkTypeVN.value = d,
                          );
                        }).toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [150, 250, 500].map((ml) {
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: PressableScale(
                            onTap: () async {
                              HapticFeedback.mediumImpact();
                              await AppDatabase.instance.addWater(
                                settings.activeProfileId,
                                ml,
                                drinkType: _drinkTypeVN.value,
                              );
                              ref.read(dataRefreshTickProvider.notifier).state++;
                              if (water < goal && (water + ml) >= goal && context.mounted) {
                                ConfettiBurstOverlay.show(context);
                                AppToast.show(context, '100% Hydration Goal Reached! ✓');
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: AppColors.info.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text(
                                  '+${ml}ml',
                                  style: const TextStyle(
                                    color: AppColors.info,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  if (logs.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ...logs.take(3).map((item) {
                      final time = item['recorded_at'].toString().substring(11, 16);
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${item['drink_type']} • +${item['amount_ml']}ml ($time)',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.close_rounded,
                                size: 16, color: AppColors.danger),
                            onPressed: () async {
                              await AppDatabase.instance.deleteWaterLog(
                                item['id'] as int,
                                settings.activeProfileId,
                                item['amount_ml'] as int,
                              );
                              ref.read(dataRefreshTickProvider.notifier).state++;
                            },
                          ),
                        ],
                      );
                    }),
                  ],
                ],
              ),
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
        ),
        const SizedBox(height: 14),

        // 3. Today's Calories & Macros Snapshot (Synced with Health Tools -> Food)
        foodLogsAsync.when(
          data: (logs) {
            int cal = 0;
            double p = 0, c = 0, f = 0;
            for (final l in logs) {
              cal += (l['calories'] as int?) ?? 0;
              p += (l['protein_g'] as num?)?.toDouble() ?? 0;
              c += (l['carbs_g'] as num?)?.toDouble() ?? 0;
              f += (l['fat_g'] as num?)?.toDouble() ?? 0;
            }
            return PressableScale(
              onTap: () => AppSheet.show(
                context,
                title: isBn ? 'আজকের ক্যালোরি লগ' : "Today's Calorie Log",
                icon: Icons.local_fire_department_rounded,
                iconColor: AppColors.warning,
                bodyBuilder: (_) => const TodayCalorieLogSheet(),
              ),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.cardDark : Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: AppColors.softCardShadow(isDark),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.local_fire_department_rounded,
                          color: AppColors.warning, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$cal / ${settings.caloriesGoal} kcal',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            'P ${p.round()}g • C ${c.round()}g • F ${f.round()}g',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
        ),
        const SizedBox(height: 14),

        // 4. Daily Wellness Routine Checklist
        routinesAsync.when(
          data: (routines) {
            final doneCount = routines
                .where((r) => r['done_date']?.toString() == todayStr)
                .length;

            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: AppColors.softCardShadow(isDark),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isBn ? 'দৈনিক রুটিন' : 'Daily Wellness Routine',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '$doneCount / ${routines.length} done today',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                      PressableScale(
                        onTap: _openAddRoutineSheet,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            isBn ? '+ রুটিন' : '+ Add',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...routines.map((r) {
                    final id = r['id'] as int;
                    final isDone = r['done_date']?.toString() == todayStr;
                    final streak = (r['streak'] as int?) ?? 0;
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Checkbox(
                        value: isDone,
                        activeColor: AppColors.success,
                        onChanged: (v) async {
                          HapticFeedback.selectionClick();
                          await AppDatabase.instance
                              .toggleDailyRoutine(id, v ?? false, streak);
                          ref.read(dataRefreshTickProvider.notifier).state++;
                        },
                      ),
                      title: Text(
                        r['title'].toString(),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          decoration:
                              isDone ? TextDecoration.lineThrough : null,
                          color: isDone ? Colors.grey : null,
                        ),
                      ),
                      subtitle: Text('${r['time_of_day']} • Streak: $streak'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded,
                            size: 18, color: AppColors.danger),
                        onPressed: () async {
                          final ok = await AppPopup.showConfirm(
                            context,
                            title: 'Delete Routine?',
                            message: 'Remove "${r['title']}" from your checklist?',
                            icon: Icons.delete_outline_rounded,
                            color: AppColors.danger,
                            confirmLabel: 'Delete',
                            onConfirm: () async {
                              await AppDatabase.instance.deleteDailyRoutine(id);
                              ref.read(dataRefreshTickProvider.notifier).state++;
                            },
                          );
                          if (ok && context.mounted) {
                            AppToast.show(context, 'Routine removed');
                          }
                        },
                      ),
                    );
                  }),
                ],
              ),
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
        ),
      ],
    );
  }
}
