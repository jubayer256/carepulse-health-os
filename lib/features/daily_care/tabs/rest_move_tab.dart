import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../home/widgets/sleep_sheet.dart';
import '../../home/widgets/steps_sheet.dart';
import '../widgets/guided_workouts_sheet.dart';
import '../widgets/womens_care_sheet.dart';

class RestMoveTab extends ConsumerStatefulWidget {
  const RestMoveTab({super.key});

  @override
  ConsumerState<RestMoveTab> createState() => _RestMoveTabState();
}

class _RestMoveTabState extends ConsumerState<RestMoveTab>
    with AutomaticKeepAliveClientMixin {
  // 20-20-20 Eye Care Timer
  Timer? _eyeTimer;
  final _eyeSecsVN = ValueNotifier<int>(20 * 60);
  final _eyeRunningVN = ValueNotifier<bool>(false);

  // 5-Min Desk Stretch Timer
  Timer? _stretchTimer;
  final _stretchSecsVN = ValueNotifier<int>(5 * 60);
  final _stretchRunningVN = ValueNotifier<bool>(false);

  // Wind-Down Sleep Timer
  Timer? _windTimer;
  final _windMinsVN = ValueNotifier<int>(15);
  final _windSecsVN = ValueNotifier<int>(15 * 60);
  final _windRunningVN = ValueNotifier<bool>(false);
  final _ambientVN = ValueNotifier<String>('Soft Rain');

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _eyeTimer?.cancel();
    _stretchTimer?.cancel();
    _windTimer?.cancel();
    _eyeSecsVN.dispose();
    _eyeRunningVN.dispose();
    _stretchSecsVN.dispose();
    _stretchRunningVN.dispose();
    _windMinsVN.dispose();
    _windSecsVN.dispose();
    _windRunningVN.dispose();
    _ambientVN.dispose();
    super.dispose();
  }

  void _toggleEye() {
    HapticFeedback.selectionClick();
    if (_eyeRunningVN.value) {
      _eyeTimer?.cancel();
      _eyeRunningVN.value = false;
      return;
    }
    _eyeRunningVN.value = true;
    _eyeTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_eyeSecsVN.value <= 1) {
        t.cancel();
        _eyeRunningVN.value = false;
        _eyeSecsVN.value = 20 * 60;
      } else {
        _eyeSecsVN.value--;
      }
    });
  }

  void _toggleStretch() {
    HapticFeedback.selectionClick();
    if (_stretchRunningVN.value) {
      _stretchTimer?.cancel();
      _stretchRunningVN.value = false;
      return;
    }
    _stretchRunningVN.value = true;
    _stretchTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_stretchSecsVN.value <= 1) {
        t.cancel();
        _stretchRunningVN.value = false;
        _stretchSecsVN.value = 5 * 60;
      } else {
        _stretchSecsVN.value--;
      }
    });
  }

  void _toggleWindDown() {
    HapticFeedback.selectionClick();
    if (_windRunningVN.value) {
      _windTimer?.cancel();
      _windRunningVN.value = false;
      return;
    }
    _windRunningVN.value = true;
    _windTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_windSecsVN.value <= 1) {
        t.cancel();
        _windRunningVN.value = false;
        _windSecsVN.value = _windMinsVN.value * 60;
      } else {
        _windSecsVN.value--;
      }
    });
  }

  String _fmt(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.watch(appSettingsProvider);
    final isBn = settings.isBengali;
    final wellness = ref.watch(todayWellnessProvider).valueOrNull;
    final sleep = (wellness?['sleep_hours'] as num?)?.toDouble() ?? 0.0;
    final steps = (wellness?['steps'] as int?) ?? 0;
    final activeProfile = ref.watch(activeProfileProvider).valueOrNull;
    final showWomensCare = settings.womensCareEnabled ||
        activeProfile?['gender']?.toString() == 'Female' ||
        activeProfile?['active_mode']?.toString() == 'womens_care';

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 136),
      children: [
        // Guided Stretches, Workouts & Modular Women's Care
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.success,
              ),
              icon: const Icon(Icons.fitness_center_rounded, size: 17),
              label: Text(
                isBn ? 'গাইডেড ব্যায়াম ও স্ট্রেচ' : 'Guided Stretches & HIIT',
                style: const TextStyle(fontSize: 12.5),
              ),
              onPressed: () => openGuidedWorkoutsSheet(context),
            ),
            if (showWomensCare)
              FilledButton.tonalIcon(
                icon: const Icon(Icons.favorite_border_rounded,
                    size: 17, color: Color(0xFFE11D48)),
                label: Text(
                  isBn ? 'নারী ও মাতৃস্বাস্থ্য' : 'Women’s & Cycle Care',
                  style: const TextStyle(fontSize: 12.5),
                ),
                onPressed: () => openWomensCareSheet(context),
              ),
          ],
        ),
        const SizedBox(height: 12),
        // 1. Sleep Card & 90-Min Cycle + Wind-Down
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppColors.purple.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.bedtime_rounded,
                              size: 18, color: AppColors.purple),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            isBn ? 'ঘুম ও স্লিপ সাইকেল' : 'Sleep & 90-Min Cycles',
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
                        builder: (_) => const SleepSheet(),
                      );
                    },
                    child: Text('${sleep.toStringAsFixed(1)} / ${settings.sleepGoalHours}h'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [6.0, 7.5, 8.0].map((hrs) {
                  final active = sleep == hrs;
                  return ChoiceChip(
                    label: Text('${hrs}h'),
                    selected: active,
                    onSelected: (_) async {
                      await AppDatabase.instance.updateTodayWellness(
                        settings.activeProfileId,
                        {'sleep_hours': hrs},
                      );
                      ref.read(dataRefreshTickProvider.notifier).state++;
                    },
                  );
                }).toList(),
              ),
              const Divider(height: 22),
              Text(
                isBn ? 'উইন্ড-ডাউন টাইমার (অফলাইন)' : 'Wind-Down Sleep Timer (Visual)',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
              ),
              const SizedBox(height: 8),
              ValueListenableBuilder<String>(
                valueListenable: _ambientVN,
                builder: (context, amb, _) {
                  return Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: ['Soft Rain', 'Ocean', 'White Noise', 'Silent Breathe']
                        .map((a) => ChoiceChip(
                              label: Text(a, style: const TextStyle(fontSize: 11.5)),
                              selected: amb == a,
                              onSelected: (_) => _ambientVN.value = a,
                            ))
                        .toList(),
                  );
                },
              ),
              const SizedBox(height: 10),
              ValueListenableBuilder<int>(
                valueListenable: _windSecsVN,
                builder: (context, secs, _) {
                  return ValueListenableBuilder<bool>(
                    valueListenable: _windRunningVN,
                    builder: (context, running, _) {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${_fmt(secs)} • ${_ambientVN.value}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.purple,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          FilledButton.tonal(
                            onPressed: _toggleWindDown,
                            child: Text(running ? 'Pause' : 'Start 15m'),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Steps & Activity Card (Synced with Home Ring)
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppColors.success.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.directions_walk_rounded,
                              size: 18, color: AppColors.success),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            isBn ? 'হাঁটা ও অ্যাক্টিভিটি' : 'Steps & Activity',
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
                        builder: (_) => const StepsSheet(),
                      );
                    },
                    child: Text('$steps / ${settings.stepsGoal}'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: PressableScale(
                      onTap: () async {
                        await AppDatabase.instance.updateTodayWellness(
                          settings.activeProfileId,
                          {'steps': steps + 500},
                        );
                        ref.read(dataRefreshTickProvider.notifier).state++;
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Text(
                            '+500 Steps',
                            style: TextStyle(
                              color: AppColors.success,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PressableScale(
                      onTap: () async {
                        await AppDatabase.instance.updateTodayWellness(
                          settings.activeProfileId,
                          {'steps': steps + 1000},
                        );
                        ref.read(dataRefreshTickProvider.notifier).state++;
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Text(
                            '+1,000 Steps',
                            style: TextStyle(
                              color: AppColors.success,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. Desk, Eye & Sunlight Mini-Timers Card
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
                isBn ? 'চোখ, স্ট্রেচ ও রোদ টাইমার' : 'Eye, Posture & Sunlight Timers',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              ValueListenableBuilder<int>(
                valueListenable: _eyeSecsVN,
                builder: (context, secs, _) {
                  return ValueListenableBuilder<bool>(
                    valueListenable: _eyeRunningVN,
                    builder: (context, running, _) {
                      return Row(
                        children: [
                          const Icon(Icons.remove_red_eye_rounded,
                              color: AppColors.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('20-20-20 Eye Break',
                                    style: TextStyle(fontWeight: FontWeight.w700)),
                                Text(_fmt(secs),
                                    style: Theme.of(context).textTheme.bodySmall),
                              ],
                            ),
                          ),
                          FilledButton.tonal(
                            onPressed: _toggleEye,
                            child: Text(running ? 'Pause' : 'Start'),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
              const Divider(height: 20),
              ValueListenableBuilder<int>(
                valueListenable: _stretchSecsVN,
                builder: (context, secs, _) {
                  return ValueListenableBuilder<bool>(
                    valueListenable: _stretchRunningVN,
                    builder: (context, running, _) {
                      return Row(
                        children: [
                          const Icon(Icons.accessibility_new_rounded,
                              color: AppColors.info),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('5-Min Desk Stretch',
                                    style: TextStyle(fontWeight: FontWeight.w700)),
                                Text(_fmt(secs),
                                    style: Theme.of(context).textTheme.bodySmall),
                              ],
                            ),
                          ),
                          FilledButton.tonal(
                            onPressed: _toggleStretch,
                            child: Text(running ? 'Pause' : 'Start'),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
