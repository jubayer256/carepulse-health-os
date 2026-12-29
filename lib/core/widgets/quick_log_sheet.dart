import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/app_database.dart';
import '../providers/app_providers.dart';
import '../theme/app_colors.dart';
import 'app_text_field.dart';
import 'pressable_scale.dart';
import 'sliding_segmented_control.dart';

class QuickLogSheet extends ConsumerStatefulWidget {
  final String initialType;

  const QuickLogSheet({super.key, this.initialType = 'water'});

  @override
  ConsumerState<QuickLogSheet> createState() => _QuickLogSheetState();
}

class _QuickLogSheetState extends ConsumerState<QuickLogSheet> {
  late String _selectedType;
  final _primaryCtrl = TextEditingController();
  final _secondaryCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  int _sugarContextIdx = 0; // 0 = fasting, 1 = post_meal
  int _waterAmount = 250;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType;
  }

  @override
  void dispose() {
    _primaryCtrl.dispose();
    _secondaryCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    HapticFeedback.mediumImpact();
    final profileId = ref.read(appSettingsProvider).activeProfileId;
    final db = AppDatabase.instance;

    if (_selectedType == 'water') {
      await db.addWater(profileId, _waterAmount);
    } else if (_selectedType == 'bp') {
      final sys = double.tryParse(_primaryCtrl.text.trim()) ?? 120;
      final dia = double.tryParse(_secondaryCtrl.text.trim()) ?? 80;
      await db.insertVital({
        'profile_id': profileId,
        'type': 'bp',
        'value_primary': sys,
        'value_secondary': dia,
        'context_tag': 'left_arm',
        'recorded_at': DateTime.now().toIso8601String(),
        'note': _noteCtrl.text.trim(),
      });
    } else if (_selectedType == 'sugar') {
      final val = double.tryParse(_primaryCtrl.text.trim()) ?? 5.5;
      await db.insertVital({
        'profile_id': profileId,
        'type': 'sugar',
        'value_primary': val,
        'value_secondary': 0.0,
        'context_tag': _sugarContextIdx == 0 ? 'fasting' : 'post_meal',
        'recorded_at': DateTime.now().toIso8601String(),
        'note': _noteCtrl.text.trim(),
      });
    } else if (_selectedType == 'temp') {
      final temp = double.tryParse(_primaryCtrl.text.trim()) ?? 98.6;
      await db.insertVital({
        'profile_id': profileId,
        'type': 'temp',
        'value_primary': temp,
        'value_secondary': 0.0,
        'context_tag': 'oral',
        'recorded_at': DateTime.now().toIso8601String(),
        'note': _noteCtrl.text.trim(),
      });
    } else if (_selectedType == 'symptom') {
      final name =
          _primaryCtrl.text.trim().isEmpty ? 'Headache' : _primaryCtrl.text.trim();
      await db.insertSymptom({
        'profile_id': profileId,
        'symptom_name': name,
        'body_part': 'Head',
        'severity': 4,
        'pain_type': 'Throbbing',
        'recorded_at': DateTime.now().toIso8601String(),
        'note': _noteCtrl.text.trim(),
      });
    }

    ref.read(dataRefreshTickProvider.notifier).state++;
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Logged offline successfully ✓')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 24),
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
            Text(
              'Quick Health Log',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _chip('water', 'Water', Icons.water_drop_rounded, AppColors.info),
                _chip('bp', 'Blood Pressure', Icons.favorite_rounded, AppColors.danger),
                _chip('sugar', 'Blood Sugar', Icons.bloodtype_rounded, AppColors.warning),
                _chip('temp', 'Fever (°F)', Icons.thermostat_rounded, AppColors.purple),
                _chip('symptom', 'Symptom', Icons.healing_rounded, AppColors.primary),
              ],
            ),
            const SizedBox(height: 18),
            if (_selectedType == 'water') ...[
              Text(
                'Select Glass / Bottle Size',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [200, 250, 500].map((ml) {
                  final active = _waterAmount == ml;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: PressableScale(
                        onTap: () => setState(() => _waterAmount = ml),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.info
                                : (isDark
                                    ? AppColors.inputFillDark
                                    : AppColors.inputFillLight),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Center(
                            child: Text(
                              '+$ml ml',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: active ? Colors.white : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ] else if (_selectedType == 'bp') ...[
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      label: 'Systolic (mmHg)',
                      controller: _primaryCtrl,
                      hintText: '120',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppTextField(
                      label: 'Diastolic (mmHg)',
                      controller: _secondaryCtrl,
                      hintText: '80',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
            ] else if (_selectedType == 'sugar') ...[
              AppTextField(
                label: 'Blood Sugar (mmol/L)',
                controller: _primaryCtrl,
                hintText: '5.6',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 12),
              SlidingSegmentedControl(
                labels: const ['Fasting', 'Post-Meal'],
                selectedIndex: _sugarContextIdx,
                onChanged: (idx) => setState(() => _sugarContextIdx = idx),
              ),
            ] else if (_selectedType == 'temp') ...[
              AppTextField(
                label: 'Body Temperature (°F)',
                controller: _primaryCtrl,
                hintText: '98.6',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
            ] else if (_selectedType == 'symptom') ...[
              AppTextField(
                label: 'Symptom Name',
                controller: _primaryCtrl,
                hintText: 'Headache / Acidity / Dizziness',
              ),
            ],
            if (_selectedType != 'water') ...[
              const SizedBox(height: 12),
              AppTextField(
                label: 'Optional Note',
                controller: _noteCtrl,
                hintText: 'e.g. Before breakfast',
              ),
            ],
            const SizedBox(height: 20),
            PressableScale(
              onTap: _save,
              child: Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.primaryDark : AppColors.primary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_rounded,
                        color: isDark ? const Color(0xFF042F2E) : Colors.white,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Save Entry',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: isDark ? const Color(0xFF042F2E) : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String id, String label, IconData icon, Color color) {
    final selected = _selectedType == id;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PressableScale(
      onTap: () {
        setState(() {
          _selectedType = id;
          _primaryCtrl.clear();
          _secondaryCtrl.clear();
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? color
              : (isDark ? AppColors.inputFillDark : AppColors.inputFillLight),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: selected ? Colors.white : color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
