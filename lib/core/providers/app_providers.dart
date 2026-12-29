import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../database/app_database.dart';

const List<String> defaultDashboardOrder = [
  'hydration',
  'steps',
  'sleep',
  'medicines',
  'bp_sugar',
  'next_medicine',
  'insights',
  'quick_modules',
];

class AppSettingsState {
  final ThemeMode themeMode;
  final String accentTheme; // 'teal' | 'blue' | 'violet' | 'coral'
  final bool seniorMode;
  final bool isBengali;
  final bool reduceAnimations;
  final bool hapticFeedback;
  final int activeProfileId;

  // Daily Goals
  final int waterGoalMl;
  final int stepsGoal;
  final double sleepGoalHours;
  final int caloriesGoal;
  final int caffeineLimitMg;
  final int glassSizeMl;

  // Units & Format
  final String weightUnit; // 'kg' | 'lb'
  final String heightUnit; // 'cm' | 'ft-in'
  final String sugarUnit; // 'mmol/L' | 'mg/dL'
  final String tempUnit; // '°F' | '°C'
  final String waterUnit; // 'ml' | 'oz'
  final bool timeFormat24h;
  final String firstDayOfWeek; // 'Saturday' | 'Sunday' | 'Monday'

  // Notifications & Reminders
  final bool notificationsEnabled;
  final bool medRemindersEnabled;
  final int snoozeMinutes;
  final int hydrationIntervalMin; // 0 = off, 30, 60, 90, 120
  final String quietStart;
  final String quietEnd;
  final bool ramadanMode;
  final bool eyeCareReminder;
  final bool postureReminder;
  final bool reminderSound;

  // Privacy & Security
  final bool hasCompletedOnboarding;
  final bool pinLockEnabled;
  final String pinCode;
  final bool biometricEnabled;
  final bool privacyMaskEnabled;
  final String lastBackupAt;

  // Dashboard Customization
  final String dashboardLayout; // 'grid' | 'list'
  final List<String> dashboardOrder;
  final Set<String> hiddenCards;
  final Set<String> favoriteFoods;
  final Set<String> hiddenFoods;

  // Daily Hub: Fasting & Dental Care
  final String fastingStartIso;
  final int fastingTargetHours;
  final String brushAmDate;
  final String brushPmDate;
  final String flossDate;
  final String brushReplacedIso;

  // V6 Clinical, Emergency & Women's Care
  final String currencySymbol;
  final String emergencyNumber;
  final int inhalerPuffsRemaining;
  final int inhalerCapacity;
  final String lastFeverDoseIso;
  final bool womensCareEnabled;
  final bool pregnancyModeEnabled;
  final int pregnancyWeek;
  final Set<String> hospitalBagChecked;

  const AppSettingsState({
    this.themeMode = ThemeMode.system,
    this.accentTheme = 'teal',
    this.seniorMode = false,
    this.isBengali = false,
    this.reduceAnimations = false,
    this.hapticFeedback = true,
    this.activeProfileId = 1,
    this.waterGoalMl = AppConstants.defaultWaterTargetMl,
    this.stepsGoal = AppConstants.defaultStepsTarget,
    this.sleepGoalHours = AppConstants.defaultSleepTargetHours,
    this.caloriesGoal = 2000,
    this.caffeineLimitMg = 400,
    this.glassSizeMl = 250,
    this.weightUnit = 'kg',
    this.heightUnit = 'cm',
    this.sugarUnit = 'mmol/L',
    this.tempUnit = '°F',
    this.waterUnit = 'ml',
    this.timeFormat24h = false,
    this.firstDayOfWeek = 'Saturday',
    this.notificationsEnabled = true,
    this.medRemindersEnabled = true,
    this.snoozeMinutes = 10,
    this.hydrationIntervalMin = 60,
    this.quietStart = '23:00',
    this.quietEnd = '07:00',
    this.ramadanMode = false,
    this.eyeCareReminder = true,
    this.postureReminder = false,
    this.reminderSound = true,
    this.hasCompletedOnboarding = false,
    this.pinLockEnabled = false,
    this.pinCode = '',
    this.biometricEnabled = false,
    this.privacyMaskEnabled = false,
    this.lastBackupAt = '',
    this.dashboardLayout = 'grid',
    this.dashboardOrder = defaultDashboardOrder,
    this.hiddenCards = const {'bp_sugar'},
    this.favoriteFoods = const {},
    this.hiddenFoods = const {},
    this.fastingStartIso = '',
    this.fastingTargetHours = 16,
    this.brushAmDate = '',
    this.brushPmDate = '',
    this.flossDate = '',
    this.brushReplacedIso = '',
    this.currencySymbol = '৳',
    this.emergencyNumber = '999',
    this.inhalerPuffsRemaining = 200,
    this.inhalerCapacity = 200,
    this.lastFeverDoseIso = '',
    this.womensCareEnabled = false,
    this.pregnancyModeEnabled = false,
    this.pregnancyWeek = 12,
    this.hospitalBagChecked = const {},
  });

  Color get accentColor {
    return switch (accentTheme) {
      'blue' => const Color(0xFF0284C7),
      'violet' => const Color(0xFF7C3AED),
      'coral' => const Color(0xFFE11D48),
      _ => const Color(0xFF0D9488),
    };
  }

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    String? accentTheme,
    bool? seniorMode,
    bool? isBengali,
    bool? reduceAnimations,
    bool? hapticFeedback,
    int? activeProfileId,
    int? waterGoalMl,
    int? stepsGoal,
    double? sleepGoalHours,
    int? caloriesGoal,
    int? caffeineLimitMg,
    int? glassSizeMl,
    String? weightUnit,
    String? heightUnit,
    String? sugarUnit,
    String? tempUnit,
    String? waterUnit,
    bool? timeFormat24h,
    String? firstDayOfWeek,
    bool? notificationsEnabled,
    bool? medRemindersEnabled,
    int? snoozeMinutes,
    int? hydrationIntervalMin,
    String? quietStart,
    String? quietEnd,
    bool? ramadanMode,
    bool? eyeCareReminder,
    bool? postureReminder,
    bool? reminderSound,
    bool? hasCompletedOnboarding,
    bool? pinLockEnabled,
    String? pinCode,
    bool? biometricEnabled,
    bool? privacyMaskEnabled,
    String? lastBackupAt,
    String? dashboardLayout,
    List<String>? dashboardOrder,
    Set<String>? hiddenCards,
    Set<String>? favoriteFoods,
    Set<String>? hiddenFoods,
    String? fastingStartIso,
    int? fastingTargetHours,
    String? brushAmDate,
    String? brushPmDate,
    String? flossDate,
    String? brushReplacedIso,
    String? currencySymbol,
    String? emergencyNumber,
    int? inhalerPuffsRemaining,
    int? inhalerCapacity,
    String? lastFeverDoseIso,
    bool? womensCareEnabled,
    bool? pregnancyModeEnabled,
    int? pregnancyWeek,
    Set<String>? hospitalBagChecked,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      accentTheme: accentTheme ?? this.accentTheme,
      seniorMode: seniorMode ?? this.seniorMode,
      isBengali: isBengali ?? this.isBengali,
      reduceAnimations: reduceAnimations ?? this.reduceAnimations,
      hapticFeedback: hapticFeedback ?? this.hapticFeedback,
      activeProfileId: activeProfileId ?? this.activeProfileId,
      waterGoalMl: waterGoalMl ?? this.waterGoalMl,
      stepsGoal: stepsGoal ?? this.stepsGoal,
      sleepGoalHours: sleepGoalHours ?? this.sleepGoalHours,
      caloriesGoal: caloriesGoal ?? this.caloriesGoal,
      caffeineLimitMg: caffeineLimitMg ?? this.caffeineLimitMg,
      glassSizeMl: glassSizeMl ?? this.glassSizeMl,
      weightUnit: weightUnit ?? this.weightUnit,
      heightUnit: heightUnit ?? this.heightUnit,
      sugarUnit: sugarUnit ?? this.sugarUnit,
      tempUnit: tempUnit ?? this.tempUnit,
      waterUnit: waterUnit ?? this.waterUnit,
      timeFormat24h: timeFormat24h ?? this.timeFormat24h,
      firstDayOfWeek: firstDayOfWeek ?? this.firstDayOfWeek,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      medRemindersEnabled: medRemindersEnabled ?? this.medRemindersEnabled,
      snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
      hydrationIntervalMin: hydrationIntervalMin ?? this.hydrationIntervalMin,
      quietStart: quietStart ?? this.quietStart,
      quietEnd: quietEnd ?? this.quietEnd,
      ramadanMode: ramadanMode ?? this.ramadanMode,
      eyeCareReminder: eyeCareReminder ?? this.eyeCareReminder,
      postureReminder: postureReminder ?? this.postureReminder,
      reminderSound: reminderSound ?? this.reminderSound,
      hasCompletedOnboarding: hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      pinLockEnabled: pinLockEnabled ?? this.pinLockEnabled,
      pinCode: pinCode ?? this.pinCode,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      privacyMaskEnabled: privacyMaskEnabled ?? this.privacyMaskEnabled,
      lastBackupAt: lastBackupAt ?? this.lastBackupAt,
      dashboardLayout: dashboardLayout ?? this.dashboardLayout,
      dashboardOrder: dashboardOrder ?? this.dashboardOrder,
      hiddenCards: hiddenCards ?? this.hiddenCards,
      favoriteFoods: favoriteFoods ?? this.favoriteFoods,
      hiddenFoods: hiddenFoods ?? this.hiddenFoods,
      fastingStartIso: fastingStartIso ?? this.fastingStartIso,
      fastingTargetHours: fastingTargetHours ?? this.fastingTargetHours,
      brushAmDate: brushAmDate ?? this.brushAmDate,
      brushPmDate: brushPmDate ?? this.brushPmDate,
      flossDate: flossDate ?? this.flossDate,
      brushReplacedIso: brushReplacedIso ?? this.brushReplacedIso,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      emergencyNumber: emergencyNumber ?? this.emergencyNumber,
      inhalerPuffsRemaining: inhalerPuffsRemaining ?? this.inhalerPuffsRemaining,
      inhalerCapacity: inhalerCapacity ?? this.inhalerCapacity,
      lastFeverDoseIso: lastFeverDoseIso ?? this.lastFeverDoseIso,
      womensCareEnabled: womensCareEnabled ?? this.womensCareEnabled,
      pregnancyModeEnabled: pregnancyModeEnabled ?? this.pregnancyModeEnabled,
      pregnancyWeek: pregnancyWeek ?? this.pregnancyWeek,
      hospitalBagChecked: hospitalBagChecked ?? this.hospitalBagChecked,
    );
  }
}

class AppSettingsNotifier extends StateNotifier<AppSettingsState> {
  AppSettingsNotifier([SharedPreferences? preloaded])
      : super(preloaded != null ? _readFromPrefs(preloaded) : const AppSettingsState()) {
    if (preloaded == null) {
      _load();
    }
  }

  static AppSettingsState _readFromPrefs(SharedPreferences p) {
    final themeIndex = p.getInt('theme_mode') ?? 0;
    final order = p.getStringList('dashboard_order');
    final hidden = p.getStringList('hidden_cards');
    final favFoods = p.getStringList('favorite_foods');
    final hidFoods = p.getStringList('hidden_foods');

    return AppSettingsState(
      themeMode: ThemeMode.values[themeIndex.clamp(0, 2)],
      accentTheme: p.getString('accent_theme') ?? 'teal',
      seniorMode: p.getBool('senior_mode') ?? false,
      isBengali: p.getBool('is_bengali') ?? false,
      reduceAnimations: p.getBool('reduce_animations') ?? false,
      hapticFeedback: p.getBool('haptic_feedback') ?? true,
      activeProfileId: p.getInt('active_profile_id') ?? 1,
      waterGoalMl: p.getInt('water_goal_ml') ?? AppConstants.defaultWaterTargetMl,
      stepsGoal: p.getInt('steps_goal') ?? AppConstants.defaultStepsTarget,
      sleepGoalHours: p.getDouble('sleep_goal_hours') ?? AppConstants.defaultSleepTargetHours,
      caloriesGoal: p.getInt('calories_goal') ?? 2000,
      caffeineLimitMg: p.getInt('caffeine_limit_mg') ?? 400,
      glassSizeMl: p.getInt('glass_size_ml') ?? 250,
      weightUnit: p.getString('weight_unit') ?? 'kg',
      heightUnit: p.getString('height_unit') ?? 'cm',
      sugarUnit: p.getString('sugar_unit') ?? 'mmol/L',
      tempUnit: p.getString('temp_unit') ?? '°F',
      waterUnit: p.getString('water_unit') ?? 'ml',
      timeFormat24h: p.getBool('time_format_24h') ?? false,
      firstDayOfWeek: p.getString('first_day_of_week') ?? 'Saturday',
      notificationsEnabled: p.getBool('notifications_enabled') ?? true,
      medRemindersEnabled: p.getBool('med_reminders_enabled') ?? true,
      snoozeMinutes: p.getInt('snooze_minutes') ?? 10,
      hydrationIntervalMin: p.getInt('hydration_interval_min') ?? 60,
      quietStart: p.getString('quiet_start') ?? '23:00',
      quietEnd: p.getString('quiet_end') ?? '07:00',
      ramadanMode: p.getBool('ramadan_mode') ?? false,
      eyeCareReminder: p.getBool('eye_care_reminder') ?? true,
      postureReminder: p.getBool('posture_reminder') ?? false,
      reminderSound: p.getBool('reminder_sound') ?? true,
      hasCompletedOnboarding: p.getBool('has_completed_onboarding') ?? false,
      pinLockEnabled: p.getBool('pin_lock') ?? false,
      pinCode: p.getString('pin_code') ?? '',
      biometricEnabled: p.getBool('biometric_enabled') ?? false,
      privacyMaskEnabled: p.getBool('privacy_mask') ?? false,
      lastBackupAt: p.getString('last_backup_at') ?? '',
      dashboardLayout: p.getString('dashboard_layout') ?? 'grid',
      dashboardOrder: (order != null && order.isNotEmpty) ? order : defaultDashboardOrder,
      hiddenCards: hidden != null ? hidden.toSet() : const {'bp_sugar'},
      favoriteFoods: favFoods != null ? favFoods.toSet() : const {},
      hiddenFoods: hidFoods != null ? hidFoods.toSet() : const {},
      fastingStartIso: p.getString('fasting_start_iso') ?? '',
      fastingTargetHours: p.getInt('fasting_target_hours') ?? 16,
      brushAmDate: p.getString('brush_am_date') ?? '',
      brushPmDate: p.getString('brush_pm_date') ?? '',
      flossDate: p.getString('floss_date') ?? '',
      brushReplacedIso: p.getString('brush_replaced_iso') ?? '',
      currencySymbol: p.getString('currency_symbol') ?? '৳',
      emergencyNumber: p.getString('emergency_number') ?? '999',
      inhalerPuffsRemaining: p.getInt('inhaler_puffs_remaining') ?? 200,
      inhalerCapacity: p.getInt('inhaler_capacity') ?? 200,
      lastFeverDoseIso: p.getString('last_fever_dose_iso') ?? '',
      womensCareEnabled: p.getBool('womens_care_enabled') ?? false,
      pregnancyModeEnabled: p.getBool('pregnancy_mode_enabled') ?? false,
      pregnancyWeek: p.getInt('pregnancy_week') ?? 12,
      hospitalBagChecked: (p.getStringList('hospital_bag_checked') ?? []).toSet(),
    );
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    state = _readFromPrefs(p);
  }

  Future<void> _saveBool(String k, bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(k, v);
  }

  Future<void> _saveInt(String k, int v) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(k, v);
  }

  Future<void> _saveDouble(String k, double v) async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble(k, v);
  }

  Future<void> _saveString(String k, String v) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(k, v);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _saveInt('theme_mode', mode.index);
  }

  Future<void> setAccentTheme(String accent) async {
    state = state.copyWith(accentTheme: accent);
    await _saveString('accent_theme', accent);
  }

  Future<void> toggleSeniorMode(bool value) async {
    state = state.copyWith(seniorMode: value);
    await _saveBool('senior_mode', value);
  }

  Future<void> toggleLanguage(bool isBn) async {
    state = state.copyWith(isBengali: isBn);
    await _saveBool('is_bengali', isBn);
  }

  Future<void> setCurrencySymbol(String symbol) async {
    state = state.copyWith(currencySymbol: symbol);
    await _saveString('currency_symbol', symbol);
  }

  Future<void> setEmergencyNumber(String number) async {
    state = state.copyWith(emergencyNumber: number);
    await _saveString('emergency_number', number);
  }

  Future<void> takeInhalerPuff() async {
    final next = (state.inhalerPuffsRemaining - 1).clamp(0, state.inhalerCapacity);
    state = state.copyWith(inhalerPuffsRemaining: next);
    await _saveInt('inhaler_puffs_remaining', next);
  }

  Future<void> refillInhaler({int capacity = 200}) async {
    state = state.copyWith(inhalerCapacity: capacity, inhalerPuffsRemaining: capacity);
    await _saveInt('inhaler_capacity', capacity);
    await _saveInt('inhaler_puffs_remaining', capacity);
  }

  Future<void> logFeverDoseNow() async {
    final iso = DateTime.now().toIso8601String();
    state = state.copyWith(lastFeverDoseIso: iso);
    await _saveString('last_fever_dose_iso', iso);
  }

  Future<void> setWomensCareEnabled(bool enabled) async {
    state = state.copyWith(womensCareEnabled: enabled);
    await _saveBool('womens_care_enabled', enabled);
  }

  Future<void> setPregnancyModeEnabled(bool enabled) async {
    state = state.copyWith(pregnancyModeEnabled: enabled);
    await _saveBool('pregnancy_mode_enabled', enabled);
  }

  Future<void> setPregnancyWeek(int week) async {
    final w = week.clamp(1, 42);
    state = state.copyWith(pregnancyWeek: w);
    await _saveInt('pregnancy_week', w);
  }

  Future<void> toggleHospitalBagItem(String item) async {
    final next = Set<String>.from(state.hospitalBagChecked);
    if (!next.add(item)) {
      next.remove(item);
    }
    state = state.copyWith(hospitalBagChecked: next);
    final p = await SharedPreferences.getInstance();
    await p.setStringList('hospital_bag_checked', next.toList());
  }

  Future<void> toggleReduceAnimations(bool value) async {
    state = state.copyWith(reduceAnimations: value);
    await _saveBool('reduce_animations', value);
  }

  Future<void> toggleHapticFeedback(bool value) async {
    state = state.copyWith(hapticFeedback: value);
    await _saveBool('haptic_feedback', value);
  }

  Future<void> setActiveProfile(int profileId) async {
    if (state.activeProfileId == profileId) return;
    state = state.copyWith(activeProfileId: profileId);
    await _saveInt('active_profile_id', profileId);
  }

  Future<void> setWaterGoal(int ml) async {
    state = state.copyWith(waterGoalMl: ml);
    await _saveInt('water_goal_ml', ml);
  }

  Future<void> setStepsGoal(int steps) async {
    state = state.copyWith(stepsGoal: steps);
    await _saveInt('steps_goal', steps);
  }

  Future<void> setSleepGoal(double hrs) async {
    state = state.copyWith(sleepGoalHours: hrs);
    await _saveDouble('sleep_goal_hours', hrs);
  }

  Future<void> setCaloriesGoal(int kcal) async {
    state = state.copyWith(caloriesGoal: kcal);
    await _saveInt('calories_goal', kcal);
  }

  Future<void> setCaffeineLimit(int mg) async {
    state = state.copyWith(caffeineLimitMg: mg);
    await _saveInt('caffeine_limit_mg', mg);
  }

  Future<void> setGlassSize(int ml) async {
    state = state.copyWith(glassSizeMl: ml);
    await _saveInt('glass_size_ml', ml);
  }

  Future<void> setUnit(String key, String value) async {
    switch (key) {
      case 'weight':
        state = state.copyWith(weightUnit: value);
        await _saveString('weight_unit', value);
      case 'height':
        state = state.copyWith(heightUnit: value);
        await _saveString('height_unit', value);
      case 'sugar':
        state = state.copyWith(sugarUnit: value);
        await _saveString('sugar_unit', value);
      case 'temp':
        state = state.copyWith(tempUnit: value);
        await _saveString('temp_unit', value);
      case 'water':
        state = state.copyWith(waterUnit: value);
        await _saveString('water_unit', value);
      case 'first_day':
        state = state.copyWith(firstDayOfWeek: value);
        await _saveString('first_day_of_week', value);
    }
  }

  Future<void> toggleTimeFormat24h(bool v) async {
    state = state.copyWith(timeFormat24h: v);
    await _saveBool('time_format_24h', v);
  }

  Future<void> toggleNotifications(bool v) async {
    state = state.copyWith(notificationsEnabled: v);
    await _saveBool('notifications_enabled', v);
  }

  Future<void> toggleMedReminders(bool v) async {
    state = state.copyWith(medRemindersEnabled: v);
    await _saveBool('med_reminders_enabled', v);
  }

  Future<void> setSnoozeMinutes(int min) async {
    state = state.copyWith(snoozeMinutes: min);
    await _saveInt('snooze_minutes', min);
  }

  Future<void> setHydrationInterval(int min) async {
    state = state.copyWith(hydrationIntervalMin: min);
    await _saveInt('hydration_interval_min', min);
  }

  Future<void> setQuietHours(String start, String end) async {
    state = state.copyWith(quietStart: start, quietEnd: end);
    await _saveString('quiet_start', start);
    await _saveString('quiet_end', end);
  }

  Future<void> toggleRamadanMode(bool value) async {
    state = state.copyWith(ramadanMode: value);
    await _saveBool('ramadan_mode', value);
  }

  Future<void> toggleEyeCareReminder(bool value) async {
    state = state.copyWith(eyeCareReminder: value);
    await _saveBool('eye_care_reminder', value);
  }

  Future<void> togglePostureReminder(bool value) async {
    state = state.copyWith(postureReminder: value);
    await _saveBool('posture_reminder', value);
  }

  Future<void> toggleReminderSound(bool value) async {
    state = state.copyWith(reminderSound: value);
    await _saveBool('reminder_sound', value);
  }

  String _hashPin(String pin) {
    return sha256.convert(utf8.encode('carepulse_salt_$pin')).toString();
  }

  bool verifyPin(String inputPin) {
    if (state.pinCode.isEmpty) return false;
    return state.pinCode == _hashPin(inputPin);
  }

  Future<void> setPinLock(bool enabled, {String? pin}) async {
    final hashed = pin != null && pin.isNotEmpty ? _hashPin(pin) : (enabled ? state.pinCode : '');
    state = state.copyWith(pinLockEnabled: enabled, pinCode: hashed);
    await _saveBool('pin_lock', enabled);
    if (pin != null) await _saveString('pin_code', hashed);
  }

  Future<void> setLastBackupNow() async {
    final now = DateTime.now().toIso8601String();
    state = state.copyWith(lastBackupAt: now);
    await _saveString('last_backup_at', now);
  }

  Future<void> setOnboardingCompleted(bool value) async {
    state = state.copyWith(hasCompletedOnboarding: value);
    await _saveBool('has_completed_onboarding', value);
  }

  Future<void> setHiddenCards(Set<String> hidden) async {
    state = state.copyWith(hiddenCards: hidden);
    final p = await SharedPreferences.getInstance();
    await p.setStringList('hidden_cards', hidden.toList());
  }

  Future<void> toggleFavoriteFood(String foodKey) async {
    final next = Set<String>.from(state.favoriteFoods);
    if (next.contains(foodKey)) {
      next.remove(foodKey);
    } else {
      next.add(foodKey);
    }
    state = state.copyWith(favoriteFoods: next);
    final p = await SharedPreferences.getInstance();
    await p.setStringList('favorite_foods', next.toList());
  }

  Future<void> hideBuiltInFood(String foodNameEn) async {
    final next = Set<String>.from(state.hiddenFoods)..add(foodNameEn);
    state = state.copyWith(hiddenFoods: next);
    final p = await SharedPreferences.getInstance();
    await p.setStringList('hidden_foods', next.toList());
  }

  Future<void> restoreBuiltInFoods() async {
    state = state.copyWith(hiddenFoods: const {});
    final p = await SharedPreferences.getInstance();
    await p.remove('hidden_foods');
  }

  Future<void> setFastingState(String startIso, int targetHours) async {
    state = state.copyWith(
      fastingStartIso: startIso,
      fastingTargetHours: targetHours,
    );
    await _saveString('fasting_start_iso', startIso);
    await _saveInt('fasting_target_hours', targetHours);
  }

  Future<void> setDentalFlag(String key, String dateVal) async {
    switch (key) {
      case 'am':
        state = state.copyWith(brushAmDate: dateVal);
        await _saveString('brush_am_date', dateVal);
      case 'pm':
        state = state.copyWith(brushPmDate: dateVal);
        await _saveString('brush_pm_date', dateVal);
      case 'floss':
        state = state.copyWith(flossDate: dateVal);
        await _saveString('floss_date', dateVal);
      case 'replaced':
        state = state.copyWith(brushReplacedIso: dateVal);
        await _saveString('brush_replaced_iso', dateVal);
    }
  }

  Future<void> resetAllSettings() async {
    final p = await SharedPreferences.getInstance();
    await p.clear();
    state = const AppSettingsState(hasCompletedOnboarding: false);
  }

  Future<void> toggleBiometric(bool value) async {
    state = state.copyWith(biometricEnabled: value);
    await _saveBool('biometric_enabled', value);
  }

  Future<void> togglePrivacyMask(bool value) async {
    state = state.copyWith(privacyMaskEnabled: value);
    await _saveBool('privacy_mask', value);
  }

  Future<void> setDashboardLayout(String layout) async {
    state = state.copyWith(dashboardLayout: layout);
    await _saveString('dashboard_layout', layout);
  }

  Future<void> setDashboardOrder(List<String> order) async {
    state = state.copyWith(dashboardOrder: order);
    final p = await SharedPreferences.getInstance();
    await p.setStringList('dashboard_order', order);
  }

  Future<void> toggleCardVisibility(String cardId) async {
    final next = Set<String>.from(state.hiddenCards);
    if (next.contains(cardId)) {
      next.remove(cardId);
    } else {
      next.add(cardId);
    }
    state = state.copyWith(hiddenCards: next);
    final p = await SharedPreferences.getInstance();
    await p.setStringList('hidden_cards', next.toList());
  }

  Future<void> resetDashboardLayout() async {
    state = state.copyWith(
      dashboardLayout: 'grid',
      dashboardOrder: defaultDashboardOrder,
      hiddenCards: const {'bp_sugar'},
    );
    final p = await SharedPreferences.getInstance();
    await p.setString('dashboard_layout', 'grid');
    await p.setStringList('dashboard_order', defaultDashboardOrder);
    await p.setStringList('hidden_cards', ['bp_sugar']);
  }
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettingsState>(
  (ref) => AppSettingsNotifier(),
);

final dataRefreshTickProvider = StateProvider<int>((ref) => 0);

final profilesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  return AppDatabase.instance.getProfiles();
});

final activeProfileProvider = Provider<AsyncValue<Map<String, dynamic>?>>((ref) {
  final profilesAsync = ref.watch(profilesProvider);
  final activeId = ref.watch(appSettingsProvider.select((s) => s.activeProfileId));
  return profilesAsync.whenData((profiles) {
    if (profiles.isEmpty) return null;
    return profiles.firstWhere(
      (p) => p['id'] == activeId,
      orElse: () => profiles.first,
    );
  });
});

final todayWellnessProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getOrCreateTodayWellness(activeId);
});

final todayWaterLogsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getTodayWaterLogs(activeId);
});

final medicinesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getMedicines(activeId);
});

final todayMedsCountProvider = FutureProvider<int>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getTodayTakenMedsCount(activeId);
});

final bpLogsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getVitals(activeId, type: 'bp', limit: 20);
});

final sugarLogsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getVitals(activeId, type: 'sugar', limit: 20);
});

final customFoodsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  return AppDatabase.instance.getCustomFoods();
});

final todayFoodLogsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getTodayFoodLogs(activeId);
});

final dailyRoutinesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getDailyRoutines(activeId);
});

final moodJournalProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getMoodJournalLogs(activeId);
});

final quitTrackersProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getQuitTrackers(activeId);
});

final todayCaffeineLogsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getTodayCaffeineLogs(activeId);
});

final symptomsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getSymptoms(activeId, limit: 30);
});

final feverLogsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getVitals(activeId, type: 'temp', limit: 24);
});

final heartRateLogsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getVitals(activeId, type: 'hr', limit: 24);
});

final medicineBoxProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getMedicineBox(activeId);
});

final appointmentsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getAppointments(activeId);
});

final vaccinationsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getVaccinations(activeId);
});

final expensesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getExpenses(activeId);
});

final screenerLogsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getScreenerLogs(activeId);
});

final sensoryLogsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getSensoryLogs(activeId);
});

final bloodDonationsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getBloodDonations(activeId);
});

final cycleLogsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getCycleLogs(activeId);
});

final pregnancyLogsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getPregnancyLogs(activeId);
});

final badgesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(dataRefreshTickProvider);
  final activeId = ref.watch(appSettingsProvider).activeProfileId;
  return AppDatabase.instance.getUnlockedBadges(activeId);
});
