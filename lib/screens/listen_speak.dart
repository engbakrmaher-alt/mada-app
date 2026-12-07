import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image_picker/image_picker.dart';

import '../ai.dart';
import '../characters.dart';
import '../diff.dart';
import '../noise.dart';
import '../speech_log.dart';
import '../state.dart';
import '../stories_data.dart' show builtInStories;
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import 'audio_labs.dart' show fluencyOf;

// =====================================================================
// 🎧🗣️ أدوات الاستماع والمحادثة (الإصدار 0.20)
// =====================================================================

final _rng = math.Random();

/// جمل قصيرة من القصص المدمجة (للهجات والضوضاء وعدّ الكلمات)
List<String> bankSentences({int min = 4, int max = 14}) => [
      for (final s in builtInStories)
        for (final x in ((s['paragraphs'] as List?) ?? const []).join(' ').split(RegExp(r'(?<=[.!?])\s+')))
          if (spokenWordCount(x) >= min && spokenWordCount(x) <= max) x.trim(),
    ];

// ------------------------------------------------------------------ أداة تسجيل الكلام
/// تسجّل كلامك مدة محدّدة (وتعيد تشغيل المايك تلقائيًا إن توقف)، أو كتابة على ويندوز
class SpeechCapture extends StatefulWidget {
  final int seconds;
  final void Function(String text, int secs) onDone;
  final String startLabel;
  const SpeechCapture({super.key, required this.seconds, required this.onDone, this.startLabel = 'ابدأ التحدث'});
  @override
  State<SpeechCapture> createState() => _SpeechCaptureState();
}

class _SpeechCaptureState extends State<SpeechCapture> {
  bool rec = false, _restarting = false;
  String done = '', live = '', _last = '';
  final sw = Stopwatch();
  Timer? tick;
  final typed = TextEditingController();

  int get left => math.max(0, widget.seconds - sw.elapsed.inSeconds);

  void _start() {
    setState(() {
      rec = true;
      done = '';
      live = '';
    });
    sw
      ..reset()
      ..start();
    tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (left <= 0) {
        _finish();
      } else {
        setState(() {});
      }
    });
    _listenOnce();
  }

  Future<void> _listenOnce() async {
    _restarting = false;
    final ok = await Voice.I.listen(
      listenFor: Duration(seconds: left + 1),
      pauseFor: const Duration(seconds: 8),
      onText: (x, fin) {
        if (!rec || !mounted) return;
        setState(() {
          if (fin) {
            if (x != _last) done = '$done $x'.trim();
            _last = x;
            live = '';
          } else {
            live = x;
          }
        });
      },
      onStop: () {
        if (!rec || _restarting || !mounted) return;
        if (live.isNotEmpty) {
          done = '$done $live'.trim();
          _last = live;
          live = '';
        }
        if (left > 2) {
          _restarting = true;
          Future.delayed(const Duration(milliseconds: 300), () {
            if (rec && mounted) _listenOnce();
          });
        } else {
          _finish();
        }
      },
    );
    if (!ok && mounted) {
      _finish();
      snack(context, 'تعذّر تشغيل المايك.');
    }
  }

  void _finish() {
    if (!rec) return;
    rec = false;
    tick?.cancel();
    sw.stop();
    Voice.I.stopListening();
    final text = '$done $live'.trim();
    setState(() {});
    widget.onDone(text, math.max(1, sw.elapsed.inSeconds));
  }

  @override
  void dispose() {
    tick?.cancel();
    if (rec) Voice.I.stopListening();
    typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!Voice.I.micSupported) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Muted('المايك غير مدعوم على ويندوز: اكتب ما كنت ستقوله (أو استخدم هاتفك).'),
        const SizedBox(height: 6),
        TextField(controller: typed, minLines: 3, maxLines: 8, textDirection: TextDirection.ltr, decoration: const InputDecoration(border: OutlineInputBorder())),
        const SizedBox(height: 6),
        FilledButton(onPressed: () => widget.onDone(typed.text.trim(), widget.seconds), child: const Tx('أرسل')),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FilledButton.icon(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: rec ? MC.coral : null),
        onPressed: rec ? _finish : _start,
        icon: Icon(rec ? Icons.stop_rounded : Icons.mic_rounded),
        label: Tx(rec ? 'أنهِ ($left ث)' : widget.startLabel),
      ),
      if (rec) ...[
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(value: 1 - left / widget.seconds, minHeight: 8, backgroundColor: MC.line, color: MC.teal),
        ),
      ],
      if ('$done $live'.trim().isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: En('$done $live'.trim(), style: const TextStyle(color: MC.muted))),
    ]);
  }
}

// ------------------------------------------------------------------ ١) اللهجات
const accents = [('en-US', '🇺🇸', 'أمريكية'), ('en-GB', '🇬🇧', 'بريطانية'), ('en-AU', '🇦🇺', 'أسترالية'), ('en-IN', '🇮🇳', 'هندية')];

class AccentsScreen extends StatefulWidget {
  const AccentsScreen({super.key});
  @override
  State<AccentsScreen> createState() => _AccentsScreenState();
}

class _AccentsScreenState extends State<AccentsScreen> {
  late final sents = bankSentences(min: 5, max: 12)..shuffle(_rng);
  int i = 0, right = 0, total = 0;
  int? secret, guess;

  void _next() => setState(() {
        i = (i + 1) % sents.length;
        secret = null;
        guess = null;
      });

  @override
  void dispose() {
    Voice.I.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        const Panel(color: MC.tealSoft, child: Tx('الجملة نفسها بأربع لهجات. استمع إلى كل واحدة، ثم العب «خمّن اللهجة». (تعتمد الأصوات على المتاح في جهازك.)')),
        const SizedBox(height: 10),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            En(sents[i], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final a in accents)
                OutlinedButton(onPressed: () => Voice.I.sayAccent(sents[i], a.$1), child: Tx('${a.$2} ${a.$3}')),
            ]),
          ]),
        ),
        const SizedBox(height: 10),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Tx('🎯 خمّن اللهجة  ($right / $total)', style: display(16)),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () {
                setState(() {
                  secret ??= _rng.nextInt(accents.length);
                  guess = null;
                });
                Voice.I.sayAccent(sents[i], accents[secret!].$1);
              },
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Tx('استمع إلى لهجة مجهولة'),
            ),
            if (secret != null) ...[
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final (k, a) in accents.indexed)
                  ChoiceChip(
                    label: Tx('${a.$2} ${a.$3}'),
                    selected: guess == k,
                    selectedColor: guess == null ? null : (k == secret ? MC.teal.withValues(alpha: 0.25) : MC.coral.withValues(alpha: 0.2)),
                    onSelected: guess != null
                        ? null
                        : (_) => setState(() {
                              guess = k;
                              total++;
                              if (k == secret) {
                                right++;
                                AppScope.read(context).addXp(1);
                              }
                            }),
                  ),
              ]),
              if (guess != null) ...[
                const SizedBox(height: 6),
                Tx(guess == secret ? 'أحسنت! ✓' : 'كانت ${accents[secret!].$3}.', style: TextStyle(fontWeight: FontWeight.w800, color: guess == secret ? MC.teal : MC.coral)),
                TextButton(onPressed: _next, child: const Tx('الجملة التالية')),
              ],
            ],
          ]),
        ),
      ]);
}

// ------------------------------------------------------------------ ٢) الاستماع وسط الضوضاء
class NoisyListeningScreen extends StatefulWidget {
  const NoisyListeningScreen({super.key});
  @override
  State<NoisyListeningScreen> createState() => _NoisyListeningScreenState();
}

class _NoisyListeningScreenState extends State<NoisyListeningScreen> {
  static const vols = [0.12, 0.2, 0.3, 0.42, 0.55, 0.7];
  late final sents = bankSentences(min: 5, max: 12)..shuffle(_rng);
  int i = 0, level = 0;
  bool playing = false;
  DiffResult? res;
  final ctrl = TextEditingController();

  Future<void> _play() async {
    setState(() => playing = true);
    await NoiseBox.I.start(vols[level]);
    await Future.delayed(const Duration(milliseconds: 700));
    await Voice.I.say(sents[i]);
    await Future.delayed(const Duration(milliseconds: 500));
    await NoiseBox.I.stop();
    if (mounted) setState(() => playing = false);
  }

  void _check() {
    final r = compareText(sents[i], ctrl.text);
    setState(() => res = r);
    if (r.score >= 0.8) {
      AppScope.read(context).addXp(2);
      if (level < vols.length - 1) {
        level++;
        snack(context, 'ممتاز! ارتفع الضجيج إلى المستوى ${level + 1} 🔊');
      }
    }
    AppScope.read(context).logSkill('listen', (r.score * 100).round(), 'noise');
  }

  @override
  void dispose() {
    ctrl.dispose();
    Voice.I.stopSpeaking();
    NoiseBox.I.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        const Panel(color: MC.tealSoft, child: Tx('جملة وسط ضجيج كافيه. اكتب ما سمعته؛ كلما أصبت ارتفع الضجيج، كما في الحياة الحقيقية.')),
        const SizedBox(height: 10),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Tx('مستوى الضجيج: ${level + 1} / ${vols.length}', style: display(16)),
              const Spacer(),
              for (var k = 0; k < vols.length; k++) Icon(Icons.graphic_eq_rounded, size: 18, color: k <= level ? MC.coral : MC.line),
            ]),
            const SizedBox(height: 10),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: playing ? null : _play,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Tx(playing ? 'يُشغَّل…' : 'استمع'),
            ),
            const SizedBox(height: 8),
            TextField(controller: ctrl, textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: tr('اكتب ما سمعته'), border: const OutlineInputBorder())),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: FilledButton(onPressed: res == null ? _check : null, child: const Tx('تحقّق'))),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => setState(() {
                  i = (i + 1) % sents.length;
                  res = null;
                  ctrl.clear();
                }),
                child: const Tx('الجملة التالية'),
              ),
            ]),
            if (res != null) ...[
              const SizedBox(height: 8),
              Tx('الدقة: ${(res!.score * 100).round()}%', style: TextStyle(fontWeight: FontWeight.w900, color: res!.score >= 0.8 ? MC.teal : MC.coral)),
              En(sents[i], style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ]),
        ),
      ]);
}

// ------------------------------------------------------------------ ٧) الفكرة الرئيسية
class GistScreen extends StatefulWidget {
  const GistScreen({super.key});
  @override
  State<GistScreen> createState() => _GistScreenState();
}

class _GistScreenState extends State<GistScreen> {
  late int story = _rng.nextInt(builtInStories.length);
  final ctrl = TextEditingController();
  bool playing = false, busy = false, reveal = false;
  Map? res;
  String err = '';

  String get text {
    final p = (builtInStories[story]['paragraphs'] as List?) ?? const [];
    return p.take(3).join(' ');
  }

  Future<void> _play() async {
    if (playing) {
      await Voice.I.stopSpeaking();
      setState(() => playing = false);
      return;
    }
    setState(() => playing = true);
    for (final s in text.split(RegExp(r'(?<=[.!?])\s+'))) {
      if (!playing || !mounted) break;
      await Voice.I.say(s);
    }
    if (mounted) setState(() => playing = false);
  }

  Future<void> _rate() async {
    if (ctrl.text.trim().split(' ').length < 4) {
      setState(() => err = 'اكتب جملة كاملة (أربع كلمات على الأقل).');
      return;
    }
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson('''A learner listened to this passage and wrote its main idea in one sentence.
Passage: """$text"""
Learner's summary: """${ctrl.text.trim()}"""
Rate how well the summary captures the MAIN idea (not details) and its English. Return ONLY JSON:
{"score":0-100,"feedback_ar":"two sentences in Modern Standard Arabic","corrected":"the learner's sentence with grammar fixed","model_en":"an ideal one-sentence summary"}''');
      if (r is Map) {
        res = r;
        reveal = true;
        s.logSkill('listen', (r['score'] as num?)?.round() ?? 50, 'gist');
        s.addXp(3);
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    ctrl.dispose();
    Voice.I.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        const Panel(color: MC.tealSoft, child: Tx('استمع إلى المقطع دون أن تقرأه، ثم اكتب فكرته الرئيسية في جملة واحدة. يقيّمها سُهيل.')),
        const SizedBox(height: 10),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: _play,
              icon: Icon(playing ? Icons.stop_rounded : Icons.play_arrow_rounded),
              label: Tx(playing ? 'أوقف' : 'استمع إلى المقطع'),
            ),
            const SizedBox(height: 10),
            TextField(controller: ctrl, minLines: 2, maxLines: 4, textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: tr('الفكرة الرئيسية في جملة واحدة'), border: const OutlineInputBorder())),
            const SizedBox(height: 8),
            GradientButton(label: busy ? 'لحظة…' : 'قيّم ملخّصي', icon: Icons.auto_awesome_rounded, onPressed: busy ? null : _rate),
            TextButton(
              onPressed: () => setState(() {
                story = (story + 1) % builtInStories.length;
                res = null;
                reveal = false;
                ctrl.clear();
              }),
              child: const Tx('مقطع آخر'),
            ),
          ]),
        ),
        ErrorText(err),
        if (res != null)
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Tx('الدرجة: ${res!['score']}%', style: display(18)),
              const SizedBox(height: 6),
              Text('${res!['feedback_ar'] ?? ''}', style: const TextStyle(height: 1.6)),
              if ('${res!['corrected'] ?? ''}'.isNotEmpty) ...[const SizedBox(height: 6), En('✏️ ${res!['corrected']}')],
              const SizedBox(height: 6),
              En('⭐ ${res!['model_en'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, color: MC.teal)),
            ]),
          ),
        if (reveal) Panel(child: En(text, style: const TextStyle(color: MC.muted, height: 1.6))),
      ]);
}

// ------------------------------------------------------------------ ٨) كم كلمة سمعت؟
class WordCountScreen extends StatefulWidget {
  const WordCountScreen({super.key});
  @override
  State<WordCountScreen> createState() => _WordCountScreenState();
}

class _WordCountScreenState extends State<WordCountScreen> {
  late final sents = bankSentences(min: 4, max: 12)..shuffle(_rng);
  int i = 0, right = 0, total = 0;
  int? pick;

  @override
  void dispose() {
    Voice.I.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = spokenWordCount(sents[i]);
    return PageBody(children: [
      const Panel(color: MC.tealSoft, child: Tx('كم كلمة في الجملة؟ هذا التمرين يدرّب أذنك على فصل الكلمات المتّصلة. (don\'t و I\'m كلمة واحدة)')),
      const SizedBox(height: 10),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Tx('النتيجة: $right / $total', style: display(16)),
          const SizedBox(height: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: () => Voice.I.say(sents[i]),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Tx('استمع'),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: [
            for (var k = 3; k <= 14; k++)
              ChoiceChip(
                label: Text('$k'),
                selected: pick == k,
                selectedColor: pick == null ? null : (k == n ? MC.teal.withValues(alpha: 0.25) : MC.coral.withValues(alpha: 0.2)),
                onSelected: pick != null
                    ? null
                    : (_) => setState(() {
                          pick = k;
                          total++;
                          if (k == n) {
                            right++;
                            AppScope.read(context).addXp(1);
                          }
                        }),
              ),
          ]),
          if (pick != null) ...[
            const SizedBox(height: 10),
            Tx(pick == n ? 'صحيح! ✓' : 'العدد الصحيح: $n', style: TextStyle(fontWeight: FontWeight.w900, color: pick == n ? MC.teal : MC.coral)),
            En(sents[i], style: const TextStyle(fontWeight: FontWeight.w700)),
            TextButton(
              onPressed: () => setState(() {
                i = (i + 1) % sents.length;
                pick = null;
              }),
              child: const Tx('الجملة التالية'),
            ),
          ],
        ]),
      ),
    ]);
  }
}

// ------------------------------------------------------------------ ١١) ردّ في ٥ ثوانٍ
const quickQuestions = [
  'What did you eat for breakfast?', 'What is your favourite colour and why?', 'Where do you live?', 'What do you do in your free time?',
  'What is the weather like today?', 'Who is your best friend?', 'What time did you wake up today?', 'Do you prefer tea or coffee?',
  'What is your favourite film?', 'Where would you like to travel?', 'What did you do last weekend?', 'What is your dream job?',
  'Do you like cooking?', 'What is the best gift you have ever received?', 'How do you usually get to work or school?',
  'What makes you happy?', 'What are you going to do tomorrow?', 'What is your favourite season?', 'Do you have any pets?',
  'What was the last book you read?', 'What sport do you like?', 'What is your favourite food?', 'What did you learn this week?',
  'If you had a million dollars, what would you buy?', 'What is the most beautiful place you have visited?',
];

class QuickReplyScreen extends StatefulWidget {
  const QuickReplyScreen({super.key});
  @override
  State<QuickReplyScreen> createState() => _QuickReplyScreenState();
}

class _QuickReplyScreenState extends State<QuickReplyScreen> {
  late final qs = [...quickQuestions]..shuffle(_rng);
  int i = 0;
  bool waiting = false;
  final sw = Stopwatch();
  Timer? tick;
  String heard = '';
  int? latency; // ملّي ثانية حتى أول كلمة
  final results = <int>[];
  final typed = TextEditingController();

  Future<void> _ask() async {
    setState(() {
      heard = '';
      latency = null;
    });
    await Voice.I.say(qs[i]);
    if (!mounted) return;
    setState(() => waiting = true);
    sw
      ..reset()
      ..start();
    tick = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!mounted) return;
      if (sw.elapsedMilliseconds > 12000) _stop();
      setState(() {});
    });
    if (Voice.I.micSupported) {
      await Voice.I.listen(
        listenFor: const Duration(seconds: 15),
        pauseFor: const Duration(seconds: 3),
        onText: (x, fin) {
          if (x.trim().isNotEmpty) latency ??= sw.elapsedMilliseconds;
          setState(() => heard = x);
        },
        onStop: _stop,
      );
    }
  }

  void _stop() {
    if (!waiting) return;
    tick?.cancel();
    sw.stop();
    Voice.I.stopListening();
    final l = latency ?? sw.elapsedMilliseconds;
    results.add(l);
    if (l <= 5000) AppScope.read(context).addXp(1);
    setState(() => waiting = false);
  }

  @override
  void dispose() {
    tick?.cancel();
    typed.dispose();
    Voice.I.stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sec = sw.elapsedMilliseconds / 1000;
    final fast = results.where((r) => r <= 5000).length;
    return PageBody(children: [
      const Panel(color: MC.tealSoft, child: Tx('سُهيل يسأل، وأمامك ٥ ثوانٍ لتبدأ الإجابة. لا تترجم في رأسك؛ قل أول ما يخطر لك ولو بجملة بسيطة.')),
      const SizedBox(height: 10),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Tx('ردود سريعة: $fast / ${results.length}', style: display(16)),
          const SizedBox(height: 8),
          En(qs[i], style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          if (waiting) ...[
            Center(
              child: Text(
                latency == null ? (5 - sec).clamp(0, 5).toStringAsFixed(1) : '✓',
                style: display(44, color: latency != null ? MC.teal : (sec > 5 ? MC.coral : MC.ink)),
              ),
            ),
            if (!Voice.I.micSupported) ...[
              TextField(
                controller: typed,
                autofocus: true,
                textDirection: TextDirection.ltr,
                onChanged: (x) {
                  if (x.isNotEmpty) latency ??= sw.elapsedMilliseconds;
                },
                onSubmitted: (_) => _stop(),
              ),
            ],
            const SizedBox(height: 8),
            OutlinedButton(onPressed: _stop, child: const Tx('انتهيت')),
          ] else
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: () {
                if (results.isNotEmpty || latency != null) i = (i + 1) % qs.length;
                typed.clear();
                _ask();
              },
              icon: const Icon(Icons.bolt_rounded),
              label: Tx(results.isEmpty ? 'ابدأ' : 'السؤال التالي'),
            ),
          if (!waiting && results.isNotEmpty) ...[
            const SizedBox(height: 8),
            Tx(
              results.last <= 5000 ? 'بدأت بعد ${(results.last / 1000).toStringAsFixed(1)} ث. ممتاز! ⚡' : 'تأخّرت (${(results.last / 1000).toStringAsFixed(1)} ث). جرّب أن تبدأ بـ «Well, …» أو «I think…».',
              style: TextStyle(fontWeight: FontWeight.w800, color: results.last <= 5000 ? MC.teal : MC.coral),
            ),
          ],
          if (heard.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: En(heard, style: const TextStyle(color: MC.muted))),
        ]),
      ),
    ]);
  }
}

// ------------------------------------------------------------------ ١٢–١٧ و٢٠) مهام المحادثة
class SpeakTask {
  final String id, title, emoji, intro, criteria;
  final int seconds;
  final List<String> prompts; // بالإنجليزية أو العربية
  final bool picture;
  final Color color;
  const SpeakTask(this.id, this.title, this.emoji, this.color, this.intro, this.seconds, this.prompts, this.criteria, {this.picture = false});
}

const speakTasks = [
  SpeakTask('picture', 'صِف الصورة', '🖼️', Color(0xFF3D7BFF), 'صورة أمامك: صفها ٤٥ ثانية؛ ماذا ترى؟ أين؟ ماذا يحدث؟ ماذا تتوقع بعد ذلك؟', 45, [],
      'describing a picture: use there is/are, present continuous, prepositions of place, and a guess about the situation', picture: true),
  SpeakTask('refuse', 'ارفض واعترض بأدب', '🙅', Color(0xFFE5484D), 'قل «لا» أو اعترض أو اشتكِ دون أن تجرح أحدًا.', 40, [
    'زميلك يطلب منك أن تغطّي ورديّته يوم الجمعة، وأنت مشغول.',
    'النادل أحضر لك طبقًا غير الذي طلبته.',
    'جارك يرفع صوت الموسيقى بعد منتصف الليل.',
    'مديرك يطلب منك مشروعًا إضافيًا وأنت مثقل بالعمل.',
    'صديقك يدعوك إلى حفلة لا ترغب في حضورها.',
    'وصلك طرد تالف وتريد استرداد المال.',
  ], 'politely refusing, disagreeing or complaining: softeners (I\'m afraid, I\'d love to but), a reason, and an alternative'),
  SpeakTask('smalltalk', 'الحديث العابر (Small talk)', '☕', Color(0xFF22B07D), 'ابدأ حديثًا مع شخص غريب، ثم أكمله، ثم أنهِه بلطف.', 50, [
    'أنت في طابور طويل في المطار بجانب مسافر آخر.',
    'أول يوم في نادٍ رياضي جديد.',
    'في المصعد مع زميل من قسم آخر.',
    'في حفل زفاف لا تعرف فيه إلا العروسين.',
    'في استراحة قهوة خلال مؤتمر.',
  ], 'small talk: an opener, a follow-up question, showing interest, and a polite closing (Nice talking to you)'),
  SpeakTask('explain', 'اشرح الخطوات', '🧭', Color(0xFFFF8A3D), 'اشرح بالترتيب واستعمل First, Then, After that, Finally.', 50, [
    'How to make a cup of tea.',
    'How to get from your home to the nearest supermarket.',
    'How to send an email with an attachment.',
    'How to cook your favourite simple dish.',
    'How to prepare for an exam.',
  ], 'giving instructions: imperatives, sequencing words, clear order'),
  SpeakTask('story', 'احكِ قصة في دقيقتين', '📖', Color(0xFF8F6BFF), 'احكِ موقفًا حقيقيًا حدث لك. يقيّم سُهيل الترتيب وأدوات الربط والأزمنة.', 120, [
    'A time you got lost.', 'The best day of your life.', 'A funny mistake you made.', 'A time someone helped you.', 'Your first day at school or work.',
  ], 'storytelling: past tenses, time linkers (at first, suddenly, in the end), a clear beginning, middle and end'),
  SpeakTask('rephrase', 'أعِد صياغة كلامك', '🔁', Color(0xFF14A3B8), 'سُهيل يقول جملة؛ قلها أنت بكلمات مختلفة وبالمعنى نفسه.', 25, [
    'I am really tired because I worked all day.',
    'It is not a good idea to drive in this weather.',
    'She has been learning English for three years.',
    'Could you tell me where the station is?',
    'I will call you when I arrive.',
    'The film was so boring that I fell asleep.',
    'You should drink more water.',
    'We had to cancel the trip because of the rain.',
  ], 'paraphrasing: SAME meaning with DIFFERENT words or structure; penalise copying the original'),
  SpeakTask('present', 'عرض تقديمي قصير', '🎤', Color(0xFFB04BE0), 'قدّم عرضًا مدته ٣ دقائق: مقدمة، ثلاث نقاط، خاتمة. يقيّم سُهيل الوضوح والسرعة والوقفات.', 180, [
    'Why everyone should learn a second language.', 'The best place to visit in your country.', 'How technology changed our lives.', 'A person who inspires you.', 'Healthy habits for busy people.',
  ], 'a short presentation: clear structure (intro, 3 points, conclusion), signposting, pace and clarity'),
];

const _pictures = [Img.homeBanner, Img.speak, Img.listen, Img.reading, Img.stories, Img.growth, Img.welcome, Img.boyFull];

class SpeakTaskScreen extends StatefulWidget {
  final SpeakTask task;
  final void Function(int score)? onScore; // تستعمله «رحلتي»
  const SpeakTaskScreen({super.key, required this.task, this.onScore});
  @override
  State<SpeakTaskScreen> createState() => _SpeakTaskScreenState();
}

class _SpeakTaskScreenState extends State<SpeakTaskScreen> {
  late int p = widget.task.prompts.isEmpty ? 0 : _rng.nextInt(widget.task.prompts.length);
  late String asset = _pictures[_rng.nextInt(_pictures.length)];
  Uint8List? photo;
  bool busy = false;
  String err = '', said = '';
  Map? res;
  (int, int, Map<String, int>)? flu;
  int round = 0;

  String get prompt => widget.task.prompts.isEmpty ? '' : widget.task.prompts[p];

  Future<void> _pickPhoto() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024, imageQuality: 80);
      if (x != null) {
        final b = await x.readAsBytes();
        setState(() => photo = b);
      }
    } catch (_) {}
  }

  Future<void> _evaluate(String text, int secs) async {
    said = text;
    if (text.split(' ').length < 3) {
      setState(() => err = 'لم أسمع كلامًا كافيًا. حاول مرة أخرى وتكلّم بصوت أوضح.');
      return;
    }
    final s = AppScope.read(context);
    final f = fluencyOf(text, secs);
    setState(() {
      busy = true;
      err = '';
      flu = f;
      res = null;
    });
    try {
      List<int>? img;
      if (widget.task.picture) img = photo ?? (await rootBundle.load(asset)).buffer.asUint8List();
      final r = await AiService(s.settings).askJson('''You are Suhail, a kind English speaking coach for an Arab learner at CEFR ${(s.profile?.level ?? 'b1').toUpperCase()}.
Task: ${widget.task.criteria}.
${widget.task.picture ? 'The learner was describing the attached picture.' : 'The situation/prompt: "$prompt"'}
The learner said (speech-to-text, ignore punctuation): """$text"""
Speaking speed: ${f.$1} words per minute, filler words: ${f.$2}.
Return ONLY JSON: {"score":0-100,"good_ar":["what they did well, in Modern Standard Arabic"],"fixes":[{"you":"their phrase","better":"improved phrase","why_ar":"short reason in Arabic"}],"model_en":"a model answer at a slightly higher level (60-120 words)","tip_ar":"one tip in Arabic"}''', image: img);
      if (r is Map) {
        res = r;
        final sc = (r['score'] as num?)?.round() ?? 50;
        s.logSkill('speak', sc, widget.task.id);
        widget.onScore?.call(sc);
        s.addXp(5);
        s.track('speak');
        SpeechLog.add(SpeechEntry(DateTime.now(), f.$1, f.$2, text.split(' ').length, sc, widget.task.id, text.length > 240 ? text.substring(0, 240) : text));
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _next() => setState(() {
        if (widget.task.prompts.isNotEmpty) p = (p + 1) % widget.task.prompts.length;
        asset = _pictures[_rng.nextInt(_pictures.length)];
        photo = null;
        res = null;
        flu = null;
        said = '';
        round++;
      });

  @override
  Widget build(BuildContext context) {
    final t = widget.task;
    final r = res;
    final arabicPrompt = RegExp(r'[؀-ۿ]').hasMatch(prompt);
    return PageBody(children: [
      Panel(color: MC.tealSoft, child: Tx(t.intro)),
      const SizedBox(height: 10),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (t.picture) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: photo != null ? Image.memory(photo!, height: 200, fit: BoxFit.cover) : Image.asset(asset, height: 200, fit: BoxFit.cover),
            ),
            TextButton.icon(onPressed: _pickPhoto, icon: const Icon(Icons.photo_library_rounded), label: const Tx('أو اختر صورة من معرضك')),
          ] else
            Row(children: [
              Expanded(
                child: arabicPrompt
                    ? Text(prompt, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, height: 1.6))
                    : En(prompt, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              if (!arabicPrompt) SpeakButton(prompt),
            ]),
          const SizedBox(height: 10),
          SpeechCapture(key: ValueKey(round), seconds: t.seconds, onDone: _evaluate, startLabel: 'ابدأ (${t.seconds} ث)'),
          TextButton(onPressed: busy ? null : _next, child: Tx(t.picture ? 'صورة أخرى' : 'موقف آخر')),
        ]),
      ),
      ErrorText(err),
      if (busy) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
      if (flu != null && !busy)
        Wrap(spacing: 8, runSpacing: 8, children: [
          _chip('⏱️ ${flu!.$1} كلمة/دقيقة', flu!.$1 >= 100 ? MC.teal : MC.goldDeep),
          _chip('🤔 ${flu!.$2} كلمة حشو', flu!.$2 <= 2 ? MC.teal : MC.coral),
          if (r != null) _chip('⭐ ${r['score']}%', MC.violet),
        ]),
      if (r != null) ...[
        const SizedBox(height: 10),
        for (final g in (r['good_ar'] as List? ?? const [])) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('✅ $g')),
        for (final f in (r['fixes'] as List? ?? const []).whereType<Map>())
          Panel(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              En('✗ ${f['you'] ?? ''}', style: const TextStyle(color: MC.coral, decoration: TextDecoration.lineThrough)),
              Row(children: [Expanded(child: En('✓ ${f['better'] ?? ''}', style: const TextStyle(color: MC.teal, fontWeight: FontWeight.w800))), SpeakButton('${f['better'] ?? ''}')]),
              Text('${f['why_ar'] ?? ''}', style: const TextStyle(color: MC.muted)),
            ]),
          ),
        if ('${r['model_en'] ?? ''}'.isNotEmpty)
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [Tx('إجابة نموذجية', style: display(15)), const Spacer(), SpeakButton('${r['model_en']}')]),
              En('${r['model_en']}', style: const TextStyle(height: 1.6)),
            ]),
          ),
        if ('${r['tip_ar'] ?? ''}'.isNotEmpty) Panel(color: MC.goldPale, padding: const EdgeInsets.all(12), child: Text('💡 ${r['tip_ar']}')),
      ],
    ]);
  }

  Widget _chip(String s, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(99)),
        child: Tx(s, style: TextStyle(color: c, fontWeight: FontWeight.w800)),
      );
}

// ------------------------------------------------------------------ ١٩) قارن نفسك
class SelfCompareScreen extends StatelessWidget {
  const SelfCompareScreen({super.key});

  @override
  Widget build(BuildContext context) => FutureBuilder<List<SpeechEntry>>(
        future: SpeechLog.all(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final list = snap.data!;
          final c = compareSpeech(list);
          if (c == null) {
            return const PageBody(children: [
              Panel(child: Tx('لا توجد تسجيلات كافية بعد. تدرّب في «مقياس الطلاقة» أو مهام المحادثة مرتين على الأقل، ثم ارجع هنا لترى تقدّمك.')),
            ]);
          }
          final monthAgo = list.where((e) => DateTime.now().difference(e.date).inDays >= 25).toList();
          final old = monthAgo.isNotEmpty ? monthAgo.last : list.first;
          final now = list.last;
          return PageBody(children: [
            Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Tx('تقدّمك منذ البداية', style: display(18)),
                const SizedBox(height: 10),
                _row('السرعة (كلمة/دقيقة)', c.wpmFrom, c.wpmTo, higherBetter: true),
                _row('الحشو لكل ١٠٠ كلمة', c.fillFrom, c.fillTo, higherBetter: false),
              ]),
            ),
            const SizedBox(height: 10),
            Tx(monthAgo.isNotEmpty ? 'كلامك قبل شهر' : 'أول تسجيل لك', style: display(15)),
            _entry(old),
            const SizedBox(height: 6),
            Tx('آخر تسجيل', style: display(15)),
            _entry(now),
            const SizedBox(height: 10),
            Tx('كل التسجيلات (${list.length})', style: display(15)),
            for (final e in list.reversed.take(30))
              ListTile(
                dense: true,
                title: Text('${e.date.year}/${e.date.month}/${e.date.day} · ${e.wpm} ${tr('كلمة/دقيقة')}${e.score != null ? ' · ${e.score}%' : ''}'),
                subtitle: Text(e.text, maxLines: 1, overflow: TextOverflow.ellipsis, textDirection: TextDirection.ltr),
              ),
          ]);
        },
      );

  Widget _row(String label, double a, double b, {required bool higherBetter}) {
    final better = higherBetter ? b >= a : b <= a;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Expanded(child: Tx(label, style: const TextStyle(fontWeight: FontWeight.w700))),
        Text(a.toStringAsFixed(0)),
        const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.arrow_back_rounded, size: 18)),
        Text(b.toStringAsFixed(0), style: TextStyle(fontWeight: FontWeight.w900, color: better ? MC.teal : MC.coral)),
        Text(better ? ' 📈' : ' 📉'),
      ]),
    );
  }

  Widget _entry(SpeechEntry e) => Panel(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${e.date.year}/${e.date.month}/${e.date.day} · ${e.wpm} wpm · ${e.fillers} fillers', textDirection: TextDirection.ltr, style: const TextStyle(color: MC.muted)),
          const SizedBox(height: 4),
          En(e.text, style: const TextStyle(height: 1.5)),
        ]),
      );
}
