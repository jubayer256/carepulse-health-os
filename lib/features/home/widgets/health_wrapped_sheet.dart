import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_providers.dart';

/// Opens Instagram-Story style Monthly "Health Wrapped" Story Viewer
void openHealthWrappedViewer(BuildContext context) {
  showGeneralDialog<void>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierLabel: 'Health Wrapped',
    barrierColor: Colors.black.withValues(alpha: 0.85),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (_, __, ___) => const _HealthWrappedStoryDialog(),
  );
}

class _HealthWrappedStoryDialog extends ConsumerStatefulWidget {
  const _HealthWrappedStoryDialog();

  @override
  ConsumerState<_HealthWrappedStoryDialog> createState() =>
      _HealthWrappedStoryDialogState();
}

class _HealthWrappedStoryDialogState
    extends ConsumerState<_HealthWrappedStoryDialog> {
  final PageController _pageCtrl = PageController();
  final ValueNotifier<int> _indexVN = ValueNotifier(0);
  Timer? _autoTimer;
  static const int _totalSlides = 5;

  @override
  void initState() {
    super.initState();
    _startAutoAdvance();
  }

  void _startAutoAdvance() {
    _autoTimer?.cancel();
    _autoTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      final next = _indexVN.value + 1;
      if (next < _totalSlides) {
        _pageCtrl.animateToPage(
          next,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      } else {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _pageCtrl.dispose();
    _indexVN.dispose();
    super.dispose();
  }

  void _go(int delta) {
    HapticFeedback.selectionClick();
    final target = (_indexVN.value + delta).clamp(0, _totalSlides - 1);
    _pageCtrl.animateToPage(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
    _startAutoAdvance();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(activeProfileProvider).valueOrNull;
    final wellness = ref.watch(todayWellnessProvider).valueOrNull;
    final meds = ref.watch(medicinesProvider).valueOrNull ?? [];
    final takenToday = ref.watch(todayMedsCountProvider).valueOrNull ?? 0;
    final bps = ref.watch(bpLogsProvider).valueOrNull ?? [];
    final routines = ref.watch(dailyRoutinesProvider).valueOrNull ?? [];

    final name = profile?['name']?.toString() ?? 'You';
    final waterMl = (wellness?['water_ml'] as int?) ?? 0;
    final steps = (wellness?['steps'] as int?) ?? 0;
    final sleep = (wellness?['sleep_hours'] as num?)?.toDouble() ?? 0.0;
    final adherencePct =
        meds.isEmpty ? 100 : ((takenToday / meds.length) * 100).round().clamp(0, 100);
    final avgBp = bps.isNotEmpty
        ? '${(bps.first['value_primary'] as num).round()}/${(bps.first['value_secondary'] as num).round()}'
        : '120/80';
    final topStreak = routines.fold<int>(
        0, (m, r) => ((r['streak'] as int?) ?? 0) > m ? (r['streak'] as int) : m);

    final slides = [
      (
        bg: const [Color(0xFF0D9488), Color(0xFF0F766E)],
        icon: Icons.auto_awesome_rounded,
        title: '$name’s Health Wrapped',
        metric: '${(waterMl / 1000).toStringAsFixed(1)} L',
        caption: 'Hydrated today — your steady water habit powers focus & recovery.',
      ),
      (
        bg: const [Color(0xFF059669), Color(0xFF047857)],
        icon: Icons.directions_walk_rounded,
        title: 'Movement & Energy',
        metric: '$steps steps',
        caption: 'Every step adds up! Keep moving toward your daily active milestone.',
      ),
      (
        bg: const [Color(0xFF7C3AED), Color(0xFF5B21B6)],
        icon: Icons.bedtime_rounded,
        title: 'Rest & Recovery',
        metric: '${sleep.toStringAsFixed(1)} hrs',
        caption: 'Latest BP: $avgBp mmHg • Quality sleep keeps your vitals balanced.',
      ),
      (
        bg: const [Color(0xFF0284C7), Color(0xFF0369A1)],
        icon: Icons.medication_rounded,
        title: 'Medication Consistency',
        metric: '$adherencePct%',
        caption: '${meds.length} active schedules tracked offline with zero cloud sharing.',
      ),
      (
        bg: const [Color(0xFFD97706), Color(0xFFB45309)],
        icon: Icons.emoji_events_rounded,
        title: 'Streak & Top Habit',
        metric: '$topStreak day streak',
        caption: 'Consistency beats intensity. Proud of your CarePulse journey!',
      ),
    ];

    return SafeArea(
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(16),
          constraints: const BoxConstraints(maxWidth: 420, maxHeight: 620),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: Stack(
              children: [
                PageView.builder(
                  controller: _pageCtrl,
                  itemCount: slides.length,
                  onPageChanged: (i) => _indexVN.value = i,
                  itemBuilder: (context, i) {
                    final s = slides[i];
                    return Container(
                      padding: const EdgeInsets.fromLTRB(24, 56, 24, 32),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: s.bg,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 84,
                            height: 84,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.20),
                            ),
                            child: Icon(s.icon, size: 42, color: Colors.white),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            s.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            s.metric,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 40,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            s.caption,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.92),
                              fontSize: 15,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                // Left/Right tap zones
                Positioned.fill(
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () => _go(-1),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () => _go(1),
                        ),
                      ),
                    ],
                  ),
                ),
                // Top progress indicators + close button
                Positioned(
                  top: 14,
                  left: 14,
                  right: 14,
                  child: ValueListenableBuilder<int>(
                    valueListenable: _indexVN,
                    builder: (context, idx, _) {
                      return Column(
                        children: [
                          Row(
                            children: List.generate(_totalSlides, (i) {
                              return Expanded(
                                child: Container(
                                  height: 4,
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 2),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4),
                                    color: i <= idx
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.35),
                                  ),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.close_rounded,
                                  color: Colors.white),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
