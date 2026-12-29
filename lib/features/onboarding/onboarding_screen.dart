import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/medical_ranges.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/language_pill_toggle.dart';
import '../../core/widgets/pressable_scale.dart';
import 'widgets/carepulse_emblem.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  final bool isReplay;

  const OnboardingScreen({super.key, this.isReplay = false});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageCtrl = PageController();
  final _stepVN = ValueNotifier<int>(0);

  // Step 2: Gender
  final _genderVN = ValueNotifier<String?>(null);

  // Step 3: Profile Setup
  final _nameCtrl = TextEditingController();
  final _heightCtrl = TextEditingController(text: '170');
  final _weightCtrl = TextEditingController(text: '68');
  final _avatarColorVN = ValueNotifier<int>(0xFF0D9488);
  final _displayNameVN = ValueNotifier<String>('');
  final _dobVN = ValueNotifier<DateTime>(DateTime(1995, 1, 1));
  final _bmiInputVN = ValueNotifier<(double h, double w)>((170.0, 68.0));
  final _bloodGroupVN = ValueNotifier<String>('O+');

  // Step 4: Health Mode & Focus Chips
  final _healthModeVN = ValueNotifier<String>('standard');
  final _focusCardsVN = ValueNotifier<Set<String>>({
    'hydration',
    'steps',
    'sleep',
    'medicines',
    'insights',
    'quick_modules',
  });

  // Step 5: Starter Plan Goals & Launch Overlay
  final _waterGoalVN = ValueNotifier<int>(2500);
  final _stepsGoalVN = ValueNotifier<int>(8000);
  final _sleepGoalVN = ValueNotifier<double>(7.5);
  final _launchingVN = ValueNotifier<bool>(false);
  final _launchDoneVN = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(() {
      _displayNameVN.value = _nameCtrl.text.trim();
    });
    _heightCtrl.addListener(_updateBmi);
    _weightCtrl.addListener(_updateBmi);

    if (widget.isReplay) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _prefillExisting());
    }
  }

  void _updateBmi() {
    final h = double.tryParse(_heightCtrl.text.trim()) ?? 170.0;
    final w = double.tryParse(_weightCtrl.text.trim()) ?? 68.0;
    _bmiInputVN.value = (h, w);
  }

  Future<void> _prefillExisting() async {
    final p = ref.read(activeProfileProvider).valueOrNull;
    if (p == null || !mounted) return;
    _nameCtrl.text = p['name']?.toString() ?? '';
    _genderVN.value = p['gender']?.toString() ?? 'Male';
    _avatarColorVN.value = (p['avatar_color'] as int?) ?? 0xFF0D9488;
    _bloodGroupVN.value = p['blood_group']?.toString() ?? 'O+';
    _heightCtrl.text = ((p['height_cm'] as num?)?.toDouble() ?? 170.0).toStringAsFixed(0);
    _weightCtrl.text = ((p['weight_kg'] as num?)?.toDouble() ?? 68.0).toStringAsFixed(0);
    final parsedDob = DateTime.tryParse(p['dob']?.toString() ?? '');
    if (parsedDob != null) _dobVN.value = parsedDob;
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _stepVN.dispose();
    _genderVN.dispose();
    _nameCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _avatarColorVN.dispose();
    _displayNameVN.dispose();
    _dobVN.dispose();
    _bmiInputVN.dispose();
    _bloodGroupVN.dispose();
    _healthModeVN.dispose();
    _focusCardsVN.dispose();
    _waterGoalVN.dispose();
    _stepsGoalVN.dispose();
    _sleepGoalVN.dispose();
    _launchingVN.dispose();
    _launchDoneVN.dispose();
    super.dispose();
  }

  void _goToStep(int index) {
    FocusScope.of(context).unfocus();
    if (index == 4) {
      // Auto-calculate sensible starter goals entering Step 5
      final w = double.tryParse(_weightCtrl.text.trim()) ?? 68.0;
      final calcWater = (((w * 34).round() / 100).round() * 100).clamp(1800, 3500);
      _waterGoalVN.value = calcWater;
      _stepsGoalVN.value = _healthModeVN.value == 'senior' ? 5000 : 8000;
      _sleepGoalVN.value = 7.5;
    }
    _stepVN.value = index;
    _pageCtrl.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _selectHealthMode(String mode) {
    HapticFeedback.selectionClick();
    _healthModeVN.value = mode;
    switch (mode) {
      case 'bp_diabetes':
        _focusCardsVN.value = {
          'hydration',
          'medicines',
          'bp_sugar',
          'next_medicine',
          'insights',
        };
      case 'fitness':
        _focusCardsVN.value = {
          'hydration',
          'steps',
          'sleep',
          'insights',
          'quick_modules',
        };
      case 'senior':
        _focusCardsVN.value = {
          'medicines',
          'next_medicine',
          'hydration',
          'bp_sugar',
          'insights',
        };
      case 'desk':
        _focusCardsVN.value = {
          'hydration',
          'sleep',
          'steps',
          'insights',
          'quick_modules',
        };
      case 'womens':
        _focusCardsVN.value = {
          'hydration',
          'sleep',
          'steps',
          'medicines',
          'insights',
        };
      default:
        _focusCardsVN.value = {
          'hydration',
          'steps',
          'sleep',
          'medicines',
          'next_medicine',
          'insights',
          'quick_modules',
        };
    }
  }

  Future<void> _finishOnboarding() async {
    if (_launchingVN.value) return;
    HapticFeedback.mediumImpact();
    _launchingVN.value = true;

    final notifier = ref.read(appSettingsProvider.notifier);
    final profileId = ref.read(appSettingsProvider).activeProfileId;

    final name = _nameCtrl.text.trim();
    final h = double.tryParse(_heightCtrl.text.trim()) ?? 170.0;
    final w = double.tryParse(_weightCtrl.text.trim()) ?? 68.0;

    final profileUpdate = <String, dynamic>{
      'gender': _genderVN.value ?? 'Male',
      'dob': DateFormat('yyyy-MM-dd').format(_dobVN.value),
      'height_cm': h,
      'weight_kg': w,
      'blood_group': _bloodGroupVN.value,
      'active_mode': _healthModeVN.value,
      'avatar_color': _avatarColorVN.value,
    };
    if (name.isNotEmpty) {
      profileUpdate['name'] = name;
      profileUpdate['nickname'] = name;
    }

    await AppDatabase.instance.updateProfile(profileId, profileUpdate);
    await notifier.setWaterGoal(_waterGoalVN.value);
    await notifier.setStepsGoal(_stepsGoalVN.value);
    await notifier.setSleepGoal(_sleepGoalVN.value);
    await notifier.toggleSeniorMode(_healthModeVN.value == 'senior');

    final allCards = {
      'hydration',
      'steps',
      'sleep',
      'medicines',
      'bp_sugar',
      'next_medicine',
      'insights',
      'quick_modules',
    };
    final hidden = allCards.difference(_focusCardsVN.value);
    await notifier.setHiddenCards(hidden);

    ref.read(dataRefreshTickProvider.notifier).state++;

    await Future.delayed(const Duration(milliseconds: 520));
    if (!mounted) return;
    _launchDoneVN.value = true;
    HapticFeedback.lightImpact();

    await Future.delayed(const Duration(milliseconds: 420));
    if (!mounted) return;

    if (widget.isReplay) {
      Navigator.of(context).pop();
    } else {
      await notifier.setOnboardingCompleted(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.watch(appSettingsProvider);
    final isBn = settings.isBengali;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        body: Stack(
          children: [
            SafeArea(
              child: Column(
                children: [
                  // Top Bar: Back + Animated 5-Segment Progress Bar + Language/Skip
                  ValueListenableBuilder<int>(
                    valueListenable: _stepVN,
                    builder: (context, step, _) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                        child: Row(
                          children: [
                            if (step > 0 || widget.isReplay)
                              PressableScale(
                                onTap: () {
                                  if (step > 0) {
                                    _goToStep(step - 1);
                                  } else if (widget.isReplay) {
                                    Navigator.of(context).pop();
                                  }
                                },
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: isDark ? AppColors.cardDark : Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isDark
                                          ? AppColors.borderDark
                                          : AppColors.borderLight,
                                    ),
                                  ),
                                  child: const Icon(Icons.arrow_back_rounded, size: 19),
                                ),
                              )
                            else
                              const SizedBox(width: 38),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Row(
                                children: List.generate(5, (i) {
                                  final active = i <= step;
                                  return Expanded(
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 240),
                                      curve: Curves.easeOutCubic,
                                      height: 5,
                                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                                      decoration: BoxDecoration(
                                        color: active
                                            ? (isDark
                                                ? AppColors.primaryDark
                                                : AppColors.primary)
                                            : (isDark
                                                ? AppColors.inputFillDark
                                                : const Color(0xFFDDE5E3)),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                            const SizedBox(width: 12),
                            if (step == 0)
                              LanguagePillToggle(
                                isBengali: isBn,
                                onChanged: (v) => ref
                                    .read(appSettingsProvider.notifier)
                                    .toggleLanguage(v),
                              )
                            else if (step == 1 || step == 2)
                              TextButton(
                                onPressed: () => _goToStep(step + 1),
                                child: Text(
                                  isBn ? 'এড়িয়ে যান' : 'Skip',
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                              )
                            else
                              const SizedBox(width: 46),
                          ],
                        ),
                      );
                    },
                  ),

                  // 5-Step PageView
                  Expanded(
                    child: PageView(
                      controller: _pageCtrl,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _buildStep1Welcome(isDark, isBn),
                        _buildStep2Gender(isDark, isBn),
                        _buildStep3Profile(isDark, isBn),
                        _buildStep4HealthOs(isDark, isBn),
                        _buildStep5StarterPlan(isDark, isBn),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Signature ~900ms Animated Completion Overlay
            ValueListenableBuilder<bool>(
              valueListenable: _launchingVN,
              builder: (context, launching, _) {
                if (!launching) return const SizedBox.shrink();
                return Positioned.fill(
                  child: Container(
                    color: (isDark
                            ? AppColors.backgroundDark
                            : AppColors.backgroundLight)
                        .withValues(alpha: 0.96),
                    child: Center(
                      child: ValueListenableBuilder<bool>(
                        valueListenable: _launchDoneVN,
                        builder: (context, done, _) {
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedScale(
                                scale: done ? 1.08 : 0.95,
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutBack,
                                child: Container(
                                  width: 84,
                                  height: 84,
                                  decoration: BoxDecoration(
                                    color: (done
                                            ? AppColors.success
                                            : AppColors.primary)
                                        .withValues(alpha: 0.14),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    done
                                        ? Icons.check_circle_rounded
                                        : Icons.auto_awesome_rounded,
                                    size: 44,
                                    color: done
                                        ? AppColors.success
                                        : AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                child: Text(
                                  done
                                      ? (isBn ? 'সব প্রস্তুত!' : 'All set!')
                                      : (isBn
                                          ? 'আপনার হেলথ ওএস তৈরি হচ্ছে...'
                                          : 'Setting up your Health OS...'),
                                  key: ValueKey(done),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- STEP 1: WELCOME ----------------
  Widget _buildStep1Welcome(bool isDark, bool isBn) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      child: Column(
        children: [
          const Spacer(),
          const CarePulseEmblem(),
          const SizedBox(height: 24),
          Text(
            'CarePulse Health OS',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
          ),
          const SizedBox(height: 10),
          Text(
            isBn
                ? 'আপনার সম্পূর্ণ অফলাইন স্বাস্থ্য সহায়ক — ওষুধ, ভাইটালস, দৈনন্দিন অভ্যাস ও পরিবারের যত্ন এক জায়গায়।'
                : 'Your complete offline health assistant — medicines, vitals, habits & family care in one calm space.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  height: 1.45,
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                ),
          ),
          const SizedBox(height: 22),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _featurePill(
                isDark,
                Icons.shield_rounded,
                isBn ? '১০০% অফলাইন ও প্রাইভেট' : '100% Offline & Private',
              ),
              _featurePill(
                isDark,
                Icons.dashboard_customize_rounded,
                isBn ? 'মডুলার ড্যাশবোর্ড' : 'Modular Dashboard',
              ),
              _featurePill(
                isDark,
                Icons.family_restroom_rounded,
                isBn ? 'ফ্যামিলি হেলথ ভল্ট' : 'Family Health Vault',
              ),
            ],
          ),
          const Spacer(),
          _primaryCta(
            isDark: isDark,
            label: isBn ? 'শুরু করুন' : 'Get Started',
            onTap: () => _goToStep(1),
          ),
          const SizedBox(height: 10),
          Text(
            isBn
                ? 'কোনো অ্যাকাউন্টের প্রয়োজন নেই • সব তথ্য আপনার ফোনেই থাকবে'
                : 'No account required • All data stays on your device',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11.5),
          ),
        ],
      ),
    );
  }

  // ---------------- STEP 2: GENDER SELECTION ----------------
  Widget _buildStep2Gender(bool isDark, bool isBn) {
    final options = [
      ('Male', isBn ? 'পুরুষ (Male)' : 'Male', Icons.male_rounded, AppColors.primary),
      (
        'Female',
        isBn ? 'নারী (Female)' : 'Female',
        Icons.female_rounded,
        const Color(0xFFE11D48),
      ),
      (
        'Other',
        isBn ? 'অন্যান্য / বলতে চাই না' : 'Other / Prefer not to say',
        Icons.person_outline_rounded,
        AppColors.purple,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isBn ? 'আপনার সম্পর্কে বলুন' : 'Tell us about you',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            isBn
                ? 'পানির লক্ষ্য, BMI/BMR ফর্মুলা ও প্রয়োজনীয় হেলথ টুলস সাজাতে ব্যবহৃত হবে।'
                : 'Used to tailor daily hydration, BMI/BMR formulas, and relevant health tools.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: ValueListenableBuilder<String?>(
              valueListenable: _genderVN,
              builder: (context, selected, _) {
                return ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  itemCount: options.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final item = options[i];
                    final active = selected == item.$1;
                    return PressableScale(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _genderVN.value = item.$1;
                        if (item.$1 == 'Female' && _healthModeVN.value == 'standard') {
                          _selectHealthMode('womens');
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: active
                              ? item.$4.withValues(alpha: isDark ? 0.18 : 0.08)
                              : (isDark ? AppColors.cardDark : Colors.white),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: active
                                ? item.$4
                                : (isDark
                                    ? AppColors.borderDark
                                    : AppColors.borderLight),
                            width: active ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: item.$4.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(item.$3, size: 26, color: item.$4),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                item.$2,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            AnimatedScale(
                              scale: active ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 180),
                              child: Icon(Icons.check_circle_rounded,
                                  color: item.$4, size: 24),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          ValueListenableBuilder<String?>(
            valueListenable: _genderVN,
            builder: (context, selected, _) {
              return _primaryCta(
                isDark: isDark,
                enabled: selected != null,
                label: isBn ? 'এগিয়ে যান' : 'Continue',
                onTap: () => _goToStep(2),
              );
            },
          ),
        ],
      ),
    );
  }

  // ---------------- STEP 3: QUICK PROFILE SETUP ----------------
  Widget _buildStep3Profile(bool isDark, bool isBn) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isBn ? 'প্রোফাইল সেটআপ' : 'Set up your profile',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  isBn
                      ? 'ড্যাশবোর্ড ও ICE কার্ড সাজাতে সাহায্য করবে। যেকোনো সময় এডিট করা যাবে।'
                      : 'Personalize your dashboard & emergency ICE card. You can edit anytime.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
                ),
                const SizedBox(height: 16),

                // Live Avatar + Color Dots
                Center(
                  child: ValueListenableBuilder<int>(
                    valueListenable: _avatarColorVN,
                    builder: (context, col, _) {
                      return Column(
                        children: [
                          ValueListenableBuilder<String>(
                            valueListenable: _displayNameVN,
                            builder: (context, name, _) {
                              final ch =
                                  name.isNotEmpty ? name[0].toUpperCase() : 'C';
                              return CircleAvatar(
                                radius: 34,
                                backgroundColor: Color(col),
                                child: Text(
                                  ch,
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 10,
                            children: [
                              0xFF0D9488,
                              0xFF0284C7,
                              0xFF7C3AED,
                              0xFFE11D48,
                              0xFFD97706,
                            ].map((c) {
                              final active = col == c;
                              return GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  _avatarColorVN.value = c;
                                },
                                child: Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: Color(c),
                                    shape: BoxShape.circle,
                                    border: active
                                        ? Border.all(color: Colors.white, width: 2)
                                        : null,
                                  ),
                                  child: active
                                      ? const Icon(Icons.check_rounded,
                                          size: 14, color: Colors.white)
                                      : null,
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),

                AppTextField(
                  label: isBn ? 'পূর্ণ নাম' : 'Full Name',
                  controller: _nameCtrl,
                  hintText: 'e.g., Jubayer',
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),

                // DOB Date Picker Pill
                ValueListenableBuilder<DateTime>(
                  valueListenable: _dobVN,
                  builder: (context, dob, _) {
                    final now = DateTime.now();
                    var age = now.year - dob.year;
                    if (now.month < dob.month ||
                        (now.month == dob.month && now.day < dob.day)) {
                      age--;
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 6),
                          child: Text(
                            isBn ? 'জন্মতারিখ' : 'Date of Birth',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        PressableScale(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: dob,
                              firstDate: DateTime(1920),
                              lastDate: DateTime.now(),
                            );
                            if (picked != null && mounted) _dobVN.value = picked;
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 13),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.inputFillDark
                                  : AppColors.inputFillLight,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today_rounded,
                                    size: 18, color: AppColors.primary),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    DateFormat('dd MMM yyyy').format(dob),
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${age.clamp(0, 120)} yrs',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'Height (cm)',
                        controller: _heightCtrl,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppTextField(
                        label: 'Weight (kg)',
                        controller: _weightCtrl,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        textInputAction: TextInputAction.done,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Compact Live BMI Badge underneath
                ValueListenableBuilder<(double, double)>(
                  valueListenable: _bmiInputVN,
                  builder: (context, hw, _) {
                    final hM = hw.$1 / 100.0;
                    final bmi = hM > 0 ? hw.$2 / (hM * hM) : 0.0;
                    final eval = MedicalRanges.evaluateBmi(bmi);
                    return Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: eval.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.monitor_weight_rounded,
                              size: 16, color: eval.color),
                          const SizedBox(width: 6),
                          Text(
                            'BMI ${bmi.toStringAsFixed(1)} • ${isBn ? eval.labelBn : eval.labelEn}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: eval.color,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),

                Text(
                  isBn ? 'রক্তের গ্রুপ (ঐচ্ছিক)' : 'Blood Group (Optional)',
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<String>(
                  valueListenable: _bloodGroupVN,
                  builder: (context, bg, _) {
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
                              .map((item) {
                        final active = bg == item;
                        return PressableScale(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _bloodGroupVN.value = item;
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.danger
                                  : (isDark
                                      ? AppColors.inputFillDark
                                      : AppColors.inputFillLight),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              item,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: active ? Colors.white : null,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: _primaryCta(
              isDark: isDark,
              label: isBn ? 'এগিয়ে যান' : 'Continue',
              onTap: () => _goToStep(3),
            ),
          ),
        ),
      ],
    );
  }

  // ---------------- STEP 4: BUILD YOUR HEALTH OS ----------------
  Widget _buildStep4HealthOs(bool isDark, bool isBn) {
    final isFemale = _genderVN.value == 'Female';
    final modes = [
      if (isFemale)
        (
          'womens',
          isBn ? 'নারী ও সাইকেল কেয়ার' : "Women's Care",
          'Suggested',
          Icons.spa_rounded,
          const Color(0xFFE11D48),
        ),
      (
        'standard',
        isBn ? 'দৈনন্দিন সুস্থতা' : 'Everyday Wellness',
        'Hydration • Steps • Sleep',
        Icons.auto_awesome_rounded,
        AppColors.primary,
      ),
      (
        'bp_diabetes',
        isBn ? 'রক্তচাপ ও ডায়াবেটিস' : 'BP & Diabetes Care',
        'Vitals • Meds • PDF',
        Icons.favorite_rounded,
        AppColors.danger,
      ),
      (
        'fitness',
        isBn ? 'ফিটনেস ও অ্যাক্টিভ' : 'Fitness & Active',
        'Steps • Hydration • BMI',
        Icons.directions_run_rounded,
        AppColors.success,
      ),
      (
        'senior',
        isBn ? 'সিনিয়র ইজি মোড' : 'Senior Easy Mode',
        'Large Text • Meds Focus',
        Icons.elderly_rounded,
        AppColors.purple,
      ),
      (
        'desk',
        isBn ? 'স্টুডেন্ট / ডেস্ক কেয়ার' : 'Student / Desk Care',
        'Eye Break • Water • Sleep',
        Icons.laptop_mac_rounded,
        AppColors.info,
      ),
      if (!isFemale)
        (
          'womens',
          isBn ? 'নারী ও সাইকেল কেয়ার' : "Women's Care",
          'Cycle & Wellness',
          Icons.spa_rounded,
          const Color(0xFFE11D48),
        ),
    ];

    final focusChips = {
      'hydration': isBn ? 'পানি পান' : 'Hydration',
      'steps': isBn ? 'হাঁটা' : 'Steps',
      'sleep': isBn ? 'ঘুম' : 'Sleep',
      'medicines': isBn ? 'ওষুধ' : 'Medicines',
      'bp_sugar': isBn ? 'রক্তচাপ ও সুগার' : 'BP & Sugar',
      'insights': isBn ? 'স্মার্ট ইনসাইটস' : 'Insights',
      'quick_modules': isBn ? 'দ্রুত মডিউল' : 'Quick Modules',
    };

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isBn ? 'আপনার হেলথ ওএস সাজান' : 'Build your Health OS',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  isBn
                      ? 'আপনার জীবনধারার সাথে মানানসই মোড বেছে নিন — হোম স্ক্রিন অটোমেটিক সাজবে।'
                      : 'Choose a mode that fits your lifestyle — your home screen adapts automatically.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
                ),
                const SizedBox(height: 16),

                ValueListenableBuilder<String>(
                  valueListenable: _healthModeVN,
                  builder: (context, selectedMode, _) {
                    return Column(
                      children: [
                        for (var i = 0; i < modes.length; i += 2) ...[
                          Row(
                            children: [
                              Expanded(
                                child: _modeCard(isDark, modes[i], selectedMode),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: i + 1 < modes.length
                                    ? _modeCard(isDark, modes[i + 1], selectedMode)
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),

                Text(
                  isBn ? 'হোম স্ক্রিনে যা যা থাকবে' : 'Also include on my Home',
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<Set<String>>(
                  valueListenable: _focusCardsVN,
                  builder: (context, activeSet, _) {
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: focusChips.entries.map((e) {
                        final active = activeSet.contains(e.key);
                        return PressableScale(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            final next = Set<String>.from(activeSet);
                            if (active && next.length > 1) {
                              next.remove(e.key);
                            } else {
                              next.add(e.key);
                            }
                            _focusCardsVN.value = next;
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: active
                                  ? (isDark
                                      ? AppColors.primaryDark
                                      : AppColors.primary)
                                  : (isDark
                                      ? AppColors.inputFillDark
                                      : AppColors.inputFillLight),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              e.value,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: active
                                    ? (isDark
                                        ? const Color(0xFF042F2E)
                                        : Colors.white)
                                    : null,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: _primaryCta(
              isDark: isDark,
              label: isBn ? 'এগিয়ে যান' : 'Continue',
              onTap: () => _goToStep(4),
            ),
          ),
        ),
      ],
    );
  }

  Widget _modeCard(
    bool isDark,
    (String id, String title, String sub, IconData icon, Color color) item,
    String selectedId,
  ) {
    final active = item.$1 == selectedId;
    return PressableScale(
      onTap: () => _selectHealthMode(item.$1),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: active
              ? item.$5.withValues(alpha: isDark ? 0.18 : 0.09)
              : (isDark ? AppColors.cardDark : Colors.white),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: active
                ? item.$5
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
            width: active ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: item.$5.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(item.$4, size: 18, color: item.$5),
                ),
                if (active)
                  Icon(Icons.check_circle_rounded, size: 18, color: item.$5),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.$2,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
            const SizedBox(height: 2),
            Text(
              item.$3,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: item.$3 == 'Suggested' ? FontWeight.w800 : FontWeight.w500,
                color: item.$3 == 'Suggested' ? item.$5 : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- STEP 5: SMART STARTER PLAN ----------------
  Widget _buildStep5StarterPlan(bool isDark, bool isBn) {
    final name = _nameCtrl.text.trim();
    final greetingLine = isBn
        ? (name.isEmpty ? 'আপনার জন্য সাজানো' : '$name-এর জন্য সাজানো')
        : (name.isEmpty ? 'Tailored for you' : 'Tailored for $name');

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isBn ? 'আপনার দৈনিক প্ল্যান প্রস্তুত' : 'Your daily plan is ready',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  greetingLine,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 16),

                // Editable Goals Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.cardDark : Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: isDark ? AppColors.borderDark : AppColors.borderLight,
                    ),
                  ),
                  child: Column(
                    children: [
                      ValueListenableBuilder<int>(
                        valueListenable: _waterGoalVN,
                        builder: (context, ml, _) {
                          return _goalStepperRow(
                            icon: Icons.water_drop_rounded,
                            color: AppColors.info,
                            label: isBn ? 'দৈনিক পানি' : 'Daily Water',
                            valueText: '$ml ml',
                            onDec: () => _waterGoalVN.value =
                                (ml - 250).clamp(1000, 5000),
                            onInc: () => _waterGoalVN.value =
                                (ml + 250).clamp(1000, 5000),
                          );
                        },
                      ),
                      const Divider(height: 22),
                      ValueListenableBuilder<int>(
                        valueListenable: _stepsGoalVN,
                        builder: (context, st, _) {
                          return _goalStepperRow(
                            icon: Icons.directions_walk_rounded,
                            color: AppColors.success,
                            label: isBn ? 'দৈনিক হাঁটা' : 'Daily Steps',
                            valueText: '$st',
                            onDec: () => _stepsGoalVN.value =
                                (st - 500).clamp(2000, 20000),
                            onInc: () => _stepsGoalVN.value =
                                (st + 500).clamp(2000, 20000),
                          );
                        },
                      ),
                      const Divider(height: 22),
                      ValueListenableBuilder<double>(
                        valueListenable: _sleepGoalVN,
                        builder: (context, hrs, _) {
                          return _goalStepperRow(
                            icon: Icons.bedtime_rounded,
                            color: AppColors.purple,
                            label: isBn ? 'দৈনিক ঘুম' : 'Daily Sleep',
                            valueText: '${hrs.toStringAsFixed(1)} hrs',
                            onDec: () => _sleepGoalVN.value =
                                (hrs - 0.5).clamp(5.0, 10.0),
                            onInc: () => _sleepGoalVN.value =
                                (hrs + 0.5).clamp(5.0, 10.0),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _featurePill(
                      isDark,
                      Icons.auto_awesome_rounded,
                      'Mode: ${_healthModeVN.value.toUpperCase()}',
                    ),
                    _featurePill(
                      isDark,
                      Icons.widgets_rounded,
                      '${_focusCardsVN.value.length} Home Cards',
                    ),
                    _featurePill(
                      isDark,
                      Icons.verified_user_rounded,
                      isBn ? '১০০% অফলাইন ভল্ট প্রস্তুত' : '100% Offline Vault Ready',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: _primaryCta(
              isDark: isDark,
              label: isBn ? 'CarePulse ব্যবহার শুরু করুন' : 'Start Using CarePulse',
              onTap: _finishOnboarding,
            ),
          ),
        ),
      ],
    );
  }

  Widget _goalStepperRow({
    required IconData icon,
    required Color color,
    required String label,
    required String valueText,
    required VoidCallback onDec,
    required VoidCallback onInc,
  }) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 19, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(
                valueText,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () {
            HapticFeedback.selectionClick();
            onDec();
          },
          icon: const Icon(Icons.remove_circle_outline_rounded),
        ),
        IconButton(
          onPressed: () {
            HapticFeedback.selectionClick();
            onInc();
          },
          icon: const Icon(Icons.add_circle_outline_rounded),
        ),
      ],
    );
  }

  Widget _featurePill(bool isDark, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _primaryCta({
    required bool isDark,
    required String label,
    required VoidCallback onTap,
    bool enabled = true,
  }) {
    return PressableScale(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          color: enabled
              ? (isDark ? AppColors.primaryDark : AppColors.primary)
              : (isDark ? AppColors.inputFillDark : const Color(0xFFDDE5E3)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: enabled
                  ? (isDark ? const Color(0xFF042F2E) : Colors.white)
                  : Colors.grey,
            ),
          ),
        ),
      ),
    );
  }
}
