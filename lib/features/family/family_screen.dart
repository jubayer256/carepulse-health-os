import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/pdf_report_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/premium_animations.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../../core/widgets/sliding_segmented_control.dart';
import '../../../core/widgets/staggered_entrance.dart';
import 'widgets/family_member_sheet.dart';

class FamilyScreen extends ConsumerWidget {
  const FamilyScreen({super.key});

  void _openMemberSheet(
    BuildContext context, {
    Map<String, dynamic>? existingProfile,
  }) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FamilyMemberSheet(existingProfile: existingProfile),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final isBn = settings.isBengali;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final profilesAsync = ref.watch(profilesProvider);
    final activeProfileAsync = ref.watch(activeProfileProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 136),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Polished Header with 40dp Soft Tinted Circular Action Icons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isBn ? 'পরিবার ও সেটিংস' : 'Family & Settings',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                  ),
                  Row(
                    children: [
                      PressableScale(
                        onTap: () => GoRouter.of(context).push('/profile'),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.cardDark : Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark
                                  ? AppColors.borderDark
                                  : AppColors.borderLight,
                            ),
                          ),
                          child: const Icon(Icons.person_outline_rounded, size: 20),
                        ),
                      ),
                      const SizedBox(width: 8),
                      PressableScale(
                        onTap: () => GoRouter.of(context).push('/settings'),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.cardDark : Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark
                                  ? AppColors.borderDark
                                  : AppColors.borderLight,
                            ),
                          ),
                          child: const Icon(Icons.settings_outlined, size: 20),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Family Profile Switcher
              StaggeredEntrance(
                index: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isBn ? 'ফ্যামিলি প্রোফাইল' : 'Family Health Vault',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        PressableScale(
                          onTap: () => _openMemberSheet(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.person_add_rounded,
                                    size: 16, color: AppColors.primary),
                                const SizedBox(width: 6),
                                Text(
                                  isBn ? 'যোগ করুন' : 'Add Member',
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    profilesAsync.when(
                      data: (profiles) => SizedBox(
                        height: 44,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: profiles.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final p = profiles[index];
                            final id = p['id'] as int;
                            final name = p['name']?.toString() ?? 'Member';
                            final rel = p['relation']?.toString() ?? 'Self';
                            final isSelected = id == settings.activeProfileId;
                            final dotColor =
                                Color((p['avatar_color'] as int?) ?? 0xFF0D9488);
                            final photoPath = p['photo_path']?.toString() ?? '';
                            final hasPhoto = photoPath.isNotEmpty &&
                                File(photoPath).existsSync();

                            return PressableScale(
                              onTap: () {
                                if (isSelected) {
                                  if (rel == 'Self') {
                                    GoRouter.of(context).push('/profile');
                                  }
                                  return;
                                }
                                ref
                                    .read(appSettingsProvider.notifier)
                                    .setActiveProfile(id);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? (isDark
                                          ? AppColors.primaryDark
                                          : AppColors.primary)
                                      : (isDark
                                          ? AppColors.cardDark
                                          : Colors.white),
                                  borderRadius: BorderRadius.circular(18),
                                  boxShadow: AppColors.softCardShadow(isDark),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    hasPhoto
                                        ? ClipOval(
                                            child: Image.file(
                                              File(photoPath),
                                              width: 20,
                                              height: 20,
                                              fit: BoxFit.cover,
                                              cacheWidth: 64,
                                              cacheHeight: 64,
                                            ),
                                          )
                                        : CircleAvatar(
                                            radius: 10,
                                            backgroundColor: isSelected
                                                ? Colors.white.withValues(alpha: 0.25)
                                                : dotColor,
                                            child: Text(
                                              name.isNotEmpty
                                                  ? name[0].toUpperCase()
                                                  : 'M',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '$name ($rel)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                        color: isSelected
                                            ? (isDark
                                                ? const Color(0xFF042F2E)
                                                : Colors.white)
                                            : null,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      loading: () => const LinearProgressIndicator(),
                      error: (e, _) => Text('Error: $e'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Refined 3D Flip Emergency ICE Card
              activeProfileAsync.when(
                data: (p) {
                  if (p == null) return const SizedBox.shrink();
                  final isSelf = p['relation']?.toString() == 'Self';
                  final allergies = p['allergies']?.toString() ?? 'None';
                  final conditions = p['conditions']?.toString() ?? 'None';
                  final mode = p['health_mode']?.toString() ?? 'Standard';

                  Widget buildCardShell({
                    required String title,
                    required IconData icon,
                    required List<Widget> rows,
                    required String flipHint,
                  }) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.danger
                            .withValues(alpha: isDark ? 0.14 : 0.07),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: AppColors.danger.withValues(alpha: 0.18),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: AppColors.danger
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(icon,
                                          size: 18, color: AppColors.danger),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                          color: AppColors.danger,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              PressableScale(
                                onTap: () {
                                  if (isSelf) {
                                    GoRouter.of(context).push('/profile');
                                  } else {
                                    _openMemberSheet(context,
                                        existingProfile: p);
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: AppColors.danger
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    isBn ? 'এডিট' : 'Edit',
                                    style: const TextStyle(
                                      color: AppColors.danger,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          ...rows,
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Icon(Icons.flip_rounded,
                                  size: 13,
                                  color:
                                      AppColors.danger.withValues(alpha: 0.7)),
                              const SizedBox(width: 4),
                              Text(
                                flipHint,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      AppColors.danger.withValues(alpha: 0.75),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }

                  return FlipIceCard(
                    front: buildCardShell(
                      title: isBn ? 'জরুরি ICE কার্ড' : 'Emergency ICE Card',
                      icon: Icons.emergency_rounded,
                      flipHint: isBn
                          ? 'অ্যালার্জি ও তথ্য দেখতে ট্যাপ করুন'
                          : 'Tap card to flip for medical notes',
                      rows: [
                        _iceRow(isBn ? 'নাম' : 'Name',
                            '${p['name']} (${p['relation']})'),
                        const SizedBox(height: 6),
                        _iceRow(
                          isBn ? 'রক্তের গ্রুপ' : 'Blood Group',
                          settings.privacyMaskEnabled
                              ? '••'
                              : (p['blood_group']?.toString() ?? 'N/A'),
                        ),
                        const SizedBox(height: 6),
                        _iceRow(
                          isBn ? 'জরুরি নম্বর' : 'ICE Contact',
                          settings.privacyMaskEnabled
                              ? '••••••••••'
                              : ((p['emergency_contact']
                                          ?.toString()
                                          .isNotEmpty ??
                                      false)
                                  ? p['emergency_contact'].toString()
                                  : 'Not set'),
                        ),
                      ],
                    ),
                    back: buildCardShell(
                      title: isBn ? 'মেডিকেল তথ্য (ICE)' : 'Medical Notes (ICE)',
                      icon: Icons.medical_information_rounded,
                      flipHint: isBn
                          ? 'সামনে ফিরতে ট্যাপ করুন'
                          : 'Tap card to flip back',
                      rows: [
                        _iceRow(
                          isBn ? 'অ্যালার্জি' : 'Allergies',
                          settings.privacyMaskEnabled
                              ? '•••••'
                              : (allergies.isEmpty ? 'None' : allergies),
                        ),
                        const SizedBox(height: 6),
                        _iceRow(
                          isBn ? 'অবস্থা' : 'Conditions',
                          settings.privacyMaskEnabled
                              ? '•••••'
                              : (conditions.isEmpty ? 'None' : conditions),
                        ),
                        const SizedBox(height: 6),
                        _iceRow(
                          isBn ? 'হেলথ মোড' : 'Health Mode',
                          mode,
                        ),
                      ],
                    ),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),

              // 1-Click Doctor Visit PDF Generator
              StaggeredEntrance(
                index: 2,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.cardDark : Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: AppColors.softCardShadow(isDark),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.picture_as_pdf_rounded,
                            color: AppColors.primary),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isBn
                                  ? 'ডাক্তার ভিজিট PDF'
                                  : '1-Click Doctor Visit PDF',
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              isBn
                                  ? 'ভাইটালস, ওষুধ ও লক্ষণের A4 রিপোর্ট'
                                  : 'Printable A4 summary of Vitals & Meds',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      PressableScale(
                        onTap: () async {
                          await PdfReportService.generateAndPreviewDoctorReport(
                            settings.activeProfileId,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.primaryDark
                                : AppColors.primary,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            isBn ? 'তৈরি' : 'Export',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? const Color(0xFF042F2E)
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Preferences & Accessibility
              StaggeredEntrance(
                index: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isBn ? 'অ্যাপ সেটিংস' : 'Preferences & Accessibility',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.cardDark : Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: AppColors.softCardShadow(isDark),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              isBn
                                  ? 'সিনিয়র সিটিজেন মোড (বড় লেখা)'
                                  : 'Senior Citizen Mode',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              isBn
                                  ? '১.২২ গুণ বড় ফন্ট ও বড় বাটন'
                                  : '1.22x larger text & 52dp touch targets',
                            ),
                            value: settings.seniorMode,
                            onChanged: (v) => ref
                                .read(appSettingsProvider.notifier)
                                .toggleSeniorMode(v),
                          ),
                          const Divider(height: 8),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              isBn ? 'বাংলা ভাষা' : 'Bengali Language (বাংলা)',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            value: settings.isBengali,
                            onChanged: (v) => ref
                                .read(appSettingsProvider.notifier)
                                .toggleLanguage(v),
                          ),
                          const Divider(height: 8),
                          const SizedBox(height: 8),
                          Text(
                            isBn ? 'থিম নির্বাচন' : 'Appearance Theme',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 10),
                          SlidingSegmentedControl(
                            labels: const ['System', 'Light', 'Dark'],
                            selectedIndex: settings.themeMode.index,
                            onChanged: (idx) => ref
                                .read(appSettingsProvider.notifier)
                                .setThemeMode(ThemeMode.values[idx]),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iceRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}
