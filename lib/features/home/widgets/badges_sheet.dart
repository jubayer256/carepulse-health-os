import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/premium_animations.dart';

class _BadgeDef {
  final String id;
  final String title;
  final String desc;
  final IconData icon;
  final Color color;

  const _BadgeDef({
    required this.id,
    required this.title,
    required this.desc,
    required this.icon,
    required this.color,
  });
}

const List<_BadgeDef> _kBadges = [
  _BadgeDef(
    id: 'hydration_hero',
    title: 'Hydration Hero',
    desc: 'Reached 100% of your daily water target',
    icon: Icons.water_drop_rounded,
    color: AppColors.info,
  ),
  _BadgeDef(
    id: 'meds_champion',
    title: '100% Meds Champion',
    desc: 'Completed all scheduled medications today',
    icon: Icons.medication_rounded,
    color: AppColors.primary,
  ),
  _BadgeDef(
    id: 'step_milestone',
    title: 'Active Stepper',
    desc: 'Logged 5,000+ steps in a day',
    icon: Icons.directions_walk_rounded,
    color: AppColors.success,
  ),
  _BadgeDef(
    id: 'calm_mind',
    title: 'Calm Mind',
    desc: 'Logged mood or journal reflection',
    icon: Icons.self_improvement_rounded,
    color: AppColors.purple,
  ),
  _BadgeDef(
    id: 'habit_breaker',
    title: 'Habit Breaker',
    desc: 'Started a quit tracker journey',
    icon: Icons.verified_rounded,
    color: AppColors.warning,
  ),
  _BadgeDef(
    id: 'vault_pro',
    title: 'Health Vault Pro',
    desc: 'Completed profile & medical vault setup',
    icon: Icons.shield_rounded,
    color: AppColors.info,
  ),
];

void openBadgesWallSheet(BuildContext context) {
  AppSheet.show<void>(
    context,
    title: 'Achievements & Badges',
    subtitle: 'Auto-unlocked offline wellness milestones',
    icon: Icons.emoji_events_rounded,
    iconColor: AppColors.warning,
    bodyBuilder: (_) => const _BadgesWallBody(),
  );
}

class _BadgesWallBody extends ConsumerStatefulWidget {
  const _BadgesWallBody();

  @override
  ConsumerState<_BadgesWallBody> createState() => _BadgesWallBodyState();
}

class _BadgesWallBodyState extends ConsumerState<_BadgesWallBody> {
  @override
  void initState() {
    super.initState();
    _evaluateBadges();
  }

  Future<void> _evaluateBadges() async {
    final settings = ref.read(appSettingsProvider);
    final pid = settings.activeProfileId;
    final wellness = ref.read(todayWellnessProvider).valueOrNull;
    final meds = ref.read(medicinesProvider).valueOrNull ?? [];
    final taken = ref.read(todayMedsCountProvider).valueOrNull ?? 0;
    final moods = ref.read(moodJournalProvider).valueOrNull ?? [];
    final quits = ref.read(quitTrackersProvider).valueOrNull ?? [];
    final profile = ref.read(activeProfileProvider).valueOrNull;

    bool unlockedAny = false;
    if (((wellness?['water_ml'] as int?) ?? 0) >= settings.waterGoalMl) {
      await AppDatabase.instance.unlockBadge(pid, 'hydration_hero');
      unlockedAny = true;
    }
    if (meds.isNotEmpty && taken >= meds.length) {
      await AppDatabase.instance.unlockBadge(pid, 'meds_champion');
      unlockedAny = true;
    }
    if (((wellness?['steps'] as int?) ?? 0) >= 5000) {
      await AppDatabase.instance.unlockBadge(pid, 'step_milestone');
      unlockedAny = true;
    }
    if (moods.isNotEmpty) {
      await AppDatabase.instance.unlockBadge(pid, 'calm_mind');
      unlockedAny = true;
    }
    if (quits.isNotEmpty) {
      await AppDatabase.instance.unlockBadge(pid, 'habit_breaker');
      unlockedAny = true;
    }
    if ((profile?['blood_group']?.toString().isNotEmpty ?? false)) {
      await AppDatabase.instance.unlockBadge(pid, 'vault_pro');
      unlockedAny = true;
    }
    ref.read(dataRefreshTickProvider.notifier).state++;
    if (mounted && unlockedAny) {
      ConfettiBurstOverlay.show(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final badgesAsync = ref.watch(badgesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return badgesAsync.when(
      data: (unlockedList) {
            final unlockedIds =
                unlockedList.map((e) => e['badge_id'].toString()).toSet();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${unlockedIds.length} / ${_kBadges.length} Unlocked',
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 15),
                ),
                const SizedBox(height: 12),
                ..._kBadges.map((b) {
                  final unlocked = unlockedIds.contains(b.id);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: unlocked
                          ? b.color.withValues(alpha: isDark ? 0.16 : 0.08)
                          : (isDark
                              ? AppColors.inputFillDark
                              : const Color(0xFFF2F6F5)),
                      borderRadius: BorderRadius.circular(18),
                      border: unlocked
                          ? Border.all(color: b.color.withValues(alpha: 0.35))
                          : null,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: (unlocked ? b.color : Colors.grey)
                                .withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            unlocked ? b.icon : Icons.lock_outline_rounded,
                            color: unlocked ? b.color : Colors.grey,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                b.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  color: unlocked ? null : Colors.grey,
                                ),
                              ),
                              Text(
                                b.desc,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? AppColors.textSecondaryDark
                                      : AppColors.textSecondaryLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (unlocked)
                          Icon(Icons.verified_rounded,
                              color: b.color, size: 20),
                      ],
                    ),
                  );
                }),
              ],
            );
          },
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('$e'),
        );
  }
}
