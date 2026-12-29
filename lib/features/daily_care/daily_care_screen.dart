import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import 'tabs/habits_tab.dart';
import 'tabs/mind_tab.dart';
import 'tabs/rest_move_tab.dart';
import 'tabs/today_tab.dart';

class DailyCareScreen extends ConsumerStatefulWidget {
  const DailyCareScreen({super.key});

  @override
  ConsumerState<DailyCareScreen> createState() => _DailyCareScreenState();
}

class _DailyCareScreenState extends ConsumerState<DailyCareScreen> {
  late final PageController _pageCtrl;
  int _settledIdx = 0;

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController(initialPage: 0);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _onTapTab(int idx) {
    HapticFeedback.selectionClick();
    _pageCtrl.animateToPage(
      idx,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBn = ref.watch(appSettingsProvider).isBengali;
    final labels = [
      isBn ? 'আজ' : 'Today',
      isBn ? 'ঘুম ও হাঁটা' : 'Rest & Move',
      isBn ? 'মন' : 'Mind',
      isBn ? 'অভ্যাস' : 'Habits',
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Text(
                isBn ? 'দৈনিক যত্ন ও সুস্থতা' : 'Daily Care & Wellness',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _DailyPillTabBar(
                labels: labels,
                controller: _pageCtrl,
                onTap: _onTapTab,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: PageView.builder(
                controller: _pageCtrl,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                itemCount: 4,
                onPageChanged: (idx) {
                  if (_settledIdx != idx) {
                    _settledIdx = idx;
                    HapticFeedback.lightImpact();
                  }
                },
                itemBuilder: (context, index) {
                  final child = switch (index) {
                    0 => const TodayTab(),
                    1 => const RestMoveTab(),
                    2 => const MindTab(),
                    _ => const HabitsTab(),
                  };

                  return AnimatedBuilder(
                    animation: _pageCtrl,
                    builder: (context, staticChild) {
                      double page = index.toDouble();
                      if (_pageCtrl.hasClients &&
                          _pageCtrl.position.haveDimensions) {
                        page = _pageCtrl.page ?? _settledIdx.toDouble();
                      }
                      final dist = (page - index).abs().clamp(0.0, 1.0);
                      return Opacity(
                        opacity: 1.0 - (dist * 0.10),
                        child: Transform.scale(
                          scale: 1.0 - (dist * 0.015),
                          child: staticChild,
                        ),
                      );
                    },
                    child: child,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyPillTabBar extends StatelessWidget {
  final List<String> labels;
  final PageController controller;
  final ValueChanged<int> onTap;

  const _DailyPillTabBar({
    required this.labels,
    required this.controller,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackColor = isDark ? AppColors.inputFillDark : const Color(0xFFE6EEEC);
    final thumbColor = isDark ? AppColors.cardDark : Colors.white;
    final activeText = isDark ? AppColors.primaryDark : AppColors.primary;
    final inactiveText =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final count = labels.length;

    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth / count;
          return AnimatedBuilder(
            animation: controller,
            builder: (context, _) {
              double page = 0.0;
              if (controller.hasClients && controller.position.haveDimensions) {
                page = (controller.page ?? 0.0).clamp(0.0, (count - 1).toDouble());
              }
              final frac = page - page.floorToDouble();
              final stretch = 1.0 + (frac * (1.0 - frac)) * 0.35;
              final thumbW =
                  (itemWidth * stretch).clamp(itemWidth, constraints.maxWidth);
              final left = (page * itemWidth) - ((thumbW - itemWidth) / 2);

              return Stack(
                children: [
                  Positioned(
                    left: left.clamp(0.0, constraints.maxWidth - thumbW),
                    top: 0,
                    bottom: 0,
                    width: thumbW,
                    child: Container(
                      decoration: BoxDecoration(
                        color: thumbColor,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.25 : 0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    children: List.generate(count, (i) {
                      final closeness = (1.0 - (page - i).abs()).clamp(0.0, 1.0);
                      final blendedColor =
                          Color.lerp(inactiveText, activeText, closeness) ??
                              inactiveText;
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onTap(i),
                          child: Center(
                            child: Text(
                              labels[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    fontWeight: closeness > 0.5
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: blendedColor,
                                  ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
