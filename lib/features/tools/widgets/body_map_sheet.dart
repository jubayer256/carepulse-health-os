import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/disclaimer_banner.dart';
import '../../../core/widgets/pressable_scale.dart';

class _BodyZoneInfo {
  final String id;
  final String labelEn;
  final String labelBn;
  final bool isBack;
  final Offset normCenter; // 0..1 relative to 220x380 canvas
  final String tipsEn;
  final String tipsBn;
  final String redFlagEn;
  final String redFlagBn;

  const _BodyZoneInfo({
    required this.id,
    required this.labelEn,
    required this.labelBn,
    required this.isBack,
    required this.normCenter,
    required this.tipsEn,
    required this.tipsBn,
    required this.redFlagEn,
    required this.redFlagBn,
  });
}

const List<_BodyZoneInfo> _kBodyZones = [
  _BodyZoneInfo(
    id: 'head',
    labelEn: 'Head',
    labelBn: 'মাথা',
    isBack: false,
    normCenter: Offset(0.50, 0.11),
    tipsEn: 'Rest in a quiet, dim room, hydrate well, and check blood pressure if recurring.',
    tipsBn: 'নিরিবিলি অন্ধকার ঘরে বিশ্রাম নিন, পর্যাপ্ত পানি পান করুন এবং প্রেশার মেপে দেখুন।',
    redFlagEn: 'Sudden thunderclap headache, fever + stiff neck, vision loss, or slurred speech.',
    redFlagBn: 'হঠাৎ তীব্র মাথাব্যথা, জ্বর ও ঘাড় শক্ত হওয়া, ঝাপসা দেখা বা কথা জড়িয়ে যাওয়া।',
  ),
  _BodyZoneInfo(
    id: 'eyes_ent',
    labelEn: 'Eyes / ENT',
    labelBn: 'চোখ / নাক-কান-গলা',
    isBack: false,
    normCenter: Offset(0.50, 0.16),
    tipsEn: 'Use 20-20-20 screen breaks, warm salt-water gargles for throat, or clean saline rinse.',
    tipsBn: 'স্ক্রিন থেকে ২০-২০-২০ বিরতি নিন, গলাব্যথায় হালকা গরম লবণ পানির কুলকুচি করুন।',
    redFlagEn: 'Sudden vision loss, severe eye pain, breathing difficulty, or high fever.',
    redFlagBn: 'হঠাৎ দৃষ্টিশক্তি কমে যাওয়া, চোখে তীব্র ব্যথা, শ্বাসকষ্ট বা অতিরিক্ত জ্বর।',
  ),
  _BodyZoneInfo(
    id: 'neck',
    labelEn: 'Neck',
    labelBn: 'ঘাড়',
    isBack: true,
    normCenter: Offset(0.50, 0.21),
    tipsEn: 'Keep screen at eye level, apply warm compress, and do gentle chin-tuck stretches.',
    tipsBn: 'স্ক্রিন চোখের সমান্তরালে রাখুন, গরম সেঁক দিন এবং আলতোভাবে ঘাড় স্ট্রেচ করুন।',
    redFlagEn: 'Neck stiffness with fever/light sensitivity, or numbness radiating down arms.',
    redFlagBn: 'জ্বরসহ ঘাড় শক্ত হয়ে যাওয়া অথবা হাতে ঝিনঝিন ও অবশ ভাব ছড়িয়ে পড়া।',
  ),
  _BodyZoneInfo(
    id: 'chest',
    labelEn: 'Chest',
    labelBn: 'বুক',
    isBack: false,
    normCenter: Offset(0.50, 0.30),
    tipsEn: 'Sit upright, avoid heavy oily meals if acid reflux, and monitor breathing calmly.',
    tipsBn: 'সোজা হয়ে বসুন, অ্যাসিডিটি হলে ভাজাপোড়া এড়িয়ে চলুন ও শ্বাস-প্রশ্বাস পর্যবেক্ষণ করুন।',
    redFlagEn: 'Squeezing chest pressure, pain to left arm/jaw, cold sweat, or shortness of breath → Call Emergency!',
    redFlagBn: 'বুকে চাপ ধরা ব্যথা, বাম হাত/চোয়ালে ব্যথা, ঠান্ডা ঘাম বা শ্বাসকষ্ট হলে জরুরি হাসপাতালে যান!',
  ),
  _BodyZoneInfo(
    id: 'upper_back',
    labelEn: 'Upper Back',
    labelBn: 'পিঠের ওপরের অংশ',
    isBack: true,
    normCenter: Offset(0.50, 0.31),
    tipsEn: 'Correct desk posture, roll shoulders gently, and apply heat pad for 15 minutes.',
    tipsBn: 'বসার ভঙ্গি ঠিক করুন, কাঁধ ঘোরানোর স্ট্রেচ করুন এবং ১৫ মিনিট গরম সেঁক দিন।',
    redFlagEn: 'Tearing back pain with chest pain, shortness of breath, or sudden weakness.',
    redFlagBn: 'বুকব্যথার সাথে পিঠে তীব্র ছিঁড়ে যাওয়ার মতো ব্যথা বা শ্বাসকষ্ট।',
  ),
  _BodyZoneInfo(
    id: 'stomach',
    labelEn: 'Stomach / Abdomen',
    labelBn: 'পেট',
    isBack: false,
    normCenter: Offset(0.50, 0.43),
    tipsEn: 'Sip warm water or ORS, eat light bland food (rice/banana), avoid spicy/fatty items.',
    tipsBn: 'অল্প করে পানি বা স্যালাইন পান করুন, হালকা খাবার খান এবং ঝাল-তেল এড়িয়ে চলুন।',
    redFlagEn: 'Severe right-lower pain, rigid board-like belly, persistent vomiting, or blood in stool/vomit.',
    redFlagBn: 'পেটের ডান নিচে তীব্র ব্যথা, পেট শক্ত হয়ে যাওয়া, অনবরত বমি বা রক্তবমি/পায়খানায় রক্ত।',
  ),
  _BodyZoneInfo(
    id: 'lower_back',
    labelEn: 'Lower Back',
    labelBn: 'কোমর',
    isBack: true,
    normCenter: Offset(0.50, 0.44),
    tipsEn: 'Avoid prolonged sitting, sleep with a pillow under knees, and walk gently.',
    tipsBn: 'টানা বসে থাকবেন না, হাঁটুর নিচে বালিশ দিয়ে ঘুমান এবং হালকা হাঁটুন।',
    redFlagEn: 'Loss of bladder/bowel control, groin numbness, or progressive leg weakness.',
    redFlagBn: 'প্রস্রাব-পায়খানার নিয়ন্ত্রণ হারানো বা পা অবশ/দুর্বল হয়ে যাওয়া।',
  ),
  _BodyZoneInfo(
    id: 'arms',
    labelEn: 'Arms / Wrists',
    labelBn: 'হাত / কবজি',
    isBack: false,
    normCenter: Offset(0.20, 0.42),
    tipsEn: 'Rest from repetitive typing/lifting, keep wrist neutral, and use ice if swollen.',
    tipsBn: 'একটানা কাজ থেকে বিরতি নিন, কবজি সোজা রাখুন এবং ফোলা থাকলে বরফ সেঁক দিন।',
    redFlagEn: 'Sudden one-sided arm weakness/droop (stroke sign) or deformity after a fall.',
    redFlagBn: 'হঠাৎ এক হাত অবশ হয়ে যাওয়া (স্ট্রোকের লক্ষণ) বা পড়ে গিয়ে হাড় বেঁকে যাওয়া।',
  ),
  _BodyZoneInfo(
    id: 'knees',
    labelEn: 'Knees / Legs',
    labelBn: 'হাঁটু / পা',
    isBack: false,
    normCenter: Offset(0.41, 0.69),
    tipsEn: 'Follow R.I.C.E. (Rest, Ice, Compression, Elevation) for mild sprains or soreness.',
    tipsBn: 'হালকা মচকানো বা ব্যথায় বিশ্রাম নিন, বরফ দিন এবং পা একটু উঁচুতে রাখুন।',
    redFlagEn: 'Inability to bear weight, one-calf hot swelling (DVT risk), or severe joint locking.',
    redFlagBn: 'পায়ে ভর দিতে না পারা বা এক পায়ের পেশি হঠাৎ ফুলে লাল ও গরম হয়ে যাওয়া।',
  ),
  _BodyZoneInfo(
    id: 'feet',
    labelEn: 'Feet / Ankles',
    labelBn: 'পায়ের পাতা / গোড়ালি',
    isBack: false,
    normCenter: Offset(0.59, 0.89),
    tipsEn: 'Wear cushioned supportive footwear, elevate feet at night, and stretch calves.',
    tipsBn: 'নরম আরামদায়ক জুতা পরুন, রাতে পা উঁচুতে রাখুন এবং পায়ের পাতা স্ট্রেচ করুন।',
    redFlagEn: 'Non-healing foot ulcer (especially in diabetes), cold/blue toes, or severe swelling.',
    redFlagBn: 'ডায়াবেটিস রোগীর পায়ে না শুকানো ঘা, আঙুল নীল/ঠান্ডা হয়ে যাওয়া বা তীব্র ফোলা।',
  ),
];

void openBodyMapSheet(BuildContext context) {
  AppSheet.show<void>(
    context,
    title: 'Interactive Body Map',
    subtitle: 'Tap any body zone to log symptoms & view red flags',
    icon: Icons.accessibility_new_rounded,
    iconColor: AppColors.primary,
    bodyBuilder: (_) => const _BodyMapSheetBody(),
  );
}

class _BodyMapSheetBody extends ConsumerStatefulWidget {
  const _BodyMapSheetBody();

  @override
  ConsumerState<_BodyMapSheetBody> createState() => _BodyMapSheetBodyState();
}

class _BodyMapSheetBodyState extends ConsumerState<_BodyMapSheetBody>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<bool> _isBackVN = ValueNotifier(false);
  final ValueNotifier<String> _selectedIdVN = ValueNotifier('head');
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _isBackVN.dispose();
    _selectedIdVN.dispose();
    super.dispose();
  }

  void _openLogModal(_BodyZoneInfo zone) {
    HapticFeedback.selectionClick();
    AppSheet.show<void>(
      context,
      title: zone.labelEn,
      subtitle: 'Log pain/symptom & check safety tips',
      icon: Icons.monitor_heart_rounded,
      iconColor: AppColors.danger,
      bodyBuilder: (_) => _LogZoneSymptomBody(zone: zone),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBn = ref.watch(appSettingsProvider).isBengali;
    final symptomsAsync = ref.watch(symptomsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const DisclaimerBanner(),
        const SizedBox(height: 12),
        // Front / Back Flip Pill
        ValueListenableBuilder<bool>(
          valueListenable: _isBackVN,
          builder: (context, isBack, _) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _FlipPill(
                  label: isBn ? 'সামনের অংশ (Front)' : 'Front View',
                  selected: !isBack,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _isBackVN.value = false;
                  },
                ),
                const SizedBox(width: 10),
                _FlipPill(
                  label: isBn ? 'পেছনের অংশ (Back)' : 'Back View',
                  selected: isBack,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _isBackVN.value = true;
                  },
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),

        // 2D Interactive Body Silhouette
        Center(
          child: ValueListenableBuilder<bool>(
            valueListenable: _isBackVN,
            builder: (context, isBack, _) {
              final visibleZones =
                  _kBodyZones.where((z) => z.isBack == isBack).toList();
              return ValueListenableBuilder<String>(
                valueListenable: _selectedIdVN,
                builder: (context, selectedId, _) {
                  return Container(
                    width: 240,
                    height: 360,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.inputFillDark
                          : const Color(0xFFF0F6F5),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: _HumanBodyPainter(
                                isDark: isDark,
                                isBack: isBack,
                              ),
                            ),
                          ),
                        ),
                        ...visibleZones.map((zone) {
                          final isSel = zone.id == selectedId;
                          return Positioned(
                            left: zone.normCenter.dx * 240 - 18,
                            top: zone.normCenter.dy * 360 - 18,
                            child: GestureDetector(
                              onTap: () {
                                _selectedIdVN.value = zone.id;
                                _openLogModal(zone);
                              },
                              child: AnimatedBuilder(
                                animation: _pulseCtrl,
                                builder: (context, _) {
                                  final glow = isSel
                                      ? 0.35 + (_pulseCtrl.value * 0.4)
                                      : 0.15;
                                  return Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: (isSel
                                              ? AppColors.danger
                                              : AppColors.primary)
                                          .withValues(alpha: glow),
                                      border: Border.all(
                                        color: isSel
                                            ? AppColors.danger
                                            : AppColors.primary,
                                        width: isSel ? 2 : 1.2,
                                      ),
                                    ),
                                    child: Center(
                                      child: Container(
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isSel
                                              ? AppColors.danger
                                              : AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 14),

        // Quick Zone Chips (accessible for 1-tap selection too)
        Text(
          isBn ? 'অংশ নির্বাচন করুন' : 'Select Anatomical Zone',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _kBodyZones.map((z) {
            return PressableScale(
              onTap: () {
                _isBackVN.value = z.isBack;
                _selectedIdVN.value = z.id;
                _openLogModal(z);
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.inputFillDark : const Color(0xFFF2F6F5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  isBn ? z.labelBn : z.labelEn,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),

        // Symptom History Timeline
        Text(
          isBn ? 'লক্ষণের ইতিহাস' : 'Symptom History Timeline',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 8),
        symptomsAsync.when(
          data: (logs) {
            if (logs.isEmpty) {
              return Text(
                isBn
                    ? 'এখনো কোনো লক্ষণ লগ করা হয়নি।'
                    : 'No body symptoms logged yet.',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                ),
              );
            }
            return Column(
              children: logs.take(10).map((s) {
                final sev = (s['severity'] as int?) ?? 3;
                final color = sev >= 7
                    ? AppColors.danger
                    : (sev >= 4 ? AppColors.warning : AppColors.success);
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.inputFillDark : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppColors.softCardShadow(isDark),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            '$sev',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: color,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${s['body_part']} • ${s['pain_type']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              '${s['symptom_name']} • ${s['recorded_at'].toString().substring(0, 10)}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded,
                            size: 18, color: AppColors.danger),
                        onPressed: () async {
                          await AppDatabase.instance
                              .deleteSymptom(s['id'] as int);
                          ref.read(dataRefreshTickProvider.notifier).state++;
                        },
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('$e'),
        ),
      ],
    );
  }
}

class _FlipPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FlipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : (isDark ? AppColors.inputFillDark : const Color(0xFFE6EEEC)),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : null,
          ),
        ),
      ),
    );
  }
}

class _HumanBodyPainter extends CustomPainter {
  final bool isDark;
  final bool isBack;

  _HumanBodyPainter({required this.isDark, required this.isBack});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fill = Paint()
      ..color = (isDark ? Colors.white : AppColors.primary)
          .withValues(alpha: isDark ? 0.12 : 0.15)
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = (isDark ? Colors.white : AppColors.primary)
          .withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Head
    final headRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.12),
      width: w * 0.20,
      height: h * 0.12,
    );
    canvas.drawOval(headRect, fill);
    canvas.drawOval(headRect, stroke);

    // Neck + Torso + Arms + Legs silhouette
    final path = Path()
      // Neck left -> Shoulder left
      ..moveTo(w * 0.44, h * 0.18)
      ..lineTo(w * 0.44, h * 0.22)
      ..quadraticBezierTo(w * 0.27, h * 0.23, w * 0.21, h * 0.28)
      // Left arm outer
      ..lineTo(w * 0.14, h * 0.49)
      ..quadraticBezierTo(w * 0.13, h * 0.52, w * 0.18, h * 0.52)
      ..lineTo(w * 0.25, h * 0.34)
      // Left torso
      ..lineTo(w * 0.32, h * 0.34)
      ..lineTo(w * 0.33, h * 0.53)
      // Left leg
      ..lineTo(w * 0.32, h * 0.88)
      ..quadraticBezierTo(w * 0.32, h * 0.93, w * 0.41, h * 0.93)
      ..lineTo(w * 0.45, h * 0.90)
      ..lineTo(w * 0.48, h * 0.56)
      ..lineTo(w * 0.52, h * 0.56)
      // Right leg
      ..lineTo(w * 0.55, h * 0.90)
      ..lineTo(w * 0.59, h * 0.93)
      ..quadraticBezierTo(w * 0.68, h * 0.93, w * 0.68, h * 0.88)
      ..lineTo(w * 0.67, h * 0.53)
      // Right torso
      ..lineTo(w * 0.68, h * 0.34)
      ..lineTo(w * 0.75, h * 0.34)
      // Right arm
      ..lineTo(w * 0.82, h * 0.52)
      ..quadraticBezierTo(w * 0.87, h * 0.52, w * 0.86, h * 0.49)
      ..lineTo(w * 0.79, h * 0.28)
      ..quadraticBezierTo(w * 0.73, h * 0.23, w * 0.56, h * 0.22)
      ..lineTo(w * 0.56, h * 0.18)
      ..close();

    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);

    // Center spine/sternum subtle line
    final centerPaint = Paint()
      ..color = (isDark ? Colors.white : AppColors.primary)
          .withValues(alpha: 0.22)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    if (isBack) {
      for (double y = 0.23; y <= 0.47; y += 0.04) {
        canvas.drawLine(
            Offset(w * 0.48, h * y), Offset(w * 0.52, h * y), centerPaint);
      }
      canvas.drawLine(
          Offset(w * 0.50, h * 0.21), Offset(w * 0.50, h * 0.50), centerPaint);
    } else {
      canvas.drawArc(
        Rect.fromCenter(
            center: Offset(w * 0.50, h * 0.31), width: w * 0.24, height: h * 0.12),
        0,
        math.pi,
        false,
        centerPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HumanBodyPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.isBack != isBack;
}

class _LogZoneSymptomBody extends ConsumerStatefulWidget {
  final _BodyZoneInfo zone;

  const _LogZoneSymptomBody({required this.zone});

  @override
  ConsumerState<_LogZoneSymptomBody> createState() => _LogZoneSymptomBodyState();
}

class _LogZoneSymptomBodyState extends ConsumerState<_LogZoneSymptomBody> {
  final ValueNotifier<double> _severityVN = ValueNotifier(4.0);
  final ValueNotifier<String> _typeVN = ValueNotifier('Dull / Ache');
  final ValueNotifier<String> _durationVN = ValueNotifier('Today');
  late final TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    _noteCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _severityVN.dispose();
    _typeVN.dispose();
    _durationVN.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isBn = ref.watch(appSettingsProvider).isBengali;
    final types = [
      'Sharp',
      'Dull / Ache',
      'Throbbing',
      'Burning',
      'Stiffness',
      'Cramp',
    ];
    final durations = ['Just started', 'Today', '2-3 days', '1+ week'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Crimson Red-Flag Warning Box
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.danger.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.warning_amber_rounded,
                  color: AppColors.danger, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isBn ? 'সতর্কতা (Red Flags)' : 'When to Seek Immediate Care',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        color: AppColors.danger,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isBn ? widget.zone.redFlagBn : widget.zone.redFlagEn,
                      style: const TextStyle(fontSize: 12, height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // General Self-Care Tips
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.tips_and_updates_rounded,
                  color: AppColors.primary, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isBn ? widget.zone.tipsBn : widget.zone.tipsEn,
                  style: const TextStyle(fontSize: 12, height: 1.35),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Severity Slider 1-10
        ValueListenableBuilder<double>(
          valueListenable: _severityVN,
          builder: (context, sev, _) {
            final col = sev >= 7
                ? AppColors.danger
                : (sev >= 4 ? AppColors.warning : AppColors.success);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isBn ? 'তীব্রতা (১-১০)' : 'Pain / Symptom Severity',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: col.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${sev.round()} / 10',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: col,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: sev,
                  min: 1,
                  max: 10,
                  divisions: 9,
                  activeColor: col,
                  onChanged: (v) => _severityVN.value = v,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 8),

        // Pain Type Chips
        Text(
          isBn ? 'ধরন' : 'Symptom Type',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<String>(
          valueListenable: _typeVN,
          builder: (context, selected, _) {
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: types.map((t) {
                final isSel = t == selected;
                return ChoiceChip(
                  label: Text(t, style: const TextStyle(fontSize: 12)),
                  selected: isSel,
                  onSelected: (_) => _typeVN.value = t,
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 12),

        // Duration Chips
        Text(
          isBn ? 'সময়কাল' : 'Duration',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<String>(
          valueListenable: _durationVN,
          builder: (context, selected, _) {
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: durations.map((d) {
                return ChoiceChip(
                  label: Text(d, style: const TextStyle(fontSize: 12)),
                  selected: d == selected,
                  onSelected: (_) => _durationVN.value = d,
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 12),

        AppTextField(
          controller: _noteCtrl,
          label: isBn ? 'নোট (ঐচ্ছিক)' : 'Optional Note',
          hintText: isBn ? 'যেমন: সকাল থেকে হালকা ব্যথা' : 'e.g. Started after lunch',
          maxLines: 2,
        ),
        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton(
            onPressed: () async {
              final profileId = ref.read(appSettingsProvider).activeProfileId;
              await AppDatabase.instance.insertSymptom({
                'profile_id': profileId,
                'symptom_name': _durationVN.value,
                'body_part': widget.zone.labelEn,
                'severity': _severityVN.value.round(),
                'pain_type': _typeVN.value,
                'recorded_at': DateTime.now().toIso8601String(),
                'note': _noteCtrl.text.trim(),
              });
              ref.read(dataRefreshTickProvider.notifier).state++;
              if (context.mounted) {
                Navigator.of(context).pop();
                AppToast.show(
                  context,
                  isBn
                      ? 'লক্ষণ সংরক্ষিত হয়েছে ✓'
                      : 'Symptom logged to history ✓',
                );
              }
            },
            child: Text(isBn ? 'সংরক্ষণ করুন' : 'Save Symptom Log'),
          ),
        ),
      ],
    );
  }
}
