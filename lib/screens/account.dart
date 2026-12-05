import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../characters.dart';
import '../placement_data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'certificates.dart';
import 'community.dart';
import 'insights.dart';
import 'users.dart';
import 'practice.dart';
import 'words.dart';

/// حسابي: الملف الشخصي والصورة والتقدّم والدرجات.
/// الإعدادات صفحة مستقلة (زر الترس في الأعلى أو هنا).
class AccountScreen extends StatelessWidget {
  final VoidCallback onSettings;
  const AccountScreen({super.key, required this.onSettings});

  static const _types = {
    'email': 'رسالة عمل',
    'ielts2': 'الآيلتس · الكتابة',
    'free': 'كتابة حرة',
    'speak': 'المحادثة',
    'listen': 'الاستماع',
    'pron': 'النطق',
    'ielts_sp2': 'الآيلتس · المحادثة',
    'story': 'كتابة بعد قصة',
  };

  static const _goals = {'work': 'العمل والمراسلات', 'ielts': 'الآيلتس', 'daily': 'الحياة اليومية', 'travel': 'السفر'};

  /// يختار صورة من المعرض ويحفظها مصغّرة داخل الملف الشخصي
  static Future<void> pickPhoto(BuildContext context) async {
    final s = AppScope.read(context);
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 400, maxHeight: 400, imageQuality: 80);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      final p = (s.profile ?? Profile()).copy()..photo = base64Encode(bytes);
      s.saveProfile(p);
      if (context.mounted) snack(context, 'تم تحديث صورتك');
    } catch (_) {
      if (context.mounted) snack(context, 'تعذّر فتح الصور على هذا الجهاز');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = s.profile;
    final stats = [
      ('${s.streak}', 'يومًا متتاليًا', Icons.local_fire_department_rounded, MC.coral),
      ('${s.xp}', 'مجموع النقاط', Icons.star_rounded, MC.goldDeep),
      ('${s.words.length}', 'كلمة محفوظة', Icons.style_rounded, MC.mint),
      ('${s.doneLessons.length}', 'درس قواعد', Icons.account_tree_rounded, MC.teal),
      ('${s.doneStories.length}', 'قصة مكتملة', Icons.auto_stories_rounded, MC.violet),
      ('${s.days.length}', 'يومًا مختومًا', Icons.verified_rounded, MC.deep),
    ];
    final recent = s.history.reversed.take(12).toList();
    final name = (p?.name.trim().isNotEmpty ?? false) ? p!.name.trim() : 'متعلّم مدى';

    return PageBody(padding: const EdgeInsets.fromLTRB(18, 8, 18, 40), children: [
      // بطاقة الملف الشخصي
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(gradient: MG.ocean, borderRadius: BorderRadius.circular(30), boxShadow: MS.glow(MC.deep)),
        child: Column(children: [
          Row(children: [
            GestureDetector(
              onTap: () => pickPhoto(context),
              child: Stack(clipBehavior: Clip.none, children: [
                UserAvatar(size: 96, profile: p),
                PositionedDirectional(
                  bottom: -2,
                  end: -2,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(gradient: MG.gold, shape: BoxShape.circle, border: Border.all(color: MC.deep, width: 2)),
                    child: const Icon(Icons.photo_camera_rounded, size: 17, color: MC.night),
                  ),
                ),
              ]),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: display(22, color: Colors.white)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  Pill(p == null ? 'لم يُحدَّد المستوى' : (levelAr[p.level] ?? p.level),
                      icon: Icons.flag_rounded, bg: MC.goldLight, fg: MC.night),
                  if (p != null) Pill(_goals[p.goal] ?? p.goal, bg: Colors.white.withValues(alpha: 0.15), fg: Colors.white),
                  if (p != null && p.field.isNotEmpty)
                    Pill(p.field, bg: Colors.white.withValues(alpha: 0.15), fg: Colors.white),
                ]),
              ]),
            ),
          ]),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(child: _btn('تعديل الملف والإعدادات', Icons.tune_rounded, onSettings)),
            const SizedBox(width: 10),
            Expanded(child: _btn('اختبار المستوى', Icons.quiz_rounded, () => PracticeScreen.placement(context))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _btn(s.users.length > 1 ? 'تبديل المتعلّم (${s.users.length})' : 'أضف متعلّمًا', Icons.switch_account_rounded, () => showUsersSheet(context))),
            const SizedBox(width: 10),
            Expanded(child: _btn('شهاداتي ونتائجي', Icons.workspace_premium_rounded, () => openPage(context, 'شهاداتي ونتائجي', const CertificatesScreen()))),
          ]),
        ]),
      ),
      const SizedBox(height: 20),
      const SyncCard(),
      const SectionTitle('تقدّمي'),
      LayoutBuilder(builder: (context, c) {
        final cols = c.maxWidth > 700 ? 6 : (c.maxWidth > 420 ? 3 : 2);
        const gap = 12.0;
        final w = (c.maxWidth - (cols - 1) * gap) / cols;
        return Wrap(spacing: gap, runSpacing: gap, children: [
          for (final st in stats)
            Container(
              width: w,
              height: 118,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: MS.soft),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: st.$4.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                  child: Icon(st.$3, color: st.$4, size: 21),
                ),
                const Spacer(),
                Text(st.$1, style: display(24)),
                Text(st.$2, style: const TextStyle(color: MC.muted, fontSize: 12)),
              ]),
            ),
        ]);
      }),
      const SizedBox(height: 22),
      const SectionTitle('تقارير التطوّر'),
      const XpChart(),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (context, c) {
        final analyst = Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(gradient: MG.ocean, borderRadius: BorderRadius.circular(24)),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => openPage(context, 'المحلّل الذكي', const AnalystScreen()),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(children: [
                  const Icon(Icons.insights_rounded, color: MC.goldLight, size: 34),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Tx('نقاط ضعفي وخطتي', style: display(16, color: Colors.white)),
                      const Tx('تحليل ذكي لأدائك، وخطة تعلّم شخصية لسبعة أيام',
                          style: TextStyle(color: MC.tealText, fontSize: 12.5, height: 1.5)),
                    ]),
                  ),
                  const Icon(Icons.chevron_left_rounded, color: Colors.white),
                ]),
              ),
            ),
          ),
        );
        if (c.maxWidth >= 700) {
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Expanded(child: MistakeBreakdown()),
            const SizedBox(width: 14),
            Expanded(child: analyst),
          ]);
        }
        return Column(children: [const MistakeBreakdown(), const SizedBox(height: 14), analyst]);
      }),
      const SizedBox(height: 20),
      ImageBanner(
        image: 'art:account',
        title: 'كلماتي',
        desc: 'كل الكلمات التي حفظتها، مع مراجعة واختبار سريع.',
        cta: 'افتح كلماتي',
        height: 160,
        focus: AlignmentDirectional.centerEnd.resolve(TextDirection.rtl),
        onTap: () => openPage(context, 'كلماتي', const WordsScreen()),
      ),
      const SizedBox(height: 20),
      const SectionTitle('آخر درجاتي'),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: MS.soft),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Muted('ستظهر درجاتك هنا بعد أول تصحيح أو تقييم.'),
            ),
          for (final (k, h) in recent.indexed)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                border: k == recent.length - 1 ? null : const Border(bottom: BorderSide(color: MC.line)),
              ),
              child: Row(children: [
                const Icon(Icons.task_alt_rounded, color: MC.teal, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(_types[h['type']] ?? '${h['type']}', style: const TextStyle(fontWeight: FontWeight.w600))),
                Text('${h['d'] ?? ''}', style: const TextStyle(color: MC.muted, fontSize: 12)),
                const SizedBox(width: 12),
                Pill('${h['score'] ?? ''}', bg: MC.goldSoft, fg: MC.goldText),
              ]),
            ),
        ]),
      ),
    ]);
  }

  Widget _btn(String t, IconData i, VoidCallback onTap) => Material(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(i, color: MC.goldLight, size: 19),
              const SizedBox(width: 6),
              Flexible(
                child: Text(t,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5)),
              ),
            ]),
          ),
        ),
      );
}
