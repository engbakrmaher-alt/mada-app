import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../ai.dart';
import '../characters.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';

// =====================================================================
// ✍️ الكتابة بخطّ اليد: تكتب بإصبعك أو بقلم التابلت على ورقة مسطّرة،
// فيقرأ سُهيل خطّك ويصحّح الإملاء والقواعد، ويقيّم وضوح الحروف.
// وضع «الإملاء»: يسمعك سُهيل جملة فتكتبها بيدك.
// =====================================================================

const _dictation = [
  'The weather is lovely today.',
  'I usually drink tea in the morning.',
  'She has lived here for three years.',
  'Could you help me with my bag?',
  'We are going to visit our friends.',
  'My brother works in a big hospital.',
  'If it rains, we will stay at home.',
  'This book is more interesting than that one.',
  'They were watching a film when I called.',
  'I would like a cup of coffee, please.',
];

class HandwriteScreen extends StatefulWidget {
  const HandwriteScreen({super.key});
  @override
  State<HandwriteScreen> createState() => _HandwriteScreenState();
}

class _HandwriteScreenState extends State<HandwriteScreen> {
  final strokes = <List<Offset>>[];
  final paperKey = GlobalKey();
  bool dictation = false, busy = false;
  int di = 0;
  Map? result;
  String err = '';

  String get target => _dictation[di % _dictation.length];

  Future<List<int>?> _png() async {
    final b = paperKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (b == null) return null;
    final img = await b.toImage(pixelRatio: 1.5);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  }

  Future<void> _check() async {
    if (strokes.isEmpty) {
      setState(() => err = 'اكتب شيئًا أولًا.');
      return;
    }
    setState(() {
      busy = true;
      err = '';
      result = null;
    });
    final s = AppScope.read(context);
    try {
      final png = await _png();
      if (png == null) throw AiError('تعذّر التقاط الكتابة.');
      final task = dictation
          ? 'The learner heard this sentence and wrote it by hand: "$target". Compare what they wrote with it.'
          : 'The learner wrote freely in English by hand.';
      final r = await AiService(s.settings).askJson(
        '''You are an English teacher reading an Arab learner's HANDWRITING in the image (dark ink on lined paper). $task
1) Transcribe exactly what is written (keep their mistakes).
2) Give the corrected sentence(s).
3) List up to 5 mistakes (spelling, grammar, capitalisation, punctuation) with a short Arabic explanation each.
4) Rate legibility 1-5 and give one Arabic tip about letter shapes (e.g. a/d, n/h, spacing).
Explanations in clear Modern Standard Arabic.
Return ONLY JSON: {"read":"...","correct":"...","score":0-100,"legibility":1-5,"mistakes":[{"wrong":"..","right":"..","ar":".."}],"tip_ar":"..."}''',
        image: png,
        mime: 'image/png',
      );
      if (r is Map) {
        result = r;
        final score = (r['score'] as num?)?.round() ?? 0;
        s.logSkill('write', score, 'handwrite');
        for (final m in (r['mistakes'] as List? ?? const []).whereType<Map>()) {
          s.addMistake('write', '${m['wrong'] ?? ''}', '${m['right'] ?? ''}', '${m['ar'] ?? ''}');
        }
        s.addXp(8);
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _clear() => setState(() {
        strokes.clear();
        result = null;
        err = '';
      });

  @override
  Widget build(BuildContext context) {
    final r = result;
    return PageBody(children: [
      Row(children: [
        Expanded(
          child: SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, icon: const Icon(Icons.draw_rounded), label: Tx('كتابة حرّة')),
              ButtonSegment(value: true, icon: const Icon(Icons.hearing_rounded), label: Tx('إملاء')),
            ],
            selected: {dictation},
            onSelectionChanged: (v) {
              setState(() => dictation = v.first);
              _clear();
              if (dictation) Voice.I.say(target, slow: true);
            },
          ),
        ),
      ]),
      const SizedBox(height: 12),
      if (dictation)
        Panel(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            const Sohail(size: 46, talking: false),
            const SizedBox(width: 10),
            const Expanded(child: Tx('استمع إلى الجملة واكتبها بيدك.', style: TextStyle(fontWeight: FontWeight.w700))),
            IconButton.filledTonal(onPressed: () => Voice.I.say(target, slow: true), icon: const Icon(Icons.volume_up_rounded)),
            IconButton(
              tooltip: tr('جملة أخرى'),
              onPressed: () {
                setState(() => di++);
                _clear();
                Voice.I.say(target, slow: true);
              },
              icon: const Icon(Icons.skip_next_rounded),
            ),
          ]),
        ),
      const SizedBox(height: 10),
      // الورقة
      ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: RepaintBoundary(
          key: paperKey,
          child: Container(
            height: 300,
            color: Colors.white,
            // يلتقط اللمس فورًا حتى لا تتحرك الصفحة أثناء الكتابة
            child: RawGestureDetector(
              gestures: {
                EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(() => EagerGestureRecognizer(), (_) {}),
              },
              child: Listener(
                onPointerDown: (e) => setState(() => strokes.add([e.localPosition])),
                onPointerMove: (e) {
                  if (strokes.isNotEmpty) setState(() => strokes.last.add(e.localPosition));
                },
                child: CustomPaint(painter: _Paper(strokes), size: Size.infinite),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Row(children: [
        OutlinedButton.icon(
          onPressed: strokes.isEmpty ? null : () => setState(() => strokes.removeLast()),
          icon: const Icon(Icons.undo_rounded),
          label: const Tx('تراجع'),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(onPressed: _clear, icon: const Icon(Icons.delete_outline_rounded), label: const Tx('امسح')),
        const Spacer(),
        FilledButton.icon(
          onPressed: busy ? null : _check,
          icon: busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.spellcheck_rounded),
          label: Tx(busy ? 'يقرأ خطّك…' : 'صحّح'),
        ),
      ]),
      ErrorText(err),
      if (r != null) ...[
        const SizedBox(height: 12),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              BigScore('${(r['score'] as num?)?.round() ?? 0}', 'الدرجة'),
              const Spacer(),
              Column(children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var k = 1; k <= 5; k++)
                    Icon(Icons.star_rounded, size: 22, color: k <= ((r['legibility'] as num?)?.round() ?? 0) ? MC.goldDeep : MC.line),
                ]),
                const Tx('وضوح الخط', style: TextStyle(color: MC.muted, fontSize: 12)),
              ]),
            ]),
            const SizedBox(height: 10),
            const Tx('ما قرأته:', style: TextStyle(fontWeight: FontWeight.w800)),
            En('${r['read'] ?? ''}', style: const TextStyle(fontSize: 17)),
            const SizedBox(height: 8),
            const Tx('الصواب:', style: TextStyle(fontWeight: FontWeight.w800, color: MC.teal)),
            Row(children: [
              Expanded(child: En('${r['correct'] ?? ''}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
              SpeakButton('${r['correct'] ?? ''}'),
            ]),
            for (final m in (r['mistakes'] as List? ?? const []).whereType<Map>())
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.close_rounded, color: Color(0xFFE5484D), size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      En('${m['wrong']} → ${m['right']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${m['ar'] ?? ''}', style: const TextStyle(color: MC.muted)),
                    ]),
                  ),
                ]),
              ),
            if ('${r['tip_ar'] ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 10),
              Panel(color: MC.goldPale, padding: const EdgeInsets.all(10), child: Text('✍️ ${r['tip_ar']}')),
            ],
          ]),
        ),
      ],
    ]);
  }
}

class _Paper extends CustomPainter {
  final List<List<Offset>> strokes;
  _Paper(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = const Color(0xFFBFD7FF)
      ..strokeWidth = 1.2;
    for (var y = 60.0; y < size.height; y += 60) {
      canvas.drawLine(Offset(16, y), Offset(size.width - 16, y), line);
      // خط مساعد منقّط لارتفاع الحروف الصغيرة
      for (var x = 16.0; x < size.width - 16; x += 10) {
        canvas.drawLine(Offset(x, y - 22), Offset(x + 4, y - 22), Paint()..color = const Color(0xFFE6EEFF));
      }
    }
    final pen = Paint()
      ..color = const Color(0xFF1E2A5A)
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final s in strokes) {
      if (s.length == 1) {
        canvas.drawCircle(s.first, 1.8, Paint()..color = pen.color);
        continue;
      }
      final path = Path()..moveTo(s.first.dx, s.first.dy);
      for (var i = 1; i < s.length; i++) {
        final a = s[i - 1], b = s[i];
        path.quadraticBezierTo(a.dx, a.dy, (a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      }
      canvas.drawPath(path, pen);
    }
  }

  @override
  bool shouldRepaint(_Paper old) => true;
}
