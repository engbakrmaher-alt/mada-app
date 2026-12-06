import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../cloud.dart';
import 'package:flutter/material.dart';

import '../brand.dart';
import '../exporter.dart';
import '../placement_data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'exam_sim.dart';
import 'progress.dart';
import 'tests.dart';

// =====================================================================
// 🎓 شهاداتي ونتائجي:
//   • شهادات إتمام داخلية لكل اختبار تجتازه بـ ٧٠٪ فأكثر (8.7)
//   • تصدير سجل النتائج إلى PDF (8.8)
//   • مشاركة بطاقة إنجاز دون بيانات شخصية (7.9)
// =====================================================================

String testTitle(String t) {
  if (testNamesAr.containsKey(t)) return testNamesAr[t]!;
  final p = t.split('_');
  if (p.length == 2 && examNames.containsKey(p[0])) return 'محاكاة ${examNames[p[0]]} · ${examPartAr[p[1]] ?? p[1]}';
  if (t == 'level') return 'اختبار تحديد المستوى';
  return t;
}

class CertificatesScreen extends StatelessWidget {
  const CertificatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final certs = s.certs.reversed.toList();
    return PageBody(children: [
      Panel(
        gradient: MG.candy,
        child: Row(children: [
          const Icon(Icons.workspace_premium_rounded, color: MC.goldDeep, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx('شهاداتي ونتائجي', style: display(22, weight: FontWeight.w800)),
              const Tx('اجتز أي اختبار بـ ٧٠٪ فأكثر لتحصل على شهادة إتمام داخلية، وصدّر سجل نتائجك ملف PDF.',
                  style: TextStyle(color: MC.body, fontSize: 13, height: 1.5)),
            ]),
          ),
        ]),
      ),
      Wrap(spacing: 10, runSpacing: 10, children: [
        FilledButton.icon(
          onPressed: () => openPage(context, 'سجل النتائج (PDF)', const ResultsReportPage()),
          icon: const Icon(Icons.picture_as_pdf_rounded),
          label: const Tx('سجل النتائج PDF'),
        ),
        OutlinedButton.icon(
          onPressed: () => openPage(context, 'شارك إنجازك', const ShareCardPage()),
          icon: const Icon(Icons.ios_share_rounded),
          label: const Tx('بطاقة إنجاز للمشاركة'),
        ),
      ]),
      const SizedBox(height: 16),
      const SectionTitle('شهاداتي'),
      if (certs.isEmpty)
        const Panel(child: Muted('لا شهادات بعد. أنهِ الاختبار التشخيصي أو محاكاة آيلتس/توفل أو مهمة متكاملة بنتيجة ٧٠٪ فأكثر.'))
      else
        for (final c in certs)
          Panel(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              const Icon(Icons.verified_rounded, color: MC.goldDeep, size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(testTitle('${c['t']}'), style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('${c['v']}% · ${c['d']}', style: const TextStyle(color: MC.muted, fontSize: 12.5)),
                ]),
              ),
              FilledButton.tonal(
                onPressed: () => openPage(context, 'الشهادة', CertificatePage(cert: c)),
                child: const Tx('اعرض'),
              ),
            ]),
          ),
    ]);
  }
}

// ------------------------------------------------------------ الشهادة
class CertificatePage extends StatefulWidget {
  final Map cert;
  const CertificatePage({super.key, required this.cert});
  @override
  State<CertificatePage> createState() => _CertificatePageState();
}

class _CertificatePageState extends State<CertificatePage> {
  final key = GlobalKey();
  late final name = TextEditingController(text: AppScope.read(context).profile?.name ?? '');
  bool busy = false;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final c = widget.cert;
    final gold = s.isUnlocked('cert_gold');
    final frame = gold ? MC.goldDeep : MC.violet;
    final lv = levelAr['${c['level']}'] ?? '';
    return PageBody(children: [
      TextField(controller: name, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'الاسم على الشهادة')),
      const SizedBox(height: 12),
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 842),
          child: KeepColors(child: FittedBox(
            child: RepaintBoundary(
              key: key,
              child: Container(
                width: 842,
                height: 595,
                color: Colors.white,
                padding: const EdgeInsets.all(18),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: frame, width: 6),
                    borderRadius: BorderRadius.circular(8),
                    gradient: LinearGradient(colors: [Colors.white, frame.withValues(alpha: 0.06)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                  ),
                  padding: const EdgeInsets.all(10),
                  child: Container(
                    decoration: BoxDecoration(border: Border.all(color: frame.withValues(alpha: 0.5), width: 1.5)),
                    padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 26),
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: Column(children: [
                        Row(children: [
                          Text('${Brand.nameAr} · ${Brand.nameEn}', style: TextStyle(color: frame, fontWeight: FontWeight.w800, fontSize: 16)),
                          const Spacer(),
                          Icon(Icons.workspace_premium_rounded, color: gold ? MC.gold : frame, size: 44),
                        ]),
                        const SizedBox(height: 10),
                        Tx('شهادة إتمام', style: display(40, weight: FontWeight.w800, color: MC.ink)),
                        const Text('Certificate of Completion', style: TextStyle(fontSize: 16, letterSpacing: 2, color: Color(0xFF666666))),
                        const SizedBox(height: 24),
                        const Tx('تشهد «مدى» بأنّ', style: TextStyle(fontSize: 16, color: Color(0xFF555555))),
                        const SizedBox(height: 6),
                        Text(name.text.trim().isEmpty ? '..............................' : name.text.trim(),
                            style: display(32, weight: FontWeight.w800, color: frame)),
                        const SizedBox(height: 10),
                        Text(c['t'] == 'level' ? 'اجتاز اختبار تحديد المستوى، وبلغ المستوى $lv' : 'أتمّ ${testTitle('${c['t']}')} بنتيجة ${c['v']}٪${lv.isNotEmpty ? '، في المستوى $lv' : ''}',
                            textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, color: MC.ink, height: 1.6)),
                        const Spacer(),
                        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('التاريخ: ${c['d']}', style: const TextStyle(fontSize: 13, color: Color(0xFF555555))),
                            Text('الرقم: ${c['id']}', style: const TextStyle(fontSize: 12, color: Color(0xFF777777))),
                          ]),
                          const Spacer(),
                          const Tx('شهادة داخلية من تطبيق تعليمي، وليست شهادة رسمية معتمدة.',
                              style: TextStyle(fontSize: 11, color: Color(0xFF888888))),
                        ]),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          )),
        ),
      ),
      const SizedBox(height: 14),
      Wrap(spacing: 10, runSpacing: 10, children: [
        FilledButton.icon(
          onPressed: busy
              ? null
              : () async {
                  setState(() => busy = true);
                  await exportPng(context, key, 'mada_certificate_${c['id']}');
                  if (mounted) setState(() => busy = false);
                },
          icon: const Icon(Icons.image_rounded),
          label: const Tx('حفظ صورة'),
        ),
        OutlinedButton.icon(
          onPressed: busy
              ? null
              : () async {
                  setState(() => busy = true);
                  await exportPdf(context, [key], 'mada_certificate_${c['id']}', landscape: true);
                  if (mounted) setState(() => busy = false);
                },
          icon: const Icon(Icons.picture_as_pdf_rounded),
          label: const Tx('حفظ PDF'),
        ),
        OutlinedButton.icon(
          onPressed: busy ? null : () => issueVerifiable(context, name.text.trim(), testTitle('${c['t']}'), '${c['level'] ?? ''}', (c['v'] as num?)?.toInt() ?? 0),
          icon: const Icon(Icons.qr_code_2_rounded),
          label: const Tx('رابط تحقق (QR)'),
        ),
      ]),
      if (!gold) const Padding(padding: EdgeInsets.only(top: 10), child: Muted('💡 الإطار الذهبي مكافأة تُفتح عند ١٠٠٠ نقطة.', size: 12.5)),
    ]);
  }
}

// ------------------------------------------------------------ سجل النتائج PDF
class ResultsReportPage extends StatefulWidget {
  const ResultsReportPage({super.key});
  @override
  State<ResultsReportPage> createState() => _ResultsReportPageState();
}

class _ResultsReportPageState extends State<ResultsReportPage> {
  bool busy = false;
  late final List<GlobalKey> keys;
  late final List<List<Map<String, dynamic>>> testPages;

  @override
  void initState() {
    super.initState();
    final s = AppScope.read(context);
    final all = s.tests.reversed.toList();
    // الصفحة الأولى تتسع لنحو ١٢ اختبارًا، والصفحات التالية لنحو ٢٦
    testPages = [];
    var i = 0;
    var cap = 12;
    while (i < all.length || testPages.isEmpty) {
      testPages.add(all.sublist(i.clamp(0, all.length).toInt(), (i + cap).clamp(0, all.length).toInt()));
      i += cap;
      cap = 26;
      if (testPages.length >= 6) break;
    }
    keys = List.generate(testPages.length, (_) => GlobalKey());
  }

  Widget _row(Map t) => Container(
        padding: const EdgeInsets.symmetric(vertical: 5),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0x22000000)))),
        child: Row(children: [
          SizedBox(width: 90, child: Text('${t['d']}', style: const TextStyle(fontSize: 11.5, color: Colors.black))),
          Expanded(child: Text(testTitle('${t['t']}'), style: const TextStyle(fontSize: 12, color: Colors.black))),
          SizedBox(width: 50, child: Text('${t['v']}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.black))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = s.profile;
    return PageBody(children: [
      Row(children: [
        const Expanded(child: Muted('معاينة الملف. الصفحات تُحفظ كما تراها.', size: 13)),
        FilledButton.icon(
          onPressed: busy
              ? null
              : () async {
                  setState(() => busy = true);
                  await exportPdf(context, keys, 'mada_results_${dayKey()}');
                  if (mounted) setState(() => busy = false);
                },
          icon: busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.picture_as_pdf_rounded),
          label: const Tx('حفظ PDF'),
        ),
      ]),
      const SizedBox(height: 12),
      for (final (i, page) in testPages.indexed)
        A4Page(
          boundary: keys[i],
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (i == 0) ...[
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Tx('سجل النتائج', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.black)),
                    Text('${(p?.name.trim().isNotEmpty ?? false) ? p!.name : 'متعلّم مدى'} · ${levelAr[p?.level ?? ''] ?? ''} · ${dayKey()}',
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF555555))),
                  ]),
                ),
                Text('${Brand.nameAr} · ${Brand.nameEn}', style: const TextStyle(color: MC.violet, fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 14),
              Row(children: [
                for (final st in [
                  ('${s.xp}', 'نقطة'),
                  ('${s.streak}', 'يوم متتالٍ'),
                  ('${s.words.length}', 'كلمة'),
                  ('${s.tests.length}', 'اختبار'),
                  ('${s.certs.length}', 'شهادة'),
                ])
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(color: const Color(0xFFF4F1FA), borderRadius: BorderRadius.circular(8)),
                      child: Column(children: [
                        Text(st.$1, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.black)),
                        Text(st.$2, style: const TextStyle(fontSize: 11, color: Color(0xFF555555))),
                      ]),
                    ),
                  ),
              ]),
              const SizedBox(height: 14),
              const Tx('مستوى المهارات', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.black)),
              const SizedBox(height: 6),
              for (final k in AppState.skills)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(children: [
                    SizedBox(width: 80, child: Text(AppState.skillAr[k]!, style: const TextStyle(fontSize: 12, color: Colors.black))),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: ((s.skillLevel(k) ?? 0) / 100).clamp(0, 1).toDouble(),
                          minHeight: 9,
                          backgroundColor: const Color(0xFFE8E4F0),
                          valueColor: const AlwaysStoppedAnimation(MC.violet),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 46,
                      child: Text(s.skillLevel(k) == null ? '—' : '${s.skillLevel(k)!.round()}%',
                          textAlign: TextAlign.end, style: const TextStyle(fontSize: 12, color: Colors.black)),
                    ),
                  ]),
                ),
              const SizedBox(height: 12),
              const Tx('الاختبارات', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.black)),
            ],
            if (page.isEmpty) const Tx('لا اختبارات مسجّلة بعد.', style: TextStyle(color: Colors.black54)),
            for (final t in page) _row(t),
            const Spacer(),
            Text('صفحة ${i + 1} من ${testPages.length} · تقرير داخلي من تطبيق «مدى»', textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: Colors.black45)),
          ]),
        ),
    ]);
  }
}

// ------------------------------------------------------------ بطاقة إنجاز للمشاركة
class ShareCardPage extends StatefulWidget {
  final String? badge;
  const ShareCardPage({super.key, this.badge});
  @override
  State<ShareCardPage> createState() => _ShareCardPageState();
}

class _ShareCardPageState extends State<ShareCardPage> {
  final key = GlobalKey();
  bool showName = false, busy = false;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final badge = widget.badge ?? (s.achievements.isEmpty ? null : '${s.achievements.last['id']}');
    final name = s.profile?.name.trim() ?? '';
    return PageBody(children: [
      const Panel(
        color: MC.tealSoft,
        child: Tx('🔒 البطاقة لا تحتوي صورتك ولا بريدك ولا أي بيانات شخصية. الاسم لا يظهر إلا إذا فعّلته.', style: TextStyle(height: 1.6)),
      ),
      SwitchListTile(
        value: showName,
        onChanged: name.isEmpty ? null : (v) => setState(() => showName = v),
        title: const Tx('أظهر اسمي الأول'),
        subtitle: Text(name.isEmpty ? 'لم تكتب اسمًا في ملفك' : 'اختياري', style: const TextStyle(fontSize: 12)),
      ),
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: KeepColors(child: FittedBox(
            child: RepaintBoundary(
              key: key,
              child: Container(
                width: 420,
                height: 420,
                decoration: const BoxDecoration(gradient: MG.candy),
                padding: const EdgeInsets.all(26),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Column(children: [
                    Row(children: [
                      Text('${Brand.nameAr} · ${Brand.nameEn}', style: const TextStyle(fontWeight: FontWeight.w800, color: MC.plum)),
                      const Spacer(),
                      const Icon(Icons.auto_awesome_rounded, color: MC.goldDeep),
                    ]),
                    const Spacer(),
                    Icon(Icons.military_tech_rounded, size: 90, color: badge == null ? MC.goldDeep : badgeColor(badge)),
                    Text(badge == null ? 'أتعلّم الإنجليزية كل يوم' : badgeName(badge),
                        textAlign: TextAlign.center, style: display(26, weight: FontWeight.w800, color: MC.ink)),
                    if (showName && name.isNotEmpty) Text('— ${name.split(' ').first}', style: const TextStyle(fontSize: 16, color: MC.body)),
                    const Spacer(),
                    Row(children: [
                      for (final st in [('${s.streak}', 'يومًا متتاليًا 🔥'), ('${s.xp}', 'نقطة ⭐'), (levelAr[s.profile?.level ?? ''] ?? '—', 'مستواي')])
                        Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(16)),
                            child: Column(children: [
                              Text(st.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: display(18, weight: FontWeight.w800)),
                              Text(st.$2, style: const TextStyle(fontSize: 11.5, color: MC.body)),
                            ]),
                          ),
                        ),
                    ]),
                  ]),
                ),
              ),
            ),
          )),
        ),
      ),
      const SizedBox(height: 14),
      GradientButton(
        label: 'حفظ أو مشاركة الصورة',
        icon: Icons.ios_share_rounded,
        busy: busy,
        onPressed: () async {
          setState(() => busy = true);
          await exportPng(context, key, 'mada_achievement_${dayKey()}');
          if (mounted) setState(() => busy = false);
        },
      ),
      if (s.achievements.length > 1) ...[
        const SectionTitle('اختر شارة أخرى'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final a in s.achievements.reversed.take(12))
            ActionChip(
              avatar: Icon(Icons.military_tech_rounded, color: badgeColor('${a['id']}'), size: 18),
              label: Text(badgeName('${a['id']}')),
              onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(
                builder: (_) => Scaffold(
                  backgroundColor: MC.bg,
                  appBar: AppBar(title: Tx('شارك إنجازك', style: display(18)), backgroundColor: Colors.white, foregroundColor: MC.ink),
                  body: ShareCardPage(badge: '${a['id']}'),
                ),
              )),
            ),
        ]),
      ],
    ]);
  }
}


// ------------------------------------------------------------ شهادة قابلة للتحقق
const verifyBase = 'https://engbakrmaher-alt.github.io/mada-app/verify.html?id=';

/// يصدر رقمًا عامًا للشهادة ويعرض رابط التحقق ورمز QR
Future<void> issueVerifiable(BuildContext context, String name, String title, String level, int score) async {
  if (!Cloud.signedIn) {
    snack(context, 'سجّل الدخول من «الإعدادات ← حسابي» أولًا لإصدار شهادة قابلة للتحقق.');
    return;
  }
  if (name.isEmpty) {
    snack(context, 'اكتب اسمك على الشهادة أولًا.');
    return;
  }
  const abc = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final r = math.Random.secure();
  final id = List.generate(8, (_) => abc[r.nextInt(abc.length)]).join();
  try {
    await Cloud.db.from('public_certs').insert({'id': id, 'name': name, 'title': title, 'level': level.toUpperCase(), 'score': score});
  } catch (e) {
    if (context.mounted) snack(context, Cloud.err(e));
    return;
  }
  if (!context.mounted) return;
  final link = '$verifyBase$id';
  await showDialog(
    context: context,
    builder: (d) => AlertDialog(
      title: const Tx('شهادة قابلة للتحقق'),
      content: SizedBox(
        width: 320,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          QrImageView(data: link, size: 200, backgroundColor: Colors.white),
          const SizedBox(height: 8),
          Text('${tr('رقم الشهادة')}: $id', style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          SelectableText(link, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 12, color: MC.muted)),
          const SizedBox(height: 6),
          const Tx('أي شخص يمسح الرمز أو يفتح الرابط يرى أن الشهادة صادرة من «مدى» باسمك.', style: TextStyle(fontSize: 12.5, color: MC.muted)),
        ]),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: link));
            if (d.mounted) snack(d, 'نُسخ الرابط ✓');
          },
          child: const Tx('انسخ الرابط'),
        ),
        FilledButton(onPressed: () => Navigator.pop(d), child: const Tx('تم')),
      ],
    ),
  );
}
