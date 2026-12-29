import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../../core/widgets/sliding_segmented_control.dart';

class FamilyMemberSheet extends ConsumerStatefulWidget {
  final Map<String, dynamic>? existingProfile;

  const FamilyMemberSheet({super.key, this.existingProfile});

  @override
  ConsumerState<FamilyMemberSheet> createState() => _FamilyMemberSheetState();
}

class _FamilyMemberSheetState extends ConsumerState<FamilyMemberSheet> {
  final _nameCtrl = TextEditingController();
  final _customRelationCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _allergyCtrl = TextEditingController();

  final _namePreviewVN = ValueNotifier<String>('');
  final _nameErrorVN = ValueNotifier<String?>(null);
  final _avatarColorVN = ValueNotifier<int>(0xFF0D9488);
  final _relationVN = ValueNotifier<String>('Father');
  final _bloodGroupVN = ValueNotifier<String>('O+');
  final _dobVN = ValueNotifier<DateTime>(DateTime(1975, 1, 1));
  final _genderIdxVN = ValueNotifier<int>(0);
  final _useSelfIceVN = ValueNotifier<bool>(false);
  final _medicalExpandedVN = ValueNotifier<bool>(false);
  final _allergiesVN = ValueNotifier<List<String>>([]);
  final _conditionsVN = ValueNotifier<Set<String>>({});
  final _savingVN = ValueNotifier<bool>(false);

  static const _presetRelations = [
    ('Father', Icons.man_rounded),
    ('Mother', Icons.woman_rounded),
    ('Spouse', Icons.favorite_rounded),
    ('Child', Icons.child_care_rounded),
    ('Sibling', Icons.people_rounded),
    ('Grandparent', Icons.elderly_rounded),
    ('Other', Icons.person_rounded),
  ];

  static const _bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
    'Unknown',
  ];

  static const _avatarColors = [
    0xFF0D9488,
    0xFF0284C7,
    0xFF7C3AED,
    0xFFE11D48,
    0xFFD97706,
    0xFF059669,
  ];

  bool get _isEditing => widget.existingProfile != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(() {
      final text = _nameCtrl.text.trim();
      _namePreviewVN.value = text;
      if (_nameErrorVN.value != null && text.isNotEmpty) {
        _nameErrorVN.value = null;
      }
    });

    final p = widget.existingProfile;
    if (p != null) {
      _nameCtrl.text = p['name']?.toString() ?? '';
      _namePreviewVN.value = _nameCtrl.text;
      final rel = p['relation']?.toString() ?? 'Father';
      if (_presetRelations.any((e) => e.$1 == rel)) {
        _relationVN.value = rel;
      } else {
        _relationVN.value = 'Other';
        _customRelationCtrl.text = rel;
      }
      _bloodGroupVN.value = p['blood_group']?.toString() ?? 'O+';
      _phoneCtrl.text = p['emergency_contact']?.toString() ?? '';
      _avatarColorVN.value = (p['avatar_color'] as int?) ?? 0xFF0D9488;
      _dobVN.value = DateTime.tryParse(p['dob']?.toString() ?? '') ?? DateTime(1975, 1, 1);
      final g = p['gender']?.toString() ?? 'Male';
      _genderIdxVN.value = g == 'Female' ? 1 : (g == 'Other' ? 2 : 0);

      final rawAllergies = p['allergies']?.toString() ?? '';
      _allergiesVN.value = rawAllergies.isEmpty || rawAllergies == 'None'
          ? []
          : rawAllergies.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

      final rawCond = p['known_conditions']?.toString() ?? '';
      _conditionsVN.value = rawCond.isEmpty
          ? {}
          : rawCond.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toSet();
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _customRelationCtrl.dispose();
    _phoneCtrl.dispose();
    _allergyCtrl.dispose();
    _namePreviewVN.dispose();
    _nameErrorVN.dispose();
    _avatarColorVN.dispose();
    _relationVN.dispose();
    _bloodGroupVN.dispose();
    _dobVN.dispose();
    _genderIdxVN.dispose();
    _useSelfIceVN.dispose();
    _medicalExpandedVN.dispose();
    _allergiesVN.dispose();
    _conditionsVN.dispose();
    _savingVN.dispose();
    super.dispose();
  }

  int _calcAge(DateTime dob) {
    final now = DateTime.now();
    var age = now.year - dob.year;
    if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age.clamp(0, 120);
  }

  Future<void> _pickDob() async {
    HapticFeedback.selectionClick();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dobVN.value,
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      _dobVN.value = picked;
    }
  }

  Future<void> _save() async {
    if (_savingVN.value) return;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      _nameErrorVN.value = ref.read(appSettingsProvider).isBengali
          ? 'দয়া করে নাম লিখুন'
          : 'Please enter a full name';
      HapticFeedback.heavyImpact();
      return;
    }

    HapticFeedback.mediumImpact();
    _savingVN.value = true;

    final relation = _relationVN.value == 'Other' && _customRelationCtrl.text.trim().isNotEmpty
        ? _customRelationCtrl.text.trim()
        : _relationVN.value;
    final genderStr = switch (_genderIdxVN.value) {
      1 => 'Female',
      2 => 'Other',
      _ => 'Male',
    };

    final payload = {
      'name': name,
      'relation': relation,
      'dob': DateFormat('yyyy-MM-dd').format(_dobVN.value),
      'gender': genderStr,
      'blood_group': _bloodGroupVN.value,
      'height_cm': 165.0,
      'weight_kg': 65.0,
      'allergies': _allergiesVN.value.isEmpty ? 'None' : _allergiesVN.value.join(', '),
      'known_conditions': _conditionsVN.value.join(', '),
      'emergency_contact': _phoneCtrl.text.trim(),
      'avatar_color': _avatarColorVN.value,
    };

    if (_isEditing) {
      final id = widget.existingProfile!['id'] as int;
      await AppDatabase.instance.updateProfile(id, payload);
      await ref.read(appSettingsProvider.notifier).setActiveProfile(id);
    } else {
      final id = await AppDatabase.instance.insertProfile(payload);
      await ref.read(appSettingsProvider.notifier).setActiveProfile(id);
    }

    ref.read(dataRefreshTickProvider.notifier).state++;
    _savingVN.value = false;

    if (!mounted) return;
    Navigator.of(context).pop();
    final isBn = ref.read(appSettingsProvider).isBengali;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing
              ? (isBn ? '$name আপডেট হয়েছে ✓' : 'Updated $name ✓')
              : (isBn ? '$name যুক্ত হয়েছে ✓' : 'Added $name to Family Vault ✓'),
        ),
      ),
    );
  }

  Future<void> _deleteMember() async {
    final id = widget.existingProfile?['id'] as int?;
    if (id == null) return;
    final isBn = ref.read(appSettingsProvider).isBengali;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isBn ? 'সদস্য মুছবেন?' : 'Remove Member?'),
        content: Text(
          isBn
              ? 'এই পরিবারের সদস্যের সব স্বাস্থ্য তথ্য মুছে যাবে।'
              : 'This will remove the member and their stored health logs.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isBn ? 'বাতিল' : 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              isBn ? 'মুছে ফেলুন' : 'Remove',
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await AppDatabase.instance.deleteProfile(id);
    final remaining = await AppDatabase.instance.getProfiles();
    if (remaining.isNotEmpty) {
      await ref
          .read(appSettingsProvider.notifier)
          .setActiveProfile(remaining.first['id'] as int);
    }
    ref.read(dataRefreshTickProvider.notifier).state++;
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBn = ref.watch(appSettingsProvider).isBengali;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxH = MediaQuery.sizeOf(context).height * 0.88;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : AppColors.cardLight,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Pinned Top Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 14, 10),
                child: Column(
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4.5,
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isEditing
                                    ? (isBn ? 'সদস্য এডিট করুন' : 'Edit Family Member')
                                    : (isBn ? 'নতুন সদস্য যোগ করুন' : 'Add Family Member'),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isBn
                                    ? 'স্বাস্থ্য ও জরুরি (ICE) তথ্য আলাদাভাবে সংরক্ষণ করুন'
                                    : 'Track health & ICE details separately',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        PressableScale(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.inputFillDark
                                  : AppColors.inputFillLight,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close_rounded, size: 20),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
              ),

              // 2. Scrollable Middle Body
              Flexible(
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Live Mini Avatar Preview + Color Picker
                      Center(
                        child: ValueListenableBuilder<int>(
                          valueListenable: _avatarColorVN,
                          builder: (context, col, _) {
                            return Column(
                              children: [
                                ValueListenableBuilder<String>(
                                  valueListenable: _namePreviewVN,
                                  builder: (context, name, _) {
                                    final ch = name.isNotEmpty
                                        ? name[0].toUpperCase()
                                        : 'F';
                                    return CircleAvatar(
                                      radius: 28,
                                      backgroundColor: Color(col),
                                      child: Text(
                                        ch,
                                        style: const TextStyle(
                                          fontSize: 22,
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
                                  children: _avatarColors.map((c) {
                                    final active = col == c;
                                    return GestureDetector(
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        _avatarColorVN.value = c;
                                      },
                                      child: AnimatedScale(
                                        scale: active ? 1.12 : 1.0,
                                        duration: const Duration(milliseconds: 150),
                                        child: Container(
                                          width: 26,
                                          height: 26,
                                          decoration: BoxDecoration(
                                            color: Color(c),
                                            shape: BoxShape.circle,
                                            border: active
                                                ? Border.all(
                                                    color: Colors.white,
                                                    width: 2,
                                                  )
                                                : null,
                                          ),
                                          child: active
                                              ? const Icon(Icons.check_rounded,
                                                  size: 14, color: Colors.white)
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
                      ),
                      const SizedBox(height: 16),

                      // Full Name + Inline Error
                      AppTextField(
                        label: isBn ? 'পূর্ণ নাম' : 'Full Name',
                        controller: _nameCtrl,
                        hintText: 'e.g., Father, Rahim Uddin',
                        textInputAction: TextInputAction.next,
                      ),
                      ValueListenableBuilder<String?>(
                        valueListenable: _nameErrorVN,
                        builder: (context, err, _) {
                          if (err == null) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(left: 4, top: 6),
                            child: Text(
                              err,
                              style: const TextStyle(
                                color: AppColors.danger,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),

                      // Relation Picker
                      Text(
                        isBn ? 'সম্পর্ক' : 'Relation',
                        style: Theme.of(context)
                            .textTheme
                            .labelMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      ValueListenableBuilder<String>(
                        valueListenable: _relationVN,
                        builder: (context, selectedRel, _) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _presetRelations.map((item) {
                                  final active = selectedRel == item.$1;
                                  return PressableScale(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      _relationVN.value = item.$1;
                                    },
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 160),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 11, vertical: 8),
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
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            item.$2,
                                            size: 15,
                                            color: active
                                                ? (isDark
                                                    ? const Color(0xFF042F2E)
                                                    : Colors.white)
                                                : AppColors.primary,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            item.$1,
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
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              if (selectedRel == 'Other') ...[
                                const SizedBox(height: 10),
                                AppTextField(
                                  label: isBn ? 'অন্যান্য সম্পর্ক' : 'Custom Relation',
                                  controller: _customRelationCtrl,
                                  hintText: 'e.g., Uncle, Aunt',
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 16),

                      // Blood Group Picker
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
                        builder: (context, bg, _) {
                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _bloodGroups.map((item) {
                              final active = bg == item;
                              return PressableScale(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  _bloodGroupVN.value = item;
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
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
                      const SizedBox(height: 16),

                      // DOB Pill + Gender Toggle
                      ValueListenableBuilder<DateTime>(
                        valueListenable: _dobVN,
                        builder: (context, dob, _) {
                          final age = _calcAge(dob);
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isBn ? 'জন্মতারিখ ও বয়স' : 'Date of Birth & Age',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 6),
                              PressableScale(
                                onTap: _pickDob,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 12),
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
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '$age yrs',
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
                        builder: (context, idx, _) {
                          return SlidingSegmentedControl(
                            labels: const ['Male', 'Female', 'Other'],
                            selectedIndex: idx,
                            onChanged: (i) => _genderIdxVN.value = i,
                          );
                        },
                      ),
                      const SizedBox(height: 16),

                      // Emergency Contact Phone + Self ICE Toggle
                      AppTextField(
                        label: isBn ? 'জরুরি যোগাযোগ নম্বর (ICE)' : 'Emergency Contact (ICE)',
                        controller: _phoneCtrl,
                        hintText: '+880 1700-000000',
                        prefixIcon: Icons.phone_rounded,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                      ),
                      ValueListenableBuilder<bool>(
                        valueListenable: _useSelfIceVN,
                        builder: (context, useSelf, _) {
                          return SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: Text(
                              isBn
                                  ? 'আমার নিজের নম্বর ব্যবহার করুন'
                                  : 'Use my own number as ICE contact',
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            value: useSelf,
                            onChanged: (v) async {
                              _useSelfIceVN.value = v;
                              if (v) {
                                final profiles =
                                    await AppDatabase.instance.getProfiles();
                                if (profiles.isNotEmpty) {
                                  _phoneCtrl.text = profiles.first['emergency_contact']
                                          ?.toString() ??
                                      '';
                                }
                              }
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 6),

                      // Expandable Optional Medical Info
                      ValueListenableBuilder<bool>(
                        valueListenable: _medicalExpandedVN,
                        builder: (context, expanded, _) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _medicalExpandedVN.value = !expanded,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        isBn
                                            ? 'অ্যালার্জি ও রোগের তথ্য (ঐচ্ছিক)'
                                            : 'Add Allergies & Conditions (Optional)',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primary,
                                          fontSize: 13,
                                        ),
                                      ),
                                      Icon(
                                        expanded
                                            ? Icons.expand_less_rounded
                                            : Icons.expand_more_rounded,
                                        color: AppColors.primary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                child: !expanded
                                    ? const SizedBox.shrink()
                                    : Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const SizedBox(height: 8),
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Expanded(
                                                child: AppTextField(
                                                  label: 'Allergy',
                                                  controller: _allergyCtrl,
                                                  hintText: 'e.g., Dust, Nuts',
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              FilledButton(
                                                onPressed: () {
                                                  final t =
                                                      _allergyCtrl.text.trim();
                                                  if (t.isEmpty) return;
                                                  final next = List<String>.from(
                                                      _allergiesVN.value);
                                                  if (!next.contains(t)) {
                                                    next.add(t);
                                                  }
                                                  _allergiesVN.value = next;
                                                  _allergyCtrl.clear();
                                                },
                                                child: const Text('Add'),
                                              ),
                                            ],
                                          ),
                                          ValueListenableBuilder<List<String>>(
                                            valueListenable: _allergiesVN,
                                            builder: (context, list, _) {
                                              if (list.isEmpty) {
                                                return const SizedBox.shrink();
                                              }
                                              return Padding(
                                                padding:
                                                    const EdgeInsets.only(top: 8),
                                                child: Wrap(
                                                  spacing: 6,
                                                  children: list.map((a) {
                                                    return InputChip(
                                                      label: Text(a),
                                                      onDeleted: () {
                                                        _allergiesVN.value =
                                                            List<String>.from(list)
                                                              ..remove(a);
                                                      },
                                                    );
                                                  }).toList(),
                                                ),
                                              );
                                            },
                                          ),
                                          const SizedBox(height: 10),
                                          ValueListenableBuilder<Set<String>>(
                                            valueListenable: _conditionsVN,
                                            builder: (context, conds, _) {
                                              return Wrap(
                                                spacing: 6,
                                                runSpacing: 6,
                                                children: [
                                                  'Diabetes',
                                                  'Hypertension',
                                                  'Asthma',
                                                  'Gastritis',
                                                ].map((c) {
                                                  final active = conds.contains(c);
                                                  return FilterChip(
                                                    label: Text(c),
                                                    selected: active,
                                                    onSelected: (v) {
                                                      final next =
                                                          Set<String>.from(conds);
                                                      if (v) {
                                                        next.add(c);
                                                      } else {
                                                        next.remove(c);
                                                      }
                                                      _conditionsVN.value = next;
                                                    },
                                                  );
                                                }).toList(),
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                              ),
                            ],
                          );
                        },
                      ),

                      // Delete Member Option when editing non-self
                      if (_isEditing &&
                          (widget.existingProfile?['relation']?.toString() !=
                              'Self')) ...[
                        const SizedBox(height: 14),
                        Center(
                          child: TextButton.icon(
                            onPressed: _deleteMember,
                            icon: const Icon(Icons.delete_outline_rounded,
                                color: AppColors.danger),
                            label: Text(
                              isBn ? 'সদস্য মুছে ফেলুন' : 'Remove Member',
                              style: const TextStyle(
                                color: AppColors.danger,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // 3. Pinned Solid Bottom Action Bar
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.cardDark : AppColors.cardLight,
                    border: Border(
                      top: BorderSide(
                        color:
                            isDark ? AppColors.borderDark : AppColors.borderLight,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(isBn ? 'বাতিল' : 'Cancel'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ValueListenableBuilder<bool>(
                          valueListenable: _savingVN,
                          builder: (context, saving, _) {
                            return PressableScale(
                              onTap: saving ? null : _save,
                              child: Container(
                                height: 50,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.primaryDark
                                      : AppColors.primary,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Center(
                                  child: Text(
                                    saving
                                        ? 'Saving...'
                                        : (_isEditing
                                            ? (isBn
                                                ? 'আপডেট করুন'
                                                : 'Update Member')
                                            : (isBn
                                                ? 'সেভ করুন'
                                                : 'Save Member')),
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: isDark
                                          ? const Color(0xFF042F2E)
                                          : Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
