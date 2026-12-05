import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../characters.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'voice_review.dart';

// =====================================================================
// 🔁 المراجعة الذكية (التكرار المتباعد): الكلمات التي توشك أن تنساها
// تظهر في موعدها؛ السهلة تبتعد مواعيدها، والصعبة تعود قريبًا.
// =====================================================================

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});
  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  List<Word>? queue;
  int i = 0, done = 0;
  bool flipped = false;

  void _start() {
    final s = AppScope.read(context);
    setState(() {
      queue = s.dueWords().take(20).toList();
      i = 0;
      done = 0;
      flipped = false;
    });
  }

  void _grade(int g) {
    final q = queue!;
    AppScope.read(context).review(q[i], g);
    setState(() {
      done++;
      flipped = false;
      i++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final due = s.dueWords().length;
    final q = queue;

    if (q == null || i >= q.length) {
      final finished = q != null && q.isNotEmpty;
      return PageBody(padding: const EdgeInsets.fromLTRB(18, 8, 18, 40), children: [
        const ImageBanner(
          image: Img.leaf,
          title: 'المراجعة الذكية',
          desc: 'كل كلمة تعود إليك في الوقت المناسب قبل أن تنساها.',
          height: 150,
        ),
        const SizedBox(height: 18),
        if (finished)
          Container(
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(gradient: MG.mint, borderRadius: BorderRadius.circular(24)),
            child: Row(children: [
              const Sohail(size: 64, talking: true),
              const SizedBox(width: 12),
              Expanded(
                child: Text('أحسنت! راجعت $done كلمة اليوم.', style: display(18, color: Colors.white)),
              ),
            ]),
          ),
        Row(children: [
          Expanded(child: _stat('$due', 'مستحقة اليوم', Icons.event_available_rounded, MC.teal)),
          const SizedBox(width: 12),
          Expanded(child: _stat('${s.words.length}', 'كل كلماتي', Icons.style_rounded, MC.deep)),
          const SizedBox(width: 12),
          Expanded(child: _stat('${s.hardWords.length}', 'كلمات صعبة', Icons.local_fire_department_rounded, MC.coral)),
        ]),
        const SizedBox(height: 18),
        if (s.words.isEmpty)
          const Muted('احفظ كلمات من «المفردات» أو «القاموس» لتظهر هنا للمراجعة.')
        else
          GradientButton(
            label: due == 0 ? 'لا كلمات مستحقة الآن، أحسنت!' : 'ابدأ المراجعة ($due)',
            icon: Icons.play_arrow_rounded,
            height: 56,
            onPressed: due == 0 ? null : _start,
          ),
        if (s.words.isNotEmpty) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: const StadiumBorder()),
            onPressed: () => openPage(context, 'المراجعة الصوتية', const VoiceReviewScreen()),
            icon: const Icon(Icons.headset_mic_rounded),
            label: const Tx('مراجعة صوتية بلا يدين'),
          ),
        ],
        if (s.hardWords.isNotEmpty) ...[
          const SizedBox(height: 22),
          const SectionTitle('كلمات تحتاج انتباهًا'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final w in s.hardWords.take(24))
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: MC.coralSoft)),
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: w.word, style: enText(14, color: MC.ink, weight: FontWeight.w600)),
                  TextSpan(text: '  ${w.ar}', style: const TextStyle(color: MC.muted, fontSize: 12)),
                ])),
              ),
          ]),
        ],
      ]);
    }

    final w = q[i];
    return PageBody(padding: const EdgeInsets.fromLTRB(18, 8, 18, 40), children: [
      Row(children: [
        Text('${i + 1} / ${q.length}', style: display(15, color: MC.muted)),
        const SizedBox(width: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: LinearProgressIndicator(
              value: (i + 1) / q.length,
              minHeight: 8,
              backgroundColor: MC.line,
              valueColor: const AlwaysStoppedAnimation(MC.mint),
            ),
          ),
        ),
      ]),
      const SizedBox(height: 18),
      GestureDetector(
        onTap: () => setState(() => flipped = !flipped),
        child: TweenAnimationBuilder<double>(
          key: ValueKey(i),
          tween: Tween(begin: 0, end: flipped ? math.pi : 0),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeInOutCubic,
          builder: (context, a, _) {
            final back = a > math.pi / 2;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateY(a),
              child: back
                  ? Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.rotationY(math.pi),
                      child: _card(Colors.white, [
                        Text(w.ar, textAlign: TextAlign.center, style: display(26, color: MC.deep)),
                        if (w.example.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          En(w.example, style: enText(16, color: MC.ink)),
                          Text(w.exampleAr, textAlign: TextAlign.center, style: const TextStyle(color: MC.muted, height: 1.6)),
                        ],
                      ]),
                    )
                  : _card(null, [
                      Text(w.word, textDirection: TextDirection.ltr, style: enText(36, color: Colors.white, weight: FontWeight.w700)),
                      const SizedBox(height: 14),
                      SpeakButton(w.word, color: MC.deep, bg: Colors.white),
                      const SizedBox(height: 10),
                      const Tx('اضغط لترى المعنى', style: TextStyle(color: MC.tealText)),
                    ]),
            );
          },
        ),
      ),
      const SizedBox(height: 20),
      if (!flipped)
        GradientButton(label: 'أظهر المعنى', icon: Icons.flip_rounded, onPressed: () => setState(() => flipped = true))
      else
        Row(children: [
          Expanded(child: _gradeBtn('نسيتها', 'اليوم', MC.coral, () => _grade(0))),
          const SizedBox(width: 8),
          Expanded(child: _gradeBtn('صعبة', 'غدًا', MC.goldDeep, () => _grade(1))),
          const SizedBox(width: 8),
          Expanded(child: _gradeBtn('سهلة', 'بعد أيام', MC.mint, () => _grade(2))),
        ]),
    ]);
  }

  Widget _card(Color? color, List<Widget> children) => Container(
        height: 300,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: color,
          gradient: color == null ? MG.ocean : null,
          borderRadius: BorderRadius.circular(30),
          border: color == null ? null : Border.all(color: MC.line, width: 1.5),
          boxShadow: MS.glow(MC.deep),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: children),
      );

  Widget _gradeBtn(String t, String sub, Color c, VoidCallback on) => Material(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: on,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(children: [
              Text(t, style: display(16, color: c)),
              Text(sub, style: TextStyle(color: c, fontSize: 11.5)),
            ]),
          ),
        ),
      );

  Widget _stat(String v, String label, IconData icon, Color c) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: MS.soft),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: c, size: 22),
          const SizedBox(height: 8),
          Text(v, style: display(22)),
          Text(label, style: const TextStyle(color: MC.muted, fontSize: 12)),
        ]),
      );
}
