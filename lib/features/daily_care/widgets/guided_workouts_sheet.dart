import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/premium_animations.dart';

class _WorkoutRoutine {
  final String id;
  final String title;
  final String subtitle;
  final List<(String step, int secs)> steps;

  const _WorkoutRoutine({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.steps,
  });
}

const List<_WorkoutRoutine> _kRoutines = [
  _WorkoutRoutine(
    id: 'desk',
    title: '5-Min Desk & Neck Relief',
    subtitle: 'Gentle seated posture & shoulder release',
    steps: [
      ('Chin Tucks (Hold gently)', 45),
      ('Slow Shoulder Rolls', 45),
      ('Upper Trapezius Neck Tilt (Left)', 45),
      ('Upper Trapezius Neck Tilt (Right)', 45),
      ('Seated Chest Opener', 60),
      ('Wrist & Forearm Stretch', 60),
    ],
  ),
  _WorkoutRoutine(
    id: 'back',
    title: 'Lower Back Gentle Stretch',
    subtitle: 'Relieve lumbar tightness safely',
    steps: [
      ('Cat-Cow Gentle Flow', 60),
      ('Child’s Pose Deep Breath', 60),
      ('Knee-to-Chest Hug (Left)', 45),
      ('Knee-to-Chest Hug (Right)', 45),
      ('Pelvic Tilts (Slow)', 60),
    ],
  ),
  _WorkoutRoutine(
    id: 'morning',
    title: 'Morning Full-Body Mobility (7 min)',
    subtitle: 'Wake up joints & circulation',
    steps: [
      ('Deep Belly Breathing & Reach', 60),
      ('Arm Circles & Torso Twists', 60),
      ('Hip Circles & Marching', 90),
      ('Bodyweight Half Squats', 60),
      ('Calf Raises & Ankle Rolls', 90),
      ('Cool-Down Standing Stretch', 60),
    ],
  ),
  _WorkoutRoutine(
    id: 'senior',
    title: 'Senior Safe Joint Routine (6 min)',
    subtitle: 'Low-impact chair-supported mobility',
    steps: [
      ('Seated Ankle Pumps', 60),
      ('Seated Knee Extensions', 60),
      ('Gentle Shoulder Shrugs', 60),
      ('Supported Heel-Toe Raises', 90),
      ('Deep Breathing Relax', 90),
    ],
  ),
];

void openGuidedWorkoutsSheet(BuildContext context) {
  AppSheet.show<void>(
    context,
    title: 'Guided Stretches & Workouts',
    subtitle: 'Safe home mobility & custom HIIT / Plank timer',
    icon: Icons.fitness_center_rounded,
    iconColor: AppColors.success,
    bodyBuilder: (_) => const _GuidedWorkoutsBody(),
  );
}

class _GuidedWorkoutsBody extends StatefulWidget {
  const _GuidedWorkoutsBody();

  @override
  State<_GuidedWorkoutsBody> createState() => _GuidedWorkoutsBodyState();
}

class _GuidedWorkoutsBodyState extends State<_GuidedWorkoutsBody> {
  final ValueNotifier<int> _tabVN = ValueNotifier(0); // 0 = routines, 1 = hiit
  _WorkoutRoutine _active = _kRoutines.first;
  int _stepIdx = 0;
  Timer? _timer;
  final ValueNotifier<int> _secsLeftVN = ValueNotifier(45);
  final ValueNotifier<bool> _runningVN = ValueNotifier(false);

  // Custom HIIT / Plank timer
  int _workSecs = 30;
  int _restSecs = 15;
  int _rounds = 4;
  int _currentRound = 1;
  bool _isRestPhase = false;

  @override
  void dispose() {
    _timer?.cancel();
    _tabVN.dispose();
    _secsLeftVN.dispose();
    _runningVN.dispose();
    super.dispose();
  }

  void _selectRoutine(_WorkoutRoutine r) {
    _timer?.cancel();
    _runningVN.value = false;
    setState(() {
      _active = r;
      _stepIdx = 0;
    });
    _secsLeftVN.value = r.steps.first.$2;
  }

  void _toggleRoutineTimer() {
    HapticFeedback.selectionClick();
    if (_runningVN.value) {
      _timer?.cancel();
      _runningVN.value = false;
      return;
    }
    _runningVN.value = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secsLeftVN.value <= 1) {
        if (_tabVN.value == 0) {
          if (_stepIdx + 1 < _active.steps.length) {
            HapticFeedback.mediumImpact();
            setState(() => _stepIdx++);
            _secsLeftVN.value = _active.steps[_stepIdx].$2;
          } else {
            t.cancel();
            _runningVN.value = false;
            ConfettiBurstOverlay.show(context);
            AppToast.show(context, '${_active.title} completed! 🎉');
          }
        } else {
          // HIIT phase transition
          HapticFeedback.mediumImpact();
          if (!_isRestPhase) {
            if (_currentRound >= _rounds) {
              t.cancel();
              _runningVN.value = false;
              ConfettiBurstOverlay.show(context);
              AppToast.show(context, 'HIIT / Plank session complete! 🎉');
            } else {
              setState(() => _isRestPhase = true);
              _secsLeftVN.value = _restSecs;
            }
          } else {
            setState(() {
              _isRestPhase = false;
              _currentRound++;
            });
            _secsLeftVN.value = _workSecs;
          }
        }
      } else {
        _secsLeftVN.value--;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ValueListenableBuilder<int>(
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
                          label: const Text('Guided Stretches'),
                          selected: tab == 0,
                          onSelected: (_) {
                            _timer?.cancel();
                            _runningVN.value = false;
                            _tabVN.value = 0;
                            _secsLeftVN.value = _active.steps[_stepIdx].$2;
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Custom HIIT / Plank'),
                          selected: tab == 1,
                          onSelected: (_) {
                            _timer?.cancel();
                            _runningVN.value = false;
                            _tabVN.value = 1;
                            _currentRound = 1;
                            _isRestPhase = false;
                            _secsLeftVN.value = _workSecs;
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (tab == 0) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _kRoutines.map((r) {
                          return ChoiceChip(
                            label: Text(r.title,
                                style: const TextStyle(fontSize: 12)),
                            selected: r.id == _active.id,
                            onSelected: (_) => _selectRoutine(r),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.inputFillDark : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: AppColors.softCardShadow(isDark),
                        ),
                        child: ValueListenableBuilder<bool>(
                          valueListenable: _runningVN,
                          builder: (context, running, _) {
                            return ValueListenableBuilder<int>(
                              valueListenable: _secsLeftVN,
                              builder: (context, secs, _) {
                                final total = _active.steps[_stepIdx].$2;
                                final pct =
                                    total > 0 ? (secs / total).clamp(0.0, 1.0) : 0.0;
                                return Column(
                                  children: [
                                    Text(
                                      'Step ${_stepIdx + 1} of ${_active.steps.length}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.success,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _active.steps[_stepIdx].$1,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16),
                                    ),
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      width: 96,
                                      height: 96,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          CircularProgressIndicator(
                                            value: pct,
                                            strokeWidth: 8,
                                            color: AppColors.success,
                                            backgroundColor: AppColors.success
                                                .withValues(alpha: 0.16),
                                          ),
                                          Text(
                                            '${secs}s',
                                            style: const TextStyle(
                                              fontSize: 22,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                            backgroundColor:
                                                AppColors.success,
                                          ),
                                          icon: Icon(running
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded),
                                          label: Text(
                                              running ? 'Pause' : 'Start'),
                                          onPressed: _toggleRoutineTimer,
                                        ),
                                        const SizedBox(width: 8),
                                        OutlinedButton(
                                          onPressed: () {
                                            if (_stepIdx + 1 <
                                                _active.steps.length) {
                                              setState(() => _stepIdx++);
                                              _secsLeftVN.value =
                                                  _active.steps[_stepIdx].$2;
                                            }
                                          },
                                          child: const Text('Next Step'),
                                        ),
                                      ],
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ] else ...[
                      // Custom HIIT / Tabata / Plank Timer
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.inputFillDark : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: AppColors.softCardShadow(isDark),
                        ),
                        child: Column(
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ChoiceChip(
                                  label: const Text('Work 30s / Rest 15s'),
                                  selected: _workSecs == 30,
                                  onSelected: (_) => setState(() {
                                    _workSecs = 30;
                                    _restSecs = 15;
                                    _secsLeftVN.value = 30;
                                  }),
                                ),
                                ChoiceChip(
                                  label: const Text('Tabata 20s / 10s'),
                                  selected: _workSecs == 20,
                                  onSelected: (_) => setState(() {
                                    _workSecs = 20;
                                    _restSecs = 10;
                                    _secsLeftVN.value = 20;
                                  }),
                                ),
                                ChoiceChip(
                                  label: const Text('Plank 60s'),
                                  selected: _workSecs == 60,
                                  onSelected: (_) => setState(() {
                                    _workSecs = 60;
                                    _restSecs = 20;
                                    _rounds = 2;
                                    _secsLeftVN.value = 60;
                                  }),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            ValueListenableBuilder<int>(
                              valueListenable: _secsLeftVN,
                              builder: (context, secs, _) {
                                return Column(
                                  children: [
                                    Text(
                                      _isRestPhase
                                          ? 'REST • Round $_currentRound/$_rounds'
                                          : 'WORK • Round $_currentRound/$_rounds',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: _isRestPhase
                                            ? AppColors.info
                                            : AppColors.success,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${secs}s',
                                      style: const TextStyle(
                                          fontSize: 38,
                                          fontWeight: FontWeight.w800),
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 10),
                            ValueListenableBuilder<bool>(
                              valueListenable: _runningVN,
                              builder: (context, running, _) {
                                return FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.success,
                                  ),
                                  icon: Icon(running
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded),
                                  label:
                                      Text(running ? 'Pause' : 'Start Timer'),
                                  onPressed: _toggleRoutineTimer,
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
      ],
    );
  }
}
