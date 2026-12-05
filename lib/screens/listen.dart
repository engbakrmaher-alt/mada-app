import 'dart:math';

import 'package:flutter/material.dart';

import '../characters.dart';

import '../ai.dart';
import '../diff.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';

/// اسمع واكتب: التطبيق ينطق جملة، وإنت تكتبها، ويقارنها كلمة بكلمة.
class ListenScreen extends StatefulWidget {
  const ListenScreen({super.key});
  @override
  State<ListenScreen> createState() => _ListenScreenState();
}

class _ListenScreenState extends State<ListenScreen> {
  final _rnd = Random();
  final ans = TextEditingController();
  List<Map> items = [];
  int i = 0;
  bool loading = false, finished = false;
  String err = '';
  DiffResult? res;
  final scores = <int>[];
  String topic = '';
  String tab = 'practice';
  bool speaking = false;
  double rate = 1.0; // سرعة الاستماع داخل التمرين: 0.75 | 1 | 1.25 | 1.5
  String? accent; // لهجة التمرين: en-US | en-GB | en-AU | en-IN (حسب أصوات الجهاز)

  static const _indigo = Color(0xFF3F3DBC);

  Future<void> _say({bool slow = false}) async {
    final st = AppScope.read(context).settings;
    setState(() => speaking = true);
    Voice.I.configure(speed: st.voiceSpeed * rate, accent: accent ?? st.accent);
    await Voice.I.say(en, slow: slow);
    Voice.I.configure(speed: st.voiceSpeed, accent: st.accent);
    if (mounted) setState(() => speaking = false);
  }

  @override
  void initState() {
    super.initState();
    ans.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    ans.dispose();
    Voice.I.stopSpeaking();
    super.dispose();
  }

  String get en => '${items[i]['en'] ?? ''}';

  Future<void> load() async {
    final s = AppScope.read(context);
    setState(() {
      loading = true;
      err = '';
    });
    try {
      final theme = Prompts.themes[_rnd.nextInt(Prompts.themes.length)];
      topic = theme;
      final r = await AiService(s.settings)
          .askJson(Prompts.sentences(s.profile ?? Profile(), 'listening', theme), quick: true);
      final List list = r is List ? r : ((r is Map ? r['sentences'] : null) as List? ?? []);
      items = list.whereType<Map>().where((m) => '${m['en'] ?? ''}'.trim().isNotEmpty).toList();
      i = 0;
      res = null;
      finished = false;
      scores.clear();
      ans.clear();
      if (items.isEmpty) err = 'لم تصل الجمل. حاول مرة أخرى.';
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
    if (items.isNotEmpty) _say();
  }

  void check() {
    if (ans.text.trim().isEmpty) return;
    final r = compareText(en, ans.text);
    scores.add(r.percent);
    setState(() => res = r);
  }

  void next() {
    if (i < items.length - 1) {
      setState(() {
        i++;
        res = null;
        ans.clear();
      });
      _say();
      return;
    }
    final s = AppScope.read(context);
    final avg = scores.isEmpty ? 0 : (scores.reduce((a, b) => a + b) / scores.length).round();
    s.addHistory('listen', '$avg%');
    s.addXp(10);
    snack(context, '+10 نقاط 🎧');
    setState(() => finished = true);
  }

  @override
  Widget build(BuildContext context) {
    final avg = scores.isEmpty ? 0 : (scores.reduce((a, b) => a + b) / scores.length).round();
    final active = items.isNotEmpty && !finished;
    final progress = items.isEmpty ? 0.0 : (i + (res != null ? 1 : 0)) / items.length;
    return Container(
      color: const Color(0xFFF3F4FB),
      child: PageBody(padding: const EdgeInsets.fromLTRB(18, 12, 18, 40), children: [
        // بطاقة المشغّل
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [BoxShadow(color: _indigo.withValues(alpha: 0.15), blurRadius: 26, offset: const Offset(0, 12))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              height: 210,
              child: Stack(fit: StackFit.expand, children: [
                const SectionArt(Img.listen),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: AlignmentDirectional.centerEnd,
                      end: AlignmentDirectional.centerStart,
                      colors: [_indigo.withValues(alpha: 0.95), _indigo.withValues(alpha: 0.55), Colors.transparent],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        topic.isEmpty ? 'Listening Lab' : topic,
                        textAlign: TextAlign.right,
                        maxLines: 2,
                        style: enText(24, color: Colors.white, weight: FontWeight.w800, height: 1.15),
                      ),
                    ),
                    Container(width: 40, height: 3, margin: const EdgeInsets.symmetric(vertical: 8), color: MC.gold),
                    const Tx('مختبر الاستماع · Real English', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ]),
                ),
                Center(
                  child: GestureDetector(
                    onTap: active ? () => _say() : (loading ? null : load),
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 18)],
                      ),
                      child: loading
                          ? const Padding(padding: EdgeInsets.all(22), child: CircularProgressIndicator(strokeWidth: 2.5))
                          : Icon(speaking ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded, color: _indigo, size: 40),
                    ),
                  ),
                ),
              ]),
            ),
            // شريط التقدّم مثل مشغّل الصوت
            Container(
              color: const Color(0xFF1F2147),
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(children: [
                  Text('${items.isEmpty ? 0 : i + 1}/${items.isEmpty ? 5 : items.length}', style: enText(12, color: Colors.white70)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: LinearProgressIndicator(
                        value: progress.clamp(0, 1).toDouble(),
                        minHeight: 5,
                        backgroundColor: Colors.white24,
                        valueColor: const AlwaysStoppedAnimation(Color(0xFF8E8CF5)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // اللهجة: للتعوّد على أكثر من نطق
                  PopupMenuButton<String>(
                    tooltip: 'اللهجة',
                    onSelected: (v) {
                      setState(() => accent = v);
                      if (active) _say();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'en-US', child: Tx('أمريكية')),
                      PopupMenuItem(value: 'en-GB', child: Tx('بريطانية')),
                      PopupMenuItem(value: 'en-AU', child: Tx('أسترالية')),
                      PopupMenuItem(value: 'en-IN', child: Tx('هندية')),
                    ],
                    child: Container(
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(99)),
                      child: Text((accent ?? AppScope.of(context).settings.accent).substring(3), style: enText(12.5, color: Colors.white, weight: FontWeight.w700)),
                    ),
                  ),
                  // سرعة الكلام: للتعوّد على الكلام السريع أو للتمهّل
                  PopupMenuButton<double>(
                    tooltip: 'سرعة الكلام',
                    initialValue: rate,
                    onSelected: (v) {
                      setState(() => rate = v);
                      if (active) _say();
                    },
                    itemBuilder: (_) => [
                      for (final r in const [0.75, 1.0, 1.25, 1.5])
                        PopupMenuItem(value: r, child: Text('${r}x  ${r < 1 ? '(أبطأ)' : r > 1 ? '(أسرع)' : '(عادي)'}', textDirection: TextDirection.ltr)),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(99)),
                      child: Text('${rate}x', style: enText(12.5, color: Colors.white, weight: FontWeight.w700)),
                    ),
                  ),
                  IconButton(
                    tooltip: 'أبطأ',
                    onPressed: active ? () => _say(slow: true) : null,
                    icon: const Icon(Icons.slow_motion_video_rounded, color: Colors.white),
                  ),
                  IconButton(
                    tooltip: 'أعد',
                    onPressed: active ? () => _say() : null,
                    icon: const Icon(Icons.replay_rounded, color: Colors.white),
                  ),
                ]),
              ),
            ),
            // التبويبات
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(children: [
                for (final t in const [('practice', 'التمرين', Icons.edit_note_rounded), ('transcript', 'النص', Icons.subject_rounded), ('vocab', 'الكلمات', Icons.menu_book_rounded)])
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => tab = t.$1),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(children: [
                          Icon(t.$3, color: tab == t.$1 ? _indigo : MC.muted, size: 22),
                          Text(t.$2, style: TextStyle(color: tab == t.$1 ? _indigo : MC.muted, fontSize: 12, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            height: 3,
                            width: tab == t.$1 ? 28 : 0,
                            decoration: BoxDecoration(color: _indigo, borderRadius: BorderRadius.circular(9)),
                          ),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        if (tab == 'transcript')
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Tx('النص', style: display(16)),
              const SizedBox(height: 8),
              if (items.isEmpty) const Muted('ابدأ التمرين ليظهر النص هنا.'),
              for (final (k, it) in items.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    CircleAvatar(radius: 13, backgroundColor: k < i || finished ? _indigo : MC.line,
                        child: Text('${k + 1}', style: const TextStyle(color: Colors.white, fontSize: 12))),
                    const SizedBox(width: 10),
                    Expanded(
                      child: k < i || finished || (k == i && res != null)
                          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              En('${it['en']}', style: enText(15, color: MC.ink)),
                              if (AppScope.of(context).settings.showTranslation) Muted('${it['ar'] ?? ''}', size: 12.5),
                            ])
                          : const Tx('•••  استمع واكتب أولًا', style: TextStyle(color: MC.muted)),
                    ),
                    if (k < i || finished || (k == i && res != null)) SpeakButton('${it['en']}'),
                  ]),
                ),
            ]),
          )
        else if (tab == 'vocab')
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Tx('كلمات من التمرين', style: display(16)),
              const SizedBox(height: 8),
              if (items.isEmpty) const Muted('ابدأ التمرين أولًا.'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final w in {
                  for (final it in items.take(finished ? items.length : i + (res != null ? 1 : 0)))
                    ...'${it['en']}'.replaceAll(RegExp(r'[^A-Za-z\s\x27-]'), '').split(' ').where((w) => w.length > 5)
                })
                  ActionChip(
                    label: Text(w, style: enText(14, color: MC.ink)),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: MC.line),
                    onPressed: () => Voice.I.say(w),
                  ),
              ]),
            ]),
          )
        else if (items.isEmpty || finished)
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (finished) ...[
                BigScore('$avg%', 'متوسط دقتك في الاستماع'),
                const SizedBox(height: 14),
              ] else
                const Tx('ستسمع خمس جمل قصيرة. اكتب كل جملة كما سمعتها، وسنقارنها كلمة بكلمة.', style: TextStyle(height: 1.7)),
              const SizedBox(height: 12),
              GradientButton(
                label: loading ? 'جارٍ تجهيز الجمل…' : (finished ? 'خمس جمل جديدة' : 'ابدأ الاستماع'),
                icon: Icons.headphones_rounded,
                busy: loading,
                gradient: const LinearGradient(colors: [Color(0xFF5B59E0), _indigo]),
                onPressed: load,
              ),
              ErrorText(err),
            ]),
          )
        else
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Tx('اكتب ما سمعته', style: display(16)),
              const SizedBox(height: 10),
              Directionality(
                textDirection: TextDirection.ltr,
                child: TextField(
                  controller: ans,
                  enabled: res == null,
                  minLines: 2,
                  maxLines: 4,
                  onSubmitted: (_) => check(),
                  decoration: const InputDecoration(hintText: 'Type what you hear…'),
                ),
              ),
              const SizedBox(height: 12),
              if (res == null)
                GradientButton(
                  label: 'تحقّق',
                  icon: Icons.check_rounded,
                  gradient: const LinearGradient(colors: [Color(0xFF5B59E0), _indigo]),
                  onPressed: ans.text.trim().isEmpty ? null : check,
                )
              else ...[
                BigScore('${res!.percent}%', res!.percent == 100 ? 'ممتاز! كل الكلمات صحيحة 👏' : 'الكلمات الحمراء فاتتك أو كتبتها خطأً'),
                const SizedBox(height: 12),
                DiffView(words: res!.target, extra: res!.extra),
                const SizedBox(height: 8),
                if (AppScope.of(context).settings.showTranslation) Muted('${items[i]['ar'] ?? ''}'),
                const SizedBox(height: 14),
                GradientButton(
                  label: i < items.length - 1 ? 'الجملة التالية' : 'إنهاء',
                  icon: Icons.arrow_back_rounded,
                  gradient: const LinearGradient(colors: [Color(0xFF5B59E0), _indigo]),
                  onPressed: next,
                ),
              ],
            ]),
          ),
      ]),
    );
  }
}
