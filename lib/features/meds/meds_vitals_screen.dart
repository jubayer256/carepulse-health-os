import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/medical_ranges.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/disclaimer_banner.dart';
import '../../core/widgets/gauge_meter.dart';
import '../../core/widgets/premium_animations.dart';
import '../../core/widgets/pressable_scale.dart';
import '../../core/widgets/sliding_segmented_control.dart';
import '../../core/widgets/staggered_entrance.dart';
import 'widgets/meds_clinical_sheets.dart';
import 'widgets/vitals_clinical_sheets.dart';

class MedsVitalsScreen extends ConsumerStatefulWidget {
  const MedsVitalsScreen({super.key});

  @override
  ConsumerState<MedsVitalsScreen> createState() => _MedsVitalsScreenState();
}

class _MedsVitalsScreenState extends ConsumerState<MedsVitalsScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final isBn = ref.watch(appSettingsProvider).isBengali;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Text(
                isBn ? 'ওষুধ ও ভাইটালস' : 'Meds & Vitals',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SlidingSegmentedControl(
                labels: [
                  isBn ? 'ওষুধের তালিকা' : 'Medications',
                  isBn ? 'রক্তচাপ ও সুগার' : 'Vitals Hub',
                ],
                selectedIndex: _tabIndex,
                onChanged: (idx) => setState(() => _tabIndex = idx),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                child: _tabIndex == 0
                    ? const _MedicationsTab(key: ValueKey('meds'))
                    : const _VitalsHubTab(key: ValueKey('vitals')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MedicationsTab extends ConsumerWidget {
  const _MedicationsTab({super.key});

  void _openAddMedicationSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AddMedicationSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final medsAsync = ref.watch(medicinesProvider);
    final isBn = ref.watch(appSettingsProvider).isBengali;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return medsAsync.when(
      data: (meds) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 136),
          children: [
            // Inline Add Medication CTA (no overlapping double FAB)
            PressableScale(
              onTap: () => _openAddMedicationSheet(context, ref),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: (isDark ? AppColors.primaryDark : AppColors.primary)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_circle_rounded,
                      color: isDark ? AppColors.primaryDark : AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isBn ? 'নতুন ওষুধ যোগ করুন' : 'Add New Medication',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: isDark ? AppColors.primaryDark : AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Clinical Medication Vault & Care Tools
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppColors.softCardShadow(isDark),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isBn ? 'ক্লিনিক্যাল ও মেডিকেল ভল্ট' : 'Clinical & Medical Vault',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        icon: const Icon(Icons.medical_services_rounded, size: 16),
                        label: const Text('Medicine Box', style: TextStyle(fontSize: 12)),
                        onPressed: () => openMedicineBoxSheet(context),
                      ),
                      FilledButton.tonalIcon(
                        icon: const Icon(Icons.warning_amber_rounded, size: 16),
                        label: const Text('Interactions', style: TextStyle(fontSize: 12)),
                        onPressed: () => openInteractionCheckerSheet(context),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.event_note_rounded, size: 16),
                        label: const Text('Visits & Vaccines', style: TextStyle(fontSize: 12)),
                        onPressed: () => openAppointmentsVaccinesSheet(context),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.receipt_long_rounded, size: 16),
                        label: const Text('Expenses', style: TextStyle(fontSize: 12)),
                        onPressed: () => openExpensesSheet(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (meds.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.cardDark : Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: AppColors.softCardShadow(isDark),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.medication_rounded,
                        size: 48, color: AppColors.primary),
                    const SizedBox(height: 10),
                    Text(
                      isBn ? 'কোনো ওষুধ যোগ করা হয়নি' : 'No medications added yet',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              )
            else
              ...meds.asMap().entries.map((entry) {
                final m = entry.value;
                final id = m['id'] as int;
                final stock = (m['stock_qty'] as int?) ?? 0;
                final threshold = (m['refill_threshold'] as int?) ?? 5;
                final lowStock = stock <= threshold;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: StaggeredEntrance(
                    index: entry.key,
                    child: Container(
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
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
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
                                      m['name'].toString(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(fontWeight: FontWeight.w800),
                                    ),
                                    Text(
                                      '${m['dosage']} • ${m['instructions']}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: (lowStock
                                          ? AppColors.warning
                                          : AppColors.success)
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '$stock left',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                    color: lowStock
                                        ? AppColors.warning
                                        : AppColors.success,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              PressableScale(
                                onTap: () async {
                                  HapticFeedback.mediumImpact();
                                  final res = await AppDatabase.instance
                                      .markMedicineTaken(id);
                                  ref
                                      .read(dataRefreshTickProvider.notifier)
                                      .state++;
                                  if (res['stock_qty']! <=
                                      res['refill_threshold']!) {
                                    await NotificationService.instance
                                        .showLowStockAlert(
                                      id: id,
                                      medicineName: m['name'].toString(),
                                      remaining: res['stock_qty']!,
                                    );
                                  }
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          '${m['name']} taken (${res['stock_qty']} left)'),
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 9),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.primaryDark
                                        : AppColors.primary,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.check_rounded,
                                        size: 16,
                                        color: isDark
                                            ? const Color(0xFF042F2E)
                                            : Colors.white,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        isBn ? 'খেয়েছি' : 'Mark Taken',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                          color: isDark
                                              ? const Color(0xFF042F2E)
                                              : Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              PressableScale(
                                onTap: () async {
                                  await AppDatabase.instance
                                      .refillMedicine(id, 10);
                                  ref
                                      .read(dataRefreshTickProvider.notifier)
                                      .state++;
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 9),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.inputFillDark
                                        : AppColors.inputFillLight,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Text(
                                    '+10 Refill',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove',
                                onPressed: () async {
                                  await AppDatabase.instance.deleteMedicine(id);
                                  ref
                                      .read(dataRefreshTickProvider.notifier)
                                      .state++;
                                },
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.danger,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}

class _AddMedicationSheet extends ConsumerStatefulWidget {
  const _AddMedicationSheet();

  @override
  ConsumerState<_AddMedicationSheet> createState() => _AddMedicationSheetState();
}

class _AddMedicationSheetState extends ConsumerState<_AddMedicationSheet> {
  final _nameCtrl = TextEditingController();
  final _dosageCtrl = TextEditingController(text: '1');
  String _formType = 'Tablet';
  String _mealTiming = 'After Meal';
  int _stockQty = 20;
  int _refillAlert = 5;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 9, minute: 0);

  @override
  void dispose() {
    _nameCtrl.dispose();
    _dosageCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter medicine name')),
      );
      return;
    }
    HapticFeedback.mediumImpact();
    final profileId = ref.read(appSettingsProvider).activeProfileId;
    final doseText = '${_dosageCtrl.text.trim()} $_formType';
    final timeStr =
        '${_reminderTime.hour.toString().padLeft(2, '0')}:${_reminderTime.minute.toString().padLeft(2, '0')}';

    await AppDatabase.instance.insertMedicine({
      'profile_id': profileId,
      'name': name,
      'dosage': doseText,
      'times_json': '["$timeStr"]',
      'stock_qty': _stockQty,
      'refill_threshold': _refillAlert,
      'instructions': _mealTiming,
    });
    ref.read(dataRefreshTickProvider.notifier).state++;
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$name added ✓')),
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
              'Add Medication',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Medicine Name',
              controller: _nameCtrl,
              hintText: 'e.g. Napa Extend 665mg',
              prefixIcon: Icons.medication_rounded,
            ),
            const SizedBox(height: 14),
            Text(
              'Form Type',
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['Tablet', 'Capsule', 'Syrup', 'Drops', 'Injection']
                  .map((type) {
                final active = _formType == type;
                return PressableScale(
                  onTap: () => setState(() => _formType = type),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: active
                          ? (isDark ? AppColors.primaryDark : AppColors.primary)
                          : (isDark
                              ? AppColors.inputFillDark
                              : AppColors.inputFillLight),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      type,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: active
                            ? (isDark ? const Color(0xFF042F2E) : Colors.white)
                            : null,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Dosage Amount',
              controller: _dosageCtrl,
              hintText: '1 or 5ml',
            ),
            const SizedBox(height: 14),

            // Visual Steppers for Stock Qty & Refill Alert
            Row(
              children: [
                Expanded(
                  child: _stepperCard(
                    label: 'Stock Qty',
                    value: _stockQty,
                    onDec: () => setState(
                        () => _stockQty = (_stockQty - 1).clamp(1, 500)),
                    onInc: () => setState(
                        () => _stockQty = (_stockQty + 1).clamp(1, 500)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _stepperCard(
                    label: 'Refill Alert',
                    value: _refillAlert,
                    onDec: () => setState(
                        () => _refillAlert = (_refillAlert - 1).clamp(1, 100)),
                    onInc: () => setState(
                        () => _refillAlert = (_refillAlert + 1).clamp(1, 100)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Meal Timing',
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  ['Before Meal', 'After Meal', 'Empty Stomach', 'Bedtime']
                      .map((timing) {
                final active = _mealTiming == timing;
                return PressableScale(
                  onTap: () => setState(() => _mealTiming = timing),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: active
                          ? (isDark ? AppColors.primaryDark : AppColors.primary)
                          : (isDark
                              ? AppColors.inputFillDark
                              : AppColors.inputFillLight),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      timing,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: active
                            ? (isDark ? const Color(0xFF042F2E) : Colors.white)
                            : null,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            PressableScale(
              onTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: _reminderTime,
                );
                if (picked != null && mounted) {
                  setState(() => _reminderTime = picked);
                }
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.inputFillDark
                      : AppColors.inputFillLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.alarm_rounded,
                            size: 20, color: AppColors.primary),
                        SizedBox(width: 8),
                        Text(
                          'Reminder Time',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    Text(
                      _reminderTime.format(context),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
                  child: Text(
                    'Save Medication',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: isDark ? const Color(0xFF042F2E) : Colors.white,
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

  Widget _stepperCard({
    required String label,
    required int value,
    required VoidCallback onDec,
    required VoidCallback onInc,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            label,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: isDark ? AppColors.inputFillDark : AppColors.inputFillLight,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onDec,
                icon: const Icon(Icons.remove_circle_outline_rounded),
              ),
              Text(
                '$value',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onInc,
                icon: const Icon(Icons.add_circle_outline_rounded),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _VitalsHubTab extends ConsumerWidget {
  const _VitalsHubTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bpAsync = ref.watch(bpLogsProvider);
    final sugarAsync = ref.watch(sugarLogsProvider);
    final settings = ref.watch(appSettingsProvider);
    final isBn = settings.isBengali;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 136),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppColors.softCardShadow(isDark),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isBn ? 'লাইভ পালস ট্রেস (ডিসপ্লে)' : 'Vitals Monitor Trace',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.danger),
                ),
                LiveEcgBanner(reduceAnimations: settings.reduceAnimations),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Clinical Vitals Quick Tools
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                icon: const Icon(Icons.thermostat_rounded,
                    size: 16, color: AppColors.danger),
                label: const Text('Fever & Safe Dose',
                    style: TextStyle(fontSize: 12)),
                onPressed: () => openFeverTrackerSheet(context),
              ),
              FilledButton.tonalIcon(
                icon: const Icon(Icons.air_rounded,
                    size: 16, color: AppColors.info),
                label:
                    const Text('Inhaler Puff', style: TextStyle(fontSize: 12)),
                onPressed: () => openInhalerSheet(context),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.monitor_heart_rounded,
                    size: 16, color: AppColors.danger),
                label: const Text('15s Pulse / HRV',
                    style: TextStyle(fontSize: 12)),
                onPressed: () => openPulseCheckSheet(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DisclaimerBanner(isBengali: isBn),
          const SizedBox(height: 16),

          // Blood Pressure Gauge & Chart
          bpAsync.when(
            data: (bps) {
              final latest = bps.isNotEmpty ? bps.first : null;
              final sys = (latest?['value_primary'] as num?)?.toDouble() ?? 120.0;
              final dia =
                  (latest?['value_secondary'] as num?)?.toDouble() ?? 80.0;
              final eval = MedicalRanges.evaluateBp(sys, dia);

              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.cardDark : Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: AppColors.softCardShadow(isDark),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isBn
                              ? 'রক্তচাপ (Blood Pressure)'
                              : 'Blood Pressure (AHA)',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text('${bps.length} logs'),
                      ],
                    ),
                    const SizedBox(height: 10),
                    GaugeMeter(
                      normalizedValue: eval.normalizedScore,
                      primaryReading: '${sys.round()}/${dia.round()}',
                      statusLabel: isBn ? eval.labelBn : eval.labelEn,
                      statusColor: eval.color,
                    ),
                    const SizedBox(height: 16),
                    if (bps.length >= 2)
                      SizedBox(
                        height: 200,
                        child: LineChart(
                          LineChartData(
                            lineTouchData: const LineTouchData(enabled: true),
                            gridData: const FlGridData(show: true),
                            titlesData: const FlTitlesData(
                              topTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                              rightTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                              bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                            ),
                            borderData: FlBorderData(show: false),
                            lineBarsData: [
                              LineChartBarData(
                                isCurved: true,
                                color: AppColors.danger,
                                barWidth: 3,
                                spots: bps.reversed
                                    .toList()
                                    .asMap()
                                    .entries
                                    .map((e) => FlSpot(
                                          e.key.toDouble(),
                                          (e.value['value_primary'] as num)
                                              .toDouble(),
                                        ))
                                    .toList(),
                              ),
                              LineChartBarData(
                                isCurved: true,
                                color: AppColors.info,
                                barWidth: 3,
                                spots: bps.reversed
                                    .toList()
                                    .asMap()
                                    .entries
                                    .map((e) => FlSpot(
                                          e.key.toDouble(),
                                          (e.value['value_secondary'] as num?)
                                                  ?.toDouble() ??
                                              80,
                                        ))
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('BP Error: $e'),
          ),
          const SizedBox(height: 16),

          // Blood Sugar Gauge & Chart
          sugarAsync.when(
            data: (sugars) {
              final latest = sugars.isNotEmpty ? sugars.first : null;
              final val = (latest?['value_primary'] as num?)?.toDouble() ?? 5.4;
              final isFasting =
                  (latest?['context_tag']?.toString() ?? 'fasting') == 'fasting';
              final eval =
                  MedicalRanges.evaluateSugarMmol(val, isFasting: isFasting);

              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.cardDark : Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: AppColors.softCardShadow(isDark),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isBn
                              ? 'রক্তের সুগার (mmol/L)'
                              : 'Blood Sugar (mmol/L)',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text('${sugars.length} logs'),
                      ],
                    ),
                    const SizedBox(height: 10),
                    GaugeMeter(
                      normalizedValue: eval.normalizedScore,
                      primaryReading: '${val.toStringAsFixed(1)} mmol/L',
                      statusLabel: isBn ? eval.labelBn : eval.labelEn,
                      statusColor: eval.color,
                    ),
                    const SizedBox(height: 12),
                    if (sugars.length >= 2)
                      SizedBox(
                        height: 180,
                        child: LineChart(
                          LineChartData(
                            gridData: const FlGridData(show: true),
                            titlesData: const FlTitlesData(
                              topTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                              rightTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                              bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                            ),
                            borderData: FlBorderData(show: false),
                            lineBarsData: [
                              LineChartBarData(
                                isCurved: true,
                                color: AppColors.warning,
                                barWidth: 3,
                                spots: sugars.reversed
                                    .toList()
                                    .asMap()
                                    .entries
                                    .map((e) => FlSpot(
                                          e.key.toDouble(),
                                          (e.value['value_primary'] as num)
                                              .toDouble(),
                                        ))
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Sugar Error: $e'),
          ),
        ],
      ),
    );
  }
}
