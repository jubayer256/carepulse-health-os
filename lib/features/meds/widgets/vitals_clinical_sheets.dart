import 'dart:async';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/premium_animations.dart';

/// 1. Fever & Safe Paracetamol Gap Tracker
void openFeverTrackerSheet(BuildContext context) {
  AppSheet.show<void>(
    context,
    title: 'Fever & Safe Dose Gap',
    subtitle: 'Log temperature & 4-6h paracetamol countdown',
    icon: Icons.thermostat_rounded,
    iconColor: AppColors.danger,
    bodyBuilder: (_) => const _FeverTrackerBody(),
  );
}

class _FeverTrackerBody extends ConsumerStatefulWidget {
  const _FeverTrackerBody();

  @override
  ConsumerState<_FeverTrackerBody> createState() => _FeverTrackerBodyState();
}

class _FeverTrackerBodyState extends ConsumerState<_FeverTrackerBody> {
  final _tempCtrl = TextEditingController();
  Timer? _tickTimer;
  final ValueNotifier<int> _tickVN = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _tickTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) _tickVN.value++;
    });
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _tickVN.dispose();
    _tempCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final feverAsync = ref.watch(feverLogsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Safe Paracetamol 4-6h Dose Gap Timer
        ValueListenableBuilder<int>(
          valueListenable: _tickVN,
          builder: (context, _, __) {
            final lastIso = settings.lastFeverDoseIso;
            final lastDt =
                lastIso.isNotEmpty ? DateTime.tryParse(lastIso) : null;
            final elapsedMins =
                lastDt != null ? DateTime.now().difference(lastDt).inMinutes : 999;
            final safeGapMins = 240; // 4 hours minimum gap
            final remaining = (safeGapMins - elapsedMins).clamp(0, safeGapMins);
            final isSafe = remaining == 0;

            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: (isSafe ? AppColors.success : AppColors.warning)
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isSafe
                              ? 'Safe Dose Window Open (4h+)'
                              : 'Wait ${remaining ~/ 60}h ${remaining % 60}m before next dose',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: isSafe ? AppColors.success : AppColors.warning,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Standard adult paracetamol minimum gap: 4–6 hours (max 4g/day).',
                          style: TextStyle(fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () async {
                      await ref
                          .read(appSettingsProvider.notifier)
                          .logFeverDoseNow();
                      if (context.mounted) {
                        AppToast.show(context, 'Fever dose timer started ✓');
                      }
                    },
                    child: const Text('Log Dose'),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                label: 'Temperature (${settings.tempUnit})',
                controller: _tempCtrl,
                hintText: settings.tempUnit == '°C' ? '38.2' : '100.8',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
            ),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(top: 22),
              child: FilledButton(
                onPressed: () async {
                  final v = double.tryParse(_tempCtrl.text.trim());
                  if (v == null || v <= 0) return;
                  await AppDatabase.instance.insertVital({
                    'profile_id': settings.activeProfileId,
                    'type': 'temp',
                    'value_primary': v,
                    'value_secondary': 0,
                    'context_tag': settings.tempUnit,
                    'recorded_at': DateTime.now().toIso8601String(),
                    'note': '',
                  });
                  _tempCtrl.clear();
                  ref.read(dataRefreshTickProvider.notifier).state++;
                  if (context.mounted) {
                    AppToast.show(context, 'Temperature logged ✓');
                  }
                },
                child: const Text('Save'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        feverAsync.when(
          data: (logs) {
            if (logs.isEmpty) {
              return const Text('No temperature readings yet.');
            }
            final points = logs.take(10).toList().reversed.toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (points.length >= 2)
                  SizedBox(
                    height: 130,
                    child: LineChart(
                      LineChartData(
                        gridData: const FlGridData(show: false),
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: false),
                        lineBarsData: [
                          LineChartBarData(
                            spots: points.asMap().entries.map((e) {
                              return FlSpot(
                                e.key.toDouble(),
                                (e.value['value_primary'] as num).toDouble(),
                              );
                            }).toList(),
                            isCurved: true,
                            color: AppColors.danger,
                            barWidth: 3,
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                ...logs.take(6).map((l) {
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${l['value_primary']} ${l['context_tag']}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(l['recorded_at'].toString().substring(0, 16).replaceAll('T', ' ')),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded,
                          size: 18, color: AppColors.danger),
                      onPressed: () async {
                        await AppDatabase.instance.deleteVital(l['id'] as int);
                        ref.read(dataRefreshTickProvider.notifier).state++;
                      },
                    ),
                  );
                }),
              ],
            );
          },
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('$e'),
        ),
        if (isDark) const SizedBox.shrink(),
      ],
    );
  }
}

/// 2. Asthma / Inhaler Puff Counter
void openInhalerSheet(BuildContext context) {
  AppSheet.show<void>(
    context,
    title: 'Inhaler Puff Counter',
    subtitle: 'Track canister puffs & refill warning',
    icon: Icons.air_rounded,
    iconColor: AppColors.info,
    bodyBuilder: (_) => const _InhalerBody(),
  );
}

class _InhalerBody extends ConsumerWidget {
  const _InhalerBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final rem = settings.inhalerPuffsRemaining;
    final cap = settings.inhalerCapacity;
    final pct = cap > 0 ? (rem / cap).clamp(0.0, 1.0) : 0.0;
    final low = rem <= 20;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: (low ? AppColors.warning : AppColors.info)
                .withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              AnimatedCounterText(
                value: rem.toDouble(),
                suffix: ' / $cap puffs',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: low ? AppColors.warning : AppColors.info,
                ),
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: pct,
                minHeight: 10,
                borderRadius: BorderRadius.circular(6),
                color: low ? AppColors.warning : AppColors.info,
              ),
              if (low) ...[
                const SizedBox(height: 8),
                const Text(
                  'Low canister warning! Consider refilling your inhaler soon.',
                  style: TextStyle(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w700,
                      fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.info,
                  minimumSize: const Size(0, 48),
                ),
                icon: const Icon(Icons.air_rounded),
                label: const Text('Take 1 Puff'),
                onPressed: () async {
                  HapticFeedback.mediumImpact();
                  await ref
                      .read(appSettingsProvider.notifier)
                      .takeInhalerPuff();
                  if (context.mounted) {
                    AppToast.show(context, 'Puff logged ✓');
                  }
                },
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
              ),
              onPressed: () async {
                await ref
                    .read(appSettingsProvider.notifier)
                    .refillInhaler(capacity: 200);
                if (context.mounted) {
                  AppToast.show(context, 'Canister reset to 200 puffs ✓');
                }
              },
              child: const Text('New Canister'),
            ),
          ],
        ),
      ],
    );
  }
}

/// 3. Pulse / Heart Rate & HRV Stress Check (15s Tap-to-Pulse + Manual)
void openPulseCheckSheet(BuildContext context) {
  AppSheet.show<void>(
    context,
    title: 'Heart Rate & HRV Check',
    subtitle: '15-second tap-to-pulse rhythm counter or manual BPM',
    icon: Icons.monitor_heart_rounded,
    iconColor: AppColors.danger,
    bodyBuilder: (_) => const _PulseCheckBody(),
  );
}

class _PulseCheckBody extends ConsumerStatefulWidget {
  const _PulseCheckBody();

  @override
  ConsumerState<_PulseCheckBody> createState() => _PulseCheckBodyState();
}

class _PulseCheckBodyState extends ConsumerState<_PulseCheckBody> {
  final _bpmCtrl = TextEditingController();
  final List<DateTime> _taps = [];
  Timer? _timer;
  final ValueNotifier<int> _secsLeftVN = ValueNotifier(15);
  final ValueNotifier<bool> _runningVN = ValueNotifier(false);
  final ValueNotifier<int?> _calcBpmVN = ValueNotifier(null);

  @override
  void dispose() {
    _timer?.cancel();
    _bpmCtrl.dispose();
    _secsLeftVN.dispose();
    _runningVN.dispose();
    _calcBpmVN.dispose();
    super.dispose();
  }

  void _onTapBeat() {
    HapticFeedback.lightImpact();
    final now = DateTime.now();
    if (!_runningVN.value) {
      _taps.clear();
      _taps.add(now);
      _secsLeftVN.value = 15;
      _runningVN.value = true;
      _calcBpmVN.value = null;
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        if (_secsLeftVN.value <= 1) {
          t.cancel();
          _runningVN.value = false;
          _secsLeftVN.value = 0;
          final bpm = (_taps.length * 4).clamp(40, 200);
          _calcBpmVN.value = bpm;
          _bpmCtrl.text = '$bpm';
        } else {
          _secsLeftVN.value--;
        }
      });
    } else {
      _taps.add(now);
      if (_taps.length >= 2) {
        final spanSec =
            now.difference(_taps.first).inMilliseconds / 1000.0;
        if (spanSec > 1.5) {
          _calcBpmVN.value =
              (((_taps.length - 1) / spanSec) * 60).round().clamp(40, 200);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hrAsync = ref.watch(heartRateLogsProvider);
    final pid = ref.watch(appSettingsProvider).activeProfileId;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: _runningVN,
          builder: (context, running, _) {
            return ValueListenableBuilder<int>(
              valueListenable: _secsLeftVN,
              builder: (context, secs, _) {
                return ValueListenableBuilder<int?>(
                  valueListenable: _calcBpmVN,
                  builder: (context, bpm, _) {
                    return GestureDetector(
                      onTap: _onTapBeat,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.favorite_rounded,
                                size: 42, color: AppColors.danger),
                            const SizedBox(height: 8),
                            Text(
                              bpm != null
                                  ? '$bpm BPM'
                                  : (running
                                      ? 'Tap in rhythm with your pulse...'
                                      : 'Tap Here to Start 15s Pulse Check'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: AppColors.danger,
                              ),
                            ),
                            if (running)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text('${secs}s remaining • ${_taps.length} beats'),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                label: 'Heart Rate (BPM)',
                controller: _bpmCtrl,
                hintText: '72',
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(top: 22),
              child: FilledButton(
                onPressed: () async {
                  final bpm = double.tryParse(_bpmCtrl.text.trim());
                  if (bpm == null || bpm <= 0) return;
                  await AppDatabase.instance.insertVital({
                    'profile_id': pid,
                    'type': 'hr',
                    'value_primary': bpm,
                    'value_secondary': 0,
                    'context_tag': bpm < 60
                        ? 'Resting Low'
                        : (bpm <= 100 ? 'Normal' : 'Elevated'),
                    'recorded_at': DateTime.now().toIso8601String(),
                    'note': '',
                  });
                  _bpmCtrl.clear();
                  ref.read(dataRefreshTickProvider.notifier).state++;
                  if (context.mounted) {
                    AppToast.show(context, 'Heart rate saved ✓');
                  }
                },
                child: const Text('Save BPM'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        hrAsync.when(
          data: (logs) {
            if (logs.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Recent Heart Rate Logs',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                ...logs.take(5).map((l) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${(l['value_primary'] as num).round()} BPM (${l['context_tag']})',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(l['recorded_at']
                          .toString()
                          .substring(0, 16)
                          .replaceAll('T', ' ')),
                    )),
              ],
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (e, _) => Text('$e'),
        ),
      ],
    );
  }
}
