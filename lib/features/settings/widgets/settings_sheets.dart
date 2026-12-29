import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/pdf_report_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_popup.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../../core/widgets/sliding_segmented_control.dart';

class ExportPdfSheet extends ConsumerStatefulWidget {
  const ExportPdfSheet({super.key});

  @override
  ConsumerState<ExportPdfSheet> createState() => _ExportPdfSheetState();
}

class _ExportPdfSheetState extends ConsumerState<ExportPdfSheet> {
  int _rangeIdx = 1; // 0=7D, 1=30D, 2=90D, 3=All
  late int _selectedProfileId;
  final Set<String> _sections = {'Vitals', 'Medications', 'Symptoms'};
  bool _generating = false;

  @override
  void initState() {
    super.initState();
    _selectedProfileId = ref.read(appSettingsProvider).activeProfileId;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final profilesAsync = ref.watch(profilesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Select Member', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        profilesAsync.when(
          data: (list) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: list.map((p) {
              final id = p['id'] as int;
              final active = id == _selectedProfileId;
              return ChoiceChip(
                label: Text('${p['name']} (${p['relation']})'),
                selected: active,
                onSelected: (_) => setState(() => _selectedProfileId = id),
              );
            }).toList(),
          ),
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => const SizedBox.shrink(),
        ),
        const SizedBox(height: 16),
        const Text('Date Range', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        SlidingSegmentedControl(
          labels: const ['7 Days', '30 Days', '90 Days', 'All'],
          selectedIndex: _rangeIdx,
          onChanged: (i) => setState(() => _rangeIdx = i),
        ),
        const SizedBox(height: 16),
        const Text('Included Sections', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ['Vitals', 'Medications', 'Symptoms', 'Hydration & Sleep']
              .map((sec) {
            final active = _sections.contains(sec);
            return FilterChip(
              label: Text(sec),
              selected: active,
              onSelected: (v) => setState(() {
                if (v) {
                  _sections.add(sec);
                } else {
                  _sections.remove(sec);
                }
              }),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),
        PressableScale(
          onTap: _generating
              ? null
              : () async {
                  setState(() => _generating = true);
                  await PdfReportService.generateAndPreviewDoctorReport(
                      _selectedProfileId);
                  if (mounted) {
                    setState(() => _generating = false);
                    Navigator.of(context).pop();
                  }
                },
          child: Container(
            width: double.infinity,
            height: 50,
            decoration: BoxDecoration(
              color: isDark ? AppColors.primaryDark : AppColors.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                _generating ? 'Generating PDF...' : 'Generate Doctor PDF',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: isDark ? const Color(0xFF042F2E) : Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class BackupRestoreSheet extends ConsumerStatefulWidget {
  const BackupRestoreSheet({super.key});

  @override
  ConsumerState<BackupRestoreSheet> createState() => _BackupRestoreSheetState();
}

class _BackupRestoreSheetState extends ConsumerState<BackupRestoreSheet> {
  final _restoreCtrl = TextEditingController();
  String? _errorText;
  String? _previewText;

  @override
  void dispose() {
    _restoreCtrl.dispose();
    super.dispose();
  }

  void _validatePreview(String raw) {
    if (raw.trim().isEmpty) {
      setState(() {
        _errorText = null;
        _previewText = null;
      });
      return;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic> || !decoded.containsKey('profiles')) {
        setState(() {
          _errorText = 'Invalid CarePulse backup JSON structure.';
          _previewText = null;
        });
        return;
      }
      final p = (decoded['profiles'] as List? ?? []).length;
      final m = (decoded['medicines'] as List? ?? []).length;
      final v = (decoded['vitals_logs'] as List? ?? []).length;
      setState(() {
        _errorText = null;
        _previewText = 'Ready to restore: $p member(s), $m med(s), $v vital(s)';
      });
    } catch (_) {
      setState(() {
        _errorText = 'Malformed JSON. Please paste a valid backup.';
        _previewText = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lastBackup = ref.watch(appSettingsProvider).lastBackupAt;
    final lastStr = lastBackup.isEmpty
        ? 'Never'
        : lastBackup.substring(0, 16).replaceAll('T', ' ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Last Backup: $lastStr',
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: PressableScale(
                onTap: () async {
                  final jsonStr = await AppDatabase.instance.exportAllDataJson();
                  await ref.read(appSettingsProvider.notifier).setLastBackupNow();
                  await Share.share(jsonStr, subject: 'CarePulse Health Backup');
                },
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Center(
                    child: Text(
                      'Share JSON',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PressableScale(
                onTap: () async {
                  final jsonStr = await AppDatabase.instance.exportAllDataJson();
                  await Clipboard.setData(ClipboardData(text: jsonStr));
                  await ref.read(appSettingsProvider.notifier).setLastBackupNow();
                  if (!context.mounted) return;
                  AppToast.show(context, 'Backup JSON copied ✓');
                },
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.inputFillDark
                        : AppColors.inputFillLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Center(
                    child: Text(
                      'Copy JSON',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const Divider(height: 28),
        AppTextField(
          label: 'Restore from JSON Backup',
          controller: _restoreCtrl,
          hintText: 'Paste exported CarePulse JSON here...',
          minLines: 3,
          maxLines: 5,
          onChanged: _validatePreview,
        ),
        if (_errorText != null) ...[
          const SizedBox(height: 6),
          Text(
            _errorText!,
            style: const TextStyle(
                color: AppColors.danger,
                fontSize: 12,
                fontWeight: FontWeight.w700),
          ),
        ],
        if (_previewText != null) ...[
          const SizedBox(height: 6),
          Text(
            _previewText!,
            style: const TextStyle(
                color: AppColors.success,
                fontSize: 12,
                fontWeight: FontWeight.w700),
          ),
        ],
        const SizedBox(height: 14),
        PressableScale(
          onTap: _previewText == null
              ? null
              : () async {
                  final ok = await AppPopup.showConfirm(
                    context,
                    title: 'Restore Backup?',
                    message:
                        'This will replace your current local health records with the pasted backup.',
                    icon: Icons.restore_rounded,
                    color: AppColors.info,
                    confirmLabel: 'Restore',
                    onConfirm: () async {
                      await AppDatabase.instance
                          .restoreFromJson(_restoreCtrl.text.trim());
                      ref.read(dataRefreshTickProvider.notifier).state++;
                    },
                  );
                  if (ok && context.mounted) {
                    Navigator.of(context).pop();
                    AppToast.show(context, 'Backup restored ✓');
                  }
                },
          child: Container(
            width: double.infinity,
            height: 48,
            decoration: BoxDecoration(
              color: _previewText != null
                  ? AppColors.info
                  : (isDark
                      ? AppColors.inputFillDark
                      : const Color(0xFFDDE5E3)),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                'Restore Backup',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _previewText != null ? Colors.white : Colors.grey,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class StorageSummarySheet extends StatelessWidget {
  const StorageSummarySheet({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, int>>(
      future: AppDatabase.instance.getStorageSummary(),
      builder: (context, snap) {
        final data = snap.data;
        if (data == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final total = data.values.fold<int>(0, (a, b) => a + b).clamp(1, 999999);
        final estKb = (total * 0.45 + 12).toStringAsFixed(1);

        final rows = [
          ('Family Profiles', data['profiles'] ?? 0, AppColors.primary),
          ('Active Medications', data['meds'] ?? 0, AppColors.success),
          ('Dose Logs', data['dose_logs'] ?? 0, AppColors.info),
          ('Vitals Entries', data['vitals'] ?? 0, AppColors.danger),
          ('Hydration Logs', data['water'] ?? 0, AppColors.info),
          ('Daily Wellness Days', data['wellness'] ?? 0, AppColors.purple),
          ('Symptom Logs', data['symptoms'] ?? 0, AppColors.warning),
          ('Custom Foods', data['custom_foods'] ?? 0, AppColors.primary),
          ('Food & Calorie Logs', data['food_logs'] ?? 0, AppColors.success),
          ('Daily Routines', data['routines'] ?? 0, AppColors.info),
          ('Mood & Journal', data['moods'] ?? 0, AppColors.purple),
          ('Quit & Caffeine', (data['quits'] ?? 0) + (data['caffeine'] ?? 0), AppColors.warning),
        ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Estimated Local DB Size: ~$estKb KB ($total records)',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            ...rows.map((r) {
              final ratio = (r.$2 / total).clamp(0.0, 1.0);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(r.$1,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('${r.$2}',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, color: r.$3)),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 7,
                        color: r.$3,
                        backgroundColor: r.$3.withValues(alpha: 0.14),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
