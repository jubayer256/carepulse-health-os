import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/pressable_scale.dart';

class PinKeypadSheet extends ConsumerStatefulWidget {
  final bool disableMode;

  const PinKeypadSheet({super.key, this.disableMode = false});

  @override
  ConsumerState<PinKeypadSheet> createState() => _PinKeypadSheetState();
}

class _PinKeypadSheetState extends ConsumerState<PinKeypadSheet>
    with SingleTickerProviderStateMixin {
  String _firstPin = '';
  String _entered = '';
  bool _confirmStep = false;
  String? _errorMsg;
  late final AnimationController _shakeCtrl;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    super.dispose();
  }

  void _triggerShake(String msg) {
    HapticFeedback.heavyImpact();
    setState(() {
      _errorMsg = msg;
      _entered = '';
    });
    _shakeCtrl.forward(from: 0);
  }

  Future<void> _onDigit(String d) async {
    if (_entered.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() {
      _errorMsg = null;
      _entered += d;
    });

    if (_entered.length == 4) {
      await Future.delayed(const Duration(milliseconds: 120));
      if (!mounted) return;

      if (widget.disableMode) {
        final ok = ref.read(appSettingsProvider.notifier).verifyPin(_entered);
        if (ok) {
          await ref.read(appSettingsProvider.notifier).setPinLock(false, pin: '');
          await ref.read(appSettingsProvider.notifier).toggleBiometric(false);
          if (!mounted) return;
          Navigator.of(context).pop(true);
          AppToast.show(context, 'PIN Lock disabled ✓');
        } else {
          _triggerShake('Incorrect PIN. Try again.');
        }
        return;
      }

      if (!_confirmStep) {
        setState(() {
          _firstPin = _entered;
          _entered = '';
          _confirmStep = true;
        });
      } else {
        if (_entered == _firstPin) {
          await ref.read(appSettingsProvider.notifier).setPinLock(true, pin: _entered);
          if (!mounted) return;
          Navigator.of(context).pop(true);
          AppToast.show(context, '4-Digit PIN Lock enabled ✓');
        } else {
          _triggerShake('PINs do not match. Re-enter.');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final title = widget.disableMode
        ? 'Verify Current PIN'
        : (_confirmStep ? 'Confirm 4-Digit PIN' : 'Create 4-Digit PIN');

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 14),
        AnimatedBuilder(
          animation: _shakeCtrl,
          builder: (context, child) {
            final offset = math.sin(_shakeCtrl.value * math.pi * 4) * 10;
            return Transform.translate(offset: Offset(offset, 0), child: child);
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (i) {
              final filled = i < _entered.length;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                margin: const EdgeInsets.symmetric(horizontal: 10),
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled
                      ? (_errorMsg != null ? AppColors.danger : AppColors.primary)
                      : (isDark ? AppColors.inputFillDark : const Color(0xFFDDE5E3)),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 20,
          child: _errorMsg != null
              ? Text(
                  _errorMsg!,
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                )
              : null,
        ),
        const SizedBox(height: 10),
        _NumericKeypad(
          onDigit: _onDigit,
          onBackspace: () {
            if (_entered.isEmpty) return;
            HapticFeedback.selectionClick();
            setState(() => _entered = _entered.substring(0, _entered.length - 1));
          },
        ),
      ],
    );
  }
}

class PinLockGateScreen extends ConsumerStatefulWidget {
  final VoidCallback onUnlocked;

  const PinLockGateScreen({super.key, required this.onUnlocked});

  @override
  ConsumerState<PinLockGateScreen> createState() => _PinLockGateScreenState();
}

class _PinLockGateScreenState extends ConsumerState<PinLockGateScreen>
    with SingleTickerProviderStateMixin {
  String _entered = '';
  String? _error;
  late final AnimationController _shakeCtrl;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(appSettingsProvider).biometricEnabled) {
        _tryBiometric();
      }
    });
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    super.dispose();
  }

  Future<void> _tryBiometric() async {
    try {
      final auth = LocalAuthentication();
      final ok = await auth.authenticate(
        localizedReason: 'Unlock CarePulse Health OS',
        options: const AuthenticationOptions(biometricOnly: true),
      );
      if (ok && mounted) widget.onUnlocked();
    } catch (_) {}
  }

  void _onDigit(String d) {
    if (_entered.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() {
      _error = null;
      _entered += d;
    });
    if (_entered.length == 4) {
      final ok = ref.read(appSettingsProvider.notifier).verifyPin(_entered);
      if (ok) {
        widget.onUnlocked();
      } else {
        HapticFeedback.heavyImpact();
        setState(() {
          _error = 'Incorrect PIN';
          _entered = '';
        });
        _shakeCtrl.forward(from: 0);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bioEnabled = ref.watch(appSettingsProvider).biometricEnabled;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.lock_rounded,
                    size: 30, color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              Text(
                'Unlock CarePulse',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Enter your 4-digit PIN to continue',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
              AnimatedBuilder(
                animation: _shakeCtrl,
                builder: (context, child) {
                  final offset = math.sin(_shakeCtrl.value * math.pi * 4) * 10;
                  return Transform.translate(
                      offset: Offset(offset, 0), child: child);
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    final filled = i < _entered.length;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled
                            ? (_error != null
                                ? AppColors.danger
                                : AppColors.primary)
                            : (isDark
                                ? AppColors.inputFillDark
                                : const Color(0xFFDDE5E3)),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 20,
                child: _error != null
                    ? Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 16),
              _NumericKeypad(
                onDigit: _onDigit,
                onBackspace: () {
                  if (_entered.isEmpty) return;
                  setState(() =>
                      _entered = _entered.substring(0, _entered.length - 1));
                },
                leadingAction: bioEnabled
                    ? IconButton(
                        onPressed: _tryBiometric,
                        icon: const Icon(Icons.fingerprint_rounded,
                            size: 28, color: AppColors.primary),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NumericKeypad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final Widget? leadingAction;

  const _NumericKeypad({
    required this.onDigit,
    required this.onBackspace,
    this.leadingAction,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Widget keyBtn(String label) {
      return PressableScale(
        onTap: () => onDigit(label),
        child: Container(
          width: 68,
          height: 54,
          decoration: BoxDecoration(
            color: isDark ? AppColors.inputFillDark : AppColors.inputFillLight,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: Text(
              label,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ]) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: row.map(keyBtn).toList(),
          ),
          const SizedBox(height: 10),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            SizedBox(width: 68, height: 54, child: Center(child: leadingAction)),
            keyBtn('0'),
            SizedBox(
              width: 68,
              height: 54,
              child: Center(
                child: IconButton(
                  onPressed: onBackspace,
                  icon: const Icon(Icons.backspace_outlined, size: 22),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
