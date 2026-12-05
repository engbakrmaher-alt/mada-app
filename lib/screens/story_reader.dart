import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ai.dart';
import '../characters.dart';
import '../prompts.dart';
import '../state.dart';
import '../stories_data.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import 'story_cinema.dart';
import 'stories.dart';

/// قارئ القصة: اقرأ، واستمع، واكتب.
class StoryReaderScreen extends StatefulWidget {
  final Map<String, dynamic> story;
  const StoryReaderScreen({super.key, required this.story});
  @override
  State<StoryReaderScreen> createState() => _StoryReaderScreenState();
}

class _StoryReaderScreenState extends State<StoryReaderScreen> {
  String mode = 'read';
  bool playing = false, slow = true, busy = false, rewarded = false;
  int sentence = -1;
  int? picked;
  String err = '';
  Map? feedback;
  final writeCtrl = TextEditingController();

  Map<String, dynamic> get st => widget.story;
  List<String> get paragraphs => (st['paragraphs'] as List? ?? const []).map((e) => '$e').toList();
  List<(String, String)> get vocab => (st['vocab'] as List? ?? const [])
      .whereType<Map>()
      .map((v) => ('${v['en'] ?? ''}', '${v['ar'] ?? ''}'))
      .where((v) => v.$1.isNotEmpty)
      .toList();
  Map get question => st['question'] is Map ? st['question'] as Map : const {};

  late final List<List<String>> sentences = [
    for (final p in paragraphs) p.split(RegExp(r'(?<=[.!?]["”]?)\s+')).where((x) => x.trim().isNotEmpty).toList()
  ];
  List<String> get flat => [for (final p in sentences) ...p];

  @override
  void dispose() {
    playing = false;
    Voice.I.stopSpeaking();
    writeCtrl.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ الاستماع
  Future<void> togglePlay() async {
    if (playing) {
      setState(() => playing = false);
      await Voice.I.stopSpeaking();
      return;
    }
    setState(() {
      playing = true;
      if (sentence < 0 || sentence >= flat.length - 1) sentence = 0;
    });
    for (var k = sentence; k < flat.length; k++) {
      if (!mounted || !playing) return;
      setState(() => sentence = k);
      await Voice.I.say(flat[k], slow: slow);
    }
    if (mounted) setState(() => playing = false);
  }

  // ------------------------------------------------------------ الكلمات
  void showWord(String en, String ar) {
    Voice.I.say(en);
    final s = AppScope.read(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: MC.line, borderRadius: BorderRadius.circular(9)))),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(child: Text(en, textDirection: TextDirection.ltr, style: enText(30, weight: FontWeight.w600))),
              SpeakButton(en),
            ]),
            Text(ar, style: display(20, color: MC.teal)),
            const SizedBox(height: 18),
            GradientButton(
              label: 'أضف إلى كلماتي',
              icon: Icons.bookmark_add_rounded,
              onPressed: () {
                s.addWords([Word(word: en, ar: ar, date: dayKey())]);
                Navigator.pop(ctx);
                snack(context, 'أُضيفت إلى كلماتي ✓');
              },
            ),
          ]),
        ),
      ),
    );
  }

  List<InlineSpan> _spans(String text, bool hl) {
    final base = enText(18, weight: FontWeight.w400, color: MC.ink, height: 1.85)
        .copyWith(backgroundColor: hl ? MC.tealSoft : null);
    final lower = text.toLowerCase();
    final spans = <InlineSpan>[];
    var i = 0;
    while (i < text.length) {
      var best = -1;
      (String, String)? hit;
      for (final v in vocab) {
        final idx = lower.indexOf(v.$1.toLowerCase(), i);
        if (idx >= 0 && (best < 0 || idx < best)) {
          best = idx;
          hit = v;
        }
      }
      if (best < 0 || hit == null) {
        spans.add(TextSpan(text: text.substring(i), style: base));
        break;
      }
      if (best > i) spans.add(TextSpan(text: text.substring(i, best), style: base));
      final word = text.substring(best, best + hit.$1.length);
      final h = hit;
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: GestureDetector(
          onTap: () => showWord(h.$1, h.$2),
          child: Container(
            decoration: BoxDecoration(
              color: hl ? MC.tealSoft : null,
              border: const Border(bottom: BorderSide(color: MC.gold, width: 2)),
            ),
            child: Text(word, style: base.copyWith(fontWeight: FontWeight.w600, color: MC.teal)),
          ),
        ),
      ));
      i = best + hit.$1.length;
    }
    return spans;
  }

  Widget _storyText() {
    var k = 0;
    final paras = <Widget>[];
    for (final para in sentences) {
      final spans = <InlineSpan>[];
      for (final sen in para) {
        spans.addAll(_spans(sen, mode == 'listen' && k == sentence));
        spans.add(TextSpan(text: ' ', style: enText(18)));
        k++;
      }
      paras.add(Padding(padding: const EdgeInsets.only(bottom: 14), child: Text.rich(TextSpan(children: spans))));
    }
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: paras),
    );
  }

  // ------------------------------------------------------------ الكتابة
  Future<void> checkWriting() async {
    final text = writeCtrl.text.trim();
    if (RegExp(r'\S+').allMatches(text).length < 8) {
      setState(() => err = 'اكتب ثماني كلمات على الأقل ليكون التصحيح مفيدًا.');
      return;
    }
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings)
          .askJson(Prompts.storyWrite(s.profile ?? Profile(), '${st['title']}', '${st['write_ar'] ?? ''}', text));
      if (r is Map) {
        feedback = r;
        s.addHistory('story', '${r['level'] ?? ''}');
        if (!s.done('write')) {
          if (mounted) snack(context, s.award(20, 'write'));
        } else {
          s.addXp(5);
        }
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void finish() {
    final s = AppScope.read(context);
    if (!rewarded) {
      rewarded = true;
      s.finishStory('${st['id']}');
      s.addXp(10);
      snack(context, 'أحسنت! أنهيت القصة +10 نقاط');
    }
    final i = builtInStories.indexWhere((x) => x['id'] == st['id']);
    final next = (st['id'] == 'lost_star_1' && i >= 0) ? builtInStories[i + 1] : null;
    if (next != null) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => StoryReaderScreen(story: next)));
    } else {
      Navigator.of(context).pop();
    }
  }

  // ------------------------------------------------------------ الواجهة
  Widget _header() {
    final adventure = st['category'] == 'adventure';
    return SizedBox(
      height: 290,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
        child: Stack(children: [
          Positioned.fill(child: StoryCover(category: '${st['category']}')),
          if (adventure)
            const Positioned(left: 190, top: 120, child: Sohail(size: 80, arm: -100, talking: true)),
          const Positioned(left: 40, bottom: 18, child: Rahhal(size: 104, showStar: false)),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  IconButton(tooltip: 'رجوع', 
                    style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.18)),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_forward_rounded, color: Colors.white),
                  ),
                  const Spacer(),
                  Flexible(
                    flex: 6,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text('${st['title']}',
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.left,
                          style: enText(21, weight: FontWeight.w600, color: Colors.white)
                              .copyWith(shadows: const [Shadow(color: Colors.black38, blurRadius: 8)])),
                      Text('${st['title_ar'] ?? ''}',
                          textAlign: TextAlign.left,
                          style: const TextStyle(color: Colors.white, fontSize: 12, shadows: [Shadow(color: Colors.black38, blurRadius: 8)])),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _tabs() {
    const items = [('read', Icons.menu_book_rounded, 'اقرأ'), ('listen', Icons.headphones_rounded, 'استمع'), ('write', Icons.edit_rounded, 'اكتب')];
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: MS.soft),
      child: Row(children: [
        for (final it in items)
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => mode = it.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 42,
                decoration: BoxDecoration(
                  gradient: mode == it.$1 ? MG.ocean : null,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(it.$2, size: 18, color: mode == it.$1 ? Colors.white : MC.body),
                  const SizedBox(width: 6),
                  Text(it.$3,
                      style: TextStyle(
                          color: mode == it.$1 ? Colors.white : MC.body,
                          fontWeight: mode == it.$1 ? FontWeight.w600 : FontWeight.w400)),
                ]),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _player() => Panel(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          GestureDetector(
            onTap: togglePlay,
            child: Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(gradient: MG.gold, shape: BoxShape.circle),
              child: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: MC.night, size: 28),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: _Wave(active: playing)),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => setState(() => slow = !slow),
            child: Pill(slow ? '0.75×' : '1×'),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final options = (question['options'] as List? ?? const []).map((e) => '$e').toList();
    final answer = (question['answer'] as num?)?.toInt() ?? -1;

    return Scaffold(
      backgroundColor: MC.bg,
      body: ListView(padding: EdgeInsets.zero, children: [
        _header(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                // مشاهدة القصة كفيلم كرتوني
                Material(
                  color: Colors.transparent,
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFFF9A44), Color(0xFFB35CE0), Color(0xFF6A5CF0)]),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StoryCinemaScreen(story: st))),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        child: Row(children: [
                          CircleAvatar(radius: 20, backgroundColor: Colors.white, child: Icon(Icons.play_arrow_rounded, color: Color(0xFF6A5CF0))),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Tx('شاهد القصة كفيلم كرتوني', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                              Tx('مشاهد متحركة بصوت الراوي وترجمة كلمة بكلمة', style: TextStyle(color: Colors.white, fontSize: 12)),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _tabs(),
                const SizedBox(height: 14),
                if (mode == 'listen') _player(),
                if (mode != 'write')
                  Panel(child: _storyText())
                else ...[
                  Panel(
                    gradient: MG.plum,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Tx('ماذا بعد؟', style: display(18, color: Colors.white)),
                      const SizedBox(height: 6),
                      Text('${st['write_ar'] ?? 'اكتب ثلاث جمل عن القصة.'}',
                          style: const TextStyle(color: Color(0xFFDCD3F5), fontSize: 14, height: 1.6)),
                      const SizedBox(height: 12),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: TextField(
                          controller: writeCtrl,
                          minLines: 4,
                          maxLines: 10,
                          style: enText(16, weight: FontWeight.w400),
                          decoration: InputDecoration(hintText: '${st['write_starter'] ?? 'Write here'}…'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      GradientButton(
                        label: busy ? 'سُهيل يقرأ ما كتبت…' : 'صحّح كتابتي',
                        gradient: MG.coral,
                        busy: busy,
                        onPressed: checkWriting,
                      ),
                    ]),
                  ),
                  ErrorText(err),
                  if (feedback != null) _feedback(feedback!),
                ],
                const SizedBox(height: 4),
                Tx('كلمات هذه القصة', style: display(16)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final v in vocab)
                    ActionChip(
                      onPressed: () => showWord(v.$1, v.$2),
                      backgroundColor: Colors.white,
                      label: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(v.$1, textDirection: TextDirection.ltr, style: enText(14, weight: FontWeight.w600)),
                        const SizedBox(width: 6),
                        Text(v.$2, style: const TextStyle(fontSize: 13, color: MC.body)),
                      ]),
                    ),
                ]),
                const SizedBox(height: 18),
                if (options.isNotEmpty)
                  Panel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const Tx('سؤال سريع', style: TextStyle(color: MC.muted, fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      Text('${question['q'] ?? ''}',
                          textDirection: TextDirection.ltr, style: enText(18, weight: FontWeight.w600)),
                      const SizedBox(height: 10),
                      for (var k = 0; k < options.length; k++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _Option(
                            text: options[k],
                            state: picked == null ? 0 : (k == answer ? 1 : (k == picked ? -1 : 0)),
                            onTap: () {
                              if (picked != null) return;
                              setState(() => picked = k);
                              if (k == answer) AppScope.read(context).addXp(3);
                            },
                          ),
                        ),
                    ]),
                  ),
                const SizedBox(height: 4),
                GradientButton(
                  label: st['id'] == 'lost_star_1' ? 'أنهيت الفصل · إلى الفصل الثاني' : 'أنهيت القصة',
                  icon: Icons.check_circle_rounded,
                  height: 56,
                  onPressed: finish,
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _feedback(Map r) {
    final mistakes = (r['mistakes'] is List ? r['mistakes'] as List : const []).whereType<Map>().toList();
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Pill('${r['level'] ?? ''}', bg: MC.goldSoft, fg: MC.goldText),
          const SizedBox(width: 10),
          Expanded(child: Text('${r['praise_ar'] ?? ''}', style: const TextStyle(fontSize: 14, height: 1.6))),
        ]),
        if (mistakes.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (final m in mistakes)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text.rich(TextSpan(children: [
                    TextSpan(
                        text: '${m['wrong'] ?? ''}',
                        style: enText(15, color: MC.bad).copyWith(decoration: TextDecoration.lineThrough)),
                    const TextSpan(text: '  →  ', style: TextStyle(color: MC.muted)),
                    TextSpan(text: '${m['right'] ?? ''}', style: enText(15, weight: FontWeight.w600, color: MC.ok)),
                  ])),
                ),
                Muted('${m['why_ar'] ?? ''}', size: 13),
              ]),
            ),
        ],
        const SizedBox(height: 6),
        const H2('نسخة أجمل'),
        En('${r['better'] ?? ''}', style: const TextStyle(height: 1.7)),
      ]),
    );
  }
}

class _Option extends StatelessWidget {
  final String text;
  final int state;
  final VoidCallback onTap;
  const _Option({required this.text, required this.state, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bg = state == 1 ? MC.mintSoft : (state == -1 ? MC.coralSoft : Colors.white);
    final bd = state == 1 ? MC.mint : (state == -1 ? MC.coral : MC.line);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14), border: Border.all(color: bd, width: 1.5)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(children: [
            Expanded(child: Text(text, style: enText(15, weight: state == 1 ? FontWeight.w600 : FontWeight.w400))),
            if (state == 1) const Icon(Icons.check_rounded, color: MC.ok),
            if (state == -1) const Icon(Icons.close_rounded, color: MC.bad),
          ]),
        ),
      ),
    );
  }
}

/// موجة صوت متحركة أثناء التشغيل
class _Wave extends StatefulWidget {
  final bool active;
  const _Wave({required this.active});
  @override
  State<_Wave> createState() => _WaveState();
}

class _WaveState extends State<_Wave> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 34,
        child: AnimatedBuilder(
          animation: c,
          builder: (context, _) => LayoutBuilder(builder: (context, box) {
            final n = (box.maxWidth / 8).floor();
            return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (var i = 0; i < n; i++)
                Container(
                  width: 4,
                  height: widget.active
                      ? 6 + 26 * (0.5 + 0.5 * math.sin(2 * math.pi * (c.value + i * 0.13))).abs()
                      : 6 + 14 * (0.5 + 0.5 * math.sin(i * 1.7)),
                  decoration: BoxDecoration(
                    color: widget.active ? MC.teal : const Color(0xFFD5DBE3),
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
            ]);
          }),
        ),
      );
}
