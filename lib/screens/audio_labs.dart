import 'dart:async';

import 'package:flutter/material.dart';

import '../characters.dart';
import '../diff.dart';
import '../speech_log.dart';
import '../state.dart';
import '../stories_data.dart' show builtInStories;
import '../theme.dart';
import '../video_stories.dart';
import '../voice.dart';
import '../widgets.dart';

// =====================================================================
// 🎧 مختبرات الصوت: كتاب صوتي مظلَّل، وضع الظل، إملاء متدرّج، مراجعة قبل
// النوم، وضع السيارة، التنغيم، مقياس الطلاقة، تمثيل مشاهد الأفلام.
// =====================================================================

String _en(Map<String, dynamic> s) => ((s['paragraphs'] as List?) ?? const []).join(' ');

List<String> _sentences(String text) =>
    text.split(RegExp(r'(?<=[.!?])\s+')).map((s) => s.trim()).where((s) => s.length > 1).toList();

// ------------------------------------------------------------------ كتاب صوتي مظلَّل
class AudiobookScreen extends StatefulWidget {
  const AudiobookScreen({super.key});
  @override
  State<AudiobookScreen> createState() => _AudiobookScreenState();
}

class _AudiobookScreenState extends State<AudiobookScreen> {
  int story = 0, cur = -1, wordIdx = -1;
  bool playing = false;
  Timer? wordTimer;

  List<String> get sents => _sentences(_en(builtInStories[story]));

  Future<void> _play() async {
    setState(() => playing = true);
    for (var i = cur < 0 ? 0 : cur; i < sents.length && playing && mounted; i++) {
      final words = sents[i].split(' ');
      setState(() {
        cur = i;
        wordIdx = 0;
      });
      // تظليل الكلمات بتقدير زمني (نحو كلمتين ونصف في الثانية)
      final per = (400 / Voice.I.speedFactor).round();
      wordTimer?.cancel();
      wordTimer = Timer.periodic(Duration(milliseconds: per), (t) {
        if (!mounted || wordIdx >= words.length - 1) return t.cancel();
        setState(() => wordIdx++);
      });
      await Voice.I.say(sents[i]);
      wordTimer?.cancel();
      await Future.delayed(const Duration(milliseconds: 250));
    }
    if (mounted) setState(() => playing = false);
  }

  void _stop() {
    playing = false;
    wordTimer?.cancel();
    Voice.I.stopSpeaking();
    setState(() {});
  }

  @override
  void dispose() {
    playing = false;
    wordTimer?.cancel();
    Voice.I.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(children: [
      DropdownButton<int>(
        isExpanded: true,
        value: story,
        items: [for (var i = 0; i < builtInStories.length; i++) DropdownMenuItem(value: i, child: Text('${builtInStories[i]['title_ar']} · ${builtInStories[i]['level']}', overflow: TextOverflow.ellipsis))],
        onChanged: (v) {
          _stop();
          setState(() {
            story = v!;
            cur = -1;
          });
        },
      ),
      const SizedBox(height: 10),
      Panel(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Wrap(children: [
            for (var i = 0; i < sents.length; i++)
              GestureDetector(
                onTap: () {
                  _stop();
                  setState(() => cur = i);
                  _play();
                },
                child: Padding(
                  padding: const EdgeInsets.only(right: 4, bottom: 4),
                  child: i == cur
                      ? Wrap(children: [
                          for (final (k, w) in sents[i].split(' ').indexed)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(color: k == wordIdx ? MC.coral.withValues(alpha: 0.25) : MC.goldPale, borderRadius: BorderRadius.circular(4)),
                              child: Text('$w ', style: const TextStyle(fontSize: 19, height: 1.7, fontWeight: FontWeight.w700)),
                            ),
                        ])
                      : Text('${sents[i]} ', style: TextStyle(fontSize: 19, height: 1.7, color: i < cur ? MC.muted : MC.ink)),
                ),
              ),
          ]),
        ),
      ),
      const SizedBox(height: 10),
      GradientButton(
        label: playing ? 'إيقاف' : 'استمع',
        icon: playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
        onPressed: playing ? _stop : _play,
      ),
      const Padding(padding: EdgeInsets.all(8), child: Muted('اضغط أي جملة لتبدأ منها.')),
    ]);
  }
}

// ------------------------------------------------------------------ وضع الظل
class ShadowingScreen extends StatefulWidget {
  const ShadowingScreen({super.key});
  @override
  State<ShadowingScreen> createState() => _ShadowingScreenState();
}

class _ShadowingScreenState extends State<ShadowingScreen> {
  late final List<String> lines = [
    for (final st in builtInStories.take(6)) ..._sentences(_en(st)).where((x) => x.split(' ').length <= 14).take(4),
  ];
  int i = 0;
  String heard = '';
  int? score;
  bool listening = false;
  DateTime? t0;
  double? pace; // نسبة سرعتك إلى سرعة النموذج

  Future<void> _go() async {
    setState(() {
      heard = '';
      score = null;
      pace = null;
    });
    final sw = Stopwatch()..start();
    await Voice.I.say(lines[i]);
    final modelMs = sw.elapsedMilliseconds;
    if (!Voice.I.micSupported || !mounted) return;
    setState(() => listening = true);
    t0 = DateTime.now();
    DateTime? last;
    await Voice.I.listen(
      listenFor: const Duration(seconds: 15),
      pauseFor: const Duration(seconds: 2),
      onText: (t, fin) {
        last = DateTime.now();
        setState(() => heard = t);
        if (fin) _grade(modelMs, last!);
      },
      onStop: () {
        if (mounted && score == null && heard.isNotEmpty) _grade(modelMs, last ?? DateTime.now());
      },
    );
  }

  void _grade(int modelMs, DateTime end) {
    final r = compareText(lines[i], heard);
    final ms = end.difference(t0 ?? end).inMilliseconds;
    setState(() {
      listening = false;
      score = r.percent;
      pace = ms <= 0 ? null : modelMs / ms;
    });
    AppScope.read(context).logSkill('speak', r.percent, 'shadow');
  }

  @override
  void dispose() {
    Voice.I.stopListening();
    Voice.I.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        const Panel(
          color: MC.goldPale,
          child: Tx('استمع إلى الجملة، ثم أعدها فورًا بالإيقاع والسرعة نفسيهما. هكذا يتعلّم الممثلون والمترجمون النطق الطبيعي.', style: TextStyle(height: 1.6)),
        ),
        const SizedBox(height: 12),
        Panel(
          child: Column(children: [
            Tx('الجملة ${i + 1} من ${lines.length}', style: const TextStyle(color: MC.muted)),
            const SizedBox(height: 8),
            En(lines[i], style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
            const SizedBox(height: 14),
            if (!Voice.I.micSupported) const Muted('المايك غير مدعوم على ويندوز؛ استمع وكرّر بصوت عالٍ.'),
            if (heard.isNotEmpty) En(heard, style: const TextStyle(color: MC.muted)),
            if (score != null) ...[
              const SizedBox(height: 8),
              BigScore('$score%', 'الدقة'),
              if (pace != null)
                Tx(
                  pace! > 1.25
                      ? 'أبطأ من النموذج؛ حاول أن تتكلم بإيقاع أسرع.'
                      : pace! < 0.8
                          ? 'أسرع من النموذج؛ تمهّل قليلًا.'
                          : 'إيقاعك قريب جدًا من النموذج 👏',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
            ],
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(onPressed: i == 0 ? null : () => setState(() => i--), icon: const Icon(Icons.chevron_right_rounded)),
              FilledButton.icon(
                onPressed: listening ? null : _go,
                icon: Icon(listening ? Icons.mic_rounded : Icons.play_arrow_rounded),
                label: Tx(listening ? 'كرّر الآن…' : 'استمع وكرّر'),
              ),
              IconButton(onPressed: i >= lines.length - 1 ? null : () => setState(() => i++), icon: const Icon(Icons.chevron_left_rounded)),
            ]),
          ]),
        ),
      ]);
}

// ------------------------------------------------------------------ إملاء متدرّج السرعة
class SpeedDictationScreen extends StatefulWidget {
  const SpeedDictationScreen({super.key});
  @override
  State<SpeedDictationScreen> createState() => _SpeedDictationScreenState();
}

class _SpeedDictationScreenState extends State<SpeedDictationScreen> {
  late final List<String> lines = [for (final st in builtInStories) ..._sentences(_en(st)).where((x) => x.split(' ').length.clamp(5, 12) == x.split(' ').length)]..shuffle();
  int i = 0, streak = 0;
  double rate = 0.7;
  final c = TextEditingController();
  int? score;

  @override
  void dispose() {
    c.dispose();
    Voice.I.stopSpeaking();
    super.dispose();
  }

  void _check() {
    final r = compareText(lines[i], c.text);
    setState(() {
      score = r.percent;
      if (r.percent >= 85) {
        streak++;
        rate = (rate + 0.12).clamp(0.6, 1.6);
      } else {
        streak = 0;
        rate = (rate - 0.08).clamp(0.6, 1.6);
      }
    });
    AppScope.read(context).logSkill('listen', r.percent, 'dictation');
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Tx('السرعة: ${(rate * 100).round()}٪', style: display(16)),
              const Spacer(),
              Text('🔥 $streak', style: display(16, color: MC.coral)),
            ]),
            const Tx('كل إجابة صحيحة تزيد السرعة، والخطأ يبطّئها قليلًا.', style: TextStyle(color: MC.muted)),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: () => Voice.I.sayWith(lines[i], rate: rate), icon: const Icon(Icons.volume_up_rounded), label: const Tx('استمع')),
            const SizedBox(height: 10),
            TextField(
              controller: c,
              textDirection: TextDirection.ltr,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Type what you hear…'),
              onSubmitted: (_) => _check(),
            ),
            const SizedBox(height: 10),
            if (score == null)
              GradientButton(label: 'تحقّق', icon: Icons.check_rounded, onPressed: _check)
            else ...[
              BigScore('$score%', 'الدقة'),
              En(lines[i], style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              GradientButton(
                label: 'الجملة التالية',
                icon: Icons.skip_next_rounded,
                onPressed: () {
                  setState(() {
                    i = (i + 1) % lines.length;
                    score = null;
                    c.clear();
                  });
                  Voice.I.sayWith(lines[i], rate: rate);
                },
              ),
            ],
          ]),
        ),
      ]);
}

// ------------------------------------------------------------------ مراجعة قبل النوم
class BedtimeScreen extends StatefulWidget {
  const BedtimeScreen({super.key});
  @override
  State<BedtimeScreen> createState() => _BedtimeScreenState();
}

class _BedtimeScreenState extends State<BedtimeScreen> {
  bool running = false;
  int i = 0;
  List<Word> words = [];

  Future<void> _run() async {
    final s = AppScope.read(context);
    words = [...s.dueWords(), ...s.hardWords].toSet().take(5).toList();
    if (words.isEmpty) words = s.words.reversed.take(5).toList();
    if (words.isEmpty) return;
    setState(() => running = true);
    for (var round = 0; round < 2 && running; round++) {
      for (i = 0; i < words.length && running && mounted; i++) {
        setState(() {});
        await Voice.I.sayWith(words[i].word, rate: 0.6);
        await Future.delayed(const Duration(milliseconds: 900));
        if (!running) break;
        if (words[i].example.isNotEmpty) await Voice.I.sayWith(words[i].example, rate: 0.6);
        await Future.delayed(const Duration(seconds: 3));
      }
    }
    if (mounted) setState(() => running = false);
  }

  @override
  void dispose() {
    running = false;
    Voice.I.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = running && i < words.length ? words[i] : null;
    return Container(
      color: const Color(0xFF1C1633),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('🌙', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 12),
            if (w != null) ...[
              Text(w.word, style: const TextStyle(fontSize: 34, color: Color(0xFFE6DDFF), fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(w.ar, style: const TextStyle(fontSize: 20, color: Color(0xFFB9A8E8))),
            ] else
              const Tx('خمس كلمات بصوت هادئ وبطيء، مرتين، ثم نم مطمئنًا. المراجعة قبل النوم تساعد الذاكرة على تثبيت ما تعلّمته.',
                  textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFD9CFF5), height: 1.7, fontSize: 16)),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF3B2F66)),
              onPressed: running
                  ? () {
                      running = false;
                      Voice.I.stopSpeaking();
                      setState(() {});
                    }
                  : _run,
              icon: Icon(running ? Icons.stop_rounded : Icons.bedtime_rounded),
              label: Tx(running ? 'إيقاف' : 'ابدأ'),
            ),
          ]),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ وضع السيارة
class CarModeScreen extends StatefulWidget {
  const CarModeScreen({super.key});
  @override
  State<CarModeScreen> createState() => _CarModeScreenState();
}

class _CarModeScreenState extends State<CarModeScreen> {
  bool playing = false;
  String now = '';
  String mode = 'words';

  Future<void> _play() async {
    final s = AppScope.read(context);
    setState(() => playing = true);
    if (mode == 'words') {
      final list = [...s.dueWords(), ...s.words.reversed].toSet().take(20).toList();
      for (final w in list) {
        if (!playing || !mounted) break;
        setState(() => now = w.word);
        await Voice.I.say(w.word);
        await Future.delayed(const Duration(seconds: 2));
        if (w.example.isNotEmpty && playing) await Voice.I.say(w.example);
        await Future.delayed(const Duration(seconds: 3));
      }
    } else {
      final st = (builtInStories.toList()..shuffle()).first;
      for (final line in _sentences(_en(st))) {
        if (!playing || !mounted) break;
        setState(() => now = line);
        await Voice.I.say(line);
        await Future.delayed(const Duration(milliseconds: 700));
      }
    }
    if (mounted) setState(() => playing = false);
  }

  @override
  void dispose() {
    playing = false;
    Voice.I.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xFF101418),
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          const SizedBox(height: 8),
          const Tx('وضع السيارة: صوت فقط، أزرار كبيرة. لا تنظر إلى الشاشة أثناء القيادة.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, height: 1.6)),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'words', label: Tx('كلماتي')),
              ButtonSegment(value: 'story', label: Tx('قصة مسموعة')),
            ],
            selected: {mode},
            onSelectionChanged: playing ? null : (v) => setState(() => mode = v.first),
          ),
          Expanded(
            child: Center(
              child: Text(now, textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: 120,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: playing ? const Color(0xFFE5484D) : const Color(0xFF22B07D), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32))),
              onPressed: playing
                  ? () {
                      playing = false;
                      Voice.I.stopSpeaking();
                      setState(() {});
                    }
                  : _play,
              icon: Icon(playing ? Icons.stop_rounded : Icons.play_arrow_rounded, size: 48),
              label: Tx(playing ? 'إيقاف' : 'تشغيل', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
            ),
          ),
          const SizedBox(height: 20),
        ]),
      );
}

// ------------------------------------------------------------------ مختبر التنغيم
class IntonationScreen extends StatefulWidget {
  const IntonationScreen({super.key});
  @override
  State<IntonationScreen> createState() => _IntonationScreenState();
}

class _IntonationScreenState extends State<IntonationScreen> {
  static const _sets = [
    ('You passed the exam', [
      ('You passed the exam.', 'خبر عادي', 1.0, 0.95),
      ('You passed the exam?', 'سؤال (النبرة تصعد في الآخر)', 1.25, 0.95),
      ('You passed the exam!', 'مفاجأة وفرح', 1.35, 1.1),
      ('You passed the exam...', 'شكّ أو خيبة', 0.8, 0.8),
    ]),
    ('It is raining again', [
      ('It is raining again.', 'خبر محايد', 1.0, 0.95),
      ('It is raining again?', 'استغراب', 1.25, 0.95),
      ('It is raining AGAIN!', 'ضيق وغضب', 0.85, 1.15),
      ('It is raining again...', 'حزن وملل', 0.8, 0.75),
    ]),
    ('Nice job', [
      ('Nice job.', 'مديح صادق', 1.05, 0.95),
      ('Nice job!', 'حماس', 1.3, 1.1),
      ('Nice job...', 'سخرية (المعنى عكسي)', 0.75, 0.7),
    ]),
  ];
  int set = 0;
  int? guessFor, picked;

  @override
  Widget build(BuildContext context) {
    final (base, variants) = _sets[set];
    return PageBody(children: [
      const Panel(
        color: MC.goldPale,
        child: Tx('الجملة نفسها تحمل معنى مختلفًا بحسب النبرة. استمع إلى كل نسخة، ثم جرّب لعبة التخمين.', style: TextStyle(height: 1.6)),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 6, children: [
        for (var k = 0; k < _sets.length; k++)
          ChoiceChip(
            label: Text(_sets[k].$1),
            selected: set == k,
            onSelected: (_) => setState(() {
              set = k;
              guessFor = picked = null;
            }),
          ),
      ]),
      const SizedBox(height: 10),
      for (final (t, ar, tone, rate) in variants)
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          child: ListTile(
            onTap: () => Voice.I.sayWith(t, tone: tone, rate: rate),
            leading: const Icon(Icons.volume_up_rounded, color: MC.violet),
            title: En(t, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Tx(ar),
          ),
        ),
      const SizedBox(height: 14),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Tx('لعبة: ما المعنى الذي تسمعه؟', style: display(16)),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () {
              final k = DateTime.now().millisecond % variants.length;
              setState(() {
                guessFor = k;
                picked = null;
              });
              final v = variants[k];
              Voice.I.sayWith(base, tone: v.$3, rate: v.$4);
            },
            icon: const Icon(Icons.shuffle_rounded),
            label: const Tx('اسمع نسخة عشوائية'),
          ),
          if (guessFor != null)
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final (k, v) in variants.indexed)
                ChoiceChip(
                  label: Tx(v.$2),
                  selected: picked == k,
                  selectedColor: k == guessFor ? MC.teal.withValues(alpha: 0.25) : MC.coral.withValues(alpha: 0.2),
                  onSelected: (_) => setState(() => picked = k),
                ),
            ]),
          if (picked != null) Tx(picked == guessFor ? 'صحيح! 👏' : 'ليست هذه، استمع مرة أخرى.', style: TextStyle(fontWeight: FontWeight.w800, color: picked == guessFor ? MC.teal : MC.coral)),
        ]),
      ),
    ]);
  }
}

// ------------------------------------------------------------------ مقياس الطلاقة
const _fillers = ['um', 'uh', 'erm', 'er', 'hmm', 'like', 'you know', 'i mean', 'actually', 'basically'];

/// تحليل الطلاقة: كلمات في الدقيقة، وكلمات الحشو
(int wpm, int fillers, Map<String, int> which) fluencyOf(String text, int seconds) {
  final low = text.toLowerCase().replaceAll(RegExp(r"[^a-z' ]"), ' ').trim();
  final toks = low.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  final joined = ' ${toks.join(' ')} ';
  final which = <String, int>{};
  for (final f in _fillers) {
    final n = ' $f '.allMatches(joined).length;
    if (n > 0) which[f] = n;
  }
  final fill = which.values.fold(0, (a, b) => a + b);
  return (seconds <= 0 ? 0 : (toks.length * 60 / seconds).round(), fill, which);
}

class FluencyScreen extends StatefulWidget {
  const FluencyScreen({super.key});
  @override
  State<FluencyScreen> createState() => _FluencyScreenState();
}

class _FluencyScreenState extends State<FluencyScreen> {
  static const topics = [
    'Describe your favourite place in your city.',
    'Talk about a person who inspires you.',
    'What did you do last weekend?',
    'Describe your dream job.',
    'Talk about a film or series you enjoyed.',
  ];
  int t = 0;
  String text = '';
  bool rec = false;
  final sw = Stopwatch();
  (int, int, Map<String, int>)? res;
  final manual = TextEditingController();

  Future<void> _start() async {
    setState(() {
      text = '';
      res = null;
      rec = true;
    });
    sw
      ..reset()
      ..start();
    await Voice.I.listen(
      listenFor: const Duration(seconds: 60),
      pauseFor: const Duration(seconds: 6),
      onText: (x, fin) => setState(() => text = x),
      onStop: _finish,
    );
  }

  void _finish() {
    if (!rec) return;
    sw.stop();
    final r = fluencyOf(text, sw.elapsed.inSeconds);
    setState(() {
      rec = false;
      res = r;
    });
    if (text.split(' ').length > 10) AppScope.read(context).logSkill('speak', (r.$1 / 1.4).clamp(0, 100).round(), 'fluency');
    SpeechLog.add(SpeechEntry(DateTime.now(), r.$1, r.$2, text.split(' ').length, null, 'fluency', text.length > 240 ? text.substring(0, 240) : text));
  }

  @override
  void dispose() {
    manual.dispose();
    Voice.I.stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Tx('تكلّم دقيقة كاملة عن:', style: display(16)),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(child: En(topics[t], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
              IconButton(onPressed: rec ? null : () => setState(() => t = (t + 1) % topics.length), icon: const Icon(Icons.refresh_rounded)),
            ]),
            const SizedBox(height: 10),
            if (Voice.I.micSupported)
              FilledButton.icon(
                onPressed: rec
                    ? () {
                        Voice.I.stopListening();
                        _finish();
                      }
                    : _start,
                icon: Icon(rec ? Icons.stop_rounded : Icons.mic_rounded),
                label: Tx(rec ? 'أنهِ' : 'ابدأ التحدث'),
              )
            else ...[
              const Muted('المايك غير مدعوم على ويندوز: سجّل بهاتفك، أو الصق نصّ كلامك وحدّد المدة.'),
              TextField(controller: manual, maxLines: 4, textDirection: TextDirection.ltr, decoration: const InputDecoration(border: OutlineInputBorder())),
              const SizedBox(height: 6),
              FilledButton(
                onPressed: () => setState(() {
                  text = manual.text;
                  res = fluencyOf(text, 60);
                }),
                child: const Tx('حلّل (دقيقة واحدة)'),
              ),
            ],
            if (text.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: En(text, style: const TextStyle(color: MC.muted))),
          ]),
        ),
        if (res != null) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 10, children: [
            _box('${res!.$1}', 'كلمة في الدقيقة', res!.$1 >= 110 ? MC.teal : res!.$1 >= 70 ? MC.goldDeep : MC.coral),
            _box('${res!.$2}', 'كلمة حشو', res!.$2 <= 2 ? MC.teal : MC.coral),
          ]),
          const SizedBox(height: 8),
          Panel(
            child: Tx(
              res!.$1 < 70
                  ? 'تتكلّم ببطء. المتحدّث الطليق يقول ١١٠–١٥٠ كلمة في الدقيقة؛ تدرّب بـ«وضع الظل».'
                  : res!.$1 < 110
                      ? 'سرعة جيدة، وتقترب من الطلاقة.'
                      : 'طلاقة ممتازة! 👏',
              style: const TextStyle(height: 1.6),
            ),
          ),
          if (res!.$3.isNotEmpty) Panel(child: Text('${tr('كلمات الحشو')}: ${res!.$3.entries.map((e) => '${e.key} ×${e.value}').join('، ')}')),
        ],
      ]);

  Widget _box(String v, String l, Color c) => Container(
        width: 160,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
        child: Column(children: [Text(v, style: display(30, color: c)), Tx(l)]),
      );
}

// ------------------------------------------------------------------ مثّل مشهدًا من فيلم
class FilmRoleScreen extends StatefulWidget {
  const FilmRoleScreen({super.key});
  @override
  State<FilmRoleScreen> createState() => _FilmRoleScreenState();
}

class _FilmRoleScreenState extends State<FilmRoleScreen> {
  int film = 0, i = 0;
  String heard = '';
  int? score;
  bool rec = false;
  final typed = TextEditingController();

  List<VSeg> get segs => videoStories[film].segs.where((s) => s.en.split(' ').length >= 3).toList();

  Future<void> _say() async {
    setState(() {
      heard = '';
      score = null;
    });
    if (!Voice.I.micSupported) return;
    setState(() => rec = true);
    await Voice.I.listen(
      listenFor: const Duration(seconds: 15),
      pauseFor: const Duration(seconds: 2),
      onText: (t, fin) {
        setState(() => heard = t);
        if (fin) _grade();
      },
      onStop: () {
        if (rec) _grade();
      },
    );
  }

  void _grade() {
    final r = compareText(segs[i].en, heard);
    setState(() {
      rec = false;
      score = r.percent;
    });
    AppScope.read(context).logSkill('speak', r.percent, 'role');
  }

  @override
  void dispose() {
    typed.dispose();
    Voice.I.stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seg = segs[i];
    return PageBody(children: [
      DropdownButton<int>(
        isExpanded: true,
        value: film,
        items: [for (var k = 0; k < videoStories.length; k++) DropdownMenuItem(value: k, child: Text(videoStories[k].titleAr))],
        onChanged: (v) => setState(() {
          film = v!;
          i = 0;
          score = null;
        }),
      ),
      const SizedBox(height: 10),
      Panel(
        child: Column(children: [
          Row(children: [
            const Sohail(size: 40, talking: false),
            const SizedBox(width: 8),
            Expanded(child: Tx('السطر ${i + 1} من ${segs.length}: اسمعه ثم قُله بإحساس الشخصية', style: const TextStyle(color: MC.muted))),
          ]),
          const SizedBox(height: 10),
          En(seg.en, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
          Text(seg.ar, textAlign: TextAlign.center, style: const TextStyle(color: MC.muted)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
            OutlinedButton.icon(onPressed: () => Voice.I.say(seg.en), icon: const Icon(Icons.volume_up_rounded), label: const Tx('استمع')),
            FilledButton.icon(
              onPressed: rec || !Voice.I.micSupported ? null : _say,
              icon: const Icon(Icons.mic_rounded),
              label: Tx(rec ? 'تكلّم…' : 'دوري'),
            ),
          ]),
          if (!Voice.I.micSupported) const Muted('المايك غير مدعوم على ويندوز؛ جرّب هذا من هاتفك.'),
          if (heard.isNotEmpty) En(heard, style: const TextStyle(color: MC.muted)),
          if (score != null) BigScore('$score%', score! >= 80 ? 'أداء رائع 🎬' : 'أعد المحاولة'),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(onPressed: i == 0 ? null : () => setState(() => (i--, score = null)), icon: const Icon(Icons.chevron_right_rounded)),
            IconButton(onPressed: i >= segs.length - 1 ? null : () => setState(() => (i++, score = null)), icon: const Icon(Icons.chevron_left_rounded)),
          ]),
        ]),
      ),
    ]);
  }
}

/// يُستخدم في الاختبارات
int fillerCount(String text) => fluencyOf(text, 60).$2;
