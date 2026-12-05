import 'dart:convert';

import 'package:flutter/material.dart';

import '../ai.dart';
import '../placement_data.dart';
import '../prompts.dart';
import '../reading_data.dart';
import '../rewards.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import 'notes.dart';
import 'studio.dart';

// =====================================================================
// 📚 مكتبة القراءة المتدرّجة:
//   • نصوص من القصة القصيرة إلى المقال الأكاديمي (4.3)
//   • قاموس فوري: اضغط أي كلمة لمعناها في سياق جملتها (10.3)
//   • قصص بنهايات تفاعلية (3.9)
// =====================================================================

const genreAr = {'story': 'قصة', 'news': 'خبر', 'article': 'مقال', 'academic': 'أكاديمي'};
const _levels = ['pa1', 'a1', 'a2', 'b1', 'b2', 'c1', 'c2'];

/// هل المحتوى مقفل بمكافأة لم تُفتح بعد؟ يعرض رسالة ويرجع true إن كان مقفلًا
bool lockedGuard(BuildContext context, Map data) {
  final id = '${data['locked'] ?? ''}';
  if (id.isEmpty) return false;
  final s = AppScope.read(context);
  if (s.isUnlocked(id)) return false;
  final r = rewardById(id);
  final can = r != null && s.xp >= r.xp;
  showDialog(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.lock_rounded, color: MC.goldDeep, size: 36),
      title: Text(r?.title ?? 'محتوى مقفل'),
      content: Text(can
          ? 'وصلت إلى ${r.xp} نقطة! افتح هذه المكافأة الآن.'
          : 'تُفتح هذه المكافأة عندما يصل مجموع نقاطك إلى ${r?.xp ?? 0} نقطة. معك الآن ${s.xp}.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Tx('حسنًا')),
        if (can)
          FilledButton(
            onPressed: () {
              s.unlock(id);
              Navigator.pop(c);
              snack(context, '🎁 فُتحت: ${r.title}');
            },
            child: const Tx('افتحها'),
          ),
      ],
    ),
  );
  return true;
}

class ReadingLabScreen extends StatefulWidget {
  const ReadingLabScreen({super.key});
  @override
  State<ReadingLabScreen> createState() => _ReadingLabScreenState();
}

class _ReadingLabScreenState extends State<ReadingLabScreen> {
  String? filter; // مستوى العرض
  late String level = AppScope.read(context).profile?.level ?? 'b1';
  String genre = 'article';
  final topic = TextEditingController();
  final branchTopic = TextEditingController();
  bool busy = false, busyB = false;
  String err = '', errB = '';

  @override
  void dispose() {
    topic.dispose();
    branchTopic.dispose();
    super.dispose();
  }

  Future<void> make() async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.gradedReading(s.profile ?? Profile(), level, genre, topic.text));
      if (r is! Map || '${r['text'] ?? ''}'.trim().isEmpty) throw AiError('لم يصل النص. حاول مرة أخرى.');
      final data = Map<String, dynamic>.from(r)
        ..['id'] = 'ai_${DateTime.now().millisecondsSinceEpoch}'
        ..['level'] = level
        ..['genre'] = genre
        ..['d'] = dayKey();
      s.saveReading(data);
      if (mounted) openReader(context, data);
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> makeBranch() async {
    final s = AppScope.read(context);
    setState(() {
      busyB = true;
      errB = '';
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.branchStory(s.profile ?? Profile(), branchTopic.text));
      if (r is! Map || r['choices'] is! List) throw AiError('لم تصل القصة. حاول مرة أخرى.');
      final data = Map<String, dynamic>.from(r)..['id'] = 'bai_${DateTime.now().millisecondsSinceEpoch}';
      if (mounted) openPage(context, 'قصة تفاعلية', BranchStoryPage(data: data));
    } catch (e) {
      setState(() => errB = errText(e));
    } finally {
      if (mounted) setState(() => busyB = false);
    }
  }

  Widget _card(Map r, {bool saved = false}) {
    final s = AppScope.of(context);
    final locked = '${r['locked'] ?? ''}'.isNotEmpty && !s.isUnlocked('${r['locked']}');
    final done = s.doneStories.contains('${r['id']}');
    final lv = '${r['level'] ?? ''}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => openReader(context, Map<String, dynamic>.from(r)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: (locked ? MC.line : MC.violet).withValues(alpha: 0.16), borderRadius: BorderRadius.circular(16)),
                child: locked
                    ? const Icon(Icons.lock_rounded, color: MC.muted)
                    : Text(lv.toUpperCase().replaceAll('PA1', 'Pre'), style: enText(15, weight: FontWeight.w800, color: MC.violet)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text('${r['title'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: enText(16, weight: FontWeight.w800)),
                  ),
                  Text('${r['title_ar'] ?? ''} · ${genreAr[r['genre']] ?? ''}${saved ? ' · ${r['d'] ?? ''}' : ''}',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: MC.muted, fontSize: 12.5)),
                ]),
              ),
              if (done) const Icon(Icons.check_circle_rounded, color: MC.ok, semanticLabel: 'مكتمل'),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final list = builtInReadings.where((r) => filter == null || r['level'] == filter).toList();
    final saved = s.readings.where((r) => filter == null || r['level'] == filter).toList();
    return PageBody(children: [
      Panel(
        gradient: MG.candy,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Tx('مكتبة القراءة المتدرّجة', style: display(22, weight: FontWeight.w800)),
          const Tx('من القصة القصيرة إلى المقال الأكاديمي. اضغط أي كلمة لترى معناها في جملتها، واحفظها بلمسة.',
              style: TextStyle(color: MC.body, fontSize: 13.5, height: 1.6)),
        ]),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: ChoiceChip(label: const Tx('الكل'), selected: filter == null, onSelected: (_) => setState(() => filter = null)),
          ),
          for (final l in _levels)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: ChoiceChip(label: Text(levelAr[l] ?? l), selected: filter == l, onSelected: (_) => setState(() => filter = l)),
            ),
        ]),
      ),
      const SizedBox(height: 14),
      const SectionTitle('اكتب لي نصًا على مقاسي'),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Tx('المستوى', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final l in _levels)
              ChoiceChip(label: Text(levelAr[l] ?? l), selected: level == l, onSelected: (_) => setState(() => level = l)),
          ]),
          const SizedBox(height: 10),
          const Tx('النوع', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Choice<String>(options: [for (final g in genreAr.entries) (g.key, g.value)], value: genre, onChanged: (v) => setState(() => genre = v)),
          const SizedBox(height: 10),
          TextField(controller: topic, decoration: const InputDecoration(hintText: 'الموضوع (اختياري): الفضاء، كرة القدم، الذكاء الاصطناعي…')),
          const SizedBox(height: 10),
          GradientButton(label: 'اكتب النص', icon: Icons.auto_awesome_rounded, busy: busy, onPressed: make),
          ErrorText(err),
        ]),
      ),
      const SectionTitle('نصوص المكتبة'),
      if (list.isEmpty) const Panel(child: Muted('لا توجد نصوص مضمّنة لهذا المستوى؛ اطلب نصًا جديدًا من الأعلى.')),
      for (final r in list) _card(r),
      if (saved.isNotEmpty) ...[
        const SectionTitle('نصوصك المحفوظة'),
        for (final r in saved) _card(r, saved: true),
      ],
      const SizedBox(height: 6),
      const SectionTitle('قصص بنهايات تفاعلية'),
      const Muted('اقرأ البداية، ثم اختر ما يفعله البطل، واكتشف نهايتك. يمكنك تجربة كل النهايات.', size: 13),
      const SizedBox(height: 8),
      for (final b in builtInBranches) _branchCard(b),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(controller: branchTopic, decoration: const InputDecoration(hintText: 'فكرة قصة جديدة (اختياري): رحلة، لغز، مدرسة…')),
          const SizedBox(height: 10),
          GradientButton(label: 'اصنع قصة تفاعلية', icon: Icons.alt_route_rounded, busy: busyB, onPressed: makeBranch),
          ErrorText(errB),
        ]),
      ),
    ]);
  }

  Widget _branchCard(Map b) {
    final s = AppScope.of(context);
    final locked = '${b['locked'] ?? ''}'.isNotEmpty && !s.isUnlocked('${b['locked']}');
    final done = s.doneStories.contains('${b['id']}');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            if (lockedGuard(context, b)) return;
            openPage(context, 'قصة تفاعلية', BranchStoryPage(data: Map<String, dynamic>.from(b)));
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Icon(locked ? Icons.lock_rounded : Icons.alt_route_rounded, color: locked ? MC.muted : MC.coral, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${b['title_ar'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  Directionality(textDirection: TextDirection.ltr, child: Text('${b['title'] ?? ''}', style: enText(13, color: MC.muted))),
                  if (locked) Text('مكافأة: تُفتح عند ${rewardById('${b['locked']}')?.xp ?? 0} نقطة', style: const TextStyle(color: MC.goldDeep, fontSize: 12)),
                ]),
              ),
              if (done) const Icon(Icons.check_circle_rounded, color: MC.ok, semanticLabel: 'مكتملة'),
            ]),
          ),
        ),
      ),
    );
  }
}

/// يفتح القارئ (مع التحقق من القفل)
void openReader(BuildContext context, Map<String, dynamic> data) {
  if (lockedGuard(context, data)) return;
  openPage(context, 'القراءة', ReaderPage(data: data));
}

// ------------------------------------------------------------ نص تفاعلي
/// نص إنجليزي كل كلماته قابلة للضغط لمعرفة معناها في سياق جملتها
class TappableText extends StatelessWidget {
  final String text;
  final double size;
  final Set<String> highlight; // كلمات المسرد تُميَّز بخط
  const TappableText(this.text, {super.key, this.size = 17, this.highlight = const {}});

  @override
  Widget build(BuildContext context) {
    final paras = text.split(RegExp(r'\n\s*\n')).where((p) => p.trim().isNotEmpty).toList();
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final p in paras)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Wrap(children: [
              for (final sent in p.trim().split(RegExp(r'(?<=[.!?]["”]?)\s+')))
                for (final w in sent.split(RegExp(r'\s+')).where((x) => x.isNotEmpty)) _word(context, w, sent),
            ]),
          ),
      ]),
    );
  }

  Widget _word(BuildContext context, String w, String sentence) {
    final clean = w.replaceAll(RegExp(r"^[^A-Za-z']+|[^A-Za-z']+$"), '');
    final hl = clean.isNotEmpty && highlight.contains(clean.toLowerCase());
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: clean.isEmpty ? null : () => showWordSheet(context, clean, sentence),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
        child: Text('$w ',
            style: enText(size, height: 1.5).copyWith(
              decoration: hl ? TextDecoration.underline : null,
              decorationColor: MC.goldDeep,
              decorationThickness: 2,
            )),
      ),
    );
  }
}

/// القاموس الفوري: معنى الكلمة في جملتها، مع النطق والحفظ
Future<void> showWordSheet(BuildContext context, String w, String sentence) async {
  final s = AppScope.read(context);
  final key = 'rw:${w.toLowerCase()}:${sentence.hashCode}';
  Future<Map> load() async {
    if (s.cache.containsKey(key)) {
      try {
        return jsonDecode(s.cache[key]!) as Map;
      } catch (_) {}
    }
    final r = await AiService(s.settings).askJson(Prompts.filmWord(w, sentence), quick: true);
    if (r is! Map) throw AiError('وصل الرد بشكل غير متوقع.');
    s.putCache(key, jsonEncode(r));
    return r;
  }

  Voice.I.say(w);
  await showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: FutureBuilder<Map>(
          future: load(),
          builder: (ctx, snap) {
            final m = snap.data;
            final saved = s.words.any((x) => x.word.toLowerCase() == '${m?['base'] ?? w}'.toLowerCase());
            return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(
                  child: Text('${m?['base'] ?? w}', textDirection: TextDirection.ltr, style: enText(26, weight: FontWeight.w800)),
                ),
                IconButton(tooltip: 'استمع', onPressed: () => Voice.I.say('${m?['base'] ?? w}'), icon: const Icon(Icons.volume_up_rounded, color: MC.teal)),
              ]),
              if ('${m?['pos'] ?? ''}'.isNotEmpty) Text('${m!['pos']}', textDirection: TextDirection.ltr, style: enText(13, color: MC.muted)),
              const SizedBox(height: 6),
              if (snap.connectionState == ConnectionState.waiting)
                const Padding(padding: EdgeInsets.all(14), child: Center(child: CircularProgressIndicator()))
              else if (snap.hasError)
                ErrorText(errText(snap.error!))
              else if (m != null) ...[
                Text('${m['ar'] ?? ''}', style: display(20, color: MC.violet)),
                if ('${m['example'] ?? ''}'.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: MC.bg, borderRadius: BorderRadius.circular(14)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text('${m['example']}', textDirection: TextDirection.ltr, style: enText(15)),
                      Text('${m['example_ar'] ?? ''}', style: const TextStyle(color: MC.muted)),
                    ]),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: saved
                      ? null
                      : () {
                          s.addWords([Word.fromAi({...m, 'word': m['base'] ?? w})]);
                          Navigator.pop(ctx);
                          snack(context, 'حُفظت «${m['base'] ?? w}» في كلماتك');
                        },
                  icon: Icon(saved ? Icons.check_rounded : Icons.bookmark_add_rounded),
                  label: Text(saved ? 'محفوظة في كلماتك' : 'احفظ في كلماتي'),
                ),
              ],
            ]);
          },
        ),
      ),
    ),
  );
}

// ------------------------------------------------------------ صفحة القراءة
class ReaderPage extends StatefulWidget {
  final Map<String, dynamic> data;
  const ReaderPage({super.key, required this.data});
  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  bool reading = false, showQ = false;
  double size = 17;

  Map get d => widget.data;

  @override
  void dispose() {
    Voice.I.stopSpeaking();
    super.dispose();
  }

  Future<void> readAloud() async {
    if (reading) {
      Voice.I.stopSpeaking();
      setState(() => reading = false);
      return;
    }
    setState(() => reading = true);
    for (final p in '${d['text']}'.split(RegExp(r'\n\s*\n'))) {
      if (!mounted || !reading) break;
      await Voice.I.say(p.trim());
    }
    if (mounted) setState(() => reading = false);
  }

  @override
  Widget build(BuildContext context) {
    final gl = ((d['glossary'] as List?) ?? []).whereType<Map>().toList();
    final items = ((d['items'] as List?) ?? []).whereType<Map>().toList();
    final words = '${d['text']}'.split(RegExp(r'\s+')).length;
    return PageBody(children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Directionality(textDirection: TextDirection.ltr, child: Text('${d['title'] ?? ''}', style: enText(23, weight: FontWeight.w800))),
            Text('${d['title_ar'] ?? ''}', style: const TextStyle(color: MC.muted)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              Pill(levelAr['${d['level']}'] ?? '${d['level'] ?? ''}', icon: Icons.flag_rounded),
              Pill(genreAr['${d['genre']}'] ?? '', bg: MC.skySoft, fg: MC.deep),
              Pill('$words كلمة · ${(words / 150).ceil()} د', bg: MC.goldPale, fg: MC.goldDeep, icon: Icons.schedule_rounded),
            ]),
          ]),
        ),
        NoteButton('قراءة: ${d['title'] ?? ''}'),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        FilledButton.tonalIcon(
          onPressed: readAloud,
          icon: Icon(reading ? Icons.stop_rounded : Icons.headphones_rounded),
          label: Text(reading ? 'إيقاف' : 'استمع إلى النص'),
        ),
        const Spacer(),
        IconButton(tooltip: 'تصغير الخط', onPressed: size > 14 ? () => setState(() => size -= 1) : null, icon: const Icon(Icons.text_decrease_rounded)),
        IconButton(tooltip: 'تكبير الخط', onPressed: size < 24 ? () => setState(() => size += 1) : null, icon: const Icon(Icons.text_increase_rounded)),
      ]),
      Panel(
        child: TappableText('${d['text'] ?? ''}', size: size, highlight: {for (final g in gl) '${g['en']}'.toLowerCase()}),
      ),
      const Muted('💡 اضغط أي كلمة لترى معناها في هذه الجملة. الكلمات المسطّرة في المسرد أدناه.', size: 12.5),
      if (gl.isNotEmpty) ...[
        const SizedBox(height: 12),
        const SectionTitle('المسرد'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final g in gl)
            Tooltip(
              message: '${g['ar']}',
              child: ActionChip(
                label: Text('${g['en']} · ${g['ar']}'),
                onPressed: () => Voice.I.say('${g['en']}'),
              ),
            ),
        ]),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () {
              final s = AppScope.read(context);
              s.addWords([for (final g in gl) Word(word: '${g['en']}', ar: '${g['ar']}', date: dayKey())]);
              snack(context, 'أُضيفت كلمات المسرد إلى كلماتك');
            },
            icon: const Icon(Icons.library_add_rounded),
            label: const Tx('احفظ المسرد كله'),
          ),
        ),
      ],
      if (items.isNotEmpty) ...[
        const SectionTitle('اختبر فهمك'),
        if (!showQ)
          GradientButton(label: 'أنهيت القراءة: أرني الأسئلة', icon: Icons.quiz_rounded, onPressed: () => setState(() => showQ = true))
        else
          McqList(
            items: items,
            skill: 'read',
            mistakeType: 'grammar',
            onDone: (sc, t) {
              final s = AppScope.read(context);
              s.finishStory('${d['id']}');
              s.addHistory('reading', '$sc/$t');
              s.addXp(10);
              snack(context, '+10 نقاط 📖');
            },
          ),
      ],
    ]);
  }
}

// ------------------------------------------------------------ قصة تفاعلية
class BranchStoryPage extends StatefulWidget {
  final Map<String, dynamic> data;
  const BranchStoryPage({super.key, required this.data});
  @override
  State<BranchStoryPage> createState() => _BranchStoryPageState();
}

class _BranchStoryPageState extends State<BranchStoryPage> {
  int? chosen;
  final tried = <int>{};
  bool answered = false;

  Map get d => widget.data;

  void choose(int i) {
    setState(() {
      chosen = i;
      tried.add(i);
    });
    final s = AppScope.read(context);
    if (tried.length == 1) {
      s.finishStory('${d['id']}');
      s.addXp(8);
    }
    if (tried.length == 3) snack(context, '🌟 اكتشفت كل النهايات!');
  }

  @override
  Widget build(BuildContext context) {
    final ch = ((d['choices'] as List?) ?? []).whereType<Map>().toList();
    final items = ((d['items'] as List?) ?? []).whereType<Map>().toList();
    return PageBody(children: [
      Text('${d['title_ar'] ?? ''}', style: display(22, weight: FontWeight.w800)),
      Directionality(textDirection: TextDirection.ltr, child: Text('${d['title'] ?? ''}', style: enText(15, color: MC.muted))),
      const SizedBox(height: 10),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: IconButton(tooltip: 'استمع', onPressed: () => Voice.I.say('${d['start']}'), icon: const Icon(Icons.volume_up_rounded)),
          ),
          TappableText('${d['start'] ?? ''}'),
        ]),
      ),
      if (items.isNotEmpty && !answered) ...[
        const SectionTitle('قبل أن تختار: هل فهمت البداية؟'),
        McqList(items: items, skill: 'read', onDone: (sc, t) => setState(() => answered = true)),
      ],
      if (items.isEmpty || answered) ...[
        const SizedBox(height: 4),
        Panel(
          gradient: MG.candy,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Icon(Icons.alt_route_rounded, color: MC.coral),
              const SizedBox(width: 8),
              Expanded(child: Text('${d['question_ar'] ?? 'ماذا يحدث بعد ذلك؟'}', style: display(18, weight: FontWeight.w800))),
            ]),
            const SizedBox(height: 10),
            for (final (i, c) in ch.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: chosen == i ? MC.coral.withValues(alpha: 0.12) : Colors.white,
                    padding: const EdgeInsets.all(12),
                    alignment: AlignmentDirectional.centerStart,
                  ),
                  onPressed: () => choose(i),
                  child: Row(children: [
                    if (tried.contains(i)) const Icon(Icons.check_rounded, size: 18, color: MC.ok),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Directionality(textDirection: TextDirection.ltr, child: Text('${c['label'] ?? ''}', style: enText(15.5, weight: FontWeight.w700))),
                        Text('${c['label_ar'] ?? ''}', style: const TextStyle(color: MC.muted, fontSize: 12.5)),
                      ]),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
      ],
      if (chosen != null && chosen! < ch.length) ...[
        const SectionTitle('نهايتك'),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(tooltip: 'استمع', onPressed: () => Voice.I.say('${ch[chosen!]['ending']}'), icon: const Icon(Icons.volume_up_rounded)),
            ),
            TappableText('${ch[chosen!]['ending'] ?? ''}'),
            if ('${ch[chosen!]['moral_ar'] ?? ''}'.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: MC.goldPale, borderRadius: BorderRadius.circular(14)),
                child: Text('✨ ${ch[chosen!]['moral_ar']}', style: const TextStyle(fontWeight: FontWeight.w700, height: 1.6)),
              ),
          ]),
        ),
        if (tried.length < ch.length) const Muted('جرّب اختيارًا آخر لتكتشف نهاية مختلفة.', size: 13),
      ],
    ]);
  }
}
