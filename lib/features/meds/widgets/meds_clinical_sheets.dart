import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/pdf_report_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/disclaimer_banner.dart';
import '../../../core/widgets/pressable_scale.dart';

/// 1. Home Medicine Box & Expiry Tracker
void openMedicineBoxSheet(BuildContext context) {
  AppSheet.show<void>(
    context,
    title: 'Home Medicine Box',
    subtitle: 'Track household first-aid & expiry dates',
    icon: Icons.medical_services_rounded,
    iconColor: AppColors.primary,
    bodyBuilder: (_) => const _MedicineBoxBody(),
  );
}

class _MedicineBoxBody extends ConsumerStatefulWidget {
  const _MedicineBoxBody();

  @override
  ConsumerState<_MedicineBoxBody> createState() => _MedicineBoxBodyState();
}

class _MedicineBoxBodyState extends ConsumerState<_MedicineBoxBody> {
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '10');
  DateTime _expiry = DateTime.now().add(const Duration(days: 180));

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final boxAsync = ref.watch(medicineBoxProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTextField(
          label: 'Medicine / First Aid Item',
          controller: _nameCtrl,
          hintText: 'e.g. Napa 500mg, ORS, Antiseptic',
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                label: 'Qty',
                controller: _qtyCtrl,
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: PressableScale(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _expiry,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null) setState(() => _expiry = picked);
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.inputFillDark
                        : const Color(0xFFF2F6F5),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.event_rounded, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Exp: ${_expiry.toIso8601String().substring(0, 10)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: FilledButton.icon(
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add to Medicine Box'),
            onPressed: () async {
              final name = _nameCtrl.text.trim();
              if (name.isEmpty) return;
              final pid = ref.read(appSettingsProvider).activeProfileId;
              await AppDatabase.instance.insertMedicineBoxItem({
                'profile_id': pid,
                'name': name,
                'category': 'First Aid',
                'qty': int.tryParse(_qtyCtrl.text) ?? 1,
                'expiry_date': _expiry.toIso8601String().substring(0, 10),
                'note': '',
              });
              _nameCtrl.clear();
              ref.read(dataRefreshTickProvider.notifier).state++;
              if (context.mounted) {
                AppToast.show(context, 'Added $name to Medicine Box ✓');
              }
            },
          ),
        ),
        const SizedBox(height: 16),
        boxAsync.when(
          data: (items) {
            if (items.isEmpty) {
              return const Text('Your household medicine box is empty.');
            }
            return Column(
              children: items.map((item) {
                final exp =
                    DateTime.tryParse(item['expiry_date'].toString()) ??
                        DateTime.now();
                final daysLeft = exp.difference(DateTime.now()).inDays;
                final (badge, col) = daysLeft < 0
                    ? ('Expired', AppColors.danger)
                    : (daysLeft <= 15
                        ? ('Expiring in ${daysLeft}d', AppColors.warning)
                        : ('Safe (${daysLeft}d)', AppColors.success));
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.inputFillDark : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppColors.softCardShadow(isDark),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item['name']} (Qty: ${item['qty']})',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 13.5),
                            ),
                            const SizedBox(height: 3),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: col.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$badge • ${item['expiry_date']}',
                                style: TextStyle(
                                  color: col,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: AppColors.danger, size: 18),
                        onPressed: () async {
                          await AppDatabase.instance
                              .deleteMedicineBoxItem(item['id'] as int);
                          ref.read(dataRefreshTickProvider.notifier).state++;
                        },
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('$e'),
        ),
      ],
    );
  }
}

/// 2. Offline Medicine & Food Interaction Checker (25+ verified interactions)
void openInteractionCheckerSheet(BuildContext context) {
  AppSheet.show<void>(
    context,
    title: 'Interaction Checker',
    subtitle: '25+ offline drug-food & drug-drug safety notes',
    icon: Icons.warning_amber_rounded,
    iconColor: AppColors.warning,
    bodyBuilder: (_) => const _InteractionCheckerBody(),
  );
}

class _InteractionCheckerBody extends StatefulWidget {
  const _InteractionCheckerBody();

  @override
  State<_InteractionCheckerBody> createState() =>
      _InteractionCheckerBodyState();
}

class _InteractionCheckerBodyState extends State<_InteractionCheckerBody> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  static const _interactions = <Map<String, String>>[
    {'pair': 'Iron + Calcium / Milk / Tea / Coffee', 'risk': 'Moderate', 'note': 'Calcium and tannins block iron absorption. Space iron 2 hours apart from dairy, tea, or coffee.'},
    {'pair': 'Antibiotics (Tetracycline / Doxycycline) + Dairy', 'risk': 'High', 'note': 'Milk, yogurt, and calcium supplements bind the antibiotic and prevent absorption.'},
    {'pair': 'Ciprofloxacin + Dairy / Antacids / Iron', 'risk': 'High', 'note': 'Take 2 hours before or 6 hours after milk, antacids, zinc, or iron.'},
    {'pair': 'NSAIDs (Ibuprofen / Naproxen / Diclofenac) + Empty Stomach', 'risk': 'Moderate', 'note': 'Increases stomach ulcer/gastritis risk. Take with food or milk.'},
    {'pair': 'Paracetamol / Acetaminophen + Double-Dosing', 'risk': 'High', 'note': 'Check cold/flu combos so total daily paracetamol stays below 3000-4000mg to protect the liver.'},
    {'pair': 'Paracetamol + Alcohol', 'risk': 'High', 'note': 'Increases risk of severe liver toxicity.'},
    {'pair': 'Metformin + Alcohol', 'risk': 'High', 'note': 'Raises risk of lactic acidosis and sudden low blood sugar.'},
    {'pair': 'Warfarin + Sudden Vitamin K (Spinach/Kale)', 'risk': 'High', 'note': 'Keep leafy green intake consistent rather than sudden spikes, which reduce warfarin effect.'},
    {'pair': 'ACE Inhibitors (Enalapril/Ramipril) + High Potassium', 'risk': 'Moderate', 'note': 'Excess potassium supplements or salt substitutes can cause dangerous hyperkalemia.'},
    {'pair': 'Amlodipine / Statins + Grapefruit', 'risk': 'Moderate', 'note': 'Grapefruit juice raises blood levels of some statins and calcium channel blockers.'},
    {'pair': 'Levothyroxine + Coffee / Calcium / Iron', 'risk': 'High', 'note': 'Take levothyroxine on an empty stomach 30–60 mins before breakfast/coffee; space iron/calcium by 4 hours.'},
    {'pair': 'Aspirin + Ibuprofen / Naproxen', 'risk': 'Moderate', 'note': 'Taking both increases GI bleeding risk and can blunt cardioprotective aspirin.'},
    {'pair': 'Azithromycin + Antacids (Aluminum/Magnesium)', 'risk': 'Moderate', 'note': 'Antacids lower peak antibiotic absorption; separate by 2 hours.'},
    {'pair': 'Metronidazole + Alcohol', 'risk': 'High', 'note': 'Causes severe flushing, nausea, vomiting, and rapid heartbeat.'},
    {'pair': 'Spironolactone + Potassium / Salt Substitutes', 'risk': 'High', 'note': 'Can cause dangerously high blood potassium.'},
    {'pair': 'Beta-Blockers + Excess Caffeine', 'risk': 'Low', 'note': 'Large caffeine doses can raise BP/heart rate and counter beta-blocker calming effect.'},
    {'pair': 'Insulin / Sulfonylureas + Skipping Meals', 'risk': 'High', 'note': 'High risk of sudden hypoglycemia (low blood sugar).'},
    {'pair': 'Omeprazole / PPI + Clopidogrel', 'risk': 'High', 'note': 'Omeprazole can reduce clopidogrel activation; ask doctor about pantoprazole.'},
    {'pair': 'NSAIDs + Suspected Dengue Fever', 'risk': 'High', 'note': 'Avoid Ibuprofen/Aspirin/Diclofenac in suspected dengue due to bleeding risk.'},
    {'pair': 'Fluconazole + Certain Statins (Simvastatin)', 'risk': 'High', 'note': 'Raises statin muscle-toxicity risk.'},
    {'pair': 'Antihistamines (Cetirizine/Chlorpheniramine) + Alcohol', 'risk': 'Moderate', 'note': 'Worsens drowsiness and impairs driving/focus.'},
    {'pair': 'Prednisolone / Steroids + Empty Stomach', 'risk': 'Moderate', 'note': 'Take after breakfast to reduce stomach irritation and sleep disruption.'},
    {'pair': 'Vitamin D + Fat-Free Meal', 'risk': 'Low', 'note': 'Vitamin D is fat-soluble — absorbs much better with a meal containing healthy fats.'},
    {'pair': 'Diuretics (Furosemide) + Evening Dose', 'risk': 'Low', 'note': 'Take in the morning/early afternoon to avoid nighttime sleep interruption.'},
    {'pair': 'Sildenafil / Nitrates (Nitroglycerin)', 'risk': 'High', 'note': 'Dangerous combination that can cause life-threatening blood pressure drop.'},
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = _interactions.where((i) {
      if (_query.isEmpty) return true;
      return i['pair']!.toLowerCase().contains(_query) ||
          i['note']!.toLowerCase().contains(_query);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const DisclaimerBanner(),
        const SizedBox(height: 10),
        AppTextField(
          label: 'Search Medicine or Food',
          controller: _searchCtrl,
          hintText: 'e.g. Iron, Milk, Paracetamol, Dengue...',
          prefixIcon: Icons.search_rounded,
          onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
        ),
        const SizedBox(height: 12),
        ...filtered.map((item) {
          final risk = item['risk']!;
          final col = risk == 'High'
              ? AppColors.danger
              : (risk == 'Moderate' ? AppColors.warning : AppColors.info);
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? AppColors.inputFillDark : Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: AppColors.softCardShadow(isDark),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item['pair']!,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 13.5),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: col.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        risk,
                        style: TextStyle(
                          color: col,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(item['note']!,
                    style: const TextStyle(fontSize: 12.5, height: 1.35)),
              ],
            ),
          );
        }),
      ],
    );
  }
}

/// 3. Doctor Appointments, Questions & Vaccination Tracker
void openAppointmentsVaccinesSheet(BuildContext context) {
  AppSheet.show<void>(
    context,
    title: 'Doctor Visits & Vaccines',
    subtitle: 'Manage appointments, questions & immunization',
    icon: Icons.event_note_rounded,
    iconColor: AppColors.info,
    bodyBuilder: (_) => const _AppointmentsVaccinesBody(),
  );
}

class _AppointmentsVaccinesBody extends ConsumerStatefulWidget {
  const _AppointmentsVaccinesBody();

  @override
  ConsumerState<_AppointmentsVaccinesBody> createState() =>
      _AppointmentsVaccinesBodyState();
}

class _AppointmentsVaccinesBodyState
    extends ConsumerState<_AppointmentsVaccinesBody> {
  final ValueNotifier<int> _tabVN = ValueNotifier(0);
  final _docCtrl = TextEditingController();
  final _specCtrl = TextEditingController();
  final _qCtrl = TextEditingController();
  final _vaxCtrl = TextEditingController();
  DateTime _visitDate = DateTime.now().add(const Duration(days: 3));

  @override
  void dispose() {
    _tabVN.dispose();
    _docCtrl.dispose();
    _specCtrl.dispose();
    _qCtrl.dispose();
    _vaxCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final apptsAsync = ref.watch(appointmentsProvider);
    final vaxAsync = ref.watch(vaccinationsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ValueListenableBuilder<int>(
      valueListenable: _tabVN,
      builder: (context, tab, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Appointments'),
                  selected: tab == 0,
                  onSelected: (_) => _tabVN.value = 0,
                ),
                ChoiceChip(
                  label: const Text('Vaccinations'),
                  selected: tab == 1,
                  onSelected: (_) => _tabVN.value = 1,
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                  label: const Text('Doctor PDF'),
                  onPressed: () async {
                    final pid = ref.read(appSettingsProvider).activeProfileId;
                    await PdfReportService.generateAndPreviewDoctorReport(pid);
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (tab == 0) ...[
              AppTextField(
                label: 'Doctor Name',
                controller: _docCtrl,
                hintText: 'e.g. Dr. Rahman (Cardiology)',
              ),
              const SizedBox(height: 8),
              AppTextField(
                label: 'Questions to Ask My Doctor',
                controller: _qCtrl,
                hintText: 'e.g. Adjust BP dose? Fasting lab needed?',
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.calendar_today_rounded, size: 16),
                      label: Text(_visitDate.toIso8601String().substring(0, 10)),
                      onPressed: () async {
                        final p = await showDatePicker(
                          context: context,
                          initialDate: _visitDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2030),
                        );
                        if (p != null) setState(() => _visitDate = p);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        if (_docCtrl.text.trim().isEmpty) return;
                        final pid =
                            ref.read(appSettingsProvider).activeProfileId;
                        final qs = _qCtrl.text
                            .trim()
                            .split('?')
                            .where((s) => s.trim().isNotEmpty)
                            .toList();
                        await AppDatabase.instance.insertAppointment({
                          'profile_id': pid,
                          'doctor_name': _docCtrl.text.trim(),
                          'specialty': _specCtrl.text.trim(),
                          'hospital': '',
                          'visit_at': _visitDate.toIso8601String().substring(0, 10),
                          'questions_json': jsonEncode(qs),
                          'is_completed': 0,
                        });
                        _docCtrl.clear();
                        _qCtrl.clear();
                        ref.read(dataRefreshTickProvider.notifier).state++;
                        if (context.mounted) {
                          AppToast.show(context, 'Appointment saved ✓');
                        }
                      },
                      child: const Text('Add Visit'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              apptsAsync.when(
                data: (list) {
                  if (list.isEmpty) {
                    return const Text('No upcoming appointments.');
                  }
                  return Column(
                    children: list.map((a) {
                      final qs = (jsonDecode(a['questions_json'].toString())
                              as List?) ??
                          [];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.inputFillDark : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: AppColors.softCardShadow(isDark),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${a['doctor_name']} • ${a['visit_at']}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800),
                                  ),
                                  if (qs.isNotEmpty)
                                    Text('Questions: ${qs.join('? ')}?',
                                        style: const TextStyle(fontSize: 12)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded,
                                  color: AppColors.danger, size: 18),
                              onPressed: () async {
                                await AppDatabase.instance
                                    .deleteAppointment(a['id'] as int);
                                ref
                                    .read(dataRefreshTickProvider.notifier)
                                    .state++;
                              },
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('$e'),
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      label: 'Vaccine Name',
                      controller: _vaxCtrl,
                      hintText: 'e.g. Hepatitis B, Tetanus, Flu',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(top: 22),
                    child: FilledButton(
                      onPressed: () async {
                        if (_vaxCtrl.text.trim().isEmpty) return;
                        final pid =
                            ref.read(appSettingsProvider).activeProfileId;
                        await AppDatabase.instance.insertVaccination({
                          'profile_id': pid,
                          'vaccine_name': _vaxCtrl.text.trim(),
                          'dose_label': 'Dose 1',
                          'status': 'Due',
                          'due_date':
                              DateTime.now().toIso8601String().substring(0, 10),
                          'completed_date': '',
                        });
                        _vaxCtrl.clear();
                        ref.read(dataRefreshTickProvider.notifier).state++;
                      },
                      child: const Text('Add'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              vaxAsync.when(
                data: (list) {
                  if (list.isEmpty) {
                    return const Text('No vaccines logged yet.');
                  }
                  return Column(
                    children: list.map((v) {
                      final status = v['status'].toString();
                      final isDone = status == 'Completed';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.inputFillDark : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: AppColors.softCardShadow(isDark),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(v['vaccine_name'].toString(),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800)),
                                  Text(
                                    isDone
                                        ? 'Completed: ${v['completed_date']}'
                                        : 'Status: $status',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDone
                                          ? AppColors.success
                                          : AppColors.warning,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () async {
                                final next = isDone ? 'Due' : 'Completed';
                                final date = isDone
                                    ? ''
                                    : DateTime.now()
                                        .toIso8601String()
                                        .substring(0, 10);
                                await AppDatabase.instance
                                    .updateVaccinationStatus(
                                        v['id'] as int, next, date);
                                ref
                                    .read(dataRefreshTickProvider.notifier)
                                    .state++;
                              },
                              child: Text(isDone ? 'Undo' : 'Mark Done'),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('$e'),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// 4. Monthly Medical Expense Tracker
void openExpensesSheet(BuildContext context) {
  AppSheet.show<void>(
    context,
    title: 'Medical Expense Tracker',
    subtitle: 'Track monthly medicines, labs & doctor visits',
    icon: Icons.receipt_long_rounded,
    iconColor: AppColors.primary,
    bodyBuilder: (_) => const _ExpensesBody(),
  );
}

class _ExpensesBody extends ConsumerStatefulWidget {
  const _ExpensesBody();

  @override
  ConsumerState<_ExpensesBody> createState() => _ExpensesBodyState();
}

class _ExpensesBodyState extends ConsumerState<_ExpensesBody> {
  final _amtCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _cat = 'Medicines';

  static const _cats = [
    'Medicines',
    'Lab Tests',
    'Doctor Visit',
    'Hospital',
    'Wellness',
  ];

  @override
  void dispose() {
    _amtCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final cur = settings.currencySymbol;
    final expAsync = ref.watch(expensesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _cats.map((c) {
            return ChoiceChip(
              label: Text(c, style: const TextStyle(fontSize: 12)),
              selected: _cat == c,
              onSelected: (_) => setState(() => _cat = c),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                label: 'Amount ($cur)',
                controller: _amtCtrl,
                keyboardType: TextInputType.number,
                hintText: '500',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: AppTextField(
                label: 'Note',
                controller: _descCtrl,
                hintText: 'e.g. CBC Test',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: FilledButton.icon(
            icon: const Icon(Icons.add_rounded),
            label: const Text('Log Expense'),
            onPressed: () async {
              final amt = double.tryParse(_amtCtrl.text.trim()) ?? 0;
              if (amt <= 0) return;
              HapticFeedback.selectionClick();
              await AppDatabase.instance.insertExpense({
                'profile_id': settings.activeProfileId,
                'category': _cat,
                'amount': amt,
                'description': _descCtrl.text.trim(),
                'date': DateTime.now().toIso8601String().substring(0, 10),
              });
              _amtCtrl.clear();
              _descCtrl.clear();
              ref.read(dataRefreshTickProvider.notifier).state++;
            },
          ),
        ),
        const SizedBox(height: 16),
        expAsync.when(
          data: (list) {
            final total = list.fold<double>(
                0, (s, e) => s + ((e['amount'] as num?)?.toDouble() ?? 0));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Logged: $cur${total.toStringAsFixed(0)}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 8),
                ...list.take(12).map((e) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.inputFillDark : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppColors.softCardShadow(isDark),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${e['category']} • $cur${e['amount']}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800)),
                              Text('${e['description']} (${e['date']})',
                                  style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: AppColors.danger, size: 18),
                          onPressed: () async {
                            await AppDatabase.instance
                                .deleteExpense(e['id'] as int);
                            ref.read(dataRefreshTickProvider.notifier).state++;
                          },
                        ),
                      ],
                    ),
                  );
                }),
              ],
            );
          },
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('$e'),
        ),
      ],
    );
  }
}
