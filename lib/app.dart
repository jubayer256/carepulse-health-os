import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/constants/app_constants.dart';
import 'core/providers/app_providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/settings/widgets/pin_lock_widgets.dart';

class CarePulseApp extends ConsumerStatefulWidget {
  const CarePulseApp({super.key});

  @override
  ConsumerState<CarePulseApp> createState() => _CarePulseAppState();
}

class _CarePulseAppState extends ConsumerState<CarePulseApp>
    with WidgetsBindingObserver {
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      if (ref.read(appSettingsProvider).pinLockEnabled) {
        setState(() => _unlocked = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final locked = settings.pinLockEnabled && !_unlocked;

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      themeMode: settings.themeMode,
      theme: AppTheme.light(
        isBengali: settings.isBengali,
        seniorMode: settings.seniorMode,
      ),
      darkTheme: AppTheme.dark(
        isBengali: settings.isBengali,
        seniorMode: settings.seniorMode,
      ),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
        Locale('bn'),
      ],
      routerConfig: appRouter,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        final scale = settings.seniorMode ? 1.22 : 1.0;

        Widget content;
        if (!settings.hasCompletedOnboarding) {
          content = const OnboardingScreen(
            key: ValueKey('onboarding'),
            isReplay: false,
          );
        } else if (locked) {
          content = PinLockGateScreen(
            key: const ValueKey('pin_lock'),
            onUnlocked: () => setState(() => _unlocked = true),
          );
        } else {
          content = KeyedSubtree(
            key: const ValueKey('main_app'),
            child: child ?? const SizedBox.shrink(),
          );
        }

        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: TextScaler.linear(scale),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutCubic,
            transitionBuilder: (widget, anim) {
              return FadeTransition(
                opacity: anim,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.96, end: 1.0).animate(anim),
                  child: widget,
                ),
              );
            },
            child: content,
          ),
        );
      },
    );
  }
}
