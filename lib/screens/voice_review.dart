import 'dart:async';

import 'package:flutter/material.dart';

import '../characters.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';

// =====================================================================
// 🎧 المراجعة الصوتية بلا يدين: سُهيل ينطق الكلمة الإنجليزية، فتقول معناها
// بالعربية، فيصحّحك ويحدّد موعد مراجعتها التالية. تصلح للمواصلات والمشي.
// على ويندوز (المايك غير مدعوم) يظهر المعنى تلقائيًا وتقيّم نفسك بزرّين.
// =====================================================================

/// يوحّد الكلمة العربية للمقارنة: يحذف التشكيل والتطويل و«ال» ويوحّد الهمزات والتاء المربوطة
String normalizeAr(String s) {
  var x = s.replaceAll(RegExp('[ً-ٰٟـ]'), '');
  x = x.replaceAll(RegExp('[إأآا]'), 'ا').replaceAll('ة', 'ه').replaceAll('ى', 'ي').replaceAll('ؤ', 'و').replaceAll('ئ', 'ي');
  x = x.replaceAll(RegExp(r'[^ء-ي\s]'), ' ');
  return x.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).map((w) => w.startsWith('ال') && w.length > 3 ? w.substring(2) : w).join(' ');
}

/// هل ما قاله المتعلّم يطابق أحد معاني الكلمة؟
bool arabicMatches(String said, String meaning) {
  final a = normalizeAr(said);
  if (a.isEmpty) return false;
  final options = meaning.split(RegExp(r'[،,/؛;]| أو ')).map(normalizeAr).where((e) => e.isNotEmpty);
  for (final o in options) {
    if (a.contains(o) || o.contains(a)) return true;
    final ow = o.split(' ').toSet(), aw = a.split(' ').toSet();
    final common = ow.intersection(aw).length;
    if (common > 0 && common / ow.length >= 0.5) return true;
  }
  return false;
}

class VoiceReviewScreen extends StatefulWidget {
  const VoiceReviewScreen({super.key});
  @override
  State<VoiceReviewScreen> createState() => _VoiceReviewScreenState();
}

enum _Phase { idle, speaking, listening, result }

class _VoiceReviewScreenState extends State<VoiceReviewScreen> {
  List<Word> queue = [];
  int i = 0, right = 0;
  _Phase phase = _Phase.idle;
  String heard = '';
  bool? ok;
  bool running = false;
  Timer? _next;

  bool get mic => Voice.I.micSupported;

  void _start() {
    final s = AppScope.read(context);
    var q = s.dueWords();
    if (q.isEmpty) q = s.hardWords;
    if (q.isEmpty) q = s.words.reversed.toList();
    setState(() {
      queue = q.take(20).toList();
      i = 0;
      right = 0;
      running = queue.isNotEmpty;
    });
    if (running) _play();
  }

  Future<void> _play() async {
    if (!mounted || !running || i >= queue.length) return;
    final w = queue[i];
    setState(() {
      phase = _Phase.speaking;
      heard = '';
      ok = null;
    });
    await Voice.I.say(w.word);
    await Future.delayed(const Duration(milliseconds: 350));
    if (!mounted || !running) return;
    if (!mic) {
      // بلا مايك: نعرض المعنى بعد ثانيتين ليتذكّر المتعلّم أولًا
      setState(() => phase = _Phase.listening);
      _next = Timer(const Duration(seconds: 3), () {
        if (mounted && running) setState(() => phase = _Phase.result);
      });
      return;
    }
    setState(() => phase = _Phase.listening);
    final started = await Voice.I.listen(
      locale: 'ar_EG',
      listenFor: const Duration(seconds: 7),
      pauseFor: const Duration(seconds: 2),
      onText: (t, fin) {
        if (!mounted) return;
        setState(() => heard = t);
        if (fin) _judge();
      },
      onStop: () {
        if (mounted && phase == _Phase.listening) _judge();
      },
    );
    if (!started && mounted) setState(() => phase = _Phase.result);
  }

  void _judge() {
    if (phase != _Phase.listening) return;
    final w = queue[i];
    final good = arabicMatches(heard, w.ar);
    AppScope.read(context).review(w, good ? 2 : 0);
    setState(() {
      ok = good;
      if (good) right++;
      phase = _Phase.result;
    });
    // ننطق مثالًا قصيرًا ثم ننتقل وحدنا
    _next = Timer(Duration(seconds: good ? 2 : 4), _advance);
  }

  void _selfGrade(int g) {
    AppScope.read(context).review(queue[i], g);
    if (g > 0) right++;
    _advance();
  }

  void _advance() {
    _next?.cancel();
    if (!mounted || !running) return;
    setState(() => i++);
    if (i < queue.length) {
      _play();
    } else {
      setState(() => running = false);
    }
  }

  void _stop() {
    _next?.cancel();
    Voice.I.stopListening();
    Voice.I.stopSpeaking();
    setState(() => running = false);
  }

  @override
  void dispose() {
    _next?.cancel();
    Voice.I.stopListening();
    Voice.I.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (!running) {
      final finished = queue.isNotEmpty && i >= queue.length;
      return PageBody(children: [
        const ImageBanner(image: Img.leaf, title: 'المراجعة الصوتية', desc: '', height: 130),
        const SizedBox(height: 16),
        Panel(
          child: Column(children: [
            Sohail(size: 90, talking: finished),
            const SizedBox(height: 10),
            Tx(
              finished
                  ? 'أحسنت! عرفت $right من ${queue.length} كلمة.'
                  : mic
                      ? 'سأنطق الكلمة بالإنجليزية، وقل أنت معناها بالعربية.'
                      : 'سأنطق الكلمة، ثم يظهر معناها بعد ثوانٍ، فقيّم نفسك.',
              textAlign: TextAlign.center,
              style: display(18),
            ),
            const SizedBox(height: 6),
            Tx('الكلمات المستحقة الآن: ${s.dueWords().length}', style: const TextStyle(color: MC.muted)),
            const SizedBox(height: 16),
            GradientButton(
              label: finished ? 'جولة جديدة' : 'ابدأ',
              icon: Icons.play_arrow_rounded,
              onPressed: s.words.isEmpty ? null : _start,
            ),
            if (s.words.isEmpty) ...[
              const SizedBox(height: 8),
              const Tx('أضف كلمات من «المفردات» أولًا.', style: TextStyle(color: MC.muted)),
            ],
          ]),
        ),
      ]);
    }

    final w = queue[i];
    final showMeaning = phase == _Phase.result;
    return PageBody(children: [
      Row(children: [
        Tx('الكلمة ${i + 1} من ${queue.length}', style: display(14, color: MC.muted)),
        const Spacer(),
        TextButton.icon(onPressed: _stop, icon: const Icon(Icons.stop_rounded), label: const Tx('إيقاف')),
      ]),
      const SizedBox(height: 10),
      Panel(
        child: Column(children: [
          Sohail(size: 80, talking: phase == _Phase.speaking),
          const SizedBox(height: 12),
          En(w.word, style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: switch (phase) {
              _Phase.speaking => const Tx('استمع…', key: ValueKey('s'), style: TextStyle(color: MC.muted, fontSize: 16)),
              _Phase.listening => Column(key: const ValueKey('l'), children: [
                  Icon(mic ? Icons.mic_rounded : Icons.hourglass_top_rounded, color: MC.coral, size: 40),
                  Tx(mic ? 'قل المعنى بالعربية…' : 'تذكّر المعنى…', style: const TextStyle(color: MC.coral, fontSize: 16, fontWeight: FontWeight.w700)),
                  if (heard.isNotEmpty) Text(heard, style: const TextStyle(fontSize: 18)),
                ]),
              _ => Column(key: const ValueKey('r'), children: [
                  if (ok != null)
                    Icon(ok! ? Icons.check_circle_rounded : Icons.cancel_rounded, color: ok! ? MC.teal : MC.bad, size: 44),
                  if (heard.isNotEmpty) Text('قلت: $heard', style: const TextStyle(color: MC.muted)),
                  const SizedBox(height: 6),
                  Text(w.ar, textAlign: TextAlign.center, style: display(24, color: MC.ink)),
                  if (w.example.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    En(w.example, style: const TextStyle(color: MC.muted, fontSize: 15)),
                  ],
                ]),
            },
          ),
          if (showMeaning && ok == null) ...[
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
              OutlinedButton(onPressed: () => _selfGrade(0), child: const Tx('نسيتها')),
              OutlinedButton(onPressed: () => _selfGrade(1), child: const Tx('صعبة')),
              FilledButton(onPressed: () => _selfGrade(2), child: const Tx('عرفتها')),
            ]),
          ],
          if (showMeaning && ok != null) ...[
            const SizedBox(height: 12),
            TextButton(onPressed: _advance, child: const Tx('التالية الآن')),
          ],
        ]),
      ),
    ]);
  }
}
