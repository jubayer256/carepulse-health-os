import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/seed_data.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../../core/widgets/sliding_segmented_control.dart';

class _RecipeIngredient {
  final String name;
  final double baseCalPer100g;
  final double baseCarbs;
  final double baseProtein;
  final double baseFat;
  final double baseFiber;
  double grams;

  _RecipeIngredient({
    required this.name,
    required this.baseCalPer100g,
    required this.baseCarbs,
    required this.baseProtein,
    required this.baseFat,
    required this.baseFiber,
    required this.grams,
  });
}

class AddFoodSheet extends ConsumerStatefulWidget {
  final Map<String, dynamic>? existingCustomFood;

  const AddFoodSheet({super.key, this.existingCustomFood});

  @override
  ConsumerState<AddFoodSheet> createState() => _AddFoodSheetState();
}

class _AddFoodSheetState extends ConsumerState<AddFoodSheet> {
  final _nameCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  // Mode 1: Quick Estimate
  final _qtyCtrl = TextEditingController(text: '1');
  final _unitVN = ValueNotifier<String>('serving');
  final _matchesVN = ValueNotifier<List<FoodItem>>([]);
  final _matchedItemVN = ValueNotifier<FoodItem?>(null);

  // Mode 2: Manual / Label
  final _proteinCtrl = TextEditingController(text: '10');
  final _carbsCtrl = TextEditingController(text: '25');
  final _fatCtrl = TextEditingController(text: '5');
  final _per100KcalCtrl = TextEditingController(text: '150');
  final _servingGramsCtrl = TextEditingController(text: '100');
  final _directKcalCtrl = TextEditingController();
  final _manualSubModeVN = ValueNotifier<int>(0); // 0 = Macros, 1 = per 100g
  final _overrideKcalVN = ValueNotifier<bool>(false);

  // Mode 3: Recipe Builder
  final _ingredientsVN = ValueNotifier<List<_RecipeIngredient>>([]);

  // Shared Metadata
  final _modeIdxVN = ValueNotifier<int>(0);
  final _categoryVN = ValueNotifier<String>('Custom');
  final _giLevelVN = ValueNotifier<String>('Medium');
  final _logTodayVN = ValueNotifier<bool>(true);
  final _mealTypeVN = ValueNotifier<String>('Lunch');
  final _previewTickVN = ValueNotifier<int>(0);
  final _savingVN = ValueNotifier<bool>(false);

  static const _unitWeights = <String, double>{
    'serving': 100,
    'g': 1,
    'ml': 1,
    'piece': 60,
    'cup': 180,
    'bowl': 200,
    'plate': 220,
    'tbsp': 15,
    'glass': 250,
  };

  bool get _isEditing => widget.existingCustomFood != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(_onNameChanged);
    for (final c in [
      _qtyCtrl,
      _proteinCtrl,
      _carbsCtrl,
      _fatCtrl,
      _per100KcalCtrl,
      _servingGramsCtrl,
      _directKcalCtrl,
    ]) {
      c.addListener(() => _previewTickVN.value++);
    }

    final existing = widget.existingCustomFood;
    if (existing != null) {
      _modeIdxVN.value = 1;
      _overrideKcalVN.value = true;
      _nameCtrl.text = existing['name_en']?.toString() ?? '';
      _categoryVN.value = existing['category']?.toString() ?? 'Custom';
      _noteCtrl.text = existing['note']?.toString() ?? '';
      _proteinCtrl.text = (existing['protein_g'] as num?)?.toString() ?? '0';
      _carbsCtrl.text = (existing['carbs_g'] as num?)?.toString() ?? '0';
      _fatCtrl.text = (existing['fat_g'] as num?)?.toString() ?? '0';
      _directKcalCtrl.text = (existing['calories'] as num?)?.toString() ?? '0';
      _servingGramsCtrl.text =
          (existing['serving_grams'] as num?)?.toString() ?? '100';
      _logTodayVN.value = false;
      final gi = (existing['gi'] as int?) ?? 55;
      _giLevelVN.value = gi == 0
          ? 'Unknown'
          : (gi <= 55 ? 'Low' : (gi <= 69 ? 'Medium' : 'High'));
    }
  }

  void _onNameChanged() {
    final q = _nameCtrl.text.trim().toLowerCase();
    if (q.isEmpty) {
      _matchesVN.value = [];
      _matchedItemVN.value = null;
      _previewTickVN.value++;
      return;
    }
    final hits = SeedData.localFoods.where((f) {
      return f.nameEn.toLowerCase().contains(q) ||
          f.nameBn.toLowerCase().contains(q) ||
          f.keywords.toLowerCase().contains(q);
    }).take(4).toList();
    _matchesVN.value = hits;
    if (hits.isNotEmpty && _matchedItemVN.value == null) {
      _matchedItemVN.value = hits.first;
    }
    _previewTickVN.value++;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _noteCtrl.dispose();
    _qtyCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    _per100KcalCtrl.dispose();
    _servingGramsCtrl.dispose();
    _directKcalCtrl.dispose();
    _unitVN.dispose();
    _matchesVN.dispose();
    _matchedItemVN.dispose();
    _manualSubModeVN.dispose();
    _overrideKcalVN.dispose();
    _ingredientsVN.dispose();
    _modeIdxVN.dispose();
    _categoryVN.dispose();
    _giLevelVN.dispose();
    _logTodayVN.dispose();
    _mealTypeVN.dispose();
    _previewTickVN.dispose();
    _savingVN.dispose();
    super.dispose();
  }

  ({
    int calories,
    double protein,
    double carbs,
    double fat,
    double fiber,
    int sodium,
    int gi,
    double grams,
    String servingLabel,
  }) _computeCurrentNutrition() {
    final mode = _modeIdxVN.value;
    if (mode == 0) {
      // Quick Estimate
      final item = _matchedItemVN.value;
      final qty = double.tryParse(_qtyCtrl.text.trim()) ?? 1.0;
      final unit = _unitVN.value;
      final unitGrams = unit == 'serving' && item != null
          ? item.defaultGrams
          : (_unitWeights[unit] ?? 100.0);
      final totalGrams = (qty * unitGrams).clamp(1.0, 5000.0);
      final factor = totalGrams / 100.0;

      if (item == null) {
        final estCal = (140 * factor).round();
        return (
          calories: estCal,
          protein: 4.0 * factor,
          carbs: 20.0 * factor,
          fat: 4.0 * factor,
          fiber: 1.5 * factor,
          sodium: (120 * factor).round(),
          gi: 55,
          grams: totalGrams,
          servingLabel: '$qty $unit (${totalGrams.round()}g)',
        );
      }

      return (
        calories: (item.caloriesPer100g * factor).round(),
        protein: item.proteinG * factor,
        carbs: item.carbsG * factor,
        fat: item.fatG * factor,
        fiber: item.fiberG * factor,
        sodium: (item.sodiumMg * factor).round(),
        gi: item.gi,
        grams: totalGrams,
        servingLabel: '$qty $unit (${totalGrams.round()}g)',
      );
    } else if (mode == 1) {
      // Manual / Label
      final grams = double.tryParse(_servingGramsCtrl.text.trim()) ?? 100.0;
      final p = double.tryParse(_proteinCtrl.text.trim()) ?? 0.0;
      final c = double.tryParse(_carbsCtrl.text.trim()) ?? 0.0;
      final f = double.tryParse(_fatCtrl.text.trim()) ?? 0.0;

      int cal;
      double outP = p;
      double outC = c;
      double outF = f;

      if (_manualSubModeVN.value == 0) {
        cal = ((p * 4) + (c * 4) + (f * 9)).round();
      } else {
        final per100 = double.tryParse(_per100KcalCtrl.text.trim()) ?? 150.0;
        final factor = grams / 100.0;
        cal = (per100 * factor).round();
        outP = p * factor;
        outC = c * factor;
        outF = f * factor;
      }

      if (_overrideKcalVN.value && _directKcalCtrl.text.trim().isNotEmpty) {
        cal = int.tryParse(_directKcalCtrl.text.trim()) ?? cal;
      }

      final giVal = switch (_giLevelVN.value) {
        'Low' => 40,
        'Medium' => 60,
        'High' => 75,
        _ => 0,
      };

      return (
        calories: cal,
        protein: outP,
        carbs: outC,
        fat: outF,
        fiber: 1.0,
        sodium: 50,
        gi: giVal,
        grams: grams,
        servingLabel: '${grams.round()}g',
      );
    } else {
      // Recipe Builder
      final list = _ingredientsVN.value;
      double cal = 0, p = 0, c = 0, f = 0, fib = 0, totalG = 0;
      for (final ing in list) {
        final factor = ing.grams / 100.0;
        cal += ing.baseCalPer100g * factor;
        p += ing.baseProtein * factor;
        c += ing.baseCarbs * factor;
        f += ing.baseFat * factor;
        fib += ing.baseFiber * factor;
        totalG += ing.grams;
      }
      return (
        calories: cal.round(),
        protein: p,
        carbs: c,
        fat: f,
        fiber: fib,
        sodium: 150,
        gi: 55,
        grams: totalG <= 0 ? 100 : totalG,
        servingLabel: '${list.length} items (${totalG.round()}g)',
      );
    }
  }

  Future<void> _saveFood() async {
    if (_savingVN.value) return;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      AppToast.show(context, 'Please enter food name', isWarning: true);
      return;
    }
    HapticFeedback.mediumImpact();
    _savingVN.value = true;

    final stats = _computeCurrentNutrition();
    final payload = {
      'name_en': name,
      'name_bn': _matchedItemVN.value?.nameBn ?? '',
      'category': _categoryVN.value,
      'serving_label': stats.servingLabel,
      'serving_grams': stats.grams,
      'calories': stats.calories,
      'carbs_g': double.parse(stats.carbs.toStringAsFixed(1)),
      'protein_g': double.parse(stats.protein.toStringAsFixed(1)),
      'fat_g': double.parse(stats.fat.toStringAsFixed(1)),
      'fiber_g': double.parse(stats.fiber.toStringAsFixed(1)),
      'sodium_mg': stats.sodium,
      'gi': stats.gi,
      'note': _noteCtrl.text.trim(),
      'created_at': DateTime.now().toIso8601String(),
    };

    if (_isEditing) {
      await AppDatabase.instance
          .updateCustomFood(widget.existingCustomFood!['id'] as int, payload);
    } else {
      await AppDatabase.instance.insertCustomFood(payload);
    }

    if (_logTodayVN.value) {
      final profileId = ref.read(appSettingsProvider).activeProfileId;
      await AppDatabase.instance.insertFoodLog({
        'profile_id': profileId,
        'food_name': name,
        'meal_type': _mealTypeVN.value,
        'calories': stats.calories,
        'carbs_g': double.parse(stats.carbs.toStringAsFixed(1)),
        'protein_g': double.parse(stats.protein.toStringAsFixed(1)),
        'fat_g': double.parse(stats.fat.toStringAsFixed(1)),
        'portion_label': stats.servingLabel,
        'recorded_at': DateTime.now().toIso8601String(),
      });
    }

    ref.read(dataRefreshTickProvider.notifier).state++;
    _savingVN.value = false;
    if (!mounted) return;
    Navigator.of(context).pop();
    AppToast.show(context, "Saved '$name' (${stats.calories} kcal) ✓");
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBn = ref.watch(appSettingsProvider).isBengali;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ValueListenableBuilder<int>(
          valueListenable: _modeIdxVN,
          builder: (context, mode, _) {
            return SlidingSegmentedControl(
              labels: [
                isBn ? 'অটো অনুমান' : 'Quick Estimate',
                isBn ? 'ম্যানুয়াল' : 'Manual',
                isBn ? 'রেসিপি' : 'Recipe',
              ],
              selectedIndex: mode,
              onChanged: (i) => _modeIdxVN.value = i,
            );
          },
        ),
        const SizedBox(height: 16),

        AppTextField(
          label: isBn ? 'খাবারের নাম (EN বা বাংলা)' : 'Food Name (EN or বাংলা)',
          controller: _nameCtrl,
          hintText: 'e.g., Chicken Khichuri, ভাত, ডিম',
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 10),

        ValueListenableBuilder<int>(
          valueListenable: _modeIdxVN,
          builder: (context, mode, _) {
            if (mode == 0) {
              return _buildQuickEstimateMode(isDark, isBn);
            } else if (mode == 1) {
              return _buildManualMode(isDark, isBn);
            } else {
              return _buildRecipeMode(isDark, isBn);
            }
          },
        ),
        const SizedBox(height: 14),

        // Live Nutrition Preview Card
        ValueListenableBuilder<int>(
          valueListenable: _previewTickVN,
          builder: (context, _, __) {
            final s = _computeCurrentNutrition();
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: isDark ? 0.16 : 0.08),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.22),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${s.calories} kcal',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                      ),
                      Text(
                        s.servingLabel,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      Text('Protein: ${s.protein.toStringAsFixed(1)}g',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      Text('Carbs: ${s.carbs.toStringAsFixed(1)}g',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      Text('Fat: ${s.fat.toStringAsFixed(1)}g',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      Text('Fiber: ${s.fiber.toStringAsFixed(1)}g',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isBn
                        ? 'অফলাইন নিউট্রিশন ডাটাবেজ থেকে আনুমানিক হিসাব'
                        : 'Estimated from offline nutrition database',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10.5),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 14),

        // Category Selector
        Text(
          isBn ? 'ক্যাটাগরি' : 'Category',
          style: Theme.of(context)
              .textTheme
              .labelMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<String>(
          valueListenable: _categoryVN,
          builder: (context, cat, _) {
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                'Custom',
                'Grains',
                'Protein',
                'Vegetables',
                'Fruits',
                'Dairy',
                'Snacks',
                'Drinks',
              ].map((c) {
                final active = cat == c;
                return ChoiceChip(
                  label: Text(c),
                  selected: active,
                  onSelected: (_) => _categoryVN.value = c,
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 12),

        AppTextField(
          label: isBn ? 'নোট / ট্যাগ (ঐচ্ছিক)' : 'Note / Tag (Optional)',
          controller: _noteCtrl,
          hintText: 'e.g., Diabetes-friendly, High Protein',
        ),
        const SizedBox(height: 10),

        ValueListenableBuilder<bool>(
          valueListenable: _logTodayVN,
          builder: (context, logNow, _) {
            return Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    isBn
                        ? 'আজকের ক্যালোরিতে এখনই যোগ করুন'
                        : "Also log to Today's Calories right now",
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  value: logNow,
                  onChanged: (v) => _logTodayVN.value = v,
                ),
                if (logNow)
                  ValueListenableBuilder<String>(
                    valueListenable: _mealTypeVN,
                    builder: (context, meal, _) {
                      return Wrap(
                        spacing: 8,
                        children: ['Breakfast', 'Lunch', 'Dinner', 'Snack']
                            .map((m) => ChoiceChip(
                                  label: Text(m),
                                  selected: meal == m,
                                  onSelected: (_) => _mealTypeVN.value = m,
                                ))
                            .toList(),
                      );
                    },
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),

        ValueListenableBuilder<bool>(
          valueListenable: _savingVN,
          builder: (context, saving, _) {
            return PressableScale(
              onTap: saving ? null : _saveFood,
              child: Container(
                width: double.infinity,
                height: 50,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.primaryDark : AppColors.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    saving
                        ? 'Saving...'
                        : (_isEditing
                            ? (isBn ? 'আপডেট করুন' : 'Update Food')
                            : (isBn ? 'খাবার সেভ করুন' : 'Save Food')),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: isDark ? const Color(0xFF042F2E) : Colors.white,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildQuickEstimateMode(bool isDark, bool isBn) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ValueListenableBuilder<List<FoodItem>>(
          valueListenable: _matchesVN,
          builder: (context, matches, _) {
            if (matches.isEmpty) return const SizedBox.shrink();
            return ValueListenableBuilder<FoodItem?>(
              valueListenable: _matchedItemVN,
              builder: (context, selected, _) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: matches.map((m) {
                      final active = selected?.nameEn == m.nameEn;
                      return ActionChip(
                        backgroundColor: active
                            ? AppColors.primary.withValues(alpha: 0.18)
                            : null,
                        label: Text(
                          '${m.nameEn} • ${m.caloriesPer100g} kcal/100g',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                        onPressed: () {
                          _matchedItemVN.value = m;
                          _previewTickVN.value++;
                        },
                      );
                    }).toList(),
                  ),
                );
              },
            );
          },
        ),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                label: isBn ? 'পরিমাণ' : 'Quantity',
                controller: _qtyCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isBn ? 'ইউনিট' : 'Serving Unit',
                    style: Theme.of(context)
                        .textTheme
                        .labelMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  ValueListenableBuilder<String>(
                    valueListenable: _unitVN,
                    builder: (context, unit, _) {
                      return Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _unitWeights.keys.map((u) {
                          final active = unit == u;
                          return PressableScale(
                            onTap: () {
                              _unitVN.value = u;
                              _previewTickVN.value++;
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: active
                                    ? AppColors.primary
                                    : (isDark
                                        ? AppColors.inputFillDark
                                        : AppColors.inputFillLight),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                u,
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
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildManualMode(bool isDark, bool isBn) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ValueListenableBuilder<int>(
          valueListenable: _manualSubModeVN,
          builder: (context, sub, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SlidingSegmentedControl(
                  labels: const ['From Macros (4-4-9)', 'Scale per 100g'],
                  selectedIndex: sub,
                  onChanged: (i) {
                    _manualSubModeVN.value = i;
                    _previewTickVN.value++;
                  },
                ),
                const SizedBox(height: 12),
                if (sub == 1) ...[
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          label: 'kcal / 100g',
                          controller: _per100KcalCtrl,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppTextField(
                          label: 'Serving (g)',
                          controller: _servingGramsCtrl,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'Protein (g)',
                        controller: _proteinCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppTextField(
                        label: 'Carbs (g)',
                        controller: _carbsCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppTextField(
                        label: 'Fat (g)',
                        controller: _fatCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ValueListenableBuilder<bool>(
                  valueListenable: _overrideKcalVN,
                  builder: (context, ov, _) {
                    return Column(
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          title: const Text('Override exact kcal manually'),
                          value: ov,
                          onChanged: (v) {
                            _overrideKcalVN.value = v;
                            _previewTickVN.value++;
                          },
                        ),
                        if (ov)
                          AppTextField(
                            label: 'Exact Calories (kcal)',
                            controller: _directKcalCtrl,
                            keyboardType: TextInputType.number,
                          ),
                      ],
                    );
                  },
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildRecipeMode(bool isDark, bool isBn) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isBn
              ? 'উপাদান যোগ করুন (সব ক্যালোরি অটো যোগ হবে)'
              : 'Tap ingredients to combine into 1 meal:',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: SeedData.localFoods.take(10).map((f) {
            return ActionChip(
              label: Text('+ ${f.nameEn}', style: const TextStyle(fontSize: 11.5)),
              onPressed: () {
                final next = List<_RecipeIngredient>.from(_ingredientsVN.value);
                next.add(_RecipeIngredient(
                  name: f.nameEn,
                  baseCalPer100g: f.caloriesPer100g.toDouble(),
                  baseCarbs: f.carbsG,
                  baseProtein: f.proteinG,
                  baseFat: f.fatG,
                  baseFiber: f.fiberG,
                  grams: f.defaultGrams,
                ));
                _ingredientsVN.value = next;
                _previewTickVN.value++;
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        ValueListenableBuilder<List<_RecipeIngredient>>(
          valueListenable: _ingredientsVN,
          builder: (context, list, _) {
            if (list.isEmpty) return const SizedBox.shrink();
            return Column(
              children: list.asMap().entries.map((e) {
                final ing = e.value;
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(ing.name,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${ing.grams.round()}g'),
                  trailing: IconButton(
                    icon: const Icon(Icons.remove_circle_outline_rounded,
                        color: AppColors.danger, size: 20),
                    onPressed: () {
                      final next = List<_RecipeIngredient>.from(list)
                        ..removeAt(e.key);
                      _ingredientsVN.value = next;
                      _previewTickVN.value++;
                    },
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
