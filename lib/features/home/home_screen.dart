import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/trigger_finder_engine.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/disclaimer_banner.dart';
import '../../core/widgets/health_ring_card.dart';
import '../../core/widgets/language_pill_toggle.dart';
import '../../core/widgets/premium_animations.dart';
import '../../core/widgets/pressable_scale.dart';
import '../../core/widgets/staggered_entrance.dart';
import 'widgets/customize_home_sheet.dart';
import 'widgets/health_score_sheet.dart';
import 'widgets/hydration_sheet.dart';
import 'widgets/sleep_sheet.dart';
import 'widgets/steps_sheet.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int? _justTakenMedId;
  bool _tempRevealMed = false;

  String _greeting(bool isBn) {
    final h = DateTime.now().hour;
    if (isBn) {
      if (h < 12) return 'শুভ সকাল';
      if (h < 17) return 'শুভ অপরাহ্ন';
      return 'শুভ সন্ধ্যা';
    }
    if (h < 12) return 'Good Morning';
    if (h < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  void _openSheet(Widget sheet) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => sheet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final isBn = settings.isBengali;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final profileAsync = ref.watch(activeProfileProvider);
    final wellnessAsync = ref.watch(todayWellnessProvider);
    final medsAsync = ref.watch(medicinesProvider);
    final takenCountAsync = ref.watch(todayMedsCountProvider);

    final w = wellnessAsync.valueOrNull;
    final water = (w?['water_ml'] as int?) ?? 0;
    final waterTarget = settings.waterGoalMl;
    final steps = (w?['steps'] as int?) ?? 0;
    final stepsTarget = settings.stepsGoal;
    final sleep = (w?['sleep_hours'] as num?)?.toDouble() ?? 0.0;
    final sleepTarget = settings.sleepGoalHours;
    final medsList = medsAsync.valueOrNull ?? [];
    final totalMeds = medsList.length;
    final takenRaw = takenCountAsync.valueOrNull ?? 0;
    final takenMeds = totalMeds == 0 ? 0 : takenRaw.clamp(0, totalMeds);

    final waterRatio = (water / waterTarget).clamp(0.0, 1.0);
    final stepsRatio = (steps / stepsTarget).clamp(0.0, 1.0);
    final sleepRatio = (sleep / sleepTarget).clamp(0.0, 1.0);
    final medsRatio = totalMeds == 0 ? 0.0 : (takenMeds / totalMeds).clamp(0.0, 1.0);

    final healthScore =
        ((waterRatio * 25) + (stepsRatio * 25) + (sleepRatio * 25) + ((totalMeds == 0 ? 1.0 : medsRatio) * 25))
            .round()
            .clamp(0, 100);

    final metricCards = <String, Widget>{
      'hydration': HealthRingCard(
        title: isBn ? 'পানি পান' : 'Hydration',
        valueText: '$water / $waterTarget ml',
        subtitle: isBn ? 'দৈনিক লক্ষ্য' : 'Daily Goal',
        progress: waterRatio,
        color: AppColors.info,
        icon: Icons.water_drop_rounded,
        compactList: settings.dashboardLayout == 'list',
        onTap: () => _openSheet(const HydrationSheet()),
      ),
      'steps': HealthRingCard(
        title: isBn ? 'হাঁটা' : 'Steps',
        valueText: '$steps',
        subtitle: '${isBn ? "লক্ষ্য" : "Goal"}: $stepsTarget',
        progress: stepsRatio,
        color: AppColors.success,
        icon: Icons.directions_walk_rounded,
        compactList: settings.dashboardLayout == 'list',
        onTap: () => _openSheet(const StepsSheet()),
      ),
      'sleep': HealthRingCard(
        title: isBn ? 'ঘুম' : 'Sleep',
        valueText: '${sleep.toStringAsFixed(1)} hrs',
        subtitle: '${isBn ? "লক্ষ্য" : "Goal"}: ${sleepTarget.toStringAsFixed(1)} hrs',
        progress: sleepRatio,
        color: AppColors.purple,
        icon: Icons.bedtime_rounded,
        compactList: settings.dashboardLayout == 'list',
        onTap: () => _openSheet(const SleepSheet()),
      ),
      'medicines': HealthRingCard(
        title: isBn ? 'ওষুধ' : 'Medicines',
        valueText: '$takenMeds / $totalMeds',
        subtitle: totalMeds == 0
            ? (isBn ? 'আজ কোনো ডোজ নেই' : 'No doses today')
            : (isBn ? 'আজকের ডোজ' : 'Today Doses'),
        progress: medsRatio,
        centerTextOverride: totalMeds == 0 ? '—' : null,
        color: AppColors.primary,
        icon: Icons.medication_rounded,
        compactList: settings.dashboardLayout == 'list',
        onTap: () => context.go('/meds'),
      ),
    };

    final visibleMetricIds = settings.dashboardOrder
        .where((id) => metricCards.containsKey(id) && !settings.hiddenCards.contains(id))
        .toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.read(dataRefreshTickProvider.notifier).state++;
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 136),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header: Living Ambient Aura + Greeting + Clickable Profile Pill + Health Score + EN|BN + Settings Gear
                StaggeredEntrance(
                  index: 0,
                  child: AmbientHeaderAura(
                    reduceAnimations: settings.reduceAnimations,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _greeting(isBn),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: isDark
                                      ? AppColors.textSecondaryDark
                                      : AppColors.textSecondaryLight,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              LanguagePillToggle(
                                isBengali: isBn,
                                onChanged: (val) => ref
                                    .read(appSettingsProvider.notifier)
                                    .toggleLanguage(val),
                              ),
                              const SizedBox(width: 8),
                              PressableScale(
                                onTap: () => context.push('/settings'),
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: isDark ? AppColors.cardDark : Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: AppColors.softCardShadow(isDark),
                                  ),
                                  child: Icon(
                                    Icons.settings_rounded,
                                    size: 18,
                                    color: isDark
                                        ? AppColors.textPrimaryDark
                                        : AppColors.textPrimaryLight,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      profileAsync.when(
                        data: (p) {
                          final rawName = p?['name']?.toString() ?? 'Jubayer';
                          final displayName =
                              rawName == 'My Profile' ? 'Jubayer' : rawName;
                          final avatarColor =
                              Color((p?['avatar_color'] as int?) ?? 0xFF0D9488);
                          final photoPath = p?['photo_path']?.toString() ?? '';
                          final hasPhoto = photoPath.isNotEmpty &&
                              File(photoPath).existsSync();

                          return Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              PressableScale(
                                onTap: () => context.push('/profile'),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isDark ? AppColors.cardDark : Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: AppColors.softCardShadow(isDark),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      hasPhoto
                                          ? ClipOval(
                                              child: Image.file(
                                                File(photoPath),
                                                width: 22,
                                                height: 22,
                                                fit: BoxFit.cover,
                                                cacheWidth: 64,
                                                cacheHeight: 64,
                                              ),
                                            )
                                          : CircleAvatar(
                                              radius: 11,
                                              backgroundColor: avatarColor,
                                              child: Text(
                                                displayName.isNotEmpty
                                                    ? displayName[0].toUpperCase()
                                                    : 'C',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                      const SizedBox(width: 6),
                                      Text(
                                        displayName,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(fontWeight: FontWeight.w800),
                                      ),
                                      const SizedBox(width: 2),
                                      const Icon(Icons.chevron_right_rounded, size: 16),
                                    ],
                                  ),
                                ),
                              ),
                              PressableScale(
                                onTap: () => _openSheet(HealthScoreSheet(
                                  score: healthScore,
                                  waterRatio: waterRatio,
                                  stepsRatio: stepsRatio,
                                  sleepRatio: sleepRatio,
                                  medsRatio: totalMeds == 0 ? 1.0 : medsRatio,
                                )),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppColors.success.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.auto_awesome_rounded,
                                        size: 13,
                                        color: AppColors.success,
                                      ),
                                      const SizedBox(width: 4),
                                      AnimatedCounterText(
                                        value: healthScore.toDouble(),
                                        suffix: '/100',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.success,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                        loading: () => const SizedBox.shrink(),
                        error: (_, __) => const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
                ),
                const SizedBox(height: 16),

                // Section Header + Customize Pill
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isBn ? 'আজকের সারসংক্ষেপ' : "Today's Overview",
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    PressableScale(
                      onTap: () => _openSheet(const CustomizeHomeSheet()),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.tune_rounded,
                                size: 14, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Text(
                              isBn ? 'কাস্টমাইজ' : 'Customize',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Metric Cards (Grid or Compact List)
                if (settings.dashboardLayout == 'list')
                  Column(
                    children: visibleMetricIds.asMap().entries.map((e) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: StaggeredEntrance(
                          index: e.key + 1,
                          child: metricCards[e.value]!,
                        ),
                      );
                    }).toList(),
                  )
                else
                  Column(
                    children: [
                      for (var i = 0; i < visibleMetricIds.length; i += 2) ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: StaggeredEntrance(
                                index: i + 1,
                                child: metricCards[visibleMetricIds[i]]!,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: i + 1 < visibleMetricIds.length
                                  ? StaggeredEntrance(
                                      index: i + 2,
                                      child: metricCards[visibleMetricIds[i + 1]]!,
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                        if (i + 2 < visibleMetricIds.length)
                          const SizedBox(height: 12),
                      ],
                    ],
                  ),

                const SizedBox(height: 20),

                // Next Medicine Card (Clean layout with zero FAB overlap!)
                if (!settings.hiddenCards.contains('next_medicine')) ...[
                  Text(
                    isBn ? 'পরবর্তী ওষুধ ও স্টক' : 'Next Medicine',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  medsAsync.when(
                    data: (meds) {
                      if (meds.isEmpty) {
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.cardDark : Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: AppColors.softCardShadow(isDark),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.medication_rounded,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isBn
                                          ? 'কোনো সক্রিয় ওষুধ নেই'
                                          : 'No active medications',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 10),
                                    PressableScale(
                                      onTap: () => context.go('/meds'),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? AppColors.primaryDark
                                              : AppColors.primary,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          isBn
                                              ? '+ ওষুধ যোগ করুন'
                                              : '+ Add Medicine',
                                          style: TextStyle(
                                            color: isDark
                                                ? const Color(0xFF042F2E)
                                                : Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      final first = meds.first;
                      final medId = first['id'] as int;
                      final stock = (first['stock_qty'] as int?) ?? 0;
                      final threshold = (first['refill_threshold'] as int?) ?? 5;
                      final isLow = stock <= threshold;
                      final isTakenNow = _justTakenMedId == medId;

                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.cardDark : Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: AppColors.softCardShadow(isDark),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.medication_rounded,
                                color: AppColors.primary,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (settings.privacyMaskEnabled && !_tempRevealMed)
                                        ? '••••••••••••'
                                        : first['name'].toString(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          (settings.privacyMaskEnabled && !_tempRevealMed)
                                              ? '•••• • ••••••'
                                              : '${first['dosage']} • ${first['instructions']}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context).textTheme.bodySmall,
                                        ),
                                      ),
                                      if (settings.privacyMaskEnabled)
                                        GestureDetector(
                                          onTap: () => setState(
                                              () => _tempRevealMed = !_tempRevealMed),
                                          child: Icon(
                                            _tempRevealMed
                                                ? Icons.visibility_off_rounded
                                                : Icons.visibility_rounded,
                                            size: 15,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      _miniBadge('9:00 AM', AppColors.info),
                                      AnimatedSwitcher(
                                        duration:
                                            const Duration(milliseconds: 250),
                                        child: _miniBadge(
                                          '$stock left',
                                          isLow
                                              ? AppColors.warning
                                              : AppColors.success,
                                          key: ValueKey(stock),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            PressableScale(
                              onTap: () async {
                                HapticFeedback.mediumImpact();
                                setState(() => _justTakenMedId = medId);
                                await AppDatabase.instance
                                    .markMedicineTaken(medId);
                                ref.read(dataRefreshTickProvider.notifier).state++;
                                if (totalMeds > 0 && (takenMeds + 1) >= totalMeds && context.mounted) {
                                  ConfettiBurstOverlay.show(context);
                                }
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content:
                                        Text('${first['name']} marked taken ✓'),
                                    action: SnackBarAction(
                                      label: 'Undo',
                                      onPressed: () async {
                                        await AppDatabase.instance
                                            .refillMedicine(medId, 1);
                                        ref
                                            .read(dataRefreshTickProvider.notifier)
                                            .state++;
                                      },
                                    ),
                                  ),
                                );
                                Future.delayed(const Duration(seconds: 2), () {
                                  if (mounted) {
                                    setState(() => _justTakenMedId = null);
                                  }
                                });
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: isTakenNow
                                      ? AppColors.success
                                      : (isDark
                                          ? AppColors.primaryDark
                                          : AppColors.primary),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  isTakenNow
                                      ? 'Taken ✓'
                                      : (isBn ? 'খেয়েছি' : 'Take'),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: isTakenNow
                                        ? Colors.white
                                        : (isDark
                                            ? const Color(0xFF042F2E)
                                            : Colors.white),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 20),
                ],

                // Smart Daily Insights
                if (!settings.hiddenCards.contains('insights')) ...[
                  Text(
                    isBn ? 'স্বাস্থ্য বিশ্লেষণ' : 'Smart Daily Insights',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  FutureBuilder<List<TriggerInsight>>(
                    future:
                        TriggerFinderEngine.analyzeProfile(settings.activeProfileId),
                    builder: (context, snap) {
                      final list = snap.data ?? [];
                      if (list.isEmpty) return const SizedBox.shrink();
                      return Column(
                        children: list.map((ins) {
                          final color = ins.category == 'general'
                              ? AppColors.success
                              : AppColors.warning;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isDark ? AppColors.cardDark : Colors.white,
                                borderRadius: BorderRadius.circular(22),
                                boxShadow: AppColors.softCardShadow(isDark),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      ins.category == 'general'
                                          ? Icons.verified_rounded
                                          : Icons.insights_rounded,
                                      color: color,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          ins.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          ins.description,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(height: 1.4),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                ],

                // Quick Modules
                if (!settings.hiddenCards.contains('quick_modules')) ...[
                  Text(
                    isBn ? 'দ্রুত মডিউল' : 'Quick Modules',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _shortcutChip(
                        context,
                        isBn ? 'প্রাথমিক চিকিৎসা' : 'First Aid',
                        Icons.medical_services_rounded,
                        AppColors.danger,
                        () => context.go('/tools'),
                      ),
                      _shortcutChip(
                        context,
                        isBn ? 'ল্যাব ডিকশনারি' : 'Lab Dictionary',
                        Icons.science_rounded,
                        AppColors.info,
                        () => context.go('/tools'),
                      ),
                      _shortcutChip(
                        context,
                        isBn ? 'শ্বাস-প্রশ্বাস' : 'Breathing',
                        Icons.air_rounded,
                        AppColors.primary,
                        () => context.go('/daily-care'),
                      ),
                      _shortcutChip(
                        context,
                        isBn ? 'ডাক্তার PDF' : 'Doctor PDF',
                        Icons.picture_as_pdf_rounded,
                        AppColors.purple,
                        () => context.go('/family'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                DisclaimerBanner(isBengali: isBn),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniBadge(String text, Color color, {Key? key}) {
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _shortcutChip(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppColors.softCardShadow(isDark),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 15, color: color),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
