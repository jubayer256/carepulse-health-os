import 'dart:async';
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

class HabitsTab extends ConsumerStatefulWidget {
  const HabitsTab({super.key});

  @override
  ConsumerState<HabitsTab> createState() => _HabitsTabState();
}

class _HabitsTabState extends ConsumerState<HabitsTab>
    with AutomaticKeepAliveClientMixin {
  Timer? _fastTimer;
  final _fastTickVN = ValueNotifier<int>(0);

  Timer? _brushTimer;
  final _brushSecsVN = ValueNotifier<int>(120);
  final _brushRunningVN = ValueNotifier<bool>(false);

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _fastTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) _fastTickVN.value++;
    });
  }

  @override
  void dispose() {
    _fastTimer?.cancel();
    _brushTimer?.cancel();
    _fastTickVN.dispose();
    _brushSecsVN.dispose();
    _brushRunningVN.dispose();
    super.dispose();
  }

  void _toggleBrushTimer() {
    HapticFeedback.selectionClick();
    if (_brushRunningVN.value) {
      _brushTimer?.cancel();
      _brushRunningVN.value = false;
      return;
    }
    _brushRunningVN.value = true;
    _brushTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      final next = _brushSecsVN.value - 1;
      if (next <= 0) {
        t.cancel();
        _brushRunningVN.value = false;
        _brushSecsVN.value = 120;
        HapticFeedback.mediumImpact();
        ConfettiBurstOverlay.show(context);
        AppToast.show(context, '2-Minute Brushing Complete ✓');
      } else {
        if (next % 30 == 0) HapticFeedback.lightImpact();
        _brushSecsVN.value = next;
      }
    });
  }

  void _openAddQuitSheet() {
    final nameCtrl = TextEditingController(text: 'Smoking');
    final costCtrl = TextEditingController(text: '150');
    AppSheet.show<void>(
      context,
      title: 'Add Quit Tracker',
      subtitle: 'Track streak & money saved offline',
      icon: Icons.smoke_free_rounded,
      bodyBuilder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              label: 'Habit Name',
              controller: nameCtrl,
              hintText: 'Smoking / Sugar / Junk Food',
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Estimated Daily Cost (৳)',
              controller: costCtrl,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            PressableScale(
              onTap: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                final profileId = ref.read(appSettingsProvider).activeProfileId;
                await AppDatabase.instance.insertQuitTracker({
                  'profile_id': profileId,
                  'habit_name': name,
                  'quit_at': DateTime.now().toIso8601String(),
                  'daily_cost': double.tryParse(costCtrl.text.trim()) ?? 0.0,
                  'currency': '৳',
                });
                ref.read(dataRefreshTickProvider.notifier).state++;
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                  AppToast.show(ctx, 'Started $name quit tracker ✓');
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
                    'Start Tracker',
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
      nameCtrl.dispose();
      costCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.watch(appSettingsProvider);
    final isBn = settings.isBengali;
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);

    final quitList = ref.watch(quitTrackersProvider).valueOrNull ?? [];
    final caffeineLogs = ref.watch(todayCaffeineLogsProvider).valueOrNull ?? [];

    int totalCaffeine = 0;
    for (final c in caffeineLogs) {
      totalCaffeine += (c['mg'] as int?) ?? 0;
    }

    final brushReplacedDate =
        DateTime.tryParse(settings.brushReplacedIso) ?? DateTime.now();
    final brushDaysLeft =
        (90 - DateTime.now().difference(brushReplacedDate).inDays).clamp(0, 90);

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 136),
      children: [
        // 1. Bad Habit Quit Tracker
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isBn ? 'অভ্যাস ত্যাগ ট্র্যাকার' : 'Bad Habit Quit Tracker',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: _openAddQuitSheet,
                    child: const Text('+ Add'),
                  ),
                ],
              ),
              if (quitList.isEmpty)
                Text(
                  'Track Smoking, Sugar, or Junk Food streaks & money saved.',
                  style: Theme.of(context).textTheme.bodySmall,
                )
              else
                ...quitList.map((q) {
                  final quitAt =
                      DateTime.tryParse(q['quit_at'].toString()) ?? DateTime.now();
                  final diff = DateTime.now().difference(quitAt);
                  final days = diff.inDays;
                  final hours = diff.inHours % 24;
                  final saved = ((diff.inHours / 24.0) *
                          ((q['daily_cost'] as num?)?.toDouble() ?? 0))
                      .round();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.inputFillDark
                            : AppColors.inputFillLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  q['habit_name'].toString(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  '${days}d ${hours}h clean • Saved ${q['currency']}$saved',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.success,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          TextButton(
                            onPressed: () async {
                              final ok = await AppPopup.showConfirm(
                                context,
                                title: 'Log Slip & Restart?',
                                message:
                                    'Reset streak timer for "${q['habit_name']}" without losing your tracker?',
                                icon: Icons.refresh_rounded,
                                color: AppColors.warning,
                                confirmLabel: 'Restart',
                                onConfirm: () async {
                                  await AppDatabase.instance
                                      .resetQuitTracker(q['id'] as int);
                                  ref.read(dataRefreshTickProvider.notifier).state++;
                                },
                              );
                              if (ok && context.mounted) {
                                AppToast.show(context, 'Streak restarted ✓');
                              }
                            },
                            child: const Text('Restart'),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Intermittent Fasting Timer (Zero Overflow!)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppColors.softCardShadow(isDark),
          ),
          child: ValueListenableBuilder<int>(
            valueListenable: _fastTickVN,
            builder: (context, _, __) {
              final active = settings.fastingStartIso.isNotEmpty;
              final start = active
                  ? DateTime.tryParse(settings.fastingStartIso) ?? DateTime.now()
                  : DateTime.now();
              final elapsed = active ? DateTime.now().difference(start) : Duration.zero;
              final target = Duration(hours: settings.fastingTargetHours);
              final progress = active
                  ? (elapsed.inMinutes / target.inMinutes).clamp(0.0, 1.0)
                  : 0.0;
              final stage = !active
                  ? 'Ready'
                  : (elapsed.inHours < 4
                      ? 'Fed State'
                      : (elapsed.inHours < 12 ? 'Transition' : 'Fat Burn'));

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        isBn ? 'ইন্টারমিটেন্ট ফাস্টিং' : 'Intermittent Fasting',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      if (settings.ramadanMode)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.purple.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Ramadan Synced',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.purple,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [16, 18, 20].map((hrs) {
                      return ChoiceChip(
                        label: Text('$hrs:${24 - hrs}'),
                        selected: settings.fastingTargetHours == hrs,
                        onSelected: (_) => ref
                            .read(appSettingsProvider.notifier)
                            .setFastingState(settings.fastingStartIso, hrs),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 10,
                      color: AppColors.primary,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          active
                              ? '${elapsed.inHours}h ${elapsed.inMinutes % 60}m / ${settings.fastingTargetHours}h • $stage'
                              : 'Target: ${settings.fastingTargetHours}h • Educational estimate',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.tonal(
                        onPressed: () {
                          ref.read(appSettingsProvider.notifier).setFastingState(
                                active ? '' : DateTime.now().toIso8601String(),
                                settings.fastingTargetHours,
                              );
                        },
                        child: Text(active ? 'End Fast' : 'Start Fast'),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 14),

        // 3. Caffeine Tracker & Sleep Cut-Off (Zero Overflow!)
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isBn ? 'ক্যাফেইন ট্র্যাকার' : 'Caffeine Tracker',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AnimatedCounterText(
                      value: totalCaffeine.toDouble(),
                      suffix: ' / ${settings.caffeineLimitMg} mg',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: totalCaffeine > settings.caffeineLimitMg
                            ? AppColors.danger
                            : AppColors.warning,
                      ),
                    ),
                  ),
                ],
              ),
              if (DateTime.now().hour >= 16) ...[
                const SizedBox(height: 4),
                const Text(
                  'Late afternoon/evening caffeine may affect sleep.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ('Tea', 45),
                  ('Milk Tea', 40),
                  ('Coffee', 95),
                  ('Espresso', 65),
                ].map((d) {
                  return ActionChip(
                    label: Text('+ ${d.$1} (${d.$2}mg)',
                        style: const TextStyle(fontSize: 11.5)),
                    onPressed: () async {
                      await AppDatabase.instance.insertCaffeineLog({
                        'profile_id': settings.activeProfileId,
                        'drink_name': d.$1,
                        'mg': d.$2,
                        'recorded_at': DateTime.now().toIso8601String(),
                      });
                      ref.read(dataRefreshTickProvider.notifier).state++;
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4. Oral & Dental Care Card with 4-Quadrant Dental Ring (Zero Overflow!)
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
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isBn ? 'দাঁত ও ওরাল কেয়ার' : 'Oral & Dental Care',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        ValueListenableBuilder<int>(
                          valueListenable: _brushSecsVN,
                          builder: (context, secs, _) {
                            final quadIdx = ((120 - secs) ~/ 30).clamp(0, 3);
                            final quadName = switch (quadIdx) {
                              0 => 'Upper Left',
                              1 => 'Upper Right',
                              2 => 'Lower Left',
                              _ => 'Lower Right',
                            };
                            return ValueListenableBuilder<bool>(
                              valueListenable: _brushRunningVN,
                              builder: (context, running, _) {
                                return FilledButton.tonal(
                                  onPressed: _toggleBrushTimer,
                                  child: Text(
                                    running ? 'Pause • $quadName' : 'Start 2m Timer',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ValueListenableBuilder<int>(
                    valueListenable: _brushSecsVN,
                    builder: (context, secs, _) {
                      final quadIdx = ((120 - secs) ~/ 30).clamp(0, 3);
                      return ValueListenableBuilder<bool>(
                        valueListenable: _brushRunningVN,
                        builder: (context, running, _) {
                          return DentalQuadrantRing(
                            activeQuadrant: quadIdx,
                            isRunning: running,
                            secondsLeft: secs,
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilterChip(
                    label: const Text('Brush AM'),
                    selected: settings.brushAmDate == todayStr,
                    onSelected: (v) => ref
                        .read(appSettingsProvider.notifier)
                        .setDentalFlag('am', v ? todayStr : ''),
                  ),
                  FilterChip(
                    label: const Text('Brush PM'),
                    selected: settings.brushPmDate == todayStr,
                    onSelected: (v) => ref
                        .read(appSettingsProvider.notifier)
                        .setDentalFlag('pm', v ? todayStr : ''),
                  ),
                  FilterChip(
                    label: const Text('Floss'),
                    selected: settings.flossDate == todayStr,
                    onSelected: (v) => ref
                        .read(appSettingsProvider.notifier)
                        .setDentalFlag('floss', v ? todayStr : ''),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Toothbrush replacement: $brushDaysLeft days left',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () {
                      ref
                          .read(appSettingsProvider.notifier)
                          .setDentalFlag('replaced', DateTime.now().toIso8601String());
                      AppToast.show(context, '90-day brush timer reset ✓');
                    },
                    child: const Text('Replaced Today'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
