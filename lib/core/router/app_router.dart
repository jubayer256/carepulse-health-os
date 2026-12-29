import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/daily_care/daily_care_screen.dart';
import '../../features/family/family_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/meds/meds_vitals_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/profile/my_profile_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/tools/tools_screen.dart';
import '../providers/app_providers.dart';
import '../theme/app_colors.dart';
import '../widgets/pressable_scale.dart';
import '../widgets/quick_log_sheet.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/home',
  routes: [
    GoRoute(
      path: '/onboarding-replay',
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        transitionDuration: const Duration(milliseconds: 240),
        child: const OnboardingScreen(isReplay: true),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    ),
    GoRoute(
      path: '/profile',
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        transitionDuration: const Duration(milliseconds: 240),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        child: const MyProfileScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.06, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    ),
    GoRoute(
      path: '/settings',
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        transitionDuration: const Duration(milliseconds: 240),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        child: const SettingsScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.06, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return _MainShellScaffold(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/meds',
              builder: (context, state) => const MedsVitalsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/daily-care',
              builder: (context, state) => const DailyCareScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/tools',
              builder: (context, state) => const ToolsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/family',
              builder: (context, state) => const FamilyScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);

class _MainShellScaffold extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;

  const _MainShellScaffold({required this.navigationShell});

  @override
  ConsumerState<_MainShellScaffold> createState() => _MainShellScaffoldState();
}

class _MainShellScaffoldState extends ConsumerState<_MainShellScaffold> {
  bool _dialOpen = false;

  void _openQuickLog(String initialType) {
    setState(() => _dialOpen = false);
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuickLogSheet(initialType: initialType),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBn = ref.watch(appSettingsProvider).isBengali;
    final currentIndex = widget.navigationShell.currentIndex;
    final bgColor = isDark ? AppColors.backgroundDark : AppColors.backgroundLight;

    final navItems = [
      (Icons.home_rounded, isBn ? 'হোম' : 'Home'),
      (Icons.medication_rounded, isBn ? 'ওষুধ' : 'Meds'),
      (Icons.wb_sunny_rounded, isBn ? 'দৈনিক' : 'Daily'),
      (Icons.grid_view_rounded, isBn ? 'টুলস' : 'Tools'),
      (Icons.family_restroom_rounded, isBn ? 'পরিবার' : 'Family'),
    ];

    return Scaffold(
      body: Stack(
        children: [
          widget.navigationShell,

          // Speed-dial backdrop blur
          if (_dialOpen)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _dialOpen = false),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.22),
                  ),
                ),
              ),
            ),

          // Opaque bottom safe area + soft top fade so scrolling text NEVER bleeds under/below dock
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 22,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          bgColor.withValues(alpha: 0.0),
                          bgColor,
                        ],
                      ),
                    ),
                  ),
                  Container(
                    height: 82 + MediaQuery.of(context).padding.bottom,
                    color: bgColor,
                  ),
                ],
              ),
            ),
          ),

          // Speed-dial mini pills
          if (_dialOpen)
            Positioned(
              right: 20,
              bottom: 162,
              child: SafeArea(
                top: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _dialPill(
                      label: isBn ? 'পানি লগ (+250ml)' : 'Log Water',
                      icon: Icons.water_drop_rounded,
                      color: AppColors.info,
                      onTap: () => _openQuickLog('water'),
                    ),
                    const SizedBox(height: 10),
                    _dialPill(
                      label: isBn ? 'রক্তচাপ / সুগার' : 'Log BP / Sugar',
                      icon: Icons.favorite_rounded,
                      color: AppColors.danger,
                      onTap: () => _openQuickLog('bp'),
                    ),
                    const SizedBox(height: 10),
                    _dialPill(
                      label: isBn ? 'জ্বর লগ (°F)' : 'Log Fever',
                      icon: Icons.thermostat_rounded,
                      color: AppColors.purple,
                      onTap: () => _openQuickLog('temp'),
                    ),
                    const SizedBox(height: 10),
                    _dialPill(
                      label: isBn ? 'লক্ষণ লগ' : 'Log Symptom',
                      icon: Icons.healing_rounded,
                      color: AppColors.primary,
                      onTap: () => _openQuickLog('symptom'),
                    ),
                  ],
                ),
              ),
            ),

          // Animated Speed-Dial FAB
          Positioned(
            right: 20,
            bottom: 92,
            child: SafeArea(
              top: false,
              child: PressableScale(
                onTap: () {
                  HapticFeedback.lightImpact();
                  setState(() => _dialOpen = !_dialOpen);
                },
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.primaryDark : AppColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: AnimatedRotation(
                    turns: _dialOpen ? 0.125 : 0.0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      Icons.add_rounded,
                      size: 28,
                      color: isDark ? const Color(0xFF042F2E) : Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Solid Floating Pill Bottom Navigation Dock
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: SafeArea(
              top: false,
              child: Container(
                height: 66,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                decoration: BoxDecoration(
                  color: (isDark ? AppColors.cardDark : AppColors.cardLight)
                      .withValues(alpha: 0.99),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.09),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final itemWidth = constraints.maxWidth / navItems.length;
                    final alignX = -1.0 + (2.0 * currentIndex / (navItems.length - 1));

                    return Stack(
                      children: [
                        AnimatedAlign(
                          alignment: Alignment(alignX, 0),
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          child: Container(
                            width: itemWidth,
                            height: double.infinity,
                            decoration: BoxDecoration(
                              color: (isDark ? AppColors.primaryDark : AppColors.primary)
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(22),
                            ),
                          ),
                        ),
                        Row(
                          children: List.generate(navItems.length, (i) {
                            final active = i == currentIndex;
                            final color = active
                                ? (isDark ? AppColors.primaryDark : AppColors.primary)
                                : (isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight);
                            return Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  if (_dialOpen) setState(() => _dialOpen = false);
                                  HapticFeedback.selectionClick();
                                  widget.navigationShell.goBranch(
                                    i,
                                    initialLocation: i == currentIndex,
                                  );
                                },
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AnimatedScale(
                                      scale: active ? 1.12 : 1.0,
                                      duration: const Duration(milliseconds: 220),
                                      curve: Curves.easeOutBack,
                                      child: Icon(
                                        navItems[i].$1,
                                        size: 22,
                                        color: color,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      navItems[i].$2,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight:
                                            active ? FontWeight.w800 : FontWeight.w600,
                                        color: color,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dialPill({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppColors.softCardShadow(isDark),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(width: 10),
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 17, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
