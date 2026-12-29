import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_popup.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/pressable_scale.dart';
import 'add_food_sheet.dart';

class FoodDetailSheet extends ConsumerStatefulWidget {
  final String nameEn;
  final String nameBn;
  final String category;
  final double baseGrams;
  final int baseCalories;
  final double baseCarbs;
  final double baseProtein;
  final double baseFat;
  final double baseFiber;
  final int gi;
  final Map<String, dynamic>? customRow;

  const FoodDetailSheet({
    super.key,
    required this.nameEn,
    required this.nameBn,
    required this.category,
    required this.baseGrams,
    required this.baseCalories,
    required this.baseCarbs,
    required this.baseProtein,
    required this.baseFat,
    required this.baseFiber,
    required this.gi,
    this.customRow,
  });

  @override
  ConsumerState<FoodDetailSheet> createState() => _FoodDetailSheetState();
}

class _FoodDetailSheetState extends ConsumerState<FoodDetailSheet> {
  final _multiplierVN = ValueNotifier<double>(1.0);
  final _mealVN = ValueNotifier<String>('Lunch');

  @override
  void dispose() {
    _multiplierVN.dispose();
    _mealVN.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.watch(appSettingsProvider);
    final isBn = settings.isBengali;
    final isFav = settings.favoriteFoods.contains(widget.nameEn);
    final isCustom = widget.customRow != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Chip(label: Text(widget.category)),
            Row(
              children: [
                IconButton(
                  tooltip: 'Favorite',
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    ref
                        .read(appSettingsProvider.notifier)
                        .toggleFavoriteFood(widget.nameEn);
                  },
                  icon: Icon(
                    isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: isFav ? AppColors.danger : null,
                  ),
                ),
                if (isCustom)
                  IconButton(
                    tooltip: 'Edit',
                    onPressed: () {
                      Navigator.of(context).pop();
                      AppSheet.show(
                        context,
                        title: isBn ? 'খাবার এডিট করুন' : 'Edit Custom Food',
                        icon: Icons.restaurant_menu_rounded,
                        bodyBuilder: (_) =>
                            AddFoodSheet(existingCustomFood: widget.customRow),
                      );
                    },
                    icon: const Icon(Icons.edit_rounded, color: AppColors.primary),
                  ),
                IconButton(
                  tooltip: 'Delete',
                  onPressed: () async {
                    final ok = await AppPopup.showConfirm(
                      context,
                      title: isBn ? 'খাবার মুছবেন?' : 'Delete Food?',
                      message: isCustom
                          ? 'Remove "${widget.nameEn}" from your custom foods?'
                          : 'Remove "${widget.nameEn}" from your food list?',
                      icon: Icons.delete_outline_rounded,
                      color: AppColors.danger,
                      confirmLabel: isBn ? 'মুছে ফেলুন' : 'Delete',
                      onConfirm: () async {
                        if (isCustom) {
                          await AppDatabase.instance
                              .deleteCustomFood(widget.customRow!['id'] as int);
                          ref.read(dataRefreshTickProvider.notifier).state++;
                        } else {
                          await ref
                              .read(appSettingsProvider.notifier)
                              .hideBuiltInFood(widget.nameEn);
                        }
                      },
                    );
                    if (ok && context.mounted) {
                      Navigator.of(context).pop();
                      AppToast.show(context, 'Deleted ${widget.nameEn}');
                    }
                  },
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: AppColors.danger),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          isBn ? 'পরিমাণ (Portion)' : 'Portion Multiplier',
          style: Theme.of(context)
              .textTheme
              .labelMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<double>(
          valueListenable: _multiplierVN,
          builder: (context, mult, _) {
            final cal = (widget.baseCalories * mult).round();
            final p = (widget.baseProtein * mult).toStringAsFixed(1);
            final c = (widget.baseCarbs * mult).toStringAsFixed(1);
            final f = (widget.baseFat * mult).toStringAsFixed(1);
            final fib = (widget.baseFiber * mult).toStringAsFixed(1);
            final grams = (widget.baseGrams * mult).round();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  children: [0.5, 1.0, 1.5, 2.0].map((m) {
                    final active = mult == m;
                    return ChoiceChip(
                      label: Text('${m}x'),
                      selected: active,
                      onSelected: (_) => _multiplierVN.value = m,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$cal kcal ($grams g)',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Protein: ${p}g • Carbs: ${c}g • Fat: ${f}g • Fiber: ${fib}g',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        Text(
          isBn ? 'কোন বেলার খাবার?' : 'Select Meal',
          style: Theme.of(context)
              .textTheme
              .labelMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<String>(
          valueListenable: _mealVN,
          builder: (context, meal, _) {
            return Wrap(
              spacing: 8,
              children: ['Breakfast', 'Lunch', 'Dinner', 'Snack']
                  .map((m) => ChoiceChip(
                        label: Text(m),
                        selected: meal == m,
                        onSelected: (_) => _mealVN.value = m,
                      ))
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 18),
        PressableScale(
          onTap: () async {
            final mult = _multiplierVN.value;
            final cal = (widget.baseCalories * mult).round();
            final profileId = ref.read(appSettingsProvider).activeProfileId;
            await AppDatabase.instance.insertFoodLog({
              'profile_id': profileId,
              'food_name': widget.nameEn,
              'meal_type': _mealVN.value,
              'calories': cal,
              'carbs_g': widget.baseCarbs * mult,
              'protein_g': widget.baseProtein * mult,
              'fat_g': widget.baseFat * mult,
              'portion_label': '${mult}x (${(widget.baseGrams * mult).round()}g)',
              'recorded_at': DateTime.now().toIso8601String(),
            });
            ref.read(dataRefreshTickProvider.notifier).state++;
            if (!context.mounted) return;
            Navigator.of(context).pop();
            AppToast.show(context, 'Logged ${widget.nameEn} ($cal kcal) ✓');
          },
          child: Container(
            width: double.infinity,
            height: 50,
            decoration: BoxDecoration(
              color: isDark ? AppColors.primaryDark : AppColors.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                isBn ? 'আজকের ক্যালোরিতে যোগ করুন' : 'Log to Today',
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
  }
}

class TodayCalorieLogSheet extends ConsumerWidget {
  const TodayCalorieLogSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final isBn = settings.isBengali;
    final logsAsync = ref.watch(todayFoodLogsProvider);
    final profile = ref.watch(activeProfileProvider).valueOrNull;

    final weight = (profile?['weight_kg'] as num?)?.toDouble() ?? 68.0;
    final height = (profile?['height_cm'] as num?)?.toDouble() ?? 170.0;
    final gender = profile?['gender']?.toString() ?? 'Male';
    final bmr = gender == 'Female'
        ? (10 * weight) + (6.25 * height) - (5 * 28) - 161
        : (10 * weight) + (6.25 * height) - (5 * 28) + 5;
    final suggestedTdee = ((bmr * 1.375) / 50).round() * 50;

    return logsAsync.when(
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

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$totalCal / $goal kcal',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                ),
                TextButton(
                  onPressed: () => ref
                      .read(appSettingsProvider.notifier)
                      .setCaloriesGoal(suggestedTdee.clamp(1200, 4000)),
                  child: Text('Auto (${suggestedTdee}kcal)'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (totalCal / goal).clamp(0.0, 1.0),
                minHeight: 10,
                color: AppColors.primary,
                backgroundColor: AppColors.primary.withValues(alpha: 0.14),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'P: ${totalP.toStringAsFixed(0)}g • C: ${totalC.toStringAsFixed(0)}g • F: ${totalF.toStringAsFixed(0)}g',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
            Slider(
              value: goal.toDouble().clamp(1200, 4000),
              min: 1200,
              max: 4000,
              divisions: 28,
              label: '$goal kcal',
              onChanged: (v) =>
                  ref.read(appSettingsProvider.notifier).setCaloriesGoal(v.round()),
            ),
            const Divider(),
            if (logs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text(
                    isBn ? 'আজ কোনো খাবার লগ করা হয়নি' : 'No foods logged today yet.',
                  ),
                ),
              )
            else
              ...logs.map((l) {
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${l['food_name']} (${l['calories']} kcal)',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('${l['meal_type']} • ${l['portion_label']}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: AppColors.danger, size: 20),
                    onPressed: () async {
                      await AppDatabase.instance.deleteFoodLog(l['id'] as int);
                      ref.read(dataRefreshTickProvider.notifier).state++;
                    },
                  ),
                );
              }),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Text('Error: $e'),
    );
  }
}
