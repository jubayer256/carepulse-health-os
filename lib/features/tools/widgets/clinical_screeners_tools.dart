import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/disclaimer_banner.dart';
import '../../../core/widgets/gauge_meter.dart';
import '../../../core/widgets/pressable_scale.dart';

/// Opens Clinical Self-Assessments (PHQ-9, GAD-7, PSS-10)
void openSelfScreenerSheet(BuildContext context, String type) {
  final titles = {
    'PHQ9': 'PHQ-9 Mood Screener',
    'GAD7': 'GAD-7 Anxiety Screener',
    'PSS10': 'PSS-10 Stress Screener',
  };
  AppSheet.show<void>(
    context,
    title: titles[type] ?? 'Self-Assessment',
    subtitle: 'Educational screening only — not a medical diagnosis',
    icon: Icons.psychology_alt_rounded,
    iconColor: AppColors.purple,
    bodyBuilder: (_) => _ScreenerQuizBody(type: type),
  );
}

class _ScreenerQuizBody extends ConsumerStatefulWidget {
  final String type;
  const _ScreenerQuizBody({required this.type});

  @override
  ConsumerState<_ScreenerQuizBody> createState() => _ScreenerQuizBodyState();
}

class _ScreenerQuizBodyState extends ConsumerState<_ScreenerQuizBody> {
  final ValueNotifier<int> _stepVN = ValueNotifier(0);
  late final List<int> _answers;
  bool _finished = false;

  static const _phq9 = [
    'Little interest or pleasure in doing things',
    'Feeling down, depressed, or hopeless',
    'Trouble falling or staying asleep, or sleeping too much',
    'Feeling tired or having little energy',
    'Poor appetite or overeating',
    'Feeling bad about yourself or that you are a failure',
    'Trouble concentrating on things',
    'Moving or speaking slowly, or being overly fidgety',
    'Thoughts that you would be better off dead or hurting yourself',
  ];

  static const _gad7 = [
    'Feeling nervous, anxious, or on edge',
    'Not being able to stop or control worrying',
    'Worrying too much about different things',
    'Trouble relaxing',
    'Being so restless that it is hard to sit still',
    'Becoming easily annoyed or irritable',
    'Feeling afraid, as if something awful might happen',
  ];

  static const _pss10 = [
    'Been upset because of something that happened unexpectedly?',
    'Felt that you were unable to control important things in your life?',
    'Felt nervous and stressed?',
    'Felt confident about your ability to handle personal problems? (Reversed)',
    'Felt that things were going your way? (Reversed)',
    'Found that you could not cope with all the things you had to do?',
    'Been able to control irritations in your life? (Reversed)',
    'Felt that you were on top of things? (Reversed)',
    'Been angered because of things outside your control?',
    'Felt difficulties were piling up so high you could not overcome them?',
  ];

  List<String> get _questions => switch (widget.type) {
        'GAD7' => _gad7,
        'PSS10' => _pss10,
        _ => _phq9,
      };

  int get _maxScore => _questions.length * (widget.type == 'PSS10' ? 4 : 3);

  @override
  void initState() {
    super.initState();
    _answers = List<int>.filled(_questions.length, -1);
  }

  @override
  void dispose() {
    _stepVN.dispose();
    super.dispose();
  }

  int _computeScore() {
    int total = 0;
    for (int i = 0; i < _answers.length; i++) {
      final v = _answers[i].clamp(0, 4);
      if (widget.type == 'PSS10' && (i == 3 || i == 4 || i == 6 || i == 7)) {
        total += (4 - v);
      } else {
        total += v;
      }
    }
    return total;
  }

  (String, Color) _bandForScore(int score) {
    if (widget.type == 'PHQ9') {
      if (score <= 4) return ('Minimal', AppColors.success);
      if (score <= 9) return ('Mild', AppColors.info);
      if (score <= 14) return ('Moderate', AppColors.warning);
      return ('Moderately Severe / Severe', AppColors.danger);
    } else if (widget.type == 'GAD7') {
      if (score <= 4) return ('Minimal', AppColors.success);
      if (score <= 9) return ('Mild', AppColors.info);
      if (score <= 14) return ('Moderate', AppColors.warning);
      return ('Severe', AppColors.danger);
    } else {
      if (score <= 13) return ('Low Stress', AppColors.success);
      if (score <= 26) return ('Moderate Stress', AppColors.warning);
      return ('High Perceived Stress', AppColors.danger);
    }
  }

  Future<void> _selectOption(int index, int val) async {
    HapticFeedback.selectionClick();
    _answers[index] = val;
    if (index + 1 < _questions.length) {
      _stepVN.value = index + 1;
    } else {
      final score = _computeScore();
      final (band, _) = _bandForScore(score);
      final profileId = ref.read(appSettingsProvider).activeProfileId;
      await AppDatabase.instance.insertScreenerLog({
        'profile_id': profileId,
        'screener_type': widget.type,
        'score': score,
        'max_score': _maxScore,
        'severity': band,
        'recorded_at': DateTime.now().toIso8601String(),
      });
      ref.read(dataRefreshTickProvider.notifier).state++;
      if (mounted) {
        setState(() => _finished = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final logsAsync = ref.watch(screenerLogsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final options = widget.type == 'PSS10'
        ? const [
            (0, 'Never'),
            (1, 'Almost Never'),
            (2, 'Sometimes'),
            (3, 'Fairly Often'),
            (4, 'Very Often'),
          ]
        : const [
            (0, 'Not at all (0)'),
            (1, 'Several days (1)'),
            (2, 'More than half the days (2)'),
            (3, 'Nearly every day (3)'),
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const DisclaimerBanner(),
        const SizedBox(height: 12),
        if (!_finished)
          ValueListenableBuilder<int>(
            valueListenable: _stepVN,
            builder: (context, idx, _) {
              final q = _questions[idx];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Question ${idx + 1} of ${_questions.length}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                            color: AppColors.purple),
                      ),
                      if (idx > 0)
                        TextButton(
                          onPressed: () => _stepVN.value = idx - 1,
                          child: const Text('Previous'),
                        ),
                    ],
                  ),
                  LinearProgressIndicator(
                    value: (idx + 1) / _questions.length,
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(6),
                    color: AppColors.purple,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Over the last 2 weeks, how often have you been bothered by:',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    q,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...options.map((opt) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: PressableScale(
                        onTap: () => _selectOption(idx, opt.$1),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 13),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.inputFillDark
                                : const Color(0xFFF2F6F5),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            opt.$2,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          )
        else ...[
          Builder(builder: (context) {
            final score = _computeScore();
            final (band, color) = _bandForScore(score);
            return Column(
              children: [
                GaugeMeter(
                  normalizedValue: _maxScore > 0 ? (score / _maxScore) : 0.0,
                  primaryReading: '$score / $_maxScore',
                  statusLabel: band,
                  statusColor: color,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    score >= (_maxScore * 0.5)
                        ? 'Your score suggests elevated symptoms. Consider speaking with a licensed doctor or mental health professional.'
                        : 'Saved to your wellness history. Keep tracking your sleep, hydration, and stress habits.',
                    style: const TextStyle(fontSize: 12.5, height: 1.35),
                  ),
                ),
              ],
            );
          }),
        ],
        const SizedBox(height: 16),
        const Text(
          'Past Screening History',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        ),
        const SizedBox(height: 8),
        logsAsync.when(
          data: (logs) {
            final filtered =
                logs.where((l) => l['screener_type'] == widget.type).take(5);
            if (filtered.isEmpty) {
              return const Text('No past scores yet.',
                  style: TextStyle(fontSize: 12));
            }
            return Column(
              children: filtered.map((l) {
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('${l['score']} / ${l['max_score']} (${l['severity']})',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(l['recorded_at'].toString().substring(0, 10)),
                );
              }).toList(),
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (e, _) => Text('$e'),
        ),
      ],
    );
  }
}

/// Quick Sensory & Wellness Checks Hub Sheet (Color Vision, Amsler Grid, Breath-Hold, Reaction)
void openSensoryChecksSheet(BuildContext context, String initialTool) {
  AppSheet.show<void>(
    context,
    title: 'Sensory & Wellness Checks',
    subtitle: 'Offline vision, lung stamina & reflex self-checks',
    icon: Icons.visibility_rounded,
    iconColor: AppColors.info,
    bodyBuilder: (_) => _SensoryChecksBody(initialTool: initialTool),
  );
}

class _SensoryChecksBody extends ConsumerStatefulWidget {
  final String initialTool;
  const _SensoryChecksBody({required this.initialTool});

  @override
  ConsumerState<_SensoryChecksBody> createState() => _SensoryChecksBodyState();
}

class _SensoryChecksBodyState extends ConsumerState<_SensoryChecksBody> {
  late final ValueNotifier<String> _modeVN;

  // Color Vision state
  int _plateIdx = 0;
  int _cvCorrect = 0;
  bool _cvDone = false;
  static const _plates = [
    (number: 12, bg: Color(0xFF81C784), fg: Color(0xFFE57373), opts: [12, 8, 17, 21]),
    (number: 8, bg: Color(0xFFFFB74D), fg: Color(0xFF4DB6AC), opts: [3, 8, 6, 9]),
    (number: 29, bg: Color(0xFFA5D6A7), fg: Color(0xFFF06292), opts: [20, 70, 29, 49]),
    (number: 5, bg: Color(0xFFEF9A9A), fg: Color(0xFF66BB6A), opts: [2, 5, 8, 3]),
    (number: 74, bg: Color(0xFFCE93D8), fg: Color(0xFF81C784), opts: [21, 74, 44, 14]),
    (number: 6, bg: Color(0xFF80CBC4), fg: Color(0xFFFF8A65), opts: [6, 9, 0, 8]),
  ];

  // Breath-hold timer
  Timer? _bhTimer;
  final ValueNotifier<int> _bhMsVN = ValueNotifier(0);
  final ValueNotifier<bool> _bhRunningVN = ValueNotifier(false);

  // Reaction time test
  Timer? _rxWaitTimer;
  DateTime? _rxGoTime;
  final ValueNotifier<String> _rxStateVN = ValueNotifier('idle'); // idle, wait, go, done
  final List<int> _rxTimes = [];

  @override
  void initState() {
    super.initState();
    _modeVN = ValueNotifier(widget.initialTool);
  }

  @override
  void dispose() {
    _bhTimer?.cancel();
    _rxWaitTimer?.cancel();
    _modeVN.dispose();
    _bhMsVN.dispose();
    _bhRunningVN.dispose();
    _rxStateVN.dispose();
    super.dispose();
  }

  void _toggleBreathHold() async {
    if (_bhRunningVN.value) {
      _bhTimer?.cancel();
      _bhRunningVN.value = false;
      final secs = _bhMsVN.value / 1000.0;
      if (secs >= 3) {
        final pid = ref.read(appSettingsProvider).activeProfileId;
        await AppDatabase.instance.insertSensoryLog({
          'profile_id': pid,
          'test_type': 'breath_hold',
          'result_value': secs,
          'result_label': '${secs.toStringAsFixed(1)}s',
          'recorded_at': DateTime.now().toIso8601String(),
        });
        ref.read(dataRefreshTickProvider.notifier).state++;
        if (mounted) {
          AppToast.show(context, 'Breath-hold saved: ${secs.toStringAsFixed(1)}s ✓');
        }
      }
      return;
    }
    _bhMsVN.value = 0;
    _bhRunningVN.value = true;
    _bhTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      _bhMsVN.value += 100;
    });
  }

  void _startReactionRound() {
    _rxWaitTimer?.cancel();
    _rxStateVN.value = 'wait';
    final delayMs = 1500 + math.Random().nextInt(2200);
    _rxWaitTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted) return;
      _rxGoTime = DateTime.now();
      _rxStateVN.value = 'go';
      HapticFeedback.lightImpact();
    });
  }

  Future<void> _tapReactionPad() async {
    final state = _rxStateVN.value;
    if (state == 'idle' || state == 'done') {
      if (state == 'done') _rxTimes.clear();
      _startReactionRound();
    } else if (state == 'wait') {
      _rxWaitTimer?.cancel();
      _rxStateVN.value = 'idle';
      AppToast.show(context, 'Too early! Wait for green.', isWarning: true);
    } else if (state == 'go' && _rxGoTime != null) {
      final ms = DateTime.now().difference(_rxGoTime!).inMilliseconds;
      _rxTimes.add(ms);
      if (_rxTimes.length >= 3) {
        _rxStateVN.value = 'done';
        final avg = _rxTimes.reduce((a, b) => a + b) / _rxTimes.length;
        final pid = ref.read(appSettingsProvider).activeProfileId;
        await AppDatabase.instance.insertSensoryLog({
          'profile_id': pid,
          'test_type': 'reaction',
          'result_value': avg,
          'result_label': '${avg.round()} ms',
          'recorded_at': DateTime.now().toIso8601String(),
        });
        ref.read(dataRefreshTickProvider.notifier).state++;
      } else {
        _startReactionRound();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tools = const [
      ('color', 'Color Vision'),
      ('amsler', 'Amsler Grid'),
      ('breath', 'Breath Hold'),
      ('reaction', 'Reaction'),
    ];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const DisclaimerBanner(),
        const SizedBox(height: 12),
        ValueListenableBuilder<String>(
          valueListenable: _modeVN,
          builder: (context, mode, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: tools.map((t) {
                    final sel = t.$1 == mode;
                    return ChoiceChip(
                      label: Text(t.$2, style: const TextStyle(fontSize: 12)),
                      selected: sel,
                      onSelected: (_) => _modeVN.value = t.$1,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                if (mode == 'color') ...[
                  if (_cvDone) ...[
                    Center(
                      child: Column(
                        children: [
                          Text(
                            'Score: $_cvCorrect / ${_plates.length}',
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Educational color plate check only. Consult an optometrist for clinical testing.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () => setState(() {
                              _plateIdx = 0;
                              _cvCorrect = 0;
                              _cvDone = false;
                            }),
                            child: const Text('Retake Check'),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    Center(
                      child: Column(
                        children: [
                          Text(
                            'Plate ${_plateIdx + 1} of ${_plates.length} — Which number do you see?',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                          RepaintBoundary(
                            child: CustomPaint(
                              size: const Size(190, 190),
                              painter: _ColorPlatePainter(
                                number: _plates[_plateIdx].number,
                                bgColor: _plates[_plateIdx].bg,
                                fgColor: _plates[_plateIdx].fg,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: _plates[_plateIdx].opts.map((opt) {
                              return FilledButton.tonal(
                                onPressed: () {
                                  if (opt == _plates[_plateIdx].number) {
                                    _cvCorrect++;
                                  }
                                  if (_plateIdx + 1 >= _plates.length) {
                                    setState(() => _cvDone = true);
                                  } else {
                                    setState(() => _plateIdx++);
                                  }
                                },
                                child: Text('$opt',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800)),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ] else if (mode == 'amsler') ...[
                  const Text(
                    'Cover one eye, hold phone ~35 cm away, and stare at the center dot. Notice if any grid lines appear wavy, blurry, or missing.',
                    style: TextStyle(fontSize: 12.5, height: 1.35),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Container(
                      width: 240,
                      height: 240,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.black : Colors.white,
                        border: Border.all(
                            color: isDark ? Colors.white54 : Colors.black54),
                      ),
                      child: CustomPaint(
                        painter: _AmslerGridPainter(isDark: isDark),
                      ),
                    ),
                  ),
                ] else if (mode == 'breath') ...[
                  Center(
                    child: ValueListenableBuilder<bool>(
                      valueListenable: _bhRunningVN,
                      builder: (context, running, _) {
                        return ValueListenableBuilder<int>(
                          valueListenable: _bhMsVN,
                          builder: (context, ms, _) {
                            final s = (ms / 1000).toStringAsFixed(1);
                            return Column(
                              children: [
                                Text(
                                  '${s}s',
                                  style: const TextStyle(
                                    fontSize: 40,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.info,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Take a comfortable breath, tap Start, and tap Release when you need to exhale.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 12.5),
                                ),
                                const SizedBox(height: 14),
                                SizedBox(
                                  width: 200,
                                  height: 48,
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: running
                                          ? AppColors.danger
                                          : AppColors.info,
                                    ),
                                    onPressed: _toggleBreathHold,
                                    child: Text(running
                                        ? 'Release & Save'
                                        : 'Start Breath-Hold'),
                                  ),
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
                ] else ...[
                  ValueListenableBuilder<String>(
                    valueListenable: _rxStateVN,
                    builder: (context, state, _) {
                      final bg = switch (state) {
                        'wait' => AppColors.danger,
                        'go' => AppColors.success,
                        _ => AppColors.info,
                      };
                      final label = switch (state) {
                        'wait' => 'Wait for Green...',
                        'go' => 'TAP NOW!',
                        'done' =>
                          'Avg: ${(_rxTimes.reduce((a, b) => a + b) / _rxTimes.length).round()} ms\nTap to Retry',
                        _ => 'Tap to Start (3 Rounds)',
                      };
                      return GestureDetector(
                        onTap: _tapReactionPad,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          width: double.infinity,
                          height: 170,
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Center(
                            child: Text(
                              label,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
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

class _ColorPlatePainter extends CustomPainter {
  final int number;
  final Color bgColor;
  final Color fgColor;

  _ColorPlatePainter({
    required this.number,
    required this.bgColor,
    required this.fgColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(number * 31);
    final r = size.width / 2;
    final center = Offset(r, r);

    // Draw background mosaic dots
    for (int i = 0; i < 160; i++) {
      final angle = rng.nextDouble() * math.pi * 2;
      final dist = math.sqrt(rng.nextDouble()) * (r - 10);
      final pt = center + Offset(math.cos(angle) * dist, math.sin(angle) * dist);
      final dotR = 4.0 + rng.nextDouble() * 5.0;
      canvas.drawCircle(
        pt,
        dotR,
        Paint()..color = bgColor.withValues(alpha: 0.72 + rng.nextDouble() * 0.25),
      );
    }

    // Draw foreground number clearly in mosaic style
    final tp = TextPainter(
      text: TextSpan(
        text: '$number',
        style: TextStyle(
          fontSize: 78,
          fontWeight: FontWeight.w900,
          color: fgColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _ColorPlatePainter oldDelegate) =>
      oldDelegate.number != number;
}

class _AmslerGridPainter extends CustomPainter {
  final bool isDark;
  _AmslerGridPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withValues(alpha: 0.55)
      ..strokeWidth = 1.0;
    const cells = 12;
    final step = size.width / cells;
    for (int i = 1; i < cells; i++) {
      canvas.drawLine(Offset(i * step, 0), Offset(i * step, size.height), p);
      canvas.drawLine(Offset(0, i * step), Offset(size.width, i * step), p);
    }
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      4.5,
      Paint()..color = isDark ? Colors.white : Colors.black,
    );
  }

  @override
  bool shouldRepaint(covariant _AmslerGridPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

/// Seasonal & Local Care Hub Sheet (Dengue Watch, Summer ORS, Winter Care)
void openSeasonalCareSheet(BuildContext context) {
  AppSheet.show<void>(
    context,
    title: 'Seasonal & Local Care',
    subtitle: 'Dengue watch, Summer ORS & Winter care guides',
    icon: Icons.wb_cloudy_rounded,
    iconColor: AppColors.warning,
    bodyBuilder: (_) => const _SeasonalCareBody(),
  );
}

class _SeasonalCareBody extends ConsumerStatefulWidget {
  const _SeasonalCareBody();

  @override
  ConsumerState<_SeasonalCareBody> createState() => _SeasonalCareBodyState();
}

class _SeasonalCareBodyState extends ConsumerState<_SeasonalCareBody> {
  final ValueNotifier<String> _seasonVN = ValueNotifier('dengue');
  final Set<String> _dengueWarnings = {};

  @override
  void dispose() {
    _seasonVN.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final warnings = [
      'Severe abdominal pain',
      'Persistent vomiting',
      'Bleeding gums or nosebleed',
      'Extreme drowsiness / restlessness',
      'Rapid drop in platelet count',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ValueListenableBuilder<String>(
          valueListenable: _seasonVN,
          builder: (context, s, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Dengue Watch'),
                      selected: s == 'dengue',
                      onSelected: (_) => _seasonVN.value = 'dengue',
                    ),
                    ChoiceChip(
                      label: const Text('Summer & ORS'),
                      selected: s == 'summer',
                      onSelected: (_) => _seasonVN.value = 'summer',
                    ),
                    ChoiceChip(
                      label: const Text('Winter Care'),
                      selected: s == 'winter',
                      onSelected: (_) => _seasonVN.value = 'winter',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (s == 'dengue') ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Dengue Warning-Sign Checklist',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.danger,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Avoid NSAIDs (Ibuprofen/Aspirin) during suspected dengue fever unless prescribed. Hydrate with ORS, coconut water & soups.',
                          style: TextStyle(fontSize: 12, height: 1.35),
                        ),
                        const SizedBox(height: 8),
                        ...warnings.map((w) {
                          final checked = _dengueWarnings.contains(w);
                          return CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            value: checked,
                            title: Text(w, style: const TextStyle(fontSize: 13)),
                            onChanged: (v) => setState(() {
                              if (v == true) {
                                _dengueWarnings.add(w);
                              } else {
                                _dengueWarnings.remove(w);
                              }
                            }),
                          );
                        }),
                        if (_dengueWarnings.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.danger,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Warning sign checked! Seek immediate hospital evaluation.',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ] else if (s == 'summer') ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.inputFillDark : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppColors.softCardShadow(isDark),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('WHO Homemade ORS Ratio',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 14)),
                        SizedBox(height: 6),
                        Text(
                          '• 1 Liter clean drinking water\n• 6 level teaspoons sugar\n• 1/2 level teaspoon table salt\nStir until dissolved. Discard after 24 hours.',
                          style: TextStyle(fontSize: 12.5, height: 1.45),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.inputFillDark : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppColors.softCardShadow(isDark),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Winter Wellness Checklist',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 14)),
                        SizedBox(height: 6),
                        Text(
                          '• Keep asthma rescue inhaler warm & accessible\n• Moisturize skin within 3 mins after warm shower\n• Keep joints warm with gentle indoor mobility\n• Drink warm water regularly even when not thirsty',
                          style: TextStyle(fontSize: 12.5, height: 1.45),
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
