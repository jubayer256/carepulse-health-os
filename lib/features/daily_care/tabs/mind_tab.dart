import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../../core/widgets/sliding_segmented_control.dart';

class MindTab extends ConsumerStatefulWidget {
  const MindTab({super.key});

  @override
  ConsumerState<MindTab> createState() => _MindTabState();
}

class _MindTabState extends ConsumerState<MindTab>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  final _journalCtrl = TextEditingController();
  final _gratitudeCtrl = TextEditingController();
  final _revealJournalVN = ValueNotifier<bool>(false);
  final _groundingDoneVN = ValueNotifier<Set<int>>({});

  late final AnimationController _breathCtrl;
  final _breathPatternVN = ValueNotifier<int>(0); // 0=Box, 1=4-7-8, 2=Calm 4-6
  final _breathActiveVN = ValueNotifier<bool>(false);

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
  }

  @override
  void dispose() {
    _journalCtrl.dispose();
    _gratitudeCtrl.dispose();
    _revealJournalVN.dispose();
    _groundingDoneVN.dispose();
    _breathCtrl.dispose();
    _breathPatternVN.dispose();
    _breathActiveVN.dispose();
    super.dispose();
  }

  Color _moodColor(String mood) {
    return switch (mood) {
      'Great' => AppColors.success,
      'Good' => AppColors.primary,
      'Okay' => AppColors.info,
      'Tired' => AppColors.purple,
      'Stressed' => AppColors.warning,
      _ => Colors.grey,
    };
  }

  void _toggleBreathing() {
    HapticFeedback.selectionClick();
    if (_breathActiveVN.value) {
      _breathCtrl.stop();
      _breathActiveVN.value = false;
    } else {
      final sec = switch (_breathPatternVN.value) {
        1 => 7,
        2 => 5,
        _ => 4,
      };
      _breathCtrl.duration = Duration(seconds: sec);
      _breathCtrl.repeat(reverse: true);
      _breathActiveVN.value = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.watch(appSettingsProvider);
    final isBn = settings.isBengali;
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);
    final moodLogs = ref.watch(moodJournalProvider).valueOrNull ?? [];
    final moodByDate = <String, Map<String, dynamic>>{
      for (final m in moodLogs) m['date'].toString(): m,
    };

    final todayRow = moodByDate[todayStr];
    if (_journalCtrl.text.isEmpty && (todayRow?['note']?.toString().isNotEmpty ?? false)) {
      _journalCtrl.text = todayRow!['note'].toString();
    }
    if (_gratitudeCtrl.text.isEmpty &&
        (todayRow?['gratitude']?.toString().isNotEmpty ?? false)) {
      _gratitudeCtrl.text = todayRow!['gratitude'].toString();
    }

    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 136),
      children: [
        // 1. Monthly Mood Calendar
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppColors.softCardShadow(isDark),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isBn ? 'মাসিক মুড ক্যালেন্ডার' : 'Monthly Mood Calendar',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(daysInMonth, (i) {
                  final day = i + 1;
                  final dateKey =
                      '${now.year}-${now.month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
                  final row = moodByDate[dateKey];
                  final mood = row?['mood']?.toString();
                  final color = mood != null
                      ? _moodColor(mood)
                      : (isDark
                          ? AppColors.inputFillDark
                          : AppColors.inputFillLight);

                  return Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: mood != null ? color.withValues(alpha: 0.22) : color,
                      borderRadius: BorderRadius.circular(8),
                      border: day == now.day
                          ? Border.all(color: AppColors.primary, width: 1.5)
                          : null,
                    ),
                    child: Center(
                      child: Text(
                        '$day',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: mood != null ? color : null,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Private Daily Journal & Gratitude (Respects Privacy Mask!)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppColors.softCardShadow(isDark),
          ),
          child: ValueListenableBuilder<bool>(
            valueListenable: _revealJournalVN,
            builder: (context, revealed, _) {
              final masked = settings.privacyMaskEnabled && !revealed;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          isBn ? 'ব্যক্তিগত জার্নাল ও কৃতজ্ঞতা' : 'Private Journal & Gratitude',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (settings.privacyMaskEnabled)
                        IconButton(
                          icon: Icon(
                            revealed
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            color: AppColors.primary,
                          ),
                          onPressed: () => _revealJournalVN.value = !revealed,
                        ),
                    ],
                  ),
                  if (masked)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Journal hidden by Privacy Mask. Tap eye icon to reveal.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    )
                  else ...[
                    const SizedBox(height: 10),
                    AppTextField(
                      label: isBn ? 'আজকের ভাবনা' : "Today's Reflection",
                      controller: _journalCtrl,
                      hintText: 'How did your day feel?',
                      minLines: 2,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: isBn ? 'কৃতজ্ঞতা (৩টি বিষয়)' : 'Gratitude (3 quick things)',
                      controller: _gratitudeCtrl,
                      hintText: '1. Family  2. Health  3. Peace',
                    ),
                    const SizedBox(height: 12),
                    PressableScale(
                      onTap: () async {
                        await AppDatabase.instance.upsertMoodJournal(
                          settings.activeProfileId,
                          todayStr,
                          {
                            'note': _journalCtrl.text.trim(),
                            'gratitude': _gratitudeCtrl.text.trim(),
                          },
                        );
                        ref.read(dataRefreshTickProvider.notifier).state++;
                        if (context.mounted) {
                          AppToast.show(context, 'Journal saved offline ✓');
                        }
                      },
                      child: Container(
                        width: double.infinity,
                        height: 46,
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.primaryDark : AppColors.primary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            isBn ? 'জার্নাল সেভ করুন' : 'Save Journal',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? const Color(0xFF042F2E)
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 14),

        // 3. Visual Breathing Exercise
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppColors.softCardShadow(isDark),
          ),
          child: Column(
            children: [
              Text(
                isBn ? 'শ্বাস-প্রশ্বাসের ব্যায়াম' : 'Visual Breathing Exercise',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              ValueListenableBuilder<int>(
                valueListenable: _breathPatternVN,
                builder: (context, pat, _) {
                  return SlidingSegmentedControl(
                    labels: const ['Box 4-4-4-4', '4-7-8', 'Calm 4-6'],
                    selectedIndex: pat,
                    onChanged: (i) => _breathPatternVN.value = i,
                  );
                },
              ),
              const SizedBox(height: 20),
              ValueListenableBuilder<bool>(
                valueListenable: _breathActiveVN,
                builder: (context, active, _) {
                  return AnimatedBuilder(
                    animation: _breathCtrl,
                    builder: (context, _) {
                      final scale = 0.68 + (_breathCtrl.value * 0.42);
                      final phase = !active
                          ? 'Tap Start'
                          : (_breathCtrl.status == AnimationStatus.reverse
                              ? 'Exhale Slowly'
                              : 'Inhale Deeply');
                      return Column(
                        children: [
                          Transform.scale(
                            scale: scale,
                            child: Container(
                              width: 122,
                              height: 122,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.primary.withValues(alpha: 0.16),
                                border:
                                    Border.all(color: AppColors.primary, width: 2.5),
                              ),
                              child: Center(
                                child: Text(
                                  phase,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.tonalIcon(
                            onPressed: _toggleBreathing,
                            icon: Icon(
                                active ? Icons.stop_rounded : Icons.play_arrow_rounded),
                            label: Text(active ? 'Stop' : 'Start Breathing'),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4. Emergency Calm: 5-4-3-2-1 Grounding Tool
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppColors.softCardShadow(isDark),
          ),
          child: ValueListenableBuilder<Set<int>>(
            valueListenable: _groundingDoneVN,
            builder: (context, doneSet, _) {
              final steps = [
                '5 things you can SEE around you',
                '4 things you can TOUCH',
                '3 things you can HEAR',
                '2 things you can SMELL',
                '1 thing you can TASTE',
              ];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          isBn ? '৫-৪-৩-২-১ গ্রাউন্ডিং' : '5-4-3-2-1 Emergency Calm',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _groundingDoneVN.value = {},
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  ...steps.asMap().entries.map((e) {
                    final checked = doneSet.contains(e.key);
                    return CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: checked,
                      title: Text(
                        e.value,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          decoration: checked ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      onChanged: (v) {
                        HapticFeedback.selectionClick();
                        final next = Set<int>.from(doneSet);
                        if (v == true) {
                          next.add(e.key);
                        } else {
                          next.remove(e.key);
                        }
                        _groundingDoneVN.value = next;
                      },
                    );
                  }),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
