import 'dart:async';

import 'package:flutter/material.dart';

import '../characters.dart';

import '../ai.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';

/// آيلتس Speaking Part 2 بالتوقيت الحقيقي: دقيقة تحضير + دقيقتين كلام.
class IeltsSpeakingScreen extends StatefulWidget {
  const IeltsSpeakingScreen({super.key});
  @override
  State<IeltsSpeakingScreen> createState() => _IeltsSpeakingScreenState();
}

enum _Phase { idle, loading, prep, speak, grading, done }

class _IeltsSpeakingScreenState extends State<IeltsSpeakingScreen> {
  static const prepSeconds = 60, speakSeconds = 120;

  _Phase phase = _Phase.idle;
  Map? card;
  Map? report;
  Timer? timer;
  int left = 0;
  DateTime? speakStart;
  String transcript = '', live = '', err = '';
  bool listening = false;
  final typed = TextEditingController();

  @override
  void dispose() {
    timer?.cancel();
    Voice.I.stopListening();
    typed.dispose();
    super.dispose();
  }

  void _countdown(int seconds, VoidCallback onEnd) {
    timer?.cancel();
    left = seconds;
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => left--);
      if (left <= 0) {
        t.cancel();
        onEnd();
      }
    });
  }

  Future<void> getCard() async {
    final s = AppScope.read(context);
    setState(() {
      phase = _Phase.loading;
      err = '';
      report = null;
      transcript = '';
      live = '';
      typed.clear();
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.cueCard(s.profile ?? Profile()), quick: true);
      if (r is! Map) throw AiError('لم تصل البطاقة. حاول مرة أخرى.');
      card = r;
      if (!mounted) return;
      setState(() => phase = _Phase.prep);
      _countdown(prepSeconds, startSpeaking);
    } catch (e) {
      if (mounted) {
        setState(() {
          err = errText(e);
          phase = _Phase.idle;
        });
      }
    }
  }

  void startSpeaking() {
    if (!mounted) return;
    setState(() {
      phase = _Phase.speak;
      speakStart = DateTime.now();
    });
    _countdown(speakSeconds, finish);
  }

  Future<void> mic() async {
    if (listening) {
      await Voice.I.stopListening();
      if (mounted) setState(() => listening = false);
      return;
    }
    final ok = await Voice.I.listen(
      listenFor: Duration(seconds: left + 5),
      pauseFor: const Duration(seconds: 8),
      onText: (t, isFinal) {
        if (!mounted) return;
        setState(() {
          if (isFinal) {
            transcript = '$transcript $t'.trim();
            live = '';
          } else {
            live = t;
          }
        });
      },
      onStop: () {
        if (mounted) setState(() => listening = false);
      },
    );
    if (!mounted) return;
    setState(() {
      listening = ok;
      if (!ok) err = 'الميكروفون غير متاح هنا. اكتب إجابتك في الخانة.';
    });
  }

  Future<void> finish() async {
    timer?.cancel();
    if (listening) await Voice.I.stopListening();
    if (!mounted) return;
    final answer = '$transcript $live ${typed.text}'.trim();
    final words = RegExp(r'\S+').allMatches(answer).length;
    final secs = speakStart == null ? 0 : DateTime.now().difference(speakStart!).inSeconds;
    if (words < 20) {
      setState(() {
        listening = false;
        err = 'إجابتك قصيرة جدًا للتقييم (أقل من عشرين كلمة). اضغط «بطاقة جديدة» وحاول مجددًا.';
        phase = _Phase.done;
      });
      return;
    }
    final s = AppScope.read(context);
    setState(() {
      listening = false;
      phase = _Phase.grading;
      err = '';
    });
    try {
      final r = await AiService(s.settings)
          .askJson(Prompts.part2Report(s.profile ?? Profile(), _topicText(), answer, secs));
      if (r is Map) {
        report = r;
        s.addHistory('ielts_sp2', '${r['band'] ?? ''}');
        if (!s.done('speak')) {
          if (mounted) snack(context, s.award(20, 'speak'));
        } else {
          s.addXp(10);
        }
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => phase = _Phase.done);
    }
  }

  String _topicText() {
    final pts = (card?['points'] is List ? card!['points'] as List : const []).map((e) => '$e').join('; ');
    return '${card?['topic'] ?? ''}. $pts';
  }

  @override
  Widget build(BuildContext context) {
    final points = (card?['points'] is List ? card!['points'] as List : const []).map((e) => '$e').toList();
    return PageBody(children: [
      const ImageBanner(
        image: Img.ielts,
        title: 'المحادثة · الجزء الثاني',
        desc: 'بطاقة موضوع، ودقيقة للتحضير، ثم دقيقتان تتحدث فيهما دون توقف، تمامًا كالاختبار الحقيقي.',
        height: 140,
      ),
      const SizedBox(height: 16),
      if (phase == _Phase.idle || phase == _Phase.loading)
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Tx('💡 نصيحة: تحدّث عن كل نقطة في البطاقة، واستعن بأمثلة من حياتك.'),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: phase == _Phase.loading ? null : getCard,
              icon: phase == _Phase.loading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.play_arrow),
              label: Text(phase == _Phase.loading ? 'جارٍ تجهيز البطاقة…' : 'ابدأ الاختبار'),
            ),
            ErrorText(err),
          ]),
        )
      else ...[
        // الكارت
        Panel(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${card?['topic'] ?? ''}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final p in points) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('•  $p')),
            ]),
          ),
        ),
        if (phase == _Phase.prep || phase == _Phase.speak)
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(
                  child: Text(phase == _Phase.prep ? 'وقت التحضير' : 'وقت التحدّث',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                ),
                Text(mmss(left),
                    style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w700,
                        color: left <= 15 ? AppColors.stamp : AppColors.passport,
                        fontFeatures: const [FontFeature.tabularFigures()])),
              ]),
              const SizedBox(height: 12),
              if (phase == _Phase.prep) ...[
                const Muted('فكّر فيما ستقوله عن كل نقطة، ويمكنك تدوين ملاحظات قصيرة.'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    timer?.cancel();
                    startSpeaking();
                  },
                  child: const Tx('أنا جاهز، ابدأ التحدّث'),
                ),
              ] else ...[
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: listening ? AppColors.stamp : AppColors.passport,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(64, 56)),
                  onPressed: mic,
                  icon: Icon(listening ? Icons.stop : Icons.mic),
                  label: Text(listening ? 'أستمع إليك… اضغط للإيقاف' : (transcript.isEmpty ? 'اضغط وتحدّث' : 'تابِع الحديث')),
                ),
                if (transcript.isNotEmpty || live.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  En('$transcript $live'.trim(), style: const TextStyle(height: 1.5)),
                ],
                const SizedBox(height: 12),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextField(
                    controller: typed,
                    minLines: 2,
                    maxLines: 6,
                    decoration: const InputDecoration(hintText: 'Or type your answer here…'),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: finish, child: const Tx('أنهِ وقيّمني')),
              ],
              ErrorText(err),
            ]),
          ),
        if (phase == _Phase.grading)
          const Panel(
            child: Row(children: [
              SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 12),
              Tx('المصحّح يقيّم إجابتك…'),
            ]),
          ),
        if (phase == _Phase.done) ...[
          if (report != null) _report(context, report!),
          ErrorText(err),
          const SizedBox(height: 8),
          FilledButton.icon(onPressed: getCard, icon: const Icon(Icons.refresh), label: const Tx('بطاقة جديدة')),
        ],
      ],
    ]);
  }

  Widget _report(BuildContext context, Map r) {
    final crit = (r['criteria'] is List ? r['criteria'] as List : const []).whereType<Map>().toList();
    final tips = (r['tips_ar'] is List ? r['tips_ar'] as List : const []).map((e) => '$e').toList();
    final better = '${r['better_answer'] ?? ''}';
    return Column(children: [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          BigScore('${r['band'] ?? ''}', 'الدرجة التقديرية في المحادثة'),
          const SizedBox(height: 16),
          for (final c in crit) CritBar(c),
          Text('${r['summary_ar'] ?? ''}'),
          const SizedBox(height: 12),
          const H2('لترفع درجتك'),
          for (final t in tips) Text('• $t'),
        ]),
      ),
      if (better.isNotEmpty)
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(child: H2('إجابتك بمستوى 7.5')),
              SpeakButton(better),
            ]),
            En(better, style: const TextStyle(height: 1.6)),
          ]),
        ),
    ]);
  }
}
