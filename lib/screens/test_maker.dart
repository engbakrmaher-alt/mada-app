import 'dart:convert';

import 'package:flutter/material.dart';

import '../ai.dart';
import '../exporter.dart';
import '../placement_data.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'studio.dart';

// =====================================================================
// 🧑‍🏫 مولّد الاختبارات للمعلّم ووليّ الأمر (8.6)
// اكتب موضوعًا أو الصق نصًا، فيُنشئ اختبارًا جاهزًا للطباعة بملف PDF
// مع ورقة الإجابات، أو يحلّه المتعلّم على الجهاز مباشرة.
// =====================================================================

const _kinds = {'mcq': 'اختيار من متعدد', 'tf': 'صح أو خطأ', 'gap': 'املأ الفراغ'};

class TestMakerScreen extends StatefulWidget {
  const TestMakerScreen({super.key});
  @override
  State<TestMakerScreen> createState() => _TestMakerScreenState();
}

class _TestMakerScreenState extends State<TestMakerScreen> {
  final topic = TextEditingController();
  final source = TextEditingController();
  final school = TextEditingController();
  late String level = AppScope.read(context).profile?.level ?? 'b1';
  late bool kid = AppScope.read(context).isKid;
  int n = 10;
  final kinds = {'mcq', 'gap'};
  bool busy = false, solving = false;
  String err = '';
  Map? test;

  @override
  void initState() {
    super.initState();
    final s = AppScope.read(context);
    final last = s.cache['maker_last'];
    if (last != null) {
      try {
        test = jsonDecode(last) as Map;
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    topic.dispose();
    source.dispose();
    school.dispose();
    super.dispose();
  }

  List<Map> get items => ((test?['items'] as List?) ?? []).whereType<Map>().toList();

  Future<void> make() async {
    final s = AppScope.read(context);
    if (topic.text.trim().isEmpty && source.text.trim().isEmpty) {
      setState(() => err = 'اكتب موضوعًا أو الصق نصًا.');
      return;
    }
    setState(() {
      busy = true;
      err = '';
      solving = false;
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.testMaker(
        topic.text,
        source.text,
        level,
        n,
        kinds.map((k) => {'mcq': 'multiple choice', 'tf': 'true/false', 'gap': 'gap-fill'}[k]).join(', '),
        kid,
      ));
      if (r is! Map || r['items'] is! List) throw AiError('لم يصل الاختبار. حاول مرة أخرى.');
      s.putCache('maker_last', jsonEncode(r));
      setState(() => test = r);
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Panel(
          gradient: MG.candy,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tx('مولّد الاختبارات', style: display(22, weight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Tx('للمعلّم ووليّ الأمر: اختبار جاهز للطباعة مع ورقة الإجابات، أو يحلّه المتعلّم هنا مباشرة.',
                style: TextStyle(color: MC.body, height: 1.6, fontSize: 13.5)),
          ]),
        ),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(controller: topic, decoration: const InputDecoration(labelText: 'الموضوع', hintText: 'مثل: الماضي البسيط، الحيوانات، حروف الجر')),
            const SizedBox(height: 10),
            Directionality(
              textDirection: TextDirection.ltr,
              child: TextField(
                controller: source,
                minLines: 2,
                maxLines: 6,
                decoration: const InputDecoration(labelText: 'أو الصق نصًا من الدرس (اختياري)'),
              ),
            ),
            const SizedBox(height: 12),
            const Tx('المستوى', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final l in const ['pa1', 'a1', 'a2', 'b1', 'b2', 'c1', 'c2'])
                ChoiceChip(label: Text(levelAr[l] ?? l), selected: level == l, onSelected: (_) => setState(() => level = l)),
            ]),
            const SizedBox(height: 12),
            const Tx('أنواع الأسئلة', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final k in _kinds.entries)
                FilterChip(
                  label: Text(k.value),
                  selected: kinds.contains(k.key),
                  onSelected: (v) => setState(() {
                    if (v) {
                      kinds.add(k.key);
                    } else if (kinds.length > 1) {
                      kinds.remove(k.key);
                    }
                  }),
                ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              const Tx('عدد الأسئلة', style: TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              for (final x in const [5, 10, 15, 20])
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 6),
                  child: ChoiceChip(label: Text('$x'), selected: n == x, onSelected: (_) => setState(() => n = x)),
                ),
            ]),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: kid,
              onChanged: (v) => setState(() => kid = v),
              title: const Tx('اختبار للصغار'),
              subtitle: const Tx('جمل قصيرة ومواضيع آمنة مناسبة للأطفال', style: TextStyle(fontSize: 12)),
            ),
            TextField(controller: school, decoration: const InputDecoration(labelText: 'اسم المدرسة أو الصف على الورقة (اختياري)')),
            const SizedBox(height: 12),
            GradientButton(label: 'أنشئ الاختبار', icon: Icons.auto_awesome_rounded, busy: busy, onPressed: make),
            ErrorText(err),
          ]),
        ),
        if (test != null) ...[
          const SectionTitle('الاختبار'),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Directionality(textDirection: TextDirection.ltr, child: Text('${test!['title'] ?? ''}', style: enText(18, weight: FontWeight.w800))),
              Text('${test!['title_ar'] ?? ''} · ${items.length} سؤالًا', style: const TextStyle(color: MC.muted)),
              const SizedBox(height: 12),
              Wrap(spacing: 10, runSpacing: 10, children: [
                FilledButton.icon(
                  onPressed: () => openPage(context, 'طباعة الاختبار', PrintTestPage(test: test!, school: school.text.trim())),
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                  label: const Tx('ورقة للطباعة (PDF)'),
                ),
                OutlinedButton.icon(
                  onPressed: () => setState(() => solving = !solving),
                  icon: const Icon(Icons.play_circle_rounded),
                  label: Text(solving ? 'إخفاء' : 'حلّه هنا'),
                ),
              ]),
            ]),
          ),
          if (solving)
            McqList(
              key: ValueKey(test.hashCode),
              items: items,
              skill: 'grammar',
              onDone: (sc, t) {
                AppScope.read(context).addTest('maker', sc / t * 100);
                snack(context, 'نتيجتك: $sc من $t');
              },
            ),
        ],
      ]);
}

/// صفحات الاختبار بمقاس A4 مع ورقة الإجابات، وتصديرها PDF
class PrintTestPage extends StatefulWidget {
  final Map test;
  final String school;
  const PrintTestPage({super.key, required this.test, this.school = ''});
  @override
  State<PrintTestPage> createState() => _PrintTestPageState();
}

class _PrintTestPageState extends State<PrintTestPage> {
  bool busy = false;
  late final List<Map> items = ((widget.test['items'] as List?) ?? []).whereType<Map>().toList();
  late final List<List<int>> chunks = _chunk();
  late final keys = List.generate(chunks.length + 1, (_) => GlobalKey());

  /// توزيع الأسئلة على الصفحات حسب طولها التقريبي
  List<List<int>> _chunk() {
    final out = <List<int>>[];
    var cur = <int>[];
    var h = 170.0; // مساحة الرأس في الصفحة الأولى
    for (var i = 0; i < items.length; i++) {
      final opts = ((items[i]['options'] as List?) ?? []).length;
      final q = '${items[i]['q'] ?? ''}'.length;
      final need = 34 + (q / 70).ceil() * 18 + (opts > 2 ? 2 : 1) * 22.0;
      if (h + need > 760 && cur.isNotEmpty) {
        out.add(cur);
        cur = [];
        h = 20;
      }
      cur.add(i);
      h += need;
    }
    if (cur.isNotEmpty) out.add(cur);
    return out;
  }

  Future<void> export() async {
    setState(() => busy = true);
    await exportPdf(context, keys, 'mada_test_${dayKey()}');
    if (mounted) setState(() => busy = false);
  }

  Widget _header() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (widget.school.isNotEmpty) Text(widget.school, style: const TextStyle(fontSize: 12, color: Color(0xFF555555))),
              Text('${widget.test['title_ar'] ?? ''}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.black)),
              Directionality(textDirection: TextDirection.ltr, child: Text('${widget.test['title'] ?? ''}', style: const TextStyle(fontSize: 14, color: Colors.black))),
            ]),
          ),
          const Tx('مدى · Mada', style: TextStyle(fontSize: 11, color: Color(0xFF888888))),
        ]),
        const SizedBox(height: 10),
        const Row(children: [
          Expanded(child: Tx('الاسم: ............................................', style: TextStyle(fontSize: 12, color: Colors.black))),
          Tx('التاريخ: ................   الدرجة: ......', style: TextStyle(fontSize: 12, color: Colors.black)),
        ]),
        const SizedBox(height: 8),
        if ('${widget.test['instructions_ar'] ?? ''}'.isNotEmpty)
          Text('${widget.test['instructions_ar']}', style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.black)),
        const Divider(color: Colors.black26, height: 20),
      ]);

  Widget _q(int i) {
    final m = items[i];
    final opts = ((m['options'] as List?) ?? []).map((e) => '$e').toList();
    const letters = ['a', 'b', 'c', 'd', 'e'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${i + 1}. ${m['q'] ?? ''}', style: const TextStyle(fontSize: 13.5, color: Colors.black, height: 1.35)),
          const SizedBox(height: 4),
          Wrap(spacing: 18, runSpacing: 4, children: [
            for (var k = 0; k < opts.length && k < letters.length; k++)
              Text('${letters[k]}) ${opts[k]}', style: const TextStyle(fontSize: 13, color: Colors.black)),
          ]),
        ]),
      ),
    );
  }

  Widget _key() {
    const letters = ['a', 'b', 'c', 'd', 'e'];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Tx('ورقة الإجابات (للمعلّم)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.black)),
      const Divider(color: Colors.black26, height: 18),
      for (var i = 0; i < items.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Builder(builder: (_) {
            final a = int.tryParse('${items[i]['answer']}') ?? 0;
            final why = ((items[i]['why'] as List?) ?? []);
            return Text.rich(
              TextSpan(children: [
                TextSpan(text: '${i + 1}) ${a < letters.length ? letters[a] : '?'}   ', style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.black)),
                TextSpan(text: a < why.length ? '${why[a]}' : '', style: const TextStyle(color: Color(0xFF444444))),
              ]),
              style: const TextStyle(fontSize: 11.5, height: 1.4),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            );
          }),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Row(children: [
          Expanded(child: Text('${chunks.length + 1} صفحات · آخرها ورقة الإجابات', style: const TextStyle(color: MC.muted))),
          FilledButton.icon(
            onPressed: busy ? null : export,
            icon: busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.picture_as_pdf_rounded),
            label: const Tx('حفظ PDF'),
          ),
        ]),
        const SizedBox(height: 12),
        for (final (p, ch) in chunks.indexed)
          A4Page(
            boundary: keys[p],
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (p == 0) _header(),
              for (final i in ch) _q(i),
              const Spacer(),
              Align(alignment: Alignment.center, child: Text('${p + 1}', style: const TextStyle(fontSize: 11, color: Colors.black54))),
            ]),
          ),
        A4Page(boundary: keys.last, child: _key()),
      ]);
}
