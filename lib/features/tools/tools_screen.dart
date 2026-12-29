import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/medical_ranges.dart';
import '../../core/database/app_database.dart';
import '../../core/database/seed_data.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/disclaimer_banner.dart';
import '../../core/widgets/pressable_scale.dart';
import '../../core/widgets/sliding_segmented_control.dart';
import '../../core/widgets/staggered_entrance.dart';
import 'widgets/add_food_sheet.dart';
import 'widgets/food_detail_sheets.dart';

class ToolsScreen extends ConsumerStatefulWidget {
  const ToolsScreen({super.key});

  @override
  ConsumerState<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends ConsumerState<ToolsScreen> {
  late final PageController _pageCtrl;
  int _settledIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController(initialPage: 0);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _onTapTab(int index) {
    HapticFeedback.selectionClick();
    _pageCtrl.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBn = ref.watch(appSettingsProvider).isBengali;
    final labels = [
      isBn ? 'চিকিৎসা' : 'First Aid',
      isBn ? 'ল্যাব' : 'Lab',
      isBn ? 'খাদ্য' : 'Food',
      isBn ? 'হিসাব' : 'Calc',
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Text(
                isBn ? 'স্বাস্থ্য টুলস ও গাইড' : 'Health Tools',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _GestureSyncedPillTabBar(
                labels: labels,
                controller: _pageCtrl,
                onTap: _onTapTab,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: PageView.builder(
                controller: _pageCtrl,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                itemCount: 4,
                onPageChanged: (idx) {
                  if (_settledIndex != idx) {
                    _settledIndex = idx;
                    HapticFeedback.lightImpact();
                  }
                },
                itemBuilder: (context, index) {
                  final child = switch (index) {
                    0 => const _FirstAidTab(),
                    1 => const _LabDictionaryTab(),
                    2 => const _FoodGuideTab(),
                    _ => const _CalculatorsTab(),
                  };

                  return AnimatedBuilder(
                    animation: _pageCtrl,
                    builder: (context, staticChild) {
                      double page = index.toDouble();
                      if (_pageCtrl.hasClients &&
                          _pageCtrl.position.haveDimensions) {
                        page = _pageCtrl.page ?? _settledIndex.toDouble();
                      }
                      final dist = (page - index).abs().clamp(0.0, 1.0);
                      final opacity = 1.0 - (dist * 0.10);
                      final scale = 1.0 - (dist * 0.015);
                      return Opacity(
                        opacity: opacity,
                        child: Transform.scale(
                          scale: scale,
                          child: staticChild,
                        ),
                      );
                    },
                    child: child,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Real-time finger-tracking capsule pill tab bar synced pixel-for-pixel with PageController.
class _GestureSyncedPillTabBar extends StatelessWidget {
  final List<String> labels;
  final PageController controller;
  final ValueChanged<int> onTap;

  const _GestureSyncedPillTabBar({
    required this.labels,
    required this.controller,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackColor = isDark ? AppColors.inputFillDark : const Color(0xFFE6EEEC);
    final thumbColor = isDark ? AppColors.cardDark : Colors.white;
    final activeText = isDark ? AppColors.primaryDark : AppColors.primary;
    final inactiveText =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final count = labels.length;

    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth / count;
          return AnimatedBuilder(
            animation: controller,
            builder: (context, _) {
              double page = 0.0;
              if (controller.hasClients && controller.position.haveDimensions) {
                page = (controller.page ?? 0.0).clamp(0.0, (count - 1).toDouble());
              }
              final frac = page - page.floorToDouble();
              final stretch = 1.0 + (frac * (1.0 - frac)) * 0.35;
              final thumbW = (itemWidth * stretch).clamp(itemWidth, constraints.maxWidth);
              final left = (page * itemWidth) - ((thumbW - itemWidth) / 2);

              return Stack(
                children: [
                  Positioned(
                    left: left.clamp(0.0, constraints.maxWidth - thumbW),
                    top: 0,
                    bottom: 0,
                    width: thumbW,
                    child: Container(
                      decoration: BoxDecoration(
                        color: thumbColor,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.25 : 0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    children: List.generate(count, (i) {
                      final closeness = (1.0 - (page - i).abs()).clamp(0.0, 1.0);
                      final blendedColor =
                          Color.lerp(inactiveText, activeText, closeness) ??
                              inactiveText;
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onTap(i),
                          child: Center(
                            child: Text(
                              labels[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    fontWeight: closeness > 0.5
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: blendedColor,
                                  ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _FirstAidTab extends ConsumerStatefulWidget {
  const _FirstAidTab();

  @override
  ConsumerState<_FirstAidTab> createState() => _FirstAidTabState();
}

class _FirstAidTabState extends ConsumerState<_FirstAidTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isBn = ref.watch(appSettingsProvider).isBengali;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 136),
      itemCount: SeedData.firstAidTopics.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final topic = SeedData.firstAidTopics[index];
        final isEmergency = topic.urgency == 'Emergency';
        final color = isEmergency ? AppColors.danger : AppColors.warning;
        final steps = isBn ? topic.stepsBn : topic.stepsEn;

        return StaggeredEntrance(
          index: index,
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: AppColors.softCardShadow(isDark),
            ),
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.medical_services_rounded,
                      color: color, size: 20),
                ),
                title: Text(
                  isBn ? topic.titleBn : topic.titleEn,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 15),
                ),
                subtitle: Text(
                  topic.urgency,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  ...steps.asMap().entries.map(
                        (e) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${e.key + 1}. ',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800),
                              ),
                              Expanded(child: Text(e.value)),
                            ],
                          ),
                        ),
                      ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      topic.doNotEn,
                      style: const TextStyle(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LabDictionaryTab extends StatefulWidget {
  const _LabDictionaryTab();

  @override
  State<_LabDictionaryTab> createState() => _LabDictionaryTabState();
}

class _LabDictionaryTabState extends State<_LabDictionaryTab>
    with AutomaticKeepAliveClientMixin {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: AppTextField(
            label: 'Search Lab Test',
            controller: _searchCtrl,
            hintText: 'Hb, FBS, Creatinine, TSH...',
            prefixIcon: Icons.search_rounded,
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: AppDatabase.instance.searchLabDictionary(_query),
            builder: (context, snap) {
              final items = snap.data ?? [];
              if (items.isEmpty) {
                return const Center(child: Text('No matching lab test found.'));
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 136),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, idx) {
                  final lab = items[idx];
                  return Container(
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.cardDark : Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: AppColors.softCardShadow(isDark),
                    ),
                    child: Theme(
                      data: Theme.of(context)
                          .copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        title: Text(
                          '${lab['name_en']} (${lab['code']})',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          'Normal: ${lab['normal_min']} – ${lab['normal_max']} ${lab['unit']}',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        childrenPadding:
                            const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('বাংলা নাম: ${lab['name_bn']}'),
                                const SizedBox(height: 4),
                                Text('উদ্দেশ্য: ${lab['purpose_bn']}'),
                                const SizedBox(height: 4),
                                Text('বেশি হলে: ${lab['high_cause_bn']}'),
                                const SizedBox(height: 4),
                                Text('কম হলে: ${lab['low_cause_bn']}'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FoodGuideTab extends ConsumerStatefulWidget {
  const _FoodGuideTab();

  @override
  ConsumerState<_FoodGuideTab> createState() => _FoodGuideTabState();
}

class _FoodGuideTabState extends ConsumerState<_FoodGuideTab>
    with AutomaticKeepAliveClientMixin {
  final _searchCtrl = TextEditingController();
  final _queryVN = ValueNotifier<String>('');
  final _categoryVN = ValueNotifier<String>('All');

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      _queryVN.value = _searchCtrl.text.trim().toLowerCase();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _queryVN.dispose();
    _categoryVN.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.watch(appSettingsProvider);
    final isBn = settings.isBengali;
    final customFoodsAsync = ref.watch(customFoodsProvider);
    final todayLogsAsync = ref.watch(todayFoodLogsProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 136),
      children: [
        // Search + "+ Add Food" Entry Point
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: AppTextField(
                label: isBn ? 'খাবার খুঁজুন' : 'Search Foods',
                controller: _searchCtrl,
                hintText: 'Rice, ভাত, Egg, Dal...',
                prefixIcon: Icons.search_rounded,
              ),
            ),
            const SizedBox(width: 10),
            PressableScale(
              onTap: () => AppSheet.show(
                context,
                title: isBn ? 'কাস্টম খাবার যোগ করুন' : 'Add Custom Food',
                subtitle: isBn
                    ? 'অটো ক্যালোরি ক্যালকুলেটর (অফলাইন)'
                    : 'Smart offline calorie & macro estimator',
                icon: Icons.restaurant_menu_rounded,
                bodyBuilder: (_) => const AddFoodSheet(),
              ),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.primaryDark : AppColors.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: isDark ? const Color(0xFF042F2E) : Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isBn ? 'যোগ' : 'Add Food',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: isDark ? const Color(0xFF042F2E) : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Today's Food & Calories Mini Summary Strip
        todayLogsAsync.when(
          data: (logs) {
            int totalCal = 0;
            double totalP = 0, totalC = 0, totalF = 0;
            for (final l in logs) {
              totalCal += (l['calories'] as int?) ?? 0;
              totalP += (l['protein_g'] as num?)?.toDouble() ?? 0;
              totalC += (l['carbs_g'] as num?)?.toDouble() ?? 0;
              totalF += (l['fat_g'] as num?)?.toDouble() ?? 0;
            }
            final goal = settings.caloriesGoal;
            final ratio = (totalCal / goal).clamp(0.0, 1.0);

            return PressableScale(
              onTap: () => AppSheet.show(
                context,
                title: isBn ? 'আজকের ক্যালোরি লগ' : "Today's Calorie Log",
                subtitle: isBn
                    ? 'মিল অনুযায়ী ক্যালোরি ও লক্ষ্য'
                    : 'Daily calories, macros & goal',
                icon: Icons.local_fire_department_rounded,
                iconColor: AppColors.warning,
                bodyBuilder: (_) => const TodayCalorieLogSheet(),
              ),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.cardDark : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: AppColors.softCardShadow(isDark),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isBn
                              ? 'আজ: $totalCal / $goal kcal'
                              : 'Today: $totalCal / $goal kcal',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          'P ${totalP.round()}g • C ${totalC.round()}g • F ${totalF.round()}g',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 7,
                        color: AppColors.primary,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
        ),
        const SizedBox(height: 12),

        // Category Filter Chips (Wrap avoids horizontal scroll gesture conflicts)
        ValueListenableBuilder<String>(
          valueListenable: _categoryVN,
          builder: (context, selectedCat, _) {
            return Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                'All',
                'My Foods',
                'Grains',
                'Protein',
                'Vegetables',
                'Fruits',
                'Dairy',
                'Snacks',
                'Drinks',
              ].map((cat) {
                final active = selectedCat == cat;
                return PressableScale(
                  onTap: () => _categoryVN.value = cat,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.primary
                          : (isDark ? AppColors.cardDark : Colors.white),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: active ? Colors.white : null,
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 12),

        // Combined Food List (Custom + Built-in 60+ Foods)
        ValueListenableBuilder<String>(
          valueListenable: _queryVN,
          builder: (context, q, _) {
            return ValueListenableBuilder<String>(
              valueListenable: _categoryVN,
              builder: (context, cat, _) {
                final customList = customFoodsAsync.valueOrNull ?? [];
                final filteredCustom = customList.where((row) {
                  final name = row['name_en']?.toString().toLowerCase() ?? '';
                  final rowCat = row['category']?.toString() ?? 'Custom';
                  final matchQ = q.isEmpty || name.contains(q);
                  final matchCat = cat == 'All' ||
                      cat == 'My Foods' ||
                      rowCat == cat;
                  return matchQ && matchCat;
                }).toList();

                final filteredBuiltIn = cat == 'My Foods'
                    ? <FoodItem>[]
                    : SeedData.localFoods.where((f) {
                        if (settings.hiddenFoods.contains(f.nameEn)) return false;
                        final matchQ = q.isEmpty ||
                            f.nameEn.toLowerCase().contains(q) ||
                            f.nameBn.toLowerCase().contains(q) ||
                            f.keywords.toLowerCase().contains(q);
                        final matchCat = cat == 'All' || f.category == cat;
                        return matchQ && matchCat;
                      }).toList();

                if (filteredCustom.isEmpty && filteredBuiltIn.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Text(
                        isBn
                            ? 'কোনো খাবার পাওয়া যায়নি'
                            : 'No matching foods found.',
                      ),
                    ),
                  );
                }

                return Column(
                  children: [
                    ...filteredCustom.map((row) {
                      final name = row['name_en']?.toString() ?? '';
                      final cal = (row['calories'] as int?) ?? 0;
                      final p = (row['protein_g'] as num?)?.toDouble() ?? 0;
                      final c = (row['carbs_g'] as num?)?.toDouble() ?? 0;
                      final f = (row['fat_g'] as num?)?.toDouble() ?? 0;
                      final gi = (row['gi'] as int?) ?? 0;
                      final serving = row['serving_label']?.toString() ?? '100g';
                      final isFav = settings.favoriteFoods.contains(name);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _foodCard(
                          isDark: isDark,
                          title: name,
                          subtitle:
                              '$serving • P ${p.toStringAsFixed(0)}g • C ${c.toStringAsFixed(0)}g • F ${f.toStringAsFixed(0)}g',
                          kcal: cal,
                          gi: gi,
                          isCustom: true,
                          isFav: isFav,
                          onTap: () => AppSheet.show(
                            context,
                            title: name,
                            subtitle: serving,
                            icon: Icons.restaurant_rounded,
                            bodyBuilder: (_) => FoodDetailSheet(
                              nameEn: name,
                              nameBn: row['name_bn']?.toString() ?? '',
                              category: row['category']?.toString() ?? 'Custom',
                              baseGrams:
                                  (row['serving_grams'] as num?)?.toDouble() ??
                                      100.0,
                              baseCalories: cal,
                              baseCarbs: c,
                              baseProtein: p,
                              baseFat: f,
                              baseFiber:
                                  (row['fiber_g'] as num?)?.toDouble() ?? 1.0,
                              gi: gi,
                              customRow: row,
                            ),
                          ),
                        ),
                      );
                    }),
                    ...filteredBuiltIn.map((item) {
                      final isFav = settings.favoriteFoods.contains(item.nameEn);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _foodCard(
                          isDark: isDark,
                          title: '${item.nameEn} (${item.nameBn})',
                          subtitle:
                              '100g • P ${item.proteinG}g • C ${item.carbsG}g • F ${item.fatG}g',
                          kcal: item.caloriesPer100g,
                          gi: item.gi,
                          isCustom: false,
                          isFav: isFav,
                          onTap: () => AppSheet.show(
                            context,
                            title: item.nameEn,
                            subtitle: '${item.nameBn} • ${item.category}',
                            icon: Icons.restaurant_rounded,
                            bodyBuilder: (_) => FoodDetailSheet(
                              nameEn: item.nameEn,
                              nameBn: item.nameBn,
                              category: item.category,
                              baseGrams: 100.0,
                              baseCalories: item.caloriesPer100g,
                              baseCarbs: item.carbsG,
                              baseProtein: item.proteinG,
                              baseFat: item.fatG,
                              baseFiber: item.fiberG,
                              gi: item.gi,
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _foodCard({
    required bool isDark,
    required String title,
    required String subtitle,
    required int kcal,
    required int gi,
    required bool isCustom,
    required bool isFav,
    required VoidCallback onTap,
  }) {
    final giColor = gi <= 55
        ? AppColors.success
        : (gi <= 69 ? AppColors.warning : AppColors.danger);

    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppColors.softCardShadow(isDark),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (isCustom) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Custom',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                      if (isFav) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.favorite_rounded,
                            size: 14, color: AppColors.danger),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$kcal kcal',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: giColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'GI: $gi',
                    style: TextStyle(
                      color: giColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CalculatorsTab extends StatefulWidget {
  const _CalculatorsTab();

  @override
  State<_CalculatorsTab> createState() => _CalculatorsTabState();
}

class _CalculatorsTabState extends State<_CalculatorsTab>
    with AutomaticKeepAliveClientMixin {
  final _weightCtrl = TextEditingController(text: '68');
  final _heightCtrl = TextEditingController(text: '170');
  final _ageCtrl = TextEditingController(text: '30');
  int _genderIdx = 0; // 0 = Male, 1 = Female
  int _phqScore = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    _ageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final w = double.tryParse(_weightCtrl.text) ?? 68;
    final h = double.tryParse(_heightCtrl.text) ?? 170;
    final age = int.tryParse(_ageCtrl.text) ?? 30;
    final hM = h / 100.0;
    final bmi = hM > 0 ? w / (hM * hM) : 0.0;
    final bmiEval = MedicalRanges.evaluateBmi(bmi);

    final bmr = _genderIdx == 0
        ? (10 * w) + (6.25 * h) - (5 * age) + 5
        : (10 * w) + (6.25 * h) - (5 * age) - 161;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 136),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                  'BMI & BMR Calculator',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'Weight (kg)',
                        controller: _weightCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppTextField(
                        label: 'Height (cm)',
                        controller: _heightCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppTextField(
                        label: 'Age',
                        controller: _ageCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SlidingSegmentedControl(
                  labels: const ['Male', 'Female'],
                  selectedIndex: _genderIdx,
                  onChanged: (idx) => setState(() => _genderIdx = idx),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BMI: ${bmi.toStringAsFixed(1)}',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: bmiEval.color,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                        ),
                        Text(bmiEval.labelEn),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${bmr.round()} kcal/day',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                        ),
                        const Text('Basal Metabolic Rate'),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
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
                  'Mental Health Check (PHQ-2)',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Over the last 2 weeks, how often have you felt little interest or down/hopeless? (0 = Not at all, 6 = Nearly every day)',
                ),
                Slider(
                  value: _phqScore.toDouble(),
                  min: 0,
                  max: 6,
                  divisions: 6,
                  label: '$_phqScore',
                  onChanged: (v) => setState(() => _phqScore = v.round()),
                ),
                Text(
                  _phqScore >= 3
                      ? 'Score $_phqScore/6: Consider speaking with a counselor or doctor.'
                      : 'Score $_phqScore/6: Low distress indicator.',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _phqScore >= 3 ? AppColors.warning : AppColors.success,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const DisclaimerBanner(),
        ],
      ),
    );
  }
}
