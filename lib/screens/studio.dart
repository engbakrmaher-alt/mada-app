import 'package:flutter/material.dart';

import '../ai.dart';
import '../characters.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import 'notes.dart';

// =====================================================================
// 🧪 مختبر سُهيل: خمس أدوات يصنعها الذكاء الاصطناعي على مقاس المتعلّم
//   ١. نصّك إلى تمرين   ٢. درس في أي موضوع   ٣. درس سريع (٥ دقائق)
//   ٤. التلخيص (قراءة أو استماع)   ٥. إعادة الصياغة
// كل سؤال اختيار من متعدد يشرح سبب صحة الإجابة وسبب خطأ كل خيار آخر.
// =====================================================================

class StudioScreen extends StatefulWidget {
  /// الأداة التي تُفتح أولًا: text | lesson | quick | summary | paraphrase
  final String start;
  const StudioScreen({super.key, this.start = 'text'});
  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  late String mode = widget.start;

  static const tools = [
    ('text', 'نصّك إلى تمرين', Icons.content_paste_go_rounded, Color(0xFFFF5FA8)),
    ('lesson', 'درس في أي موضوع', Icons.auto_stories_rounded, Color(0xFF9A6BFF)),
    ('quick', 'درس سريع', Icons.bolt_rounded, Color(0xFFF29B2E)),
    ('summary', 'التلخيص', Icons.short_text_rounded, Color(0xFF2E9BEA)),
    ('paraphrase', 'إعادة الصياغة', Icons.swap_horiz_rounded, Color(0xFF16A37F)),
    ('family', 'عائلة الكلمة', Icons.account_tree_rounded, Color(0xFFE0245E)),
    ('confusing', 'كلمات متشابهة', Icons.compare_arrows_rounded, Color(0xFF6A4BC4)),
    ('idioms', 'تعبيرات في حوار', Icons.forum_rounded, Color(0xFFF2A516)),
    ('dialogues', 'حوارات العمل', Icons.business_center_rounded, Color(0xFF2E9BEA)),
  ];

  @override
  Widget build(BuildContext context) {
    final body = switch (mode) {
      'lesson' => const _LessonTool(key: ValueKey('lesson')),
      'quick' => const _LessonTool(key: ValueKey('quick'), quick: true),
      'summary' => const _SummaryTool(),
      'paraphrase' => const _ParaphraseTool(),
      'family' => const _AskTool(key: ValueKey('family'), kind: 'family'),
      'confusing' => const _AskTool(key: ValueKey('confusing'), kind: 'confusing'),
      'idioms' => const _AskTool(key: ValueKey('idioms'), kind: 'idioms'),
      'dialogues' => const _AskTool(key: ValueKey('dialogues'), kind: 'dialogues'),
      _ => const _TextTool(),
    };
    return PageBody(children: [
      Panel(
        gradient: MG.candy,
        child: Row(children: [
          const Sohail(size: 74, talking: false),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx('مختبر سُهيل', style: display(24, weight: FontWeight.w800)),
              const Tx('أدوات تصنع لك تمارين ودروسًا على مقاسك، وتشرح كل إجابة.',
                  style: TextStyle(color: MC.body, fontSize: 13.5)),
            ]),
          ),
        ]),
      ),
      SizedBox(
        height: 46,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final t in tools)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                selected: mode == t.$1,
                onSelected: (_) => setState(() => mode = t.$1),
                avatar: Icon(t.$3, size: 18, color: mode == t.$1 ? Colors.white : t.$4),
                label: Text(t.$2),
                labelStyle: TextStyle(color: mode == t.$1 ? Colors.white : MC.ink, fontWeight: FontWeight.w700),
                selectedColor: t.$4,
                backgroundColor: Colors.white,
                showCheckmark: false,
                shape: const StadiumBorder(side: BorderSide(color: MC.line)),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      body,
    ]);
  }
}

// =====================================================================
// أسئلة الاختيار من متعدد مع شرح كل خيار (تُستخدم في المختبر وغيره)
// =====================================================================
class McqList extends StatefulWidget {
  final List<Map> items;
  final String mistakeType;
  final String skill; // المهارة التي تُسجَّل درجتها عند الانتهاء
  final bool locked; // يُقفل الأسئلة (عند انتهاء وقت الاختبار)
  final void Function(int score, int total)? onDone;
  final void Function(int answered, int score)? onAnswer;
  const McqList({
    super.key,
    required this.items,
    this.mistakeType = 'grammar',
    this.skill = 'grammar',
    this.locked = false,
    this.onDone,
    this.onAnswer,
  });
  @override
  State<McqList> createState() => _McqListState();
}

class _McqListState extends State<McqList> {
  late final picked = List<int?>.filled(widget.items.length, null);
  bool reported = false;

  int get score {
    var n = 0;
    for (var i = 0; i < widget.items.length; i++) {
      if (picked[i] != null && picked[i] == _answer(widget.items[i])) n++;
    }
    return n;
  }

  int _answer(Map m) => (int.tryParse('${m['answer']}') ?? 0);

  void _pick(int i, int k) {
    if (picked[i] != null || widget.locked) return;
    final m = widget.items[i];
    final opts = ((m['options'] as List?) ?? []).map((e) => '$e').toList();
    final ok = k == _answer(m);
    setState(() => picked[i] = k);
    final s = AppScope.read(context);
    if (!ok) {
      final why = ((m['why'] as List?) ?? []);
      final q = '${m['q']}';
      String fill(int j) => j < opts.length ? q.replaceAll('____', opts[j]).replaceAll('___', opts[j]) : q;
      s.addMistake(widget.mistakeType, fill(k), fill(_answer(m)), k < why.length ? '${why[k]}' : '');
    }
    widget.onAnswer?.call(picked.where((p) => p != null).length, score);
    if (!reported && picked.every((p) => p != null)) {
      reported = true;
      s.addXp(score * 3);
      s.logSkill(widget.skill, score / widget.items.length * 100, 'mcq');
      s.track('lesson');
      widget.onDone?.call(score, widget.items.length);
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = picked.every((p) => p != null);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < widget.items.length; i++) _question(i),
      if (done)
        Panel(
          gradient: MG.candy,
          child: Row(children: [
            ScoreRing('$score/${widget.items.length}', score / (widget.items.isEmpty ? 1 : widget.items.length)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                score == widget.items.length
                    ? 'ممتاز! أجبت عن كل الأسئلة إجابة صحيحة.'
                    : 'أحسنت. راجع شرح الأسئلة التي أخطأت فيها، فقد حُفظت في سجل أخطائك للمراجعة.',
                style: const TextStyle(color: MC.ink, fontWeight: FontWeight.w600),
              ),
            ),
          ]),
        ),
    ]);
  }

  Widget _question(int i) {
    final m = widget.items[i];
    final opts = ((m['options'] as List?) ?? []).map((e) => '$e').toList();
    final why = ((m['why'] as List?) ?? []).map((e) => '$e').toList();
    final ans = _answer(m);
    final p = picked[i];
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Pill('سؤال ${i + 1}', bg: MC.tealSoft, fg: MC.teal),
          const Spacer(),
          SpeakButton('${m['q']}'.replaceAll('____', 'blank').replaceAll('___', 'blank')),
        ]),
        const SizedBox(height: 8),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text('${m['q']}', style: enText(17, weight: FontWeight.w600)),
        ),
        const SizedBox(height: 10),
        for (var k = 0; k < opts.length; k++) ...[
          _option(i, k, opts[k], ans, p),
          if (p != null && k < why.length && why[k].trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(k == ans ? Icons.check_circle_rounded : Icons.cancel_rounded,
                    size: 16, color: k == ans ? MC.ok : MC.bad.withValues(alpha: 0.7)),
                const SizedBox(width: 6),
                Expanded(child: Text(why[k], style: const TextStyle(fontSize: 13, color: MC.body, height: 1.5))),
              ]),
            ),
        ],
      ]),
    );
  }

  Widget _option(int i, int k, String text, int ans, int? p) {
    Color bg = MC.bg, border = MC.line, fg = MC.ink;
    if (p != null) {
      if (k == ans) {
        bg = MC.mintSoft;
        border = MC.mint;
      } else if (k == p) {
        bg = MC.coralSoft;
        border = MC.coral;
      } else {
        fg = MC.muted;
      }
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: border, width: 1.4)),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: p == null ? () => _pick(i, k) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(text, style: enText(15.5, color: fg, weight: FontWeight.w600)),
            ),
          ),
        ),
      ),
    );
  }
}

/// زر توليد بحالة تحميل وخطأ
class _Gen extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool busy;
  final String err;
  final VoidCallback? onTap;
  const _Gen({required this.label, required this.icon, required this.busy, required this.err, required this.onTap});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        GradientButton(label: label, icon: icon, busy: busy, onPressed: onTap),
        ErrorText(err),
      ]);
}

List<Map> _items(dynamic r) => ((r is Map ? r['items'] : null) as List? ?? [])
    .whereType<Map>()
    .where((m) => m['options'] is List && (m['options'] as List).length >= 2)
    .toList();

// =====================================================================
// ١. نصّك إلى تمرين
// =====================================================================
class _TextTool extends StatefulWidget {
  const _TextTool();
  @override
  State<_TextTool> createState() => _TextToolState();
}

class _TextToolState extends State<_TextTool> {
  final c = TextEditingController();
  bool busy = false;
  String err = '';
  Map? data;

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Future<void> go() async {
    final t = c.text.trim();
    if (t.length < 20) {
      setState(() => err = 'الصق نصًّا أطول قليلًا (جملتين على الأقل).');
      return;
    }
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
      data = null;
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.textToExercise(s.profile ?? Profile(), t.length > 4000 ? t.substring(0, 4000) : t));
      if (_items(r).isEmpty) throw AiError('لم يصل تمرين صالح. حاول مرة أخرى.');
      setState(() => data = r as Map);
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = ((data?['words'] as List?) ?? []).whereType<Map>().toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const H2('الصق أي نص، وسأصنع منه تمرينًا'),
          const Muted('رسالة بريد، فقرة من كتاب أو مقال، كلمات أغنية كتبتها، أو نص عربي تريد تمارين إنجليزية عنه.', size: 13),
          const SizedBox(height: 10),
          TextField(
            controller: c,
            minLines: 5,
            maxLines: 12,
            decoration: const InputDecoration(hintText: 'الصق النص هنا…'),
          ),
          const SizedBox(height: 12),
          _Gen(label: 'اصنع التمرين', icon: Icons.auto_awesome_rounded, busy: busy, err: err, onTap: go),
        ]),
      ),
      if (data != null) ...[
        Text('${data!['title'] ?? 'تمرين من نصّك'}', style: display(20, weight: FontWeight.w800)),
        const SizedBox(height: 8),
        if (words.isNotEmpty)
          Panel(
            color: MC.peachSoft,
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final w in words)
                ActionChip(
                  backgroundColor: Colors.white,
                  avatar: const Icon(Icons.volume_up_rounded, size: 16, color: MC.peach),
                  label: Text('${w['en']} · ${w['ar']}'),
                  onPressed: () => Voice.I.say('${w['en']}'),
                ),
            ]),
          ),
        McqList(key: ValueKey(data.hashCode), items: _items(data)),
      ],
    ]);
  }
}

// =====================================================================
// ٢ و٣. درس في أي موضوع، أو درس سريع من خمس دقائق
// =====================================================================
class _LessonTool extends StatefulWidget {
  final bool quick;
  const _LessonTool({super.key, this.quick = false});
  @override
  State<_LessonTool> createState() => _LessonToolState();
}

class _LessonToolState extends State<_LessonTool> {
  final c = TextEditingController();
  bool busy = false;
  String err = '';
  Map? data;

  static const ideas = ['الفرق بين since و for', 'عبارات الاعتذار المهذّب', 'كيف أصف صورة', 'used to', 'أسئلة المقابلة الشائعة', 'حروف الجر in / on / at'];

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Future<void> go() async {
    final s = AppScope.read(context);
    if (!widget.quick && c.text.trim().isEmpty) {
      setState(() => err = 'اكتب موضوع الدرس أولًا، أو اختر واحدًا من الاقتراحات.');
      return;
    }
    // نقطة الضعف الأكثر تكرارًا لتوجيه الدرس السريع
    var weak = '';
    if (s.mistakes.isNotEmpty) {
      final last = s.mistakes.last;
      weak = '${last['w']} → ${last['r']}';
    }
    setState(() {
      busy = true;
      err = '';
      data = null;
    });
    try {
      final r = await AiService(s.settings)
          .askJson(Prompts.customLesson(s.profile ?? Profile(), widget.quick ? '' : c.text.trim(), quick: widget.quick, weak: weak), quick: widget.quick);
      if (r is! Map || _items(r).isEmpty) throw AiError('لم يصل درس صالح. حاول مرة أخرى.');
      setState(() => data = r);
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pts = ((data?['points'] as List?) ?? []).whereType<Map>().toList();
    final tips = ((data?['tips'] as List?) ?? []).map((e) => '$e').toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (widget.quick) ...[
            const H2('وقتك ضيق؟ خمس دقائق تكفي'),
            const Muted('يختار سُهيل فكرة واحدة مفيدة لمستواك، ويبدأ بآخر خطأ وقعت فيه إن وُجد، ثم ثلاثة أسئلة.', size: 13),
          ] else ...[
            const H2('عمّ تريد أن تتعلّم اليوم؟'),
            const SizedBox(height: 8),
            TextField(controller: c, decoration: const InputDecoration(hintText: 'مثل: الأفعال الشرطية، لغة الاجتماعات، وصف الطقس…')),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final i in ideas) ActionChip(label: Text(i), onPressed: () => setState(() => c.text = i)),
            ]),
          ],
          const SizedBox(height: 12),
          _Gen(
            label: widget.quick ? 'ابدأ درس الخمس دقائق' : 'اصنع الدرس',
            icon: widget.quick ? Icons.bolt_rounded : Icons.auto_awesome_rounded,
            busy: busy,
            err: err,
            onTap: go,
          ),
        ]),
      ),
      if (data != null) ...[
        Panel(
          gradient: MG.candy,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('${data!['title'] ?? ''}', style: display(22, weight: FontWeight.w800))),
              NoteButton('درس: ${data!['title'] ?? ''}', color: MC.plum),
            ]),
            if ('${data!['topic_en'] ?? ''}'.isNotEmpty)
              Directionality(textDirection: TextDirection.ltr, child: Text('${data!['topic_en']}', style: enText(14, color: MC.body))),
            const SizedBox(height: 6),
            Text('${data!['intro'] ?? ''}', style: const TextStyle(height: 1.6, color: MC.ink)),
          ]),
        ),
        for (final (i, pt) in pts.indexed)
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                CircleAvatar(radius: 14, backgroundColor: MC.tealSoft, child: Text('${i + 1}', style: const TextStyle(color: MC.teal, fontWeight: FontWeight.w800))),
                const SizedBox(width: 8),
                Expanded(child: Text('${pt['rule'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, height: 1.6))),
              ]),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: MC.bg, borderRadius: BorderRadius.circular(16)),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Directionality(textDirection: TextDirection.ltr, child: Text('${pt['en'] ?? ''}', style: enText(16, weight: FontWeight.w600))),
                      Text('${pt['ar'] ?? ''}', style: const TextStyle(color: MC.muted, fontSize: 13)),
                    ]),
                  ),
                  SpeakButton('${pt['en'] ?? ''}'),
                ]),
              ),
            ]),
          ),
        for (final t in tips)
          Panel(
            color: MC.coralSoft,
            child: Row(children: [
              const Icon(Icons.warning_amber_rounded, color: MC.coral),
              const SizedBox(width: 8),
              Expanded(child: Text(t, style: const TextStyle(color: MC.ink, height: 1.5))),
            ]),
          ),
        Tx('اختبر نفسك', style: display(19, weight: FontWeight.w800)),
        const SizedBox(height: 8),
        McqList(key: ValueKey(data.hashCode), items: _items(data)),
      ],
    ]);
  }
}

// =====================================================================
// ٤. التلخيص: اقرأ النص أو استمع إليه، ثم لخّصه بكلماتك
// =====================================================================
class _SummaryTool extends StatefulWidget {
  const _SummaryTool();
  @override
  State<_SummaryTool> createState() => _SummaryToolState();
}

class _SummaryToolState extends State<_SummaryTool> {
  final c = TextEditingController();
  bool busy = false, listen = false, reveal = false;
  String err = '';
  Map? text, grade;

  static const themes = ['an unusual job', 'a small invention that changed life', 'healthy habits at work', 'a famous city', 'saving money', 'animals in cities'];

  @override
  void dispose() {
    c.dispose();
    Voice.I.stopSpeaking();
    super.dispose();
  }

  Future<void> newText() async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
      text = null;
      grade = null;
      reveal = false;
      c.clear();
    });
    try {
      final r = await AiService(s.settings).askJson(
          Prompts.summaryText(s.profile ?? Profile(), (themes.toList()..shuffle()).first), quick: true);
      if (r is! Map || '${r['text'] ?? ''}'.trim().isEmpty) throw AiError('لم يصل نص. حاول مرة أخرى.');
      setState(() => text = r);
      if (listen) Voice.I.say('${r['text']}');
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> check() async {
    final sum = c.text.trim();
    if (sum.split(RegExp(r'\s+')).length < 8) {
      setState(() => err = 'اكتب ملخّصًا من جملتين على الأقل.');
      return;
    }
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final keys = ((text!['keys'] as List?) ?? []).map((e) => '$e').toList();
      final r = await AiService(s.settings).askJson(Prompts.summaryGrade(s.profile ?? Profile(), '${text!['text']}', keys, sum, listen));
      if (r is! Map) throw AiError('وصل الرد بشكل غير متوقع.');
      setState(() {
        grade = r;
        reveal = true;
      });
      final sc = (num.tryParse('${r['score']}') ?? 0).toInt();
      s.addHistory(listen ? 'summary_listen' : 'summary', '$sc/10');
      if (mounted) snack(context, s.award(10 + sc, 'write'));
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fixes = ((grade?['fixes'] as List?) ?? []).whereType<Map>().toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const H2('اقرأ أو استمع، ثم لخّص بكلماتك'),
          const SizedBox(height: 8),
          Choice<bool>(
            options: const [(false, 'أقرأ النص'), (true, 'أستمع إليه فقط')],
            value: listen,
            onChanged: (v) => setState(() => listen = v),
          ),
          const SizedBox(height: 12),
          _Gen(label: text == null ? 'أعطني نصًّا' : 'نص آخر', icon: Icons.refresh_rounded, busy: busy && grade == null && text == null, err: text == null ? err : '', onTap: busy ? null : newText),
        ]),
      ),
      if (text != null) ...[
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text('${text!['title_ar'] ?? text!['title'] ?? ''}', style: display(18, weight: FontWeight.w800))),
              IconButton.filledTonal(
                tooltip: 'استمع',
                onPressed: () => Voice.I.say('${text!['text']}'),
                icon: const Icon(Icons.volume_up_rounded),
              ),
            ]),
            const SizedBox(height: 6),
            if (!listen || reveal)
              Directionality(textDirection: TextDirection.ltr, child: Text('${text!['text']}', style: enText(15.5, height: 1.7)))
            else
              Row(children: [
                const Icon(Icons.headphones_rounded, color: MC.sky),
                const SizedBox(width: 8),
                const Expanded(child: Tx('النص مخفي. استمع إليه مرة أو مرتين، ثم اكتب ملخّصك.', style: TextStyle(color: MC.body))),
                TextButton(onPressed: () => setState(() => reveal = true), child: const Tx('أظهر النص')),
              ]),
          ]),
        ),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const H2('ملخّصك بالإنجليزية (٢–٣ جمل)'),
            const SizedBox(height: 8),
            Directionality(
              textDirection: TextDirection.ltr,
              child: TextField(controller: c, minLines: 3, maxLines: 6, decoration: const InputDecoration(hintText: 'The text is about…')),
            ),
            const SizedBox(height: 12),
            _Gen(label: 'صحّح ملخّصي', icon: Icons.fact_check_rounded, busy: busy, err: err, onTap: check),
          ]),
        ),
      ],
      if (grade != null) ...[
        Panel(
          gradient: MG.candy,
          child: Row(children: [
            ScoreRing('${(num.tryParse('${grade!['score']}') ?? 0).toInt()}/10', ((num.tryParse('${grade!['score']}') ?? 0) / 10).clamp(0, 1).toDouble()),
            const SizedBox(width: 14),
            Expanded(child: Text('${grade!['feedback'] ?? ''}', style: const TextStyle(color: MC.ink, height: 1.6))),
          ]),
        ),
        _list('أفكار ذكرتها', grade!['covered'], MC.ok, Icons.check_circle_rounded),
        _list('أفكار فاتتك', grade!['missed'], MC.coral, Icons.radio_button_unchecked_rounded),
        if (fixes.isNotEmpty)
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const H2('تصحيحات'),
              for (final f in fixes)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text.rich(TextSpan(children: [
                        TextSpan(text: '${f['wrong']}', style: const TextStyle(color: MC.bad, decoration: TextDecoration.lineThrough)),
                        const TextSpan(text: '  →  '),
                        TextSpan(text: '${f['right']}', style: const TextStyle(color: MC.ok, fontWeight: FontWeight.w700)),
                      ])),
                    ),
                    Text('${f['why'] ?? ''}', style: const TextStyle(color: MC.muted, fontSize: 13)),
                  ]),
                ),
            ]),
          ),
        Panel(
          color: MC.skySoft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const H2('ملخّص نموذجي'),
            Directionality(textDirection: TextDirection.ltr, child: Text('${grade!['model'] ?? ''}', style: enText(15, height: 1.6))),
          ]),
        ),
      ],
    ]);
  }

  Widget _list(String title, dynamic list, Color c, IconData icon) {
    final l = ((list as List?) ?? []).map((e) => '$e').where((e) => e.trim().isNotEmpty).toList();
    if (l.isEmpty) return const SizedBox.shrink();
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        H2(title),
        for (final x in l)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, color: c, size: 18),
              const SizedBox(width: 6),
              Expanded(child: Directionality(textDirection: TextDirection.ltr, child: Text(x, style: enText(14.5)))),
            ]),
          ),
      ]),
    );
  }
}

// =====================================================================
// ٥. إعادة الصياغة: قلها بطريقة أخرى
// =====================================================================
class _ParaphraseTool extends StatefulWidget {
  const _ParaphraseTool();
  @override
  State<_ParaphraseTool> createState() => _ParaphraseToolState();
}

class _ParaphraseToolState extends State<_ParaphraseTool> {
  final c = TextEditingController();
  bool busy = false, hint = false;
  String err = '';
  List<Map> items = [];
  int at = 0;
  Map? grade;

  static const themes = ['work and meetings', 'travel', 'daily routines', 'feelings and opinions', 'shopping', 'study'];

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
      items = [];
      at = 0;
      grade = null;
      c.clear();
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.paraphraseSet(s.profile ?? Profile(), (themes.toList()..shuffle()).first), quick: true);
      final l = ((r is Map ? r['items'] : null) as List? ?? []).whereType<Map>().where((m) => '${m['en'] ?? ''}'.isNotEmpty).toList();
      if (l.isEmpty) throw AiError('لم تصل جمل. حاول مرة أخرى.');
      setState(() => items = l);
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> check() async {
    final a = c.text.trim();
    final o = '${items[at]['en']}';
    if (a.isEmpty) return;
    if (a.toLowerCase().replaceAll(RegExp(r'[^a-z ]'), '') == o.toLowerCase().replaceAll(RegExp(r'[^a-z ]'), '')) {
      setState(() => err = 'هذه الجملة نفسها! غيّر الكلمات أو التركيب مع الحفاظ على المعنى.');
      return;
    }
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.paraphraseGrade(s.profile ?? Profile(), o, a), quick: true);
      if (r is! Map) throw AiError('وصل الرد بشكل غير متوقع.');
      setState(() => grade = r);
      final ok = r['same_meaning'] == true && r['correct'] == true;
      if (ok) {
        s.addXp(6);
      } else {
        s.addMistake('write', a, '${r['fixed'] ?? ''}', '${r['feedback'] ?? ''}');
      }
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void next() => setState(() {
        at++;
        grade = null;
        hint = false;
        c.clear();
      });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const H2('قلها بطريقة أخرى'),
          const Muted('تصلك خمس جمل، وتعيد كتابة كل واحدة بكلمات أو تركيب مختلف مع الحفاظ على المعنى. هكذا يتّسع تعبيرك.', size: 13),
          const SizedBox(height: 12),
          _Gen(label: 'ابدأ', icon: Icons.play_arrow_rounded, busy: busy, err: err, onTap: load),
        ]),
      );
    }
    if (at >= items.length) {
      return Panel(
        gradient: MG.candy,
        child: Column(children: [
          const Sohail(size: 80, talking: true),
          Tx('أنهيت الجمل الخمس!', style: display(20, weight: FontWeight.w800)),
          const SizedBox(height: 10),
          GradientButton(label: 'خمس جمل أخرى', icon: Icons.refresh_rounded, onPressed: load),
        ]),
      );
    }
    final it = items[at];
    final ok = grade != null && grade!['same_meaning'] == true && grade!['correct'] == true;
    final alts = ((grade?['alternatives'] as List?) ?? []).map((e) => '$e').toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Pill('جملة ${at + 1} من ${items.length}'),
            const Spacer(),
            SpeakButton('${it['en']}'),
          ]),
          const SizedBox(height: 8),
          Directionality(textDirection: TextDirection.ltr, child: Text('${it['en']}', style: enText(18, weight: FontWeight.w700))),
          Text('${it['ar'] ?? ''}', style: const TextStyle(color: MC.muted)),
          if (hint && '${it['hint'] ?? ''}'.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 8), child: Pill('${it['hint']}', bg: MC.peachSoft, fg: MC.peach, icon: Icons.lightbulb_rounded))
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(onPressed: () => setState(() => hint = true), icon: const Icon(Icons.lightbulb_outline_rounded), label: const Tx('تلميح')),
            ),
          const SizedBox(height: 8),
          Directionality(
            textDirection: TextDirection.ltr,
            child: TextField(controller: c, minLines: 1, maxLines: 3, enabled: grade == null, decoration: const InputDecoration(hintText: 'Say it another way…')),
          ),
          const SizedBox(height: 12),
          if (grade == null)
            _Gen(label: 'تحقّق', icon: Icons.check_rounded, busy: busy, err: err, onTap: check)
          else
            GradientButton(label: at + 1 < items.length ? 'الجملة التالية' : 'إنهاء', icon: Icons.arrow_back_rounded, onPressed: next),
        ]),
      ),
      if (grade != null) ...[
        Panel(
          color: ok ? MC.mintSoft : MC.coralSoft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(ok ? Icons.celebration_rounded : Icons.info_rounded, color: ok ? MC.ok : MC.coral),
              const SizedBox(width: 8),
              Expanded(child: Text(ok ? 'أحسنت! المعنى نفسه بتعبير صحيح.' : (grade!['same_meaning'] == false ? 'المعنى تغيّر قليلًا.' : 'المعنى صحيح، وفي التعبير ما يُصحَّح.'), style: const TextStyle(fontWeight: FontWeight.w800))),
            ]),
            const SizedBox(height: 6),
            Text('${grade!['feedback'] ?? ''}', style: const TextStyle(height: 1.6)),
            if (!ok && '${grade!['fixed'] ?? ''}'.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Directionality(textDirection: TextDirection.ltr, child: Text('${grade!['fixed']}', style: enText(15, color: MC.ok, weight: FontWeight.w700))),
              ),
          ]),
        ),
        if (alts.isNotEmpty)
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const H2('طرق أخرى لقولها'),
              for (final a in alts)
                Row(children: [
                  Expanded(child: Directionality(textDirection: TextDirection.ltr, child: Text('• $a', style: enText(15)))),
                  SpeakButton(a),
                ]),
            ]),
          ),
      ],
    ]);
  }
}


// =====================================================================
// ٦–٩. عائلة الكلمة · الكلمات المتشابهة · التعبيرات في حوار · حوارات العمل
// =====================================================================
class _AskTool extends StatefulWidget {
  final String kind; // family | confusing | idioms | dialogues
  const _AskTool({super.key, required this.kind});
  @override
  State<_AskTool> createState() => _AskToolState();
}

class _AskToolState extends State<_AskTool> {
  final c = TextEditingController();
  bool busy = false;
  String err = '';
  Map? data;

  static const _ideas = {
    'family': ['decide', 'success', 'create', 'compete', 'responsible', 'analyse'],
    'confusing': ['make / do', 'say / tell', 'borrow / lend', 'rise / raise', 'affect / effect', 'fun / funny'],
    'idioms': ['a busy day at work', 'planning a trip', 'a problem with a neighbour', 'starting a new job', 'shopping online'],
    'dialogues': ['خدمة العملاء', 'المبيعات', 'الاجتماعات', 'التفاوض', 'الدعم الفني', 'الموارد البشرية'],
  };
  static const _domainsEn = {
    'خدمة العملاء': 'customer service: handling a complaint',
    'المبيعات': 'sales: presenting a product to a client',
    'الاجتماعات': 'a team meeting: agreeing on a plan',
    'التفاوض': 'negotiating price and delivery with a supplier',
    'الدعم الفني': 'IT support: solving a technical problem',
    'الموارد البشرية': 'HR: discussing leave and a new policy',
  };

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  String get _hint => switch (widget.kind) {
        'family' => 'اكتب كلمة إنجليزية، مثل: decide',
        'confusing' => 'كلمتان تخلط بينهما، مثل: make / do (أو اتركها فارغة)',
        'idioms' => 'موضوع الحوار، مثل: a busy day at work',
        _ => 'اختر مجالًا أو اكتبه',
      };

  String get _title => switch (widget.kind) {
        'family' => 'عائلة الكلمة واشتقاقاتها',
        'confusing' => 'كلمات يخلط بينها الناس',
        'idioms' => 'أفعال مركّبة وتعبيرات في حوار حي',
        _ => 'مكتبة حوارات العمل',
      };

  Future<void> go() async {
    final s = AppScope.read(context);
    final q = c.text.trim();
    if (widget.kind == 'family' && q.isEmpty) {
      setState(() => err = 'اكتب كلمة أولًا.');
      return;
    }
    final p = s.profile ?? Profile();
    final prompt = switch (widget.kind) {
      'family' => Prompts.wordFamily(p, q),
      'confusing' => Prompts.confusing(p, q),
      'idioms' => Prompts.idiomsDialogue(p, q.isEmpty ? 'everyday life' : q),
      _ => Prompts.workDialogue(p, _domainsEn[q] ?? (q.isEmpty ? 'a work meeting' : q)),
    };
    setState(() {
      busy = true;
      err = '';
      data = null;
    });
    try {
      final r = await AiService(s.settings).askJson(prompt, quick: widget.kind != 'dialogues');
      if (r is! Map) throw AiError('وصل الرد بشكل غير متوقع.');
      setState(() => data = r);
      s.track(widget.kind == 'dialogues' ? 'read' : 'lesson');
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> playAll(List<Map> lines) async {
    for (final l in lines) {
      if (!mounted) return;
      await Voice.I.say('${l['en']}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = data;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          H2(_title),
          TextField(
            controller: c,
            textDirection: widget.kind == 'dialogues' ? TextDirection.rtl : TextDirection.ltr,
            decoration: InputDecoration(hintText: _hint),
            onSubmitted: (_) => go(),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final i in _ideas[widget.kind]!) ActionChip(label: Text(i), onPressed: () => setState(() => c.text = i)),
          ]),
          const SizedBox(height: 12),
          _Gen(label: 'اعرض', icon: Icons.auto_awesome_rounded, busy: busy, err: err, onTap: go),
        ]),
      ),
      if (d != null) ...switch (widget.kind) {
        'family' => _family(d),
        'confusing' => _confusing(d),
        _ => _dialogue(d),
      },
    ]);
  }

  List<Widget> _family(Map d) {
    final fam = ((d['family'] as List?) ?? []).whereType<Map>().toList();
    final s = AppScope.read(context);
    return [
      Panel(
        gradient: MG.candy,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Directionality(textDirection: TextDirection.ltr, child: Text('${d['root'] ?? ''}', style: enText(26, weight: FontWeight.w800))),
          Text('${d['note'] ?? ''}', style: const TextStyle(color: MC.ink, height: 1.5)),
        ]),
      ),
      for (final f in fam)
        Panel(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Directionality(textDirection: TextDirection.ltr, child: Text('${f['word']}', style: enText(18, weight: FontWeight.w800))),
                  const SizedBox(width: 8),
                  Pill('${f['pos'] ?? ''}', bg: MC.tealSoft, fg: MC.teal),
                ]),
                Text('${f['ar'] ?? ''}', style: const TextStyle(color: MC.body)),
                Directionality(textDirection: TextDirection.ltr, child: Text('${f['example'] ?? ''}', style: enText(13.5, color: MC.muted))),
              ]),
            ),
            SpeakButton('${f['word']}'),
            IconButton(
              tooltip: 'احفظ',
              icon: const Icon(Icons.bookmark_add_rounded, color: MC.coral),
              onPressed: () {
                s.addWords([Word(word: '${f['word']}', ar: '${f['ar'] ?? ''}', example: '${f['example'] ?? ''}', date: dayKey(), tags: const ['عائلات'])]);
                snack(context, 'حُفظت في «كلماتي»');
              },
            ),
          ]),
        ),
      McqList(key: ValueKey(d.hashCode), items: _items(d), skill: 'vocab', mistakeType: 'vocab'),
    ];
  }

  List<Widget> _confusing(Map d) {
    final ws = ((d['words'] as List?) ?? []).whereType<Map>().toList();
    return [
      Panel(
        gradient: MG.candy,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Directionality(textDirection: TextDirection.ltr, child: Text('${d['title'] ?? ''}', style: enText(22, weight: FontWeight.w800))),
          const SizedBox(height: 4),
          Row(children: [
            const Icon(Icons.lightbulb_rounded, color: MC.peach),
            const SizedBox(width: 6),
            Expanded(child: Text('${d['rule'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, height: 1.5))),
          ]),
        ]),
      ),
      for (final w in ws)
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Directionality(textDirection: TextDirection.ltr, child: Text('${w['w']}', style: enText(20, color: MC.plum, weight: FontWeight.w800))),
              const Spacer(),
              SpeakButton('${w['w']}'),
            ]),
            Text('${w['use_ar'] ?? ''}', style: const TextStyle(height: 1.6)),
            for (final e in ((w['examples'] as List?) ?? []))
              Row(children: [
                Expanded(child: Directionality(textDirection: TextDirection.ltr, child: Text('• $e', style: enText(14.5, color: MC.body)))),
                SpeakButton('$e'),
              ]),
          ]),
        ),
      McqList(key: ValueKey(d.hashCode), items: _items(d), skill: 'vocab', mistakeType: 'vocab'),
    ];
  }

  List<Widget> _dialogue(Map d) {
    final lines = ((d['lines'] as List?) ?? []).whereType<Map>().toList();
    final people = ((d['people'] as List?) ?? []).map((e) => '$e').toList();
    final exprs = ((d['expressions'] as List?) ?? d['phrases'] as List? ?? []).whereType<Map>().toList();
    const cols = [Color(0xFFFFE3F1), Color(0xFFDDF3FF)];
    return [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Directionality(textDirection: TextDirection.ltr, child: Text('${d['title'] ?? ''}', style: enText(18, weight: FontWeight.w800))),
                if ('${d['title_ar'] ?? ''}'.isNotEmpty) Text('${d['title_ar']}', style: const TextStyle(color: MC.muted)),
              ]),
            ),
            IconButton.filledTonal(tooltip: 'استمع للحوار كله', onPressed: () => playAll(lines), icon: const Icon(Icons.play_arrow_rounded)),
          ]),
          const SizedBox(height: 10),
          for (final l in lines)
            Builder(builder: (context) {
              final w = (int.tryParse('${l['who']}') ?? 0).clamp(0, 1);
              return Align(
                alignment: w == 0 ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 560),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(color: cols[w], borderRadius: BorderRadius.circular(18)),
                  child: InkWell(
                    onTap: () => Voice.I.say('${l['en']}'),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (w < people.length) Text(people[w], style: const TextStyle(fontSize: 11.5, color: MC.muted, fontWeight: FontWeight.w700)),
                      Directionality(textDirection: TextDirection.ltr, child: Text('${l['en']}', style: enText(15, weight: FontWeight.w600))),
                      Text('${l['ar'] ?? ''}', style: const TextStyle(fontSize: 12.5, color: MC.body)),
                    ]),
                  ),
                ),
              );
            }),
        ]),
      ),
      if (exprs.isNotEmpty)
        Panel(
          color: MC.peachSoft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const H2('عبارات تستحق الحفظ'),
            for (final e in exprs)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Directionality(textDirection: TextDirection.ltr, child: Text('${e['en']}', style: enText(15, weight: FontWeight.w700))),
                      Text('${e['ar'] ?? ''}', style: const TextStyle(color: MC.body, fontSize: 13)),
                    ]),
                  ),
                  IconButton(tooltip: 'احفظ', 
                    icon: const Icon(Icons.bookmark_add_rounded, color: MC.peach),
                    onPressed: () {
                      AppScope.read(context).addWords([Word(word: '${e['en']}', ar: '${e['ar'] ?? ''}', example: '${e['example'] ?? ''}', date: dayKey(), tags: const ['تعبيرات'])]);
                      snack(context, 'حُفظت في «كلماتي»');
                    },
                  ),
                ]),
              ),
          ]),
        ),
      if (_items(d).isNotEmpty) McqList(key: ValueKey(d.hashCode), items: _items(d), skill: 'vocab', mistakeType: 'vocab'),
    ];
  }
}
