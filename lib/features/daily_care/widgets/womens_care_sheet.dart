import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_toast.dart';

/// Modular Women's & Maternal Care Suite (Cycle Calendar + Pregnancy Care)
void openWomensCareSheet(BuildContext context) {
  AppSheet.show<void>(
    context,
    title: 'Women’s & Maternal Care',
    subtitle: 'Cycle calendar, fertile window & pregnancy care',
    icon: Icons.favorite_border_rounded,
    iconColor: const Color(0xFFE11D48),
    bodyBuilder: (_) => const _WomensCareBody(),
  );
}

class _WomensCareBody extends ConsumerStatefulWidget {
  const _WomensCareBody();

  @override
  ConsumerState<_WomensCareBody> createState() => _WomensCareBodyState();
}

class _WomensCareBodyState extends ConsumerState<_WomensCareBody> {
  final ValueNotifier<int> _tabVN = ValueNotifier(0);
  String _flow = 'Medium';
  final Set<String> _pmsTags = {};
  int _kicks = 0;

  // Contraction timer
  Timer? _cTimer;
  final ValueNotifier<bool> _cRunningVN = ValueNotifier(false);
  final ValueNotifier<int> _cSecsVN = ValueNotifier(0);

  static const _bagItems = [
    'ID & Hospital File / Reports',
    'Comfortable Gowns & Socks',
    'Newborn Clothes & Swaddle',
    'Sanitary Pads & Toiletries',
    'Phone Charger & Water Bottle',
    'Baby Diapers & Soft Wipes',
  ];

  @override
  void dispose() {
    _cTimer?.cancel();
    _tabVN.dispose();
    _cRunningVN.dispose();
    _cSecsVN.dispose();
    super.dispose();
  }

  void _toggleContraction() async {
    if (_cRunningVN.value) {
      _cTimer?.cancel();
      _cRunningVN.value = false;
      final dur = _cSecsVN.value;
      final pid = ref.read(appSettingsProvider).activeProfileId;
      await AppDatabase.instance.insertPregnancyLog({
        'profile_id': pid,
        'log_type': 'contraction',
        'value_int': 1,
        'duration_sec': dur,
        'recorded_at': DateTime.now().toIso8601String(),
        'note': '',
      });
      ref.read(dataRefreshTickProvider.notifier).state++;
      if (mounted) {
        AppToast.show(context, 'Contraction logged: ${dur}s ✓');
      }
      return;
    }
    _cSecsVN.value = 0;
    _cRunningVN.value = true;
    _cTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _cSecsVN.value++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final cycleAsync = ref.watch(cycleLogsProvider);
    final pregAsync = ref.watch(pregnancyLogsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const rose = Color(0xFFE11D48);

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
                  label: const Text('Cycle Calendar'),
                  selected: tab == 0,
                  onSelected: (_) => _tabVN.value = 0,
                ),
                ChoiceChip(
                  label: const Text('Pregnancy Care'),
                  selected: tab == 1,
                  onSelected: (_) => _tabVN.value = 1,
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (tab == 0) ...[
              cycleAsync.when(
                data: (logs) {
                  final lastPeriod = logs.isNotEmpty
                      ? DateTime.tryParse(logs.first['date'].toString())
                      : null;
                  final nextPeriod = lastPeriod?.add(const Duration(days: 28));
                  final fertileStart =
                      lastPeriod?.add(const Duration(days: 12));
                  final fertileEnd = lastPeriod?.add(const Duration(days: 16));

                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: rose.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nextPeriod != null
                              ? 'Estimated Next Period: ${nextPeriod.toIso8601String().substring(0, 10)}'
                              : 'Log a period day below to estimate next cycle',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: rose),
                        ),
                        if (fertileStart != null && fertileEnd != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Estimated Fertile Window: ${fertileStart.toIso8601String().substring(5, 10)} to ${fertileEnd.toIso8601String().substring(5, 10)} (28-day avg)',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ],
                    ),
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('$e'),
              ),
              const SizedBox(height: 14),
              const Text('Today Flow Intensity',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: ['Light', 'Medium', 'Heavy'].map((f) {
                  return ChoiceChip(
                    label: Text(f),
                    selected: _flow == f,
                    onSelected: (_) => setState(() => _flow = f),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              const Text('PMS / Symptom Tags',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: ['Cramps', 'Fatigue', 'Bloating', 'Headache', 'Mood']
                    .map((t) {
                  final sel = _pmsTags.contains(t);
                  return FilterChip(
                    label: Text(t, style: const TextStyle(fontSize: 12)),
                    selected: sel,
                    onSelected: (v) => setState(() {
                      if (v) {
                        _pmsTags.add(t);
                      } else {
                        _pmsTags.remove(t);
                      }
                    }),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: rose),
                  onPressed: () async {
                    final today =
                        DateTime.now().toIso8601String().substring(0, 10);
                    await AppDatabase.instance.upsertCycleLog(
                      settings.activeProfileId,
                      today,
                      {
                        'flow': _flow,
                        'symptoms_json': _pmsTags.join(','),
                        'note': '',
                      },
                    );
                    ref.read(dataRefreshTickProvider.notifier).state++;
                    if (context.mounted) {
                      AppToast.show(context, 'Cycle log saved for today ✓');
                    }
                  },
                  child: const Text('Log Period Day Today'),
                ),
              ),
            ] else ...[
              // Pregnancy Care Suite
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Pregnancy Care Mode',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('Current Week: ${settings.pregnancyWeek}'),
                value: settings.pregnancyModeEnabled,
                onChanged: (v) => ref
                    .read(appSettingsProvider.notifier)
                    .setPregnancyModeEnabled(v),
              ),
              Row(
                children: [
                  const Text('Week:',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  Expanded(
                    child: Slider(
                      value: settings.pregnancyWeek.toDouble(),
                      min: 1,
                      max: 42,
                      divisions: 41,
                      label: 'W${settings.pregnancyWeek}',
                      activeColor: rose,
                      onChanged: (v) => ref
                          .read(appSettingsProvider.notifier)
                          .setPregnancyWeek(v.round()),
                    ),
                  ),
                ],
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.inputFillDark : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: AppColors.softCardShadow(isDark),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Baby Kick Counter ($_kicks / 10)',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: rose),
                          icon: const Icon(Icons.touch_app_rounded, size: 18),
                          label: const Text('Count Kick'),
                          onPressed: () async {
                            HapticFeedback.lightImpact();
                            setState(() => _kicks++);
                            if (_kicks == 10) {
                              await AppDatabase.instance.insertPregnancyLog({
                                'profile_id': settings.activeProfileId,
                                'log_type': 'kick',
                                'value_int': 10,
                                'duration_sec': 0,
                                'recorded_at': DateTime.now().toIso8601String(),
                                'note': '10 kicks reached',
                              });
                              ref.read(dataRefreshTickProvider.notifier).state++;
                              if (context.mounted) {
                                AppToast.show(context, '10 kicks logged! ✓');
                              }
                            }
                          },
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () => setState(() => _kicks = 0),
                          child: const Text('Reset'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.inputFillDark : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: AppColors.softCardShadow(isDark),
                ),
                child: ValueListenableBuilder<bool>(
                  valueListenable: _cRunningVN,
                  builder: (context, running, _) {
                    return ValueListenableBuilder<int>(
                      valueListenable: _cSecsVN,
                      builder: (context, secs, _) {
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Contraction Timer',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w800)),
                                  Text(running
                                      ? 'Active: ${secs}s'
                                      : 'Tap Start when contraction begins'),
                                ],
                              ),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                  backgroundColor:
                                      running ? AppColors.danger : rose),
                              onPressed: _toggleContraction,
                              child: Text(running ? 'Stop & Save' : 'Start'),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              const Text('Hospital Bag Checklist',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              ..._bagItems.map((item) {
                final checked = settings.hospitalBagChecked.contains(item);
                return CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: checked,
                  title: Text(item, style: const TextStyle(fontSize: 13)),
                  onChanged: (_) => ref
                      .read(appSettingsProvider.notifier)
                      .toggleHospitalBagItem(item),
                );
              }),
              pregAsync.when(
                data: (logs) => logs.isEmpty
                    ? const SizedBox.shrink()
                    : Text(
                        'Saved Logs: ${logs.length}',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ],
          ],
        );
      },
    );
  }
}
