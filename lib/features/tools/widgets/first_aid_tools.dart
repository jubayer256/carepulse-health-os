import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/pressable_scale.dart';

/// 110 BPM Live CPR Rhythm Metronome Sheet
void openCprMetronomeSheet(BuildContext context) {
  AppSheet.show<void>(
    context,
    title: 'CPR Rhythm Metronome',
    subtitle: '110 BPM chest compression guide (30:2 cycle)',
    icon: Icons.favorite_rounded,
    iconColor: AppColors.danger,
    bodyBuilder: (_) => const _CprMetronomeBody(),
  );
}

class _CprMetronomeBody extends StatefulWidget {
  const _CprMetronomeBody();

  @override
  State<_CprMetronomeBody> createState() => _CprMetronomeBodyState();
}

class _CprMetronomeBodyState extends State<_CprMetronomeBody>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  final ValueNotifier<bool> _runningVN = ValueNotifier(false);
  final ValueNotifier<int> _countVN = ValueNotifier(0);
  final ValueNotifier<bool> _flashVN = ValueNotifier(false);
  late final AnimationController _pulseCtrl;

  // 110 BPM = 545 ms per beat
  static const _interval = Duration(milliseconds: 545);

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseCtrl.dispose();
    _runningVN.dispose();
    _countVN.dispose();
    _flashVN.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_runningVN.value) {
      _timer?.cancel();
      _runningVN.value = false;
      _flashVN.value = false;
      return;
    }
    _runningVN.value = true;
    _beat();
    _timer = Timer.periodic(_interval, (_) => _beat());
  }

  void _beat() {
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    _pulseCtrl.forward(from: 0.0).then((_) {
      if (mounted) _pulseCtrl.reverse();
    });
    _flashVN.value = !_flashVN.value;
    final next = _countVN.value + 1;
    _countVN.value = next > 30 ? 1 : next;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.danger.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Text(
            'Push hard & fast in the center of the chest (~5 cm deep). Give 30 compressions followed by 2 rescue breaths (or hands-only continuous compressions).',
            style: TextStyle(fontSize: 12.5, height: 1.35),
          ),
        ),
        const SizedBox(height: 20),
        ValueListenableBuilder<bool>(
          valueListenable: _runningVN,
          builder: (context, running, _) {
            return GestureDetector(
              onTap: _toggle,
              child: AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (context, _) {
                  final scale = 1.0 + (_pulseCtrl.value * 0.16);
                  return Transform.scale(
                    scale: scale,
                    child: Container(
                      width: 148,
                      height: 148,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.danger.withValues(
                          alpha: running ? 0.18 : 0.10,
                        ),
                        border: Border.all(
                          color: AppColors.danger,
                          width: running ? 4 : 2,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            running
                                ? Icons.favorite_rounded
                                : Icons.play_arrow_rounded,
                            size: 48,
                            color: AppColors.danger,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            running ? '110 BPM' : 'START CPR',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.danger,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
        const SizedBox(height: 18),
        ValueListenableBuilder<int>(
          valueListenable: _countVN,
          builder: (context, count, _) {
            final isBreathCue = count == 30;
            return Column(
              children: [
                Text(
                  isBreathCue
                      ? '30! Give 2 Rescue Breaths'
                      : 'Compression: $count / 30',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: isBreathCue ? AppColors.warning : AppColors.danger,
                  ),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: (count / 30.0).clamp(0.0, 1.0),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(6),
                  color: AppColors.danger,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        TextButton.icon(
          onPressed: () {
            _timer?.cancel();
            _runningVN.value = false;
            _countVN.value = 0;
          },
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Reset Counter'),
        ),
      ],
    );
  }
}

/// Blood Donation Manager + Interactive Compatibility Matrix
void openBloodDonationSheet(BuildContext context) {
  AppSheet.show<void>(
    context,
    title: 'Blood Donation Manager',
    subtitle: 'Track eligibility countdown & compatibility matrix',
    icon: Icons.bloodtype_rounded,
    iconColor: AppColors.danger,
    bodyBuilder: (_) => const _BloodDonationBody(),
  );
}

class _BloodDonationBody extends ConsumerStatefulWidget {
  const _BloodDonationBody();

  @override
  ConsumerState<_BloodDonationBody> createState() => _BloodDonationBodyState();
}

class _BloodDonationBodyState extends ConsumerState<_BloodDonationBody> {
  final ValueNotifier<String> _selectedGroupVN = ValueNotifier('O+');
  late final TextEditingController _centerCtrl;

  static const Map<String, List<String>> _canDonateTo = {
    'O-': ['All Groups (Universal Donor)'],
    'O+': ['O+', 'A+', 'B+', 'AB+'],
    'A-': ['A-', 'A+', 'AB-', 'AB+'],
    'A+': ['A+', 'AB+'],
    'B-': ['B-', 'B+', 'AB-', 'AB+'],
    'B+': ['B+', 'AB+'],
    'AB-': ['AB-', 'AB+'],
    'AB+': ['AB+'],
  };

  static const Map<String, List<String>> _canReceiveFrom = {
    'O-': ['O-'],
    'O+': ['O-', 'O+'],
    'A-': ['O-', 'A-'],
    'A+': ['O-', 'O+', 'A-', 'A+'],
    'B-': ['O-', 'B-'],
    'B+': ['O-', 'O+', 'B-', 'B+'],
    'AB-': ['O-', 'A-', 'B-', 'AB-'],
    'AB+': ['All Groups (Universal Recipient)'],
  };

  @override
  void initState() {
    super.initState();
    _centerCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _centerCtrl.dispose();
    _selectedGroupVN.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final donationsAsync = ref.watch(bloodDonationsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final groups = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        donationsAsync.when(
          data: (list) {
            final lastDate = list.isNotEmpty
                ? DateTime.tryParse(list.first['donated_at'].toString())
                : null;
            final daysSince = lastDate != null
                ? DateTime.now().difference(lastDate).inDays
                : 120;
            final targetDays = 90;
            final daysLeft = (targetDays - daysSince).clamp(0, targetDays);
            final progress = (daysSince / targetDays).clamp(0.0, 1.0);

            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 72,
                    height: 72,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 7,
                          backgroundColor:
                              AppColors.danger.withValues(alpha: 0.16),
                          color: daysLeft == 0
                              ? AppColors.success
                              : AppColors.danger,
                        ),
                        Text(
                          daysLeft == 0 ? 'Ready' : '${daysLeft}d',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: daysLeft == 0
                                ? AppColors.success
                                : AppColors.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          daysLeft == 0
                              ? 'Eligible to Donate Blood!'
                              : '$daysLeft days until next donation',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Total Logged Donations: ${list.length} (90-day standard interval)',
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
                ],
              ),
            );
          },
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('$e'),
        ),
        const SizedBox(height: 14),

        AppTextField(
          controller: _centerCtrl,
          label: 'Donation Center / Hospital',
          hintText: 'e.g. Dhaka Medical / Red Crescent',
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Log Donation Today'),
            onPressed: () async {
              final profileId = ref.read(appSettingsProvider).activeProfileId;
              await AppDatabase.instance.insertBloodDonation({
                'profile_id': profileId,
                'donated_at': DateTime.now().toIso8601String(),
                'center': _centerCtrl.text.trim().isEmpty
                    ? 'Blood Bank'
                    : _centerCtrl.text.trim(),
                'note': '',
              });
              _centerCtrl.clear();
              ref.read(dataRefreshTickProvider.notifier).state++;
              if (context.mounted) {
                AppToast.show(context, 'Blood donation logged! Thank you ♥');
              }
            },
          ),
        ),
        const SizedBox(height: 18),

        // Blood Group Compatibility Matrix
        const Text(
          'Blood Group Compatibility Matrix',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<String>(
          valueListenable: _selectedGroupVN,
          builder: (context, sel, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: groups.map((g) {
                    final active = g == sel;
                    return PressableScale(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _selectedGroupVN.value = g;
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.danger
                              : (isDark
                                  ? AppColors.inputFillDark
                                  : const Color(0xFFF2F6F5)),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          g,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: active ? Colors.white : null,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.inputFillDark : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppColors.softCardShadow(isDark),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Can Donate To: ${(_canDonateTo[sel] ?? []).join(', ')}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AppColors.success),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Can Receive From: ${(_canReceiveFrom[sel] ?? []).join(', ')}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AppColors.info),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
