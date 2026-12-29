import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p_path;
import 'package:path_provider/path_provider.dart';
import '../../core/constants/medical_ranges.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/app_toast.dart';
import '../../core/widgets/pressable_scale.dart';
import '../../core/widgets/sliding_segmented_control.dart';

class MyProfileScreen extends ConsumerStatefulWidget {
  const MyProfileScreen({super.key});

  @override
  ConsumerState<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends ConsumerState<MyProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _dobCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _allergyCtrl = TextEditingController();
  final _iceNameCtrl = TextEditingController();
  final _iceRelationCtrl = TextEditingController();
  final _icePhoneCtrl = TextEditingController();

  // Fine-grained ValueNotifiers to prevent full-screen rebuilds on keystrokes/taps
  final _avatarColorVN = ValueNotifier<int>(0xFF0D9488);
  final _photoPathVN = ValueNotifier<String>('');
  final _displayNameVN = ValueNotifier<String>('');
  final _dobDateVN = ValueNotifier<DateTime>(DateTime(1995, 1, 1));
  final _bmiInputVN = ValueNotifier<(double heightCm, double weightKg)>((170.0, 68.0));
  final _genderIdxVN = ValueNotifier<int>(0); // 0=Male, 1=Female, 2=Other
  final _activityVN = ValueNotifier<String>('Moderate');
  final _bloodGroupVN = ValueNotifier<String>('O+');
  final _allergiesVN = ValueNotifier<List<String>>([]);
  final _conditionsVN = ValueNotifier<Set<String>>({});
  final _activeModeVN = ValueNotifier<String>('standard');
  final _showIceVN = ValueNotifier<bool>(true);
  final _dirtyVN = ValueNotifier<bool>(false);
  final _savingVN = ValueNotifier<bool>(false);

  int? _loadedProfileId;
  bool _isPopulating = false;

  @override
  void initState() {
    super.initState();
    for (final c in [
      _nameCtrl,
      _nicknameCtrl,
      _bioCtrl,
      _heightCtrl,
      _weightCtrl,
      _iceNameCtrl,
      _iceRelationCtrl,
      _icePhoneCtrl,
    ]) {
      c.addListener(_onFieldChanged);
    }
  }

  void _onFieldChanged() {
    if (_isPopulating) return;
    _dirtyVN.value = true;
    _displayNameVN.value = _nameCtrl.text.trim();
    final h = double.tryParse(_heightCtrl.text.trim()) ?? 170.0;
    final w = double.tryParse(_weightCtrl.text.trim()) ?? 68.0;
    _bmiInputVN.value = (h, w);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _dobCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _allergyCtrl.dispose();
    _iceNameCtrl.dispose();
    _iceRelationCtrl.dispose();
    _icePhoneCtrl.dispose();

    _avatarColorVN.dispose();
    _photoPathVN.dispose();
    _displayNameVN.dispose();
    _dobDateVN.dispose();
    _bmiInputVN.dispose();
    _genderIdxVN.dispose();
    _activityVN.dispose();
    _bloodGroupVN.dispose();
    _allergiesVN.dispose();
    _conditionsVN.dispose();
    _activeModeVN.dispose();
    _showIceVN.dispose();
    _dirtyVN.dispose();
    _savingVN.dispose();
    super.dispose();
  }

  void _populate(Map<String, dynamic> p) {
    final id = p['id'] as int;
    if (_loadedProfileId == id) return;
    _loadedProfileId = id;
    _isPopulating = true;

    _nameCtrl.text = p['name']?.toString() ?? '';
    _nicknameCtrl.text = p['nickname']?.toString() ?? '';
    _bioCtrl.text = p['bio']?.toString() ?? '';

    final rawDob = p['dob']?.toString() ?? '1995-01-01';
    final parsedDob = DateTime.tryParse(rawDob) ?? DateTime(1995, 1, 1);
    _dobDateVN.value = parsedDob;
    _dobCtrl.text = DateFormat('dd MMM yyyy').format(parsedDob);

    final h = (p['height_cm'] as num?)?.toDouble() ?? 170.0;
    final w = (p['weight_kg'] as num?)?.toDouble() ?? 68.0;
    _heightCtrl.text = h.toStringAsFixed(0);
    _weightCtrl.text = w.toStringAsFixed(1);
    _bmiInputVN.value = (h, w);

    final g = p['gender']?.toString() ?? 'Male';
    _genderIdxVN.value = g == 'Female' ? 1 : (g == 'Other' ? 2 : 0);
    _activityVN.value = p['activity_level']?.toString() ?? 'Moderate';
    _bloodGroupVN.value = p['blood_group']?.toString() ?? 'O+';
    _activeModeVN.value = p['active_mode']?.toString() ?? 'standard';
    _showIceVN.value = (p['show_ice'] as int? ?? 1) == 1;
    _avatarColorVN.value = (p['avatar_color'] as int?) ?? 0xFF0D9488;
    _photoPathVN.value = p['photo_path']?.toString() ?? '';
    _displayNameVN.value = _nameCtrl.text.trim();

    final rawAllergies = p['allergies']?.toString() ?? '';
    _allergiesVN.value = rawAllergies.isEmpty || rawAllergies == 'None'
        ? []
        : rawAllergies
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();

    final rawCond = p['known_conditions']?.toString() ?? '';
    _conditionsVN.value = rawCond.isEmpty
        ? {}
        : rawCond
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toSet();

    _iceNameCtrl.text = p['emergency_name']?.toString() ?? '';
    _iceRelationCtrl.text = p['emergency_relation']?.toString() ?? 'Family';
    _icePhoneCtrl.text = p['emergency_contact']?.toString() ?? '';

    _dirtyVN.value = false;
    _isPopulating = false;
  }

  int _calcAge(DateTime dob) {
    final now = DateTime.now();
    var age = now.year - dob.year;
    if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age.clamp(0, 120);
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 85,
      );
      if (picked == null) return;

      final docsDir = await getApplicationDocumentsDirectory();
      final avatarDir = Directory(p_path.join(docsDir.path, 'avatars'));
      if (!await avatarDir.exists()) {
        await avatarDir.create(recursive: true);
      }
      final id = _loadedProfileId ?? ref.read(appSettingsProvider).activeProfileId;
      final destPath = p_path.join(
        avatarDir.path,
        'profile_${id}_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await File(picked.path).copy(destPath);
      _photoPathVN.value = destPath;
      _dirtyVN.value = true;
    } catch (e) {
      if (!mounted) return;
      AppToast.show(context, 'Could not pick image', isWarning: true);
    }
  }

  void _openPhotoOptionsSheet() {
    final isBn = ref.read(appSettingsProvider).isBengali;
    final hasPhoto = _photoPathVN.value.isNotEmpty;
    AppSheet.show<void>(
      context,
      title: isBn ? 'প্রোফাইল ছবি' : 'Profile Photo',
      subtitle: isBn ? 'গ্যালারি বা ক্যামেরা থেকে ছবি বেছে নিন' : 'Choose from gallery or camera',
      icon: Icons.account_circle_rounded,
      bodyBuilder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              tileColor: isDark ? AppColors.inputFillDark : AppColors.inputFillLight,
              leading: const Icon(Icons.photo_library_rounded, color: AppColors.primary),
              title: Text(
                isBn ? 'গ্যালারি থেকে বাছুন' : 'Choose from Gallery',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickPhoto(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 10),
            ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              tileColor: isDark ? AppColors.inputFillDark : AppColors.inputFillLight,
              leading: const Icon(Icons.camera_alt_rounded, color: AppColors.info),
              title: Text(
                isBn ? 'ক্যামেরা দিয়ে তুলুন' : 'Take Photo',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickPhoto(ImageSource.camera);
              },
            ),
            if (hasPhoto) ...[
              const SizedBox(height: 10),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                tileColor: AppColors.danger.withValues(alpha: 0.1),
                leading: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                title: Text(
                  isBn ? 'ছবি মুছে ফেলুন' : 'Remove Photo',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.danger,
                  ),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _photoPathVN.value = '';
                  _dirtyVN.value = true;
                },
              ),
            ],
          ],
        );
      },
    );
  }

  Future<void> _pickDob() async {
    HapticFeedback.selectionClick();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dobDateVN.value,
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      _dobDateVN.value = picked;
      _dobCtrl.text = DateFormat('dd MMM yyyy').format(picked);
      _dirtyVN.value = true;
    }
  }

  Future<void> _saveProfile() async {
    if (!_dirtyVN.value || _savingVN.value) return;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Full name is required')),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    _savingVN.value = true;

    final id = _loadedProfileId ?? ref.read(appSettingsProvider).activeProfileId;
    final genderStr = switch (_genderIdxVN.value) {
      1 => 'Female',
      2 => 'Other',
      _ => 'Male',
    };

    await AppDatabase.instance.updateProfile(id, {
      'name': name,
      'nickname': _nicknameCtrl.text.trim(),
      'bio': _bioCtrl.text.trim(),
      'dob': DateFormat('yyyy-MM-dd').format(_dobDateVN.value),
      'gender': genderStr,
      'blood_group': _bloodGroupVN.value,
      'height_cm': double.tryParse(_heightCtrl.text.trim()) ?? 170.0,
      'weight_kg': double.tryParse(_weightCtrl.text.trim()) ?? 68.0,
      'activity_level': _activityVN.value,
      'active_mode': _activeModeVN.value,
      'allergies': _allergiesVN.value.isEmpty ? 'None' : _allergiesVN.value.join(', '),
      'known_conditions': _conditionsVN.value.join(', '),
      'emergency_name': _iceNameCtrl.text.trim(),
      'emergency_relation': _iceRelationCtrl.text.trim(),
      'emergency_contact': _icePhoneCtrl.text.trim(),
      'show_ice': _showIceVN.value ? 1 : 0,
      'avatar_color': _avatarColorVN.value,
      'photo_path': _photoPathVN.value,
    });

    if (_activeModeVN.value == 'senior') {
      await ref.read(appSettingsProvider.notifier).toggleSeniorMode(true);
    } else if (_activeModeVN.value == 'ramadan') {
      await ref.read(appSettingsProvider.notifier).toggleRamadanMode(true);
    }

    ref.read(dataRefreshTickProvider.notifier).state++;
    _savingVN.value = false;
    _dirtyVN.value = false;

    if (!mounted) return;
    AppToast.show(context, 'Profile saved ✓');
  }

  BoxDecoration _lightCardDeco(bool isDark) {
    return BoxDecoration(
      color: isDark ? AppColors.cardDark : AppColors.cardLight,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(
        color: isDark
            ? AppColors.borderDark.withValues(alpha: 0.6)
            : AppColors.borderLight.withValues(alpha: 0.7),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.03),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBn = ref.watch(appSettingsProvider).isBengali;
    final profileAsync = ref.watch(activeProfileProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (!_dirtyVN.value) {
          if (mounted) Navigator.of(context).pop();
          return;
        }
        final discard = await showModalBottomSheet<bool>(
          context: context,
          builder: (ctx) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isBn ? 'পরিবর্তন সেভ করবেন?' : 'Unsaved Changes',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  isBn
                      ? 'আপনার করা পরিবর্তনগুলো এখনো সেভ করা হয়নি।'
                      : 'You have unsaved profile edits. Discard them or stay to save?',
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: Text(isBn ? 'বাদ দিন' : 'Discard'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: Text(isBn ? 'থাকুন' : 'Keep Editing'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
        if (discard == true && mounted) {
          Navigator.of(context).pop();
        }
      },
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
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
            title: Text(isBn ? 'আমার প্রোফাইল' : 'My Profile'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: PressableScale(
                  onTap: () => context.push('/settings'),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.cardDark : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark ? AppColors.borderDark : AppColors.borderLight,
                      ),
                    ),
                    child: const Icon(Icons.settings_outlined, size: 20),
                  ),
                ),
              ),
            ],
          ),
          body: profileAsync.when(
            data: (p) {
              if (p != null) _populate(p);
              return ListView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
                children: [
                  // 1. Identity Hero Card
                  RepaintBoundary(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: _lightCardDeco(isDark),
                      child: Column(
                        children: [
                          ValueListenableBuilder<int>(
                            valueListenable: _avatarColorVN,
                            builder: (context, avatarColor, _) {
                              return Column(
                                children: [
                                  PressableScale(
                                    onTap: _openPhotoOptionsSheet,
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(3),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Color(avatarColor),
                                              width: 2.5,
                                            ),
                                          ),
                                          child: ValueListenableBuilder<String>(
                                            valueListenable: _photoPathVN,
                                            builder: (context, photoPath, _) {
                                              final fileExists = photoPath.isNotEmpty &&
                                                  File(photoPath).existsSync();
                                              if (fileExists) {
                                                return ClipOval(
                                                  child: Image.file(
                                                    File(photoPath),
                                                    width: 82,
                                                    height: 82,
                                                    fit: BoxFit.cover,
                                                    cacheWidth: 256,
                                                    cacheHeight: 256,
                                                  ),
                                                );
                                              }
                                              return ValueListenableBuilder<String>(
                                                valueListenable: _displayNameVN,
                                                builder: (context, name, _) {
                                                  final letter = name.isNotEmpty
                                                      ? name[0].toUpperCase()
                                                      : 'C';
                                                  return CircleAvatar(
                                                    radius: 41,
                                                    backgroundColor: Color(avatarColor),
                                                    child: Text(
                                                      letter,
                                                      style: const TextStyle(
                                                        fontSize: 30,
                                                        fontWeight: FontWeight.w800,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  );
                                                },
                                              );
                                            },
                                          ),
                                        ),
                                        Positioned(
                                          right: 0,
                                          bottom: 0,
                                          child: Container(
                                            width: 30,
                                            height: 30,
                                            decoration: BoxDecoration(
                                              color: Color(avatarColor),
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: isDark
                                                    ? AppColors.cardDark
                                                    : Colors.white,
                                                width: 2.5,
                                              ),
                                            ),
                                            child: const Icon(
                                              Icons.camera_alt_rounded,
                                              size: 14,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    isBn
                                        ? 'ছবি পরিবর্তন করতে ট্যাপ করুন'
                                        : 'Tap photo to add or edit',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          fontSize: 11.5,
                                          color: isDark
                                              ? AppColors.textSecondaryDark
                                              : AppColors.textSecondaryLight,
                                        ),
                                  ),
                                  const SizedBox(height: 6),
                                  // Live Preview Caption
                                  ValueListenableBuilder<DateTime>(
                                    valueListenable: _dobDateVN,
                                    builder: (context, dob, _) {
                                      return ValueListenableBuilder<String>(
                                        valueListenable: _displayNameVN,
                                        builder: (context, name, _) {
                                          final age = _calcAge(dob);
                                          return Text(
                                            '${name.isEmpty ? "User" : name} • $age yrs',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(fontWeight: FontWeight.w800),
                                          );
                                        },
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  // Color Ring Selector with Checkmark
                                  Wrap(
                                    spacing: 12,
                                    children: [
                                      0xFF0D9488,
                                      0xFF0284C7,
                                      0xFF7C3AED,
                                      0xFFE11D48,
                                      0xFFD97706,
                                    ].map((col) {
                                      final active = avatarColor == col;
                                      return GestureDetector(
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          _avatarColorVN.value = col;
                                          _dirtyVN.value = true;
                                        },
                                        child: AnimatedScale(
                                          scale: active ? 1.12 : 1.0,
                                          duration: const Duration(milliseconds: 160),
                                          child: Container(
                                            width: 30,
                                            height: 30,
                                            decoration: BoxDecoration(
                                              color: Color(col),
                                              shape: BoxShape.circle,
                                              border: active
                                                  ? Border.all(
                                                      color: Colors.white,
                                                      width: 2.5,
                                                    )
                                                  : null,
                                              boxShadow: active
                                                  ? [
                                                      BoxShadow(
                                                        color: Color(col)
                                                            .withValues(alpha: 0.45),
                                                        blurRadius: 6,
                                                      )
                                                    ]
                                                  : null,
                                            ),
                                            child: active
                                                ? const Icon(
                                                    Icons.check_rounded,
                                                    size: 16,
                                                    color: Colors.white,
                                                  )
                                                : null,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            label: isBn ? 'পূর্ণ নাম' : 'Full Name',
                            controller: _nameCtrl,
                            hintText: 'e.g., Jubayer Ahmed',
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 12),
                          AppTextField(
                            label: isBn ? 'ডাকনাম' : 'Nickname',
                            controller: _nicknameCtrl,
                            hintText: 'e.g., Jubayer',
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 12),
                          ValueListenableBuilder<DateTime>(
                            valueListenable: _dobDateVN,
                            builder: (context, dob, _) {
                              final age = _calcAge(dob);
                              final formatted =
                                  DateFormat('dd MMM yyyy').format(dob);
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(
                                        left: 4, bottom: 6),
                                    child: Text(
                                      isBn ? 'জন্মতারিখ' : 'Date of Birth',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: isDark
                                                ? AppColors.textSecondaryDark
                                                : AppColors.textSecondaryLight,
                                          ),
                                    ),
                                  ),
                                  PressableScale(
                                    onTap: _pickDob,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 14),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? AppColors.inputFillDark
                                            : AppColors.inputFillLight,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.calendar_today_rounded,
                                            size: 18,
                                            color: isDark
                                                ? AppColors.primaryDark
                                                : AppColors.primary,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              formatted,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyLarge
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: AppColors.primary
                                                  .withValues(alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              '$age yrs',
                                              style: const TextStyle(
                                                fontSize: 12,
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
                          AppTextField(
                            label: isBn ? 'স্বাস্থ্য লক্ষ্য / বায়ো' : 'Health Goal / Bio',
                            controller: _bioCtrl,
                            hintText:
                                'e.g., Drink 2.5L water & walk 8k steps daily',
                            minLines: 2,
                            maxLines: 3,
                            textInputAction: TextInputAction.done,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. Body Details & Dedicated Live BMI Card
                  RepaintBoundary(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: _lightCardDeco(isDark),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.monitor_weight_rounded,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  isBn
                                      ? 'শারীরিক তথ্য ও BMI'
                                      : 'Body Details & BMI',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: AppTextField(
                                  label: 'Height (cm)',
                                  controller: _heightCtrl,
                                  hintText: '170',
                                  keyboardType: TextInputType.number,
                                  textInputAction: TextInputAction.next,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: AppTextField(
                                  label: 'Weight (kg)',
                                  controller: _weightCtrl,
                                  hintText: '68.0',
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  textInputAction: TextInputAction.done,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Dedicated Live BMI Gauge Strip (Zero Overflow)
                          ValueListenableBuilder<(double, double)>(
                            valueListenable: _bmiInputVN,
                            builder: (context, hw, _) {
                              final h = hw.$1;
                              final w = hw.$2;
                              final hM = h / 100.0;
                              final bmi = hM > 0 ? w / (hM * hM) : 0.0;
                              final eval = MedicalRanges.evaluateBmi(bmi);
                              final minHealthyKg = (18.5 * hM * hM).round();
                              final maxHealthyKg = (24.9 * hM * hM).round();
                              final dotAlignX =
                                  (((bmi - 15.0) / 20.0).clamp(0.0, 1.0) * 2.0) - 1.0;

                              return Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.inputFillDark
                                      : AppColors.inputFillLight,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              'BMI ${bmi.toStringAsFixed(1)}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w800,
                                                    color: eval.color,
                                                    fontFeatures: const [
                                                      FontFeature.tabularFigures(),
                                                    ],
                                                  ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 8, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: eval.color
                                                    .withValues(alpha: 0.14),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                isBn ? eval.labelBn : eval.labelEn,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w800,
                                                  color: eval.color,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    // 4-Segment Color Bar + Sliding Dot
                                    SizedBox(
                                      height: 16,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            child: Row(
                                              children: const [
                                                Expanded(
                                                    flex: 18,
                                                    child: SizedBox(
                                                        height: 7,
                                                        child: ColoredBox(
                                                            color: AppColors.info))),
                                                Expanded(
                                                    flex: 32,
                                                    child: SizedBox(
                                                        height: 7,
                                                        child: ColoredBox(
                                                            color:
                                                                AppColors.success))),
                                                Expanded(
                                                    flex: 25,
                                                    child: SizedBox(
                                                        height: 7,
                                                        child: ColoredBox(
                                                            color:
                                                                AppColors.warning))),
                                                Expanded(
                                                    flex: 25,
                                                    child: SizedBox(
                                                        height: 7,
                                                        child: ColoredBox(
                                                            color:
                                                                AppColors.danger))),
                                              ],
                                            ),
                                          ),
                                          AnimatedAlign(
                                            alignment: Alignment(dotAlignX, 0),
                                            duration:
                                                const Duration(milliseconds: 300),
                                            curve: Curves.easeOutCubic,
                                            child: Container(
                                              width: 14,
                                              height: 14,
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                    color: eval.color, width: 3),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      isBn
                                          ? 'সুস্থ ওজন সীমা: $minHealthyKg–$maxHealthyKg kg'
                                          : 'Healthy range for ${h.round()} cm: $minHealthyKg–$maxHealthyKg kg',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          Text(
                            isBn ? 'লিঙ্গ' : 'Gender',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          ValueListenableBuilder<int>(
                            valueListenable: _genderIdxVN,
                            builder: (context, gIdx, _) {
                              return SlidingSegmentedControl(
                                labels: const ['Male', 'Female', 'Other'],
                                selectedIndex: gIdx,
                                onChanged: (i) {
                                  _genderIdxVN.value = i;
                                  _dirtyVN.value = true;
                                },
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          Text(
                            isBn ? 'অ্যাক্টিভিটি লেভেল' : 'Activity Level',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          ValueListenableBuilder<String>(
                            valueListenable: _activityVN,
                            builder: (context, act, _) {
                              final items = [
                                ('Sedentary', 'Desk job'),
                                ('Light', '1–3 days/wk'),
                                ('Moderate', '3–5 days/wk'),
                                ('Active', '6–7 days/wk'),
                              ];
                              return Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                          child: _activityCard(
                                              isDark, items[0], act)),
                                      const SizedBox(width: 10),
                                      Expanded(
                                          child: _activityCard(
                                              isDark, items[1], act)),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                          child: _activityCard(
                                              isDark, items[2], act)),
                                      const SizedBox(width: 10),
                                      Expanded(
                                          child: _activityCard(
                                              isDark, items[3], act)),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3. Medical Essentials Card
                  RepaintBoundary(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: _lightCardDeco(isDark),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: AppColors.danger.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.bloodtype_rounded,
                                  size: 18,
                                  color: AppColors.danger,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                isBn ? 'মেডিকেল তথ্য' : 'Medical Essentials',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            isBn ? 'রক্তের গ্রুপ' : 'Blood Group',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          ValueListenableBuilder<String>(
                            valueListenable: _bloodGroupVN,
                            builder: (context, selectedBg, _) {
                              return Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  'A+',
                                  'A-',
                                  'B+',
                                  'B-',
                                  'AB+',
                                  'AB-',
                                  'O+',
                                  'O-'
                                ].map((bg) {
                                  final active = selectedBg == bg;
                                  return _selectablePill(
                                    isDark: isDark,
                                    label: bg,
                                    selected: active,
                                    color: AppColors.danger,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      _bloodGroupVN.value = bg;
                                      _dirtyVN.value = true;
                                    },
                                  );
                                }).toList(),
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: AppTextField(
                                  label: isBn ? 'অ্যালার্জি যোগ করুন' : 'Add Allergy',
                                  controller: _allergyCtrl,
                                  hintText: 'e.g., Penicillin, Dust',
                                  textInputAction: TextInputAction.done,
                                ),
                              ),
                              const SizedBox(width: 8),
                              PressableScale(
                                onTap: () {
                                  final txt = _allergyCtrl.text.trim();
                                  if (txt.isEmpty) return;
                                  HapticFeedback.selectionClick();
                                  final next = List<String>.from(_allergiesVN.value);
                                  if (!next.contains(txt)) next.add(txt);
                                  _allergiesVN.value = next;
                                  _allergyCtrl.clear();
                                  _dirtyVN.value = true;
                                },
                                child: Container(
                                  height: 48,
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 16),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Center(
                                    child: Text(
                                      'Add',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          ValueListenableBuilder<List<String>>(
                            valueListenable: _allergiesVN,
                            builder: (context, list, _) {
                              if (list.isEmpty) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: list.map((a) {
                                    return InputChip(
                                      label: Text(a),
                                      onDeleted: () {
                                        final next = List<String>.from(list)
                                          ..remove(a);
                                        _allergiesVN.value = next;
                                        _dirtyVN.value = true;
                                      },
                                    );
                                  }).toList(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          Text(
                            isBn ? 'পরিচিত রোগ/অবস্থা' : 'Known Conditions',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          ValueListenableBuilder<Set<String>>(
                            valueListenable: _conditionsVN,
                            builder: (context, set, _) {
                              return Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  'Diabetes',
                                  'Hypertension',
                                  'Asthma',
                                  'Gastritis',
                                  'Migraine',
                                  'Thyroid',
                                ].map((c) {
                                  final active = set.contains(c);
                                  return _selectablePill(
                                    isDark: isDark,
                                    label: c,
                                    selected: active,
                                    color: AppColors.primary,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      final next = Set<String>.from(set);
                                      if (active) {
                                        next.remove(c);
                                      } else {
                                        next.add(c);
                                      }
                                      _conditionsVN.value = next;
                                      _dirtyVN.value = true;
                                    },
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4. Emergency Contact (ICE) Card
                  RepaintBoundary(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: _lightCardDeco(isDark),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: AppColors.warning.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.emergency_rounded,
                                  size: 18,
                                  color: AppColors.warning,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                isBn ? 'জরুরি যোগাযোগ (ICE)' : 'Emergency Contact (ICE)',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: AppTextField(
                                  label: 'ICE Contact Name',
                                  controller: _iceNameCtrl,
                                  hintText: 'e.g., Father',
                                  textInputAction: TextInputAction.next,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: AppTextField(
                                  label: 'Relation',
                                  controller: _iceRelationCtrl,
                                  hintText: 'Parent / Spouse',
                                  textInputAction: TextInputAction.next,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          AppTextField(
                            label: 'ICE Phone Number',
                            controller: _icePhoneCtrl,
                            hintText: '+880 1700-000000',
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.done,
                          ),
                          ValueListenableBuilder<bool>(
                            valueListenable: _showIceVN,
                            builder: (context, show, _) {
                              return SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Show on Emergency ICE Card'),
                                value: show,
                                onChanged: (v) {
                                  _showIceVN.value = v;
                                  _dirtyVN.value = true;
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 5. Health Mode & Family Shortcut Card
                  RepaintBoundary(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: _lightCardDeco(isDark),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                isBn ? 'হেলথ মোড' : 'Active Health Mode',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              TextButton.icon(
                                onPressed: () => context.go('/family'),
                                icon: const Icon(Icons.family_restroom_rounded,
                                    size: 18),
                                label: Text(isBn ? 'পরিবার' : 'Family Vault'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ValueListenableBuilder<String>(
                            valueListenable: _activeModeVN,
                            builder: (context, mode, _) {
                              return Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: {
                                  'standard': 'Standard',
                                  'diabetes': 'Diabetes Care',
                                  'senior': 'Senior Mode',
                                  'fitness': 'Fitness',
                                  'ramadan': 'Ramadan',
                                  'pregnancy': 'Pregnancy',
                                }.entries.map((e) {
                                  return _selectablePill(
                                    isDark: isDark,
                                    label: e.value,
                                    selected: mode == e.key,
                                    color: AppColors.primary,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      _activeModeVN.value = e.key;
                                      _dirtyVN.value = true;
                                    },
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
                border: Border(
                  top: BorderSide(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                    width: 1,
                  ),
                ),
              ),
              child: ValueListenableBuilder<bool>(
                valueListenable: _dirtyVN,
                builder: (context, dirty, _) {
                  return ValueListenableBuilder<bool>(
                    valueListenable: _savingVN,
                    builder: (context, saving, _) {
                      return PressableScale(
                        onTap: dirty && !saving ? _saveProfile : null,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 52,
                          decoration: BoxDecoration(
                            color: dirty
                                ? (isDark ? AppColors.primaryDark : AppColors.primary)
                                : (isDark
                                    ? AppColors.inputFillDark
                                    : const Color(0xFFDDE5E3)),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Center(
                            child: Text(
                              saving
                                  ? 'Saving...'
                                  : (isBn
                                      ? 'পরিবর্তন সেভ করুন'
                                      : 'Save Changes'),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: dirty
                                    ? (isDark
                                        ? const Color(0xFF042F2E)
                                        : Colors.white)
                                    : (isDark
                                        ? AppColors.textSecondaryDark
                                        : AppColors.textSecondaryLight),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _activityCard(
    bool isDark,
    (String title, String subtitle) item,
    String current,
  ) {
    final active = item.$1 == current;
    final activeColor = isDark ? AppColors.primaryDark : AppColors.primary;
    return PressableScale(
      onTap: () {
        HapticFeedback.selectionClick();
        _activityVN.value = item.$1;
        _dirtyVN.value = true;
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: active
              ? activeColor.withValues(alpha: 0.14)
              : (isDark ? AppColors.inputFillDark : AppColors.inputFillLight),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? activeColor : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.$1,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: active ? activeColor : null,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              item.$2,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _selectablePill({
    required bool isDark,
    required String label,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? color
              : (isDark ? AppColors.inputFillDark : AppColors.inputFillLight),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: selected ? Colors.white : null,
          ),
        ),
      ),
    );
  }
}
