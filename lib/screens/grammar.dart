import 'dart:convert';

import 'package:flutter/material.dart';

import '../ai.dart';
import '../characters.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'notes.dart';

// =====================================================================
// 🧩 القواعد: دروس مرتبة حسب المستوى، يشرحها الذكاء الاصطناعي بالفصحى،
// مع قواعد وأمثلة وأخطاء شائعة واختبار قصير. الدرس يُحفظ بعد أول مرة.
// =====================================================================

/// ألوان «أكاديمية القواعد»: ليموني على خلفية بنفسجية فاتحة
class GA {
  static const lime = Color(0xFFE3F27A);
  static const ink = Color(0xFF2B1B4D);
  static const peri = Color(0xFF9DB2F5);
  static const bg = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFDCE4FF), Color(0xFFF5F7FB)],
    stops: [0, 0.5],
  );
  static const shadow = [BoxShadow(color: Color(0x262B1B4D), blurRadius: 22, offset: Offset(0, 10))];
}

class GLesson {
  final String id, en, ar;
  const GLesson(this.id, this.en, this.ar);
}

const grammarLevels = <(String, String, List<GLesson>)>[
  ('a2', 'المستوى الأساسي · A2', [
    GLesson('pres', 'Present Simple vs Present Continuous', 'المضارع البسيط والمستمر'),
    GLesson('past', 'Past Simple (regular & irregular verbs)', 'الماضي البسيط'),
    GLesson('art', 'Articles: a / an / the', 'أدوات التعريف والتنكير'),
    GLesson('count', 'Countable & uncountable nouns (much, many, some, any)', 'المعدود وغير المعدود'),
    GLesson('comp', 'Comparatives & superlatives', 'المقارنة والتفضيل'),
    GLesson('prep', 'Prepositions of time and place (in, on, at)', 'حروف الجر للزمان والمكان'),
  ]),
  ('b1', 'المستوى المتوسط · B1', [
    GLesson('pp', 'Present Perfect vs Past Simple', 'المضارع التام والماضي البسيط'),
    GLesson('fut', 'Future forms: will, going to, present continuous', 'صيغ المستقبل'),
    GLesson('modal', 'Modal verbs: can, must, have to, should', 'الأفعال الناقصة'),
    GLesson('cond12', 'First & second conditionals', 'الجمل الشرطية الأولى والثانية'),
    GLesson('ger', 'Gerunds & infinitives', 'المصدر بـ ing وبـ to'),
    GLesson('pass', 'The passive voice', 'المبني للمجهول'),
  ]),
  ('b2', 'فوق المتوسط · B2', [
    GLesson('cond3', 'Third & mixed conditionals', 'الشرط الثالث والمختلط'),
    GLesson('rep', 'Reported speech', 'الكلام المنقول'),
    GLesson('rel', 'Relative clauses (who, which, that, whose)', 'جمل الصلة'),
    GLesson('narr', 'Past perfect & narrative tenses', 'الماضي التام وأزمنة السرد'),
    GLesson('phr', 'Common phrasal verbs for work', 'الأفعال المركبة في العمل'),
    GLesson('ded', 'Modals of deduction (must, might, can\'t have)', 'أفعال الاستنتاج'),
  ]),
  ('c1', 'المستوى المتقدم · C1', [
    GLesson('inv', 'Inversion for emphasis', 'التقديم والتأخير للتوكيد'),
    GLesson('cleft', 'Cleft sentences (What I need is…, It was… that…)', 'جمل التوكيد المنقسمة'),
    GLesson('adpass', 'Advanced passive: it is said that…', 'المجهول المتقدم'),
    GLesson('part', 'Participle clauses', 'جمل اسم الفاعل والمفعول'),
    GLesson('hedge', 'Hedging & formal academic language', 'اللغة الأكاديمية والتحفّظ'),
    GLesson('wish', 'Wish, if only, would rather', 'التمني والتفضيل'),
  ]),
];

class GrammarScreen extends StatefulWidget {
  const GrammarScreen({super.key});
  @override
  State<GrammarScreen> createState() => _GrammarScreenState();
}

class _GrammarScreenState extends State<GrammarScreen> {
  final ask = TextEditingController();
  bool asking = false;
  Map? answer;
  String? error;

  @override
  void dispose() {
    ask.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final q = ask.text.trim();
    if (q.isEmpty) return;
    FocusScope.of(context).unfocus();
    final s = AppScope.read(context);
    setState(() {
      asking = true;
      error = null;
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.grammarAsk(s.profile ?? Profile(), q), quick: true);
      if (mounted) setState(() => answer = r is Map ? r : null);
    } catch (e) {
      if (mounted) setState(() => error = errText(e));
    } finally {
      if (mounted) setState(() => asking = false);
    }
  }

  String? pick; // المستوى المعروض

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final level = s.profile?.level ?? 'b1';
    final mapped = {'pa1': 'a2', 'a1': 'a2', 'c2': 'c1'}[level] ?? level;
    final shown = pick ?? mapped;
    final lv = grammarLevels.firstWhere((l) => l.$1 == shown, orElse: () => grammarLevels[1]);
    final total = grammarLevels.fold<int>(0, (a, l) => a + l.$3.length);
    const names = {'a2': 'Elementary', 'b1': 'Intermediate', 'b2': 'Upper-Intermediate', 'c1': 'Advanced'};
    return Container(
      decoration: const BoxDecoration(gradient: GA.bg),
      child: PageBody(padding: const EdgeInsets.fromLTRB(18, 12, 18, 40), children: [
        // البطاقة الليمونية
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: GA.lime, borderRadius: BorderRadius.circular(30), boxShadow: GA.shadow),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ENGRAM', style: enText(12, color: GA.ink, weight: FontWeight.w800).copyWith(letterSpacing: 3)),
                const SizedBox(height: 6),
                Tx('حسّن قواعدك الإنجليزية خطوة بخطوة', style: display(21, color: GA.ink, height: 1.35)),
                const SizedBox(height: 6),
                Text('أكملت ${s.doneLessons.length} من $total درسًا', style: TextStyle(color: GA.ink.withValues(alpha: 0.7))),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : s.doneLessons.length / total,
                    minHeight: 8,
                    backgroundColor: Colors.white.withValues(alpha: 0.6),
                    valueColor: const AlwaysStoppedAnimation(GA.ink),
                  ),
                ),
              ]),
            ),
            const SizedBox(width: 12),
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: GA.ink, width: 3),
              ),
              child: const ClipOval(child: SectionArt(Img.sGrammar)),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        // اختيار المستوى
        Tx('مستواك في الإنجليزية', style: display(16, color: GA.ink)),
        const SizedBox(height: 10),
        for (final g in grammarLevels)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: () => setState(() => pick = g.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: g.$1 == shown ? GA.ink : Colors.white,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: g.$1 == shown ? GA.ink : const Color(0xFFD5DCF5)),
                ),
                child: Row(children: [
                  Text(g.$2.split(' · ').first,
                      style: TextStyle(color: g.$1 == shown ? Colors.white : GA.ink, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 8),
                  Text(names[g.$1] ?? '', style: enText(12.5, color: g.$1 == shown ? GA.lime : MC.muted)),
                  const Spacer(),
                  if (g.$1 == mapped)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: GA.lime, borderRadius: BorderRadius.circular(99)),
                      child: const Tx('مستواك', style: TextStyle(color: GA.ink, fontSize: 11, fontWeight: FontWeight.w800)),
                    ),
                  const SizedBox(width: 6),
                  Text('${g.$3.where((l) => s.doneLessons.contains(l.id)).length}/${g.$3.length}',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(color: g.$1 == shown ? Colors.white70 : MC.muted, fontSize: 12)),
                ]),
              ),
            ),
          ),
        const SizedBox(height: 14),
        // قائمة الدروس
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26), boxShadow: GA.shadow),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: GA.ink, borderRadius: BorderRadius.circular(99)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.school_rounded, size: 15, color: GA.lime),
                  SizedBox(width: 5),
                  Text('Theory', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(lv.$2, style: display(15, color: GA.ink))),
            ]),
            const SizedBox(height: 10),
            for (final (i, l) in lv.$3.indexed)
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => openPage(context, l.ar, GrammarLessonScreen(lesson: l)),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                  decoration: BoxDecoration(
                    border: i == lv.$3.length - 1 ? null : const Border(bottom: BorderSide(color: Color(0xFFEDEFF7))),
                  ),
                  child: Row(children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: s.doneLessons.contains(l.id) ? MC.mint : GA.lime,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: s.doneLessons.contains(l.id)
                          ? const Icon(Icons.check_rounded, color: Colors.white, size: 19)
                          : Text('${i + 1}', style: display(14, color: GA.ink)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(l.ar, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: GA.ink)),
                        Text(l.en, textDirection: TextDirection.ltr, maxLines: 1, overflow: TextOverflow.ellipsis, style: enText(12, color: MC.muted)),
                      ]),
                    ),
                    const Icon(Icons.chevron_left_rounded, color: GA.ink),
                  ]),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 18),
        // اسأل عن قاعدة
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: GA.ink, borderRadius: BorderRadius.circular(26)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Sohail(size: 44),
              const SizedBox(width: 8),
              Expanded(child: Tx('اسأل سُهيل عن أي قاعدة', style: display(16, color: Colors.white))),
            ]),
            const SizedBox(height: 10),
            TextField(
              controller: ask,
              minLines: 1,
              maxLines: 3,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _ask(),
              decoration: const InputDecoration(hintText: 'مثال: متى أستخدم since و for؟'),
            ),
            const SizedBox(height: 10),
            GradientButton(
              label: 'اشرح لي',
              icon: Icons.auto_awesome_rounded,
              busy: asking,
              gradient: const LinearGradient(colors: [GA.lime, Color(0xFFC8E05A)]),
              textColor: GA.ink,
              onPressed: _ask,
            ),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error!, style: const TextStyle(color: MC.coralLight))),
            if (answer != null)
              Container(
                margin: const EdgeInsets.only(top: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('${answer!['answer_ar'] ?? ''}', style: const TextStyle(height: 1.7, fontSize: 15)),
                  if ('${answer!['form'] ?? ''}'.trim().isNotEmpty) ...[const SizedBox(height: 10), _Formula('${answer!['form']}')],
                  const SizedBox(height: 8),
                  for (final x in ((answer!['examples'] as List?) ?? []).whereType<Map>()) _Example(x),
                ]),
              ),
          ]),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- الدرس
class GrammarLessonScreen extends StatefulWidget {
  final GLesson lesson;
  const GrammarLessonScreen({super.key, required this.lesson});
  @override
  State<GrammarLessonScreen> createState() => _GrammarLessonScreenState();
}

class _GrammarLessonScreenState extends State<GrammarLessonScreen> {
  Map? data;
  String? error;
  final picks = <int, int>{};
  bool finished = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  String tab = 'theory';
  List<Map>? quizData;
  String? quizError;
  int _gen = 0;

  /// الشرح والاختبار يُطلبان معًا بالتوازي (بالنموذج السريع)، ويظهر الشرح فور وصوله.
  Future<void> _load({bool fresh = false}) async {
    final s = AppScope.read(context);
    final lv = s.profile?.level ?? 'b1';
    final kL = 'gram2:${widget.lesson.id}:$lv';
    final kQ = 'gramq2:${widget.lesson.id}:$lv';
    final my = ++_gen;
    setState(() {
      data = null;
      quizData = null;
      error = null;
      quizError = null;
      picks.clear();
      finished = false;
    });
    final ai = AiService(s.settings);
    final p = s.profile ?? Profile();

    Future<void> lesson() async {
      try {
        final cached = fresh ? null : s.cache[kL];
        final r = cached != null ? jsonDecode(cached) : await ai.askJson(Prompts.grammarLesson(p, widget.lesson.en), quick: true);
        if (r is! Map) throw AiError('وصل الرد بشكل غير متوقع.');
        if (cached == null) s.putCache(kL, jsonEncode(r));
        if (my == _gen && mounted) setState(() => data = r);
      } catch (e) {
        if (my == _gen && mounted) setState(() => error = errText(e));
      }
    }

    Future<void> quiz() async {
      try {
        final cached = fresh ? null : s.cache[kQ];
        final r = cached != null ? jsonDecode(cached) : await ai.askJson(Prompts.grammarQuiz(p, widget.lesson.en), quick: true);
        final list = (r is List ? r : (r is Map && r['quiz'] is List ? r['quiz'] as List : const [])).whereType<Map>().toList();
        if (list.isEmpty) throw AiError('لم يصل الاختبار.');
        if (cached == null) s.putCache(kQ, jsonEncode(list));
        if (my == _gen && mounted) setState(() => quizData = list);
      } catch (e) {
        if (my == _gen && mounted) setState(() => quizError = errText(e));
      }
    }

    await Future.wait([lesson(), quiz()]);
  }

  @override
  Widget build(BuildContext context) {
    final d = data;
    if (error != null) {
      return PageBody(children: [ErrorText(error!), const SizedBox(height: 12), GradientButton(label: 'حاول مرة أخرى', onPressed: _load)]);
    }
    if (d == null) {
      return const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Sohail(size: 110, talking: true),
          SizedBox(height: 14),
          Tx('سُهيل يحضّر لك الدرس…', style: TextStyle(color: MC.muted)),
        ]),
      );
    }
    final quiz = quizData ?? const <Map>[];
    final correct = [for (final (i, q) in quiz.indexed) if (picks[i] == _ans(q)) i].length;
    return Container(
      decoration: const BoxDecoration(gradient: GA.bg),
      child: PageBody(padding: const EdgeInsets.fromLTRB(18, 12, 18, 48), children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: GA.lime, borderRadius: BorderRadius.circular(28), boxShadow: GA.shadow),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('${d['title_ar'] ?? widget.lesson.ar}', style: display(21, color: GA.ink))),
            NoteButton('قواعد: ${widget.lesson.ar}', color: GA.ink),
          ]),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(widget.lesson.en, style: enText(13, color: GA.ink.withValues(alpha: 0.7), weight: FontWeight.w600)),
          ),
          const SizedBox(height: 10),
          Text('${d['intro_ar'] ?? ''}', style: const TextStyle(color: GA.ink, height: 1.7)),
        ]),
      ),
      const SizedBox(height: 14),
      // Theory · Practice · Test
      Row(children: [
        for (final (k, t) in const [('theory', 'الشرح', Icons.school_rounded), ('practice', 'التطبيق', Icons.edit_note_rounded), ('test', 'الاختبار', Icons.fact_check_rounded)].indexed) ...[
          if (k > 0) const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => tab = t.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 46,
                decoration: BoxDecoration(
                  color: tab == t.$1 ? GA.ink : Colors.white.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(t.$3, size: 18, color: tab == t.$1 ? GA.lime : GA.ink),
                  const SizedBox(width: 6),
                  Text(t.$2, style: TextStyle(color: tab == t.$1 ? Colors.white : GA.ink, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ),
        ],
      ]),
      const SizedBox(height: 16),
      if (tab == 'theory')
      for (final (i, r) in ((d['rules'] as List?) ?? []).whereType<Map>().indexed)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: MS.soft),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: const BoxDecoration(gradient: MG.gold, shape: BoxShape.circle),
                child: Text('${i + 1}', style: display(13, color: MC.night)),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text('${r['name_ar'] ?? ''}', style: display(16))),
            ]),
            const SizedBox(height: 10),
            if ('${r['form'] ?? ''}'.isNotEmpty) _Formula('${r['form']}'),
            const SizedBox(height: 8),
            Text('${r['explain_ar'] ?? ''}', style: const TextStyle(height: 1.7)),
            const SizedBox(height: 6),
            for (final x in ((r['examples'] as List?) ?? []).whereType<Map>()) _Example(x),
          ]),
        ),
      if (tab == 'practice') const SectionTitle('أخطاء شائعة يقع فيها المتعلّمون العرب'),
      if (tab == 'practice')
      for (final m in ((d['mistakes'] as List?) ?? []).whereType<Map>())
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: MC.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Directionality(
              textDirection: TextDirection.ltr,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.close_rounded, color: MC.bad, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('${m['wrong']}',
                        style: const TextStyle(color: MC.bad, decoration: TextDecoration.lineThrough, fontSize: 15)),
                  ),
                ]),
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.check_rounded, color: MC.ok, size: 18),
                  const SizedBox(width: 6),
                  Expanded(child: Text('${m['right']}', style: const TextStyle(color: MC.ok, fontWeight: FontWeight.w700, fontSize: 15))),
                ]),
              ]),
            ),
            const SizedBox(height: 6),
            Muted('${m['note_ar'] ?? ''}', size: 13),
          ]),
        ),
      if (tab == 'theory' || tab == 'practice')
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: GradientButton(
            label: tab == 'theory' ? 'انتقل إلى التطبيق' : 'انتقل إلى الاختبار',
            icon: Icons.arrow_back_rounded,
            gradient: const LinearGradient(colors: [GA.ink, Color(0xFF4A2F7A)]),
            onPressed: () => setState(() => tab = tab == 'theory' ? 'practice' : 'test'),
          ),
        ),
      if (tab == 'test') ...[
      const SizedBox(height: 6),
      SectionTitle('اختبر فهمك', action: picks.isNotEmpty ? 'إعادة' : null, onAction: () => setState(() {
            picks.clear();
            finished = false;
          })),
      for (final (i, q) in quiz.indexed) _QuizCard(
        n: i + 1,
        q: q,
        picked: picks[i],
        onPick: (k) {
          if (picks.containsKey(i)) return;
          setState(() => picks[i] = k);
          if (k != _ans(q)) {
            final opts = ((q['options'] as List?) ?? []).map((e) => '$e').toList();
            AppScope.read(context).addMistake('grammar', '${q['q']}'.replaceAll('___', k < opts.length ? opts[k] : '___'),
                '${q['q']}'.replaceAll('___', _ans(q) < opts.length ? opts[_ans(q)] : '___'), '${q['why_ar'] ?? ''}');
          }
          if (picks.length == quiz.length && !finished) {
            finished = true;
            final got = [for (final (j, qq) in quiz.indexed) if (picks[j] == _ans(qq)) j].length;
            AppScope.read(context).finishLesson(widget.lesson.id, 5 + got * 2);
            AppScope.read(context).logSkill('grammar', got / quiz.length * 100, 'grammar_quiz');
            AppScope.read(context).track('lesson');
            snack(context, 'أحسنت! $got من ${quiz.length} · +${5 + got * 2} نقطة');
          }
        },
      ),
      if (quizData == null && quizError == null)
        const Padding(
          padding: EdgeInsets.all(16),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 10),
            Tx('يجهّز سُهيل أسئلة الاختبار…', style: TextStyle(color: MC.muted)),
          ]),
        ),
      if (quizError != null)
        Row(children: [
          Expanded(child: ErrorText(quizError!)),
          TextButton(onPressed: _load, child: const Tx('أعد المحاولة')),
        ]),
      if (picks.length == quiz.length && quiz.isNotEmpty)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(gradient: MG.gold, borderRadius: BorderRadius.circular(22)),
          child: Row(children: [
            const Sohail(size: 64, talking: true),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                correct == quiz.length ? 'ممتاز! أتقنت هذا الدرس.' : 'نتيجتك $correct من ${quiz.length}. راجع الأخطاء وأعد المحاولة.',
                style: display(16, color: MC.night, height: 1.5),
              ),
            ),
          ]),
        ),
      ],
      const SizedBox(height: 12),
      TextButton.icon(
        onPressed: () => _load(fresh: true),
        icon: const Icon(Icons.refresh_rounded),
        label: const Tx('درس جديد بأمثلة مختلفة'),
      ),
    ]),
    );
  }
}

int _ans(Map q) => (q['answer'] as num?)?.toInt() ?? 0;

class _Formula extends StatelessWidget {
  final String text;
  const _Formula(this.text);
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: MC.tealSoft, borderRadius: BorderRadius.circular(12)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Text(text, style: enText(15, color: MC.teal, weight: FontWeight.w700)),
        ),
      );
}

class _Example extends StatelessWidget {
  final Map x;
  const _Example(this.x);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              En('${x['en']}', style: enText(15, color: MC.ink)),
              Muted('${x['ar']}', size: 13),
            ]),
          ),
          SpeakButton('${x['en']}'),
        ]),
      );
}

class _QuizCard extends StatelessWidget {
  final int n;
  final Map q;
  final int? picked;
  final void Function(int) onPick;
  const _QuizCard({required this.n, required this.q, required this.picked, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final opts = ((q['options'] as List?) ?? []).map((e) => '$e').toList();
    final ans = _ans(q);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: MS.soft),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('سؤال $n', style: const TextStyle(color: MC.goldDeep, fontWeight: FontWeight.w700, fontSize: 12)),
        const SizedBox(height: 4),
        En('${q['q']}', style: enText(16, color: MC.ink, weight: FontWeight.w600)),
        const SizedBox(height: 10),
        for (final (k, o) in opts.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: picked == null
                  ? MC.bg
                  : (k == ans ? MC.mintSoft : (k == picked ? MC.coralSoft : MC.bg)),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onPick(k),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(children: [
                      Expanded(child: Text(o, style: enText(15, color: MC.ink))),
                      if (picked != null && k == ans) const Icon(Icons.check_circle_rounded, color: MC.ok, size: 20),
                      if (picked == k && k != ans) const Icon(Icons.cancel_rounded, color: MC.bad, size: 20),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        if (picked != null) ...[
          Muted('${q['why_ar'] ?? ''}', size: 13),
          // لماذا كل خيار صحيح أو خاطئ
          for (final (k, w) in ((q['why'] as List?) ?? []).map((e) => '$e').indexed)
            if (k < opts.length && k != ans && w.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.cancel_rounded, size: 15, color: MC.bad.withValues(alpha: k == picked ? 1 : 0.45)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: '${opts[k]}: ', style: enText(13, color: MC.ink, weight: FontWeight.w700)),
                      TextSpan(text: w, style: const TextStyle(color: MC.body, fontSize: 13)),
                    ])),
                  ),
                ]),
              ),
        ],
      ]),
    );
  }
}
