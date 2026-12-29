import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_pill_switch.dart';
import '../../../core/widgets/app_popup.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../../core/widgets/sliding_segmented_control.dart';
import '../home/widgets/customize_home_sheet.dart';
import 'widgets/pin_lock_widgets.dart';
import 'widgets/settings_sheets.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
    final isBn = s.isBengali;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    BoxDecoration cardDeco() => BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.cardLight,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isDark
                ? AppColors.borderDark.withValues(alpha: 0.55)
                : AppColors.borderLight.withValues(alpha: 0.7),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        );

    Widget section(String title, List<Widget> children) {
      return RepaintBoundary(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: isDark ? AppColors.primaryDark : AppColors.primary,
                    ),
              ),
            ),
            Container(
              decoration: cardDeco(),
              child: Column(children: children),
            ),
            const SizedBox(height: 18),
          ],
        ),
      );
    }

    Widget badge(IconData icon, Color color) => Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 19, color: color),
        );

    Widget divider() => Divider(
          height: 1,
          indent: 66,
          endIndent: 16,
          color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08),
        );

    Widget navRow({
      required IconData icon,
      required Color color,
      required String title,
      String? subtitle,
      String? valuePill,
      Color? titleColor,
      required VoidCallback onTap,
    }) {
      return PressableScale(
        scaleDown: 0.985,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              badge(icon, color),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        color: titleColor,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              if (valuePill != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.inputFillDark
                        : AppColors.inputFillLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    valuePill,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
            ],
          ),
        ),
      );
    }

    Widget switchRow({
      required IconData icon,
      required Color color,
      required String title,
      String? subtitle,
      required bool value,
      required ValueChanged<bool> onChanged,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            badge(icon, color),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            AppPillSwitch(value: value, onChanged: onChanged),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0.5,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: PressableScale(
            onTap: () => Navigator.of(context).maybePop(),
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                ),
              ),
              child: const Icon(Icons.arrow_back_rounded, size: 20),
            ),
          ),
        ),
        title: Text(isBn ? 'সম্পূর্ণ সেটিংস' : 'Settings'),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
          children: [
            // 1. Account & Dashboard
            section(
              isBn ? 'অ্যাকাউন্ট ও ড্যাশবোর্ড' : 'Account & Dashboard',
              [
                navRow(
                  icon: Icons.person_rounded,
                  color: AppColors.primary,
                  title: isBn ? 'আমার প্রোফাইল' : 'Edit My Profile',
                  subtitle: isBn
                      ? 'নাম, ওজন, রক্তের গ্রুপ, ICE'
                      : 'Identity, BMI, Blood Group, ICE',
                  onTap: () => context.push('/profile'),
                ),
                divider(),
                navRow(
                  icon: Icons.dashboard_customize_rounded,
                  color: AppColors.info,
                  title: isBn ? 'হোম কাস্টমাইজ' : 'Customize Home Dashboard',
                  valuePill: s.dashboardLayout.toUpperCase(),
                  onTap: () {
                    showModalBottomSheet<void>(
                      context: context,
                      useRootNavigator: true,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => const CustomizeHomeSheet(),
                    );
                  },
                ),
                divider(),
                navRow(
                  icon: Icons.family_restroom_rounded,
                  color: AppColors.purple,
                  title: isBn ? 'ফ্যামিলি হেলথ ভল্ট' : 'Family Members',
                  onTap: () => context.go('/family'),
                ),
                divider(),
                navRow(
                  icon: Icons.auto_awesome_rounded,
                  color: AppColors.success,
                  title: isBn ? 'ওয়েলকাম ও সেটআপ গাইড' : 'Replay Welcome & Setup',
                  subtitle: isBn
                      ? 'প্রথমবারের মতো সেটআপ পুনরায় দেখুন'
                      : 'Re-run 5-step onboarding without losing data',
                  onTap: () => context.push('/onboarding-replay'),
                ),
              ],
            ),

            // 2. Appearance & Accessibility
            section(
              isBn ? 'অ্যাপিয়ারেন্স ও অ্যাক্সেসিবিলিটি' : 'Appearance & Accessibility',
              [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Theme Mode',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      SlidingSegmentedControl(
                        labels: const ['System', 'Light', 'Dark'],
                        selectedIndex: s.themeMode.index,
                        onChanged: (i) => notifier.setThemeMode(ThemeMode.values[i]),
                      ),
                      const SizedBox(height: 14),
                      const Text('Accent Color',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: {
                          'teal': ('Teal', const Color(0xFF0D9488)),
                          'blue': ('Blue', const Color(0xFF0284C7)),
                          'violet': ('Violet', const Color(0xFF7C3AED)),
                          'coral': ('Coral', const Color(0xFFE11D48)),
                        }.entries.map((e) {
                          return ChoiceChip(
                            label: Text(e.value.$1),
                            selected: s.accentTheme == e.key,
                            selectedColor: e.value.$2.withValues(alpha: 0.2),
                            onSelected: (_) => notifier.setAccentTheme(e.key),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                divider(),
                switchRow(
                  icon: Icons.translate_rounded,
                  color: AppColors.info,
                  title: 'Bengali Language (বাংলা)',
                  value: s.isBengali,
                  onChanged: notifier.toggleLanguage,
                ),
                divider(),
                switchRow(
                  icon: Icons.text_fields_rounded,
                  color: AppColors.primary,
                  title: isBn ? 'সিনিয়র লার্জ টেক্সট' : 'Senior Large-Text Mode',
                  subtitle: '1.22x readable text & 52dp buttons',
                  value: s.seniorMode,
                  onChanged: notifier.toggleSeniorMode,
                ),
                divider(),
                switchRow(
                  icon: Icons.vibration_rounded,
                  color: AppColors.success,
                  title: 'Haptic Feedback',
                  value: s.hapticFeedback,
                  onChanged: notifier.toggleHapticFeedback,
                ),
                divider(),
                switchRow(
                  icon: Icons.animation_rounded,
                  color: AppColors.purple,
                  title: 'Reduce Animations',
                  value: s.reduceAnimations,
                  onChanged: notifier.toggleReduceAnimations,
                ),
              ],
            ),

            // 3. Health Goals & Units
            section(
              isBn ? 'দৈনিক লক্ষ্য ও ইউনিট' : 'Health Goals & Units',
              [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Water Goal: ${s.waterGoalMl} ml',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Slider(
                        value: s.waterGoalMl.toDouble().clamp(1000, 5000),
                        min: 1000,
                        max: 5000,
                        divisions: 40,
                        onChanged: (v) => notifier.setWaterGoal(v.round()),
                      ),
                      Text('Steps Goal: ${s.stepsGoal}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Slider(
                        value: s.stepsGoal.toDouble().clamp(2000, 20000),
                        min: 2000,
                        max: 20000,
                        divisions: 18,
                        onChanged: (v) => notifier.setStepsGoal(v.round()),
                      ),
                      Text('Sleep Goal: ${s.sleepGoalHours.toStringAsFixed(1)} hrs',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Slider(
                        value: s.sleepGoalHours.clamp(5.0, 10.0),
                        min: 5.0,
                        max: 10.0,
                        divisions: 10,
                        onChanged: (v) => notifier.setSleepGoal(v),
                      ),
                      const Divider(),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ActionChip(
                            label: Text('Weight: ${s.weightUnit}'),
                            onPressed: () => notifier.setUnit(
                                'weight', s.weightUnit == 'kg' ? 'lb' : 'kg'),
                          ),
                          ActionChip(
                            label: Text('Height: ${s.heightUnit}'),
                            onPressed: () => notifier.setUnit(
                                'height', s.heightUnit == 'cm' ? 'ft-in' : 'cm'),
                          ),
                          ActionChip(
                            label: Text('Sugar: ${s.sugarUnit}'),
                            onPressed: () => notifier.setUnit('sugar',
                                s.sugarUnit == 'mmol/L' ? 'mg/dL' : 'mmol/L'),
                          ),
                          ActionChip(
                            label: Text('Temp: ${s.tempUnit}'),
                            onPressed: () => notifier.setUnit(
                                'temp', s.tempUnit == '°F' ? '°C' : '°F'),
                          ),
                          ActionChip(
                            label: Text('Water: ${s.waterUnit}'),
                            onPressed: () => notifier.setUnit(
                                'water', s.waterUnit == 'ml' ? 'oz' : 'ml'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                divider(),
                switchRow(
                  icon: Icons.schedule_rounded,
                  color: AppColors.info,
                  title: '24-Hour Time Format',
                  subtitle: s.timeFormat24h ? '24h (14:30)' : '12h (2:30 PM)',
                  value: s.timeFormat24h,
                  onChanged: notifier.toggleTimeFormat24h,
                ),
              ],
            ),

            // 4. Notifications & Smart Reminders
            section(
              isBn ? 'নোটিফিকেশন ও রিমাইন্ডার' : 'Notifications & Smart Reminders',
              [
                switchRow(
                  icon: Icons.notifications_active_rounded,
                  color: AppColors.primary,
                  title: 'Master Notifications',
                  value: s.notificationsEnabled,
                  onChanged: notifier.toggleNotifications,
                ),
                divider(),
                switchRow(
                  icon: Icons.medication_rounded,
                  color: AppColors.success,
                  title: 'Medication Reminders',
                  subtitle: 'Default snooze: ${s.snoozeMinutes} min',
                  value: s.medRemindersEnabled,
                  onChanged: notifier.toggleMedReminders,
                ),
                divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      badge(Icons.water_drop_rounded, AppColors.info),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Hydration Reminder',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                            Text(
                              s.hydrationIntervalMin == 0
                                  ? 'Off'
                                  : 'Every ${s.hydrationIntervalMin} min',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      DropdownButton<int>(
                        value: s.hydrationIntervalMin,
                        underline: const SizedBox.shrink(),
                        items: const [
                          DropdownMenuItem(value: 0, child: Text('Off')),
                          DropdownMenuItem(value: 30, child: Text('30m')),
                          DropdownMenuItem(value: 60, child: Text('1h')),
                          DropdownMenuItem(value: 90, child: Text('1.5h')),
                          DropdownMenuItem(value: 120, child: Text('2h')),
                        ],
                        onChanged: (v) {
                          if (v != null) notifier.setHydrationInterval(v);
                        },
                      ),
                    ],
                  ),
                ),
                divider(),
                switchRow(
                  icon: Icons.nights_stay_rounded,
                  color: AppColors.purple,
                  title: 'Ramadan / Fasting Window',
                  subtitle: 'Shifts reminders to Iftar – Suhoor',
                  value: s.ramadanMode,
                  onChanged: notifier.toggleRamadanMode,
                ),
                divider(),
                switchRow(
                  icon: Icons.remove_red_eye_rounded,
                  color: AppColors.primary,
                  title: '20-20-20 Eye Break Reminder',
                  value: s.eyeCareReminder,
                  onChanged: notifier.toggleEyeCareReminder,
                ),
                divider(),
                switchRow(
                  icon: Icons.volume_up_rounded,
                  color: AppColors.warning,
                  title: 'Reminder Sound & Vibration',
                  value: s.reminderSound,
                  onChanged: notifier.toggleReminderSound,
                ),
              ],
            ),

            // 5. Privacy & Security
            section(
              isBn ? 'প্রাইভেসি ও নিরাপত্তা' : 'Privacy & Security',
              [
                switchRow(
                  icon: Icons.lock_rounded,
                  color: AppColors.danger,
                  title: '4-Digit App PIN Lock',
                  subtitle: s.pinLockEnabled ? 'Active' : 'Off',
                  value: s.pinLockEnabled,
                  onChanged: (v) {
                    AppSheet.show<bool>(
                      context,
                      title: v ? 'Set Up App PIN' : 'Disable App PIN',
                      subtitle: v
                          ? 'Protect your offline health records'
                          : 'Verify your current 4-digit PIN',
                      icon: Icons.lock_rounded,
                      iconColor: AppColors.danger,
                      bodyBuilder: (_) => PinKeypadSheet(disableMode: !v),
                    );
                  },
                ),
                if (s.pinLockEnabled) ...[
                  divider(),
                  navRow(
                    icon: Icons.password_rounded,
                    color: AppColors.primary,
                    title: 'Change 4-Digit PIN',
                    valuePill: 'Active',
                    onTap: () {
                      AppSheet.show<bool>(
                        context,
                        title: 'Change App PIN',
                        subtitle: 'Enter a new 4-digit PIN',
                        icon: Icons.password_rounded,
                        bodyBuilder: (_) => const PinKeypadSheet(),
                      );
                    },
                  ),
                ],
                divider(),
                switchRow(
                  icon: Icons.fingerprint_rounded,
                  color: AppColors.primary,
                  title: 'Biometric Unlock',
                  subtitle: s.biometricEnabled ? 'Enabled' : 'Off',
                  value: s.biometricEnabled,
                  onChanged: (v) async {
                    if (v && !s.pinLockEnabled) {
                      await AppPopup.showInfo(
                        context,
                        title: 'Set Up PIN First',
                        message:
                            'Enable 4-Digit PIN Lock first so you always have a backup unlock method.',
                        icon: Icons.lock_outline_rounded,
                        buttonLabel: 'Set Up PIN',
                        onAction: () {
                          AppSheet.show<bool>(
                            context,
                            title: 'Set Up App PIN',
                            icon: Icons.lock_rounded,
                            iconColor: AppColors.danger,
                            bodyBuilder: (_) => const PinKeypadSheet(),
                          );
                        },
                      );
                      return;
                    }
                    if (v) {
                      try {
                        final auth = LocalAuthentication();
                        final canCheck = await auth.canCheckBiometrics;
                        if (!canCheck) {
                          if (!context.mounted) return;
                          await AppPopup.showInfo(
                            context,
                            title: 'Biometrics Unavailable',
                            message:
                                'No fingerprint or face unlock is enrolled on this device.',
                            icon: Icons.fingerprint_rounded,
                            color: AppColors.warning,
                          );
                          return;
                        }
                        final ok = await auth.authenticate(
                          localizedReason: 'Enable Biometric Unlock for CarePulse',
                        );
                        if (!ok) return;
                      } catch (_) {
                        if (!context.mounted) return;
                        await AppPopup.showInfo(
                          context,
                          title: 'Biometrics Unavailable',
                          message:
                              'Biometric authentication could not be initialized on this device.',
                          icon: Icons.fingerprint_rounded,
                          color: AppColors.warning,
                        );
                        return;
                      }
                    }
                    await notifier.toggleBiometric(v);
                    if (context.mounted) {
                      AppToast.show(
                        context,
                        v ? 'Biometric Unlock enabled ✓' : 'Biometric Unlock off',
                      );
                    }
                  },
                ),
                divider(),
                switchRow(
                  icon: Icons.visibility_off_rounded,
                  color: AppColors.purple,
                  title: 'Privacy Mask on Sensitive Cards',
                  subtitle: s.privacyMaskEnabled ? 'Sensitive info hidden' : 'Visible',
                  value: s.privacyMaskEnabled,
                  onChanged: (v) async {
                    await notifier.togglePrivacyMask(v);
                    if (context.mounted) {
                      AppToast.show(
                        context,
                        v ? 'Privacy Mask enabled ✓' : 'Privacy Mask disabled',
                      );
                    }
                  },
                ),
              ],
            ),

            // 6. Data, Backup & Export
            section(
              isBn ? 'ডেটা, ব্যাকআপ ও এক্সপোর্ট' : 'Data, Backup & Export',
              [
                navRow(
                  icon: Icons.picture_as_pdf_rounded,
                  color: AppColors.primary,
                  title: 'Export Doctor Visit PDF',
                  subtitle: 'Customizable clinical summary',
                  onTap: () => AppSheet.show(
                    context,
                    title: 'Export Health Report',
                    subtitle: 'Generate printable A4 clinical summary',
                    icon: Icons.picture_as_pdf_rounded,
                    bodyBuilder: (_) => const ExportPdfSheet(),
                  ),
                ),
                divider(),
                navRow(
                  icon: Icons.cloud_upload_rounded,
                  color: AppColors.info,
                  title: 'Backup & Restore (JSON)',
                  subtitle: s.lastBackupAt.isEmpty
                      ? 'Export or restore local data'
                      : 'Last backup: ${s.lastBackupAt.substring(0, 10)}',
                  onTap: () => AppSheet.show(
                    context,
                    title: 'Backup & Restore',
                    subtitle: '100% offline encrypted-ready JSON',
                    icon: Icons.cloud_upload_rounded,
                    iconColor: AppColors.info,
                    bodyBuilder: (_) => const BackupRestoreSheet(),
                  ),
                ),
                divider(),
                navRow(
                  icon: Icons.storage_rounded,
                  color: AppColors.success,
                  title: 'Storage Summary',
                  subtitle: 'View saved local records',
                  onTap: () => AppSheet.show(
                    context,
                    title: 'Storage Summary',
                    subtitle: 'Local SQLite database breakdown',
                    icon: Icons.storage_rounded,
                    iconColor: AppColors.success,
                    bodyBuilder: (_) => const StorageSummarySheet(),
                  ),
                ),
                divider(),
                navRow(
                  icon: Icons.cleaning_services_rounded,
                  color: AppColors.warning,
                  title: 'Clear Sample/Demo Data',
                  subtitle: 'Keeps your profile & settings safe',
                  onTap: () async {
                    final ok = await AppPopup.showConfirm(
                      context,
                      title: 'Clear Sample Data?',
                      message:
                          'Removes logged meds, vitals, hydration & symptoms for the active profile. Your profile & settings remain safe.',
                      icon: Icons.cleaning_services_rounded,
                      color: AppColors.warning,
                      confirmLabel: 'Clear Logs',
                      onConfirm: () async {
                        await AppDatabase.instance
                            .clearDemoDataDetailed(s.activeProfileId);
                        ref.read(dataRefreshTickProvider.notifier).state++;
                      },
                    );
                    if (ok && context.mounted) {
                      AppToast.show(context, 'Sample data cleared ✓');
                    }
                  },
                ),
                divider(),
                navRow(
                  icon: Icons.delete_forever_rounded,
                  color: AppColors.danger,
                  title: 'Reset All App Data',
                  titleColor: AppColors.danger,
                  subtitle: 'Permanently wipe all local data',
                  onTap: () async {
                    final ok = await AppPopup.showConfirm(
                      context,
                      title: 'Reset Everything?',
                      message:
                          'This permanently deletes all profiles, family members, medications, vitals, logs, PIN, and settings.',
                      icon: Icons.delete_forever_rounded,
                      color: AppColors.danger,
                      confirmLabel: 'Reset Everything',
                      requireAcknowledgeText:
                          'I understand this permanently deletes all local data',
                      onConfirm: () async {
                        await AppDatabase.instance.resetAllAppData();
                        await notifier.resetAllSettings();
                        final profiles = await AppDatabase.instance.getProfiles();
                        if (profiles.isNotEmpty) {
                          await notifier.setActiveProfile(profiles.first['id'] as int);
                        }
                        ref.read(dataRefreshTickProvider.notifier).state++;
                      },
                    );
                    if (ok && context.mounted) {
                      HapticFeedback.heavyImpact();
                      AppToast.show(context, 'App reset to fresh defaults ✓');
                    }
                  },
                ),
              ],
            ),

            // 7. About & Support
            section(
              isBn ? 'অ্যাপ সম্পর্কে' : 'About & Support',
              [
                navRow(
                  icon: Icons.info_rounded,
                  color: AppColors.primary,
                  title: AppConstants.appName,
                  subtitle: 'Version 1.0.0+1 • Offline-First',
                  onTap: () => AppSheet.show(
                    context,
                    title: AppConstants.appName,
                    subtitle: 'Version 1.0.0+1 • Zero-AI Offline Health OS',
                    icon: Icons.favorite_rounded,
                    bodyBuilder: (_) => const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CarePulse Health OS is designed as a 100% private, offline-first personal & family health tracker.',
                          style: TextStyle(height: 1.45),
                        ),
                        SizedBox(height: 12),
                        Text('• Local SQLite Storage (No Cloud Uploads)',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        Text('• Deterministic WHO/AHA Medical Ranges',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        Text('• 1-Click Doctor Visit A4 PDF Summary',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
                divider(),
                navRow(
                  icon: Icons.shield_rounded,
                  color: AppColors.success,
                  title: 'Offline-First Privacy Notice',
                  subtitle: 'All health records stay on your device',
                  onTap: () => AppSheet.show(
                    context,
                    title: 'Offline-First Privacy Notice',
                    icon: Icons.shield_rounded,
                    iconColor: AppColors.success,
                    bodyBuilder: (_) => const Text(
                      'All health records, medications, vitals, and family profiles stay strictly on your device in local SQLite storage. CarePulse never uploads your health data to any cloud server or external AI.',
                      style: TextStyle(height: 1.5),
                    ),
                  ),
                ),
                divider(),
                navRow(
                  icon: Icons.medical_information_rounded,
                  color: AppColors.warning,
                  title: 'Medical Disclaimer',
                  subtitle: 'Wellness tracking only, not diagnosis',
                  onTap: () => AppSheet.show(
                    context,
                    title: 'Medical Disclaimer',
                    icon: Icons.medical_information_rounded,
                    iconColor: AppColors.warning,
                    bodyBuilder: (_) => const Text(
                      AppConstants.disclaimerEn,
                      style: TextStyle(height: 1.5),
                    ),
                  ),
                ),
                divider(),
                navRow(
                  icon: Icons.article_rounded,
                  color: AppColors.info,
                  title: 'Open-Source Licenses',
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: AppConstants.appName,
                    applicationVersion: '1.0.0+1',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
