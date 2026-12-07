import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../ai.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import 'listen_speak.dart' show SpeechCapture;

// =====================================================================
// 📷 عدسة مدى: صوّر ما حولك فتظهر عليه بطاقات إنجليزية (واقع معزّز مبسّط)
// يعمل على كل الأجهزة: الصورة تُحلَّل بالذكاء الاصطناعي ثم تُرسم الدبابيس فوقها.
// =====================================================================

class LensMode {
  final String id, emoji, title, hint, prompt;
  final bool two, ask;
  const LensMode(this.id, this.emoji, this.title, this.hint, this.prompt, {this.two = false, this.ask = false});
}

const lensModes = [
  LensMode('label', '🏷️', 'سمِّ ما حولي', 'صوّر غرفتك أو الشارع؛ تظهر أسماء الأشياء فوقها.',
      'Identify 6–10 clearly visible objects. For each give a pin at its centre (x,y from 0 to 1 of the image width/height), the English noun with a/an and its Arabic meaning. In items add a useful phrase for each object. Add 3 questions about the scene.'),
  LensMode('narrate', '🎙️', 'صِف المشهد بمستواي', 'وصف صوتي ونصي للصورة على مقاس مستواك.',
      'Describe the scene in text_en in 5–7 sentences at the learner level (prepositions, present continuous). Add pins for 5 key objects. Add 3 comprehension questions.'),
  LensMode('activity', '🎯', 'اقترح نشاطًا من صورتي', 'يفهم سُهيل ما تفعله أو أين أنت، ويقترح موقفًا تتدرّب عليه.',
      'Infer what the learner is probably doing or where they are (say it is a guess). In text_en write a short realistic role-play situation for this place with 6 lines (A:/B:). In items give 6 phrases they would really need here. Add 3 questions.'),
  LensMode('colors', '🎨', 'الألوان والخامات', 'ما لون كل شيء؟ ومن أي خامة صُنع؟',
      'For 6–8 objects give pins with English "colour + material + noun" (e.g. "a brown leather sofa") and Arabic. In items explain adjective order (opinion, size, age, shape, colour, origin, material). Add 3 questions about colours and materials.'),
  LensMode('measure', '📏', 'مختبر القياس', 'قدّر أطوال الأشياء ووحداتها (تقديرية).',
      'Pick 5 objects. Pin each with "a <noun> — about N cm / N inches" (clearly an estimate). In items teach measurement phrases (It is about… long/wide/tall, height, width, depth). Questions: ask the learner to choose the most likely size or convert units. Mention in tip_ar that the values are approximate.'),
  LensMode('product', '🔍', 'استكشف منتجًا أو آلة', 'صوّر جهازًا أو منتجًا لتعرف أجزاءه ووظائفها.',
      'The photo shows a product or machine. Pin 5–8 visible parts (English part name + Arabic). In items give each part and its function in one simple English sentence. Do not invent claims about brand specifications. Add 3 questions.'),
  LensMode('diagram', '📈', 'المخطط الحي', 'صوّر مخططًا أو رسمًا بيانيًا من كتاب؛ يشرحه سُهيل بالإنجليزية.',
      'The photo is a diagram, chart or infographic. Pin its main parts. In text_en explain it as a teacher would (5–7 sentences, describing trends or processes). In items list the key academic words. Add 3 questions.'),
  LensMode('desk', '🗂️', 'مكتبي الذكي', 'حوّل أشياء مكتبك إلى بطاقات مراجعة تُحفظ في كلماتك.',
      'Pin every useful object on this desk or workspace. In items give each object as en, Arabic meaning, and note_ar with a sample sentence. Add 3 questions.'),
  LensMode('sign', '🪧', 'اقرأ لي اللافتة', 'صوّر لافتة أو قائمة طعام أو علبة؛ يقرأ لك الإنجليزي ويشرحه.',
      'The photo shows English text (a sign, menu, label or box). In text_en copy the important English text exactly. In ar give a clear Arabic translation. Pin each main text block. In items explain 5 key words or phrases (en, ar, note_ar on when it is used). Add 3 questions about what the text says.'),
  LensMode('kitchen', '🛒', 'مساعد المطبخ والسوق', 'صوّر طعامًا أو منتجًا؛ تعرف اسمه وجملة تستعملها وأنت تشتريه أو تطبخه.',
      'The photo shows food, groceries or kitchen items. Pin each item (English with a/an or some + Arabic). In items give for each a useful shopping or cooking sentence (e.g. "Can I have a kilo of tomatoes, please?") with Arabic and a tip in note_ar. Add 3 questions.'),
  LensMode('compare', '⚖️', 'قارن بين صورتين', 'اختر صورتين؛ يشرح لك الفروق بلغة المقارنة.',
      'Two images are attached (first and second). In text_en compare them in 5–7 sentences using comparatives and superlatives (bigger than, the most…, while, whereas). In items list the main differences. Add 3 questions.',
      two: true),
  LensMode('ask', '❓', 'اسأل عن صورتك بصوتك', 'صوّر، ثم اسأل بالإنجليزية عن أي شيء فيها.',
      'Answer the learner question about the image in text_en simply and correctly. Pin the objects you mention. In items correct the learner question if it had mistakes (en = corrected question, note_ar = explanation).',
      ask: true),
];

const _schema = '''Return ONLY valid JSON:
{"pins":[{"x":0.5,"y":0.5,"en":"English","ar":"Arabic"}],"text_en":"","ar":"Arabic translation of text_en if any",
 "items":[{"en":"","ar":"","note_ar":""}],"questions":[{"q":"","options":["a","b","c"],"answer":0,"why_ar":""}],"tip_ar":""}
Arabic must be clear Modern Standard Arabic. Never identify real people; refer to them only as "a person".''';

class LensHub extends StatelessWidget {
  const LensHub({super.key});

  @override
  Widget build(BuildContext context) => PageBody(children: [
        const Panel(
          gradient: LinearGradient(colors: [Color(0xFF14A3B8), Color(0xFF7C5CFF)]),
          child: Tx('📷 عدسة مدى: صوّر أي شيء حولك، فيتحوّل إلى درس إنجليزي بدبابيس فوق الصورة. الصور لا تُحفظ في أي خادم.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, height: 1.6)),
        ),
        const SizedBox(height: 10),
        for (final m in lensModes)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              child: ListTile(
                leading: AnimatedEmoji(m.emoji, size: 28),
                title: Tx(m.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Tx(m.hint),
                onTap: () => openPage(context, m.title, LensScreen(mode: m)),
              ),
            ),
          ),
      ]);
}

class LensScreen extends StatefulWidget {
  final LensMode mode;
  const LensScreen({super.key, required this.mode});
  @override
  State<LensScreen> createState() => _LensScreenState();
}

class _LensScreenState extends State<LensScreen> {
  Uint8List? img, img2;
  double aspect = 4 / 3;
  bool busy = false, showAr = false;
  String err = '', question = '';
  String level = '';
  Map? res;
  final picks = <int, int>{};
  int? active;

  Future<void> _pick(ImageSource src, {bool second = false}) async {
    try {
      final x = await ImagePicker().pickImage(source: src, maxWidth: 1280, maxHeight: 1280, imageQuality: 80);
      if (x == null) return;
      final b = await x.readAsBytes();
      if (second) {
        setState(() => img2 = b);
        return;
      }
      final im = await decodeImageFromList(b);
      setState(() {
        img = b;
        aspect = im.width / im.height;
        res = null;
      });
    } catch (_) {
      setState(() => err = 'تعذّر فتح الكاميرا أو الصورة على هذا الجهاز؛ جرّب «من المعرض».');
    }
  }

  Future<void> _run() async {
    final m = widget.mode;
    if (img == null || (m.two && img2 == null)) {
      setState(() => err = m.two ? 'اختر الصورتين أولًا.' : 'اختر صورة أولًا.');
      return;
    }
    if (m.ask && question.trim().isEmpty) {
      setState(() => err = 'اسأل سؤالك أولًا.');
      return;
    }
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
      res = null;
      picks.clear();
    });
    try {
      final lv = (level.isEmpty ? (s.profile?.level ?? 'b1') : level).toUpperCase();
      // صورتان: تُوصف الثانية نصيًا أولًا ثم تُرسل الأولى مع الوصف
      String extra = '';
      if (m.two) {
        final d = await AiService(s.settings).ask('Describe this image objectively in 4 sentences in English.', image: img2);
        extra = '\nThe SECOND image (described in words): $d';
      }
      final r = await AiService(s.settings).askJson('''You are an English teacher. Learner level: CEFR $lv. Task: ${m.prompt}$extra
${m.ask ? 'Learner question: "$question"' : ''}
$_schema''', image: img);
      if (r is Map) {
        res = r;
        s.addXp(4);
        s.track('lens');
        if ('${r['text_en'] ?? ''}'.isNotEmpty) Voice.I.say('${r['text_en']}');
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    Voice.I.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.mode;
    final r = res;
    final pins = (r?['pins'] as List? ?? const []).whereType<Map>().toList();
    return PageBody(children: [
      Panel(color: MC.tealSoft, child: Tx(m.hint)),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        FilledButton.icon(onPressed: () => _pick(ImageSource.camera), icon: const Icon(Icons.photo_camera_rounded), label: const Tx('صوّر')),
        OutlinedButton.icon(onPressed: () => _pick(ImageSource.gallery), icon: const Icon(Icons.photo_library_rounded), label: const Tx('من المعرض')),
        if (m.two)
          OutlinedButton.icon(
            onPressed: () => _pick(ImageSource.gallery, second: true),
            icon: const Icon(Icons.add_photo_alternate_rounded),
            label: Tx(img2 == null ? 'الصورة الثانية' : 'الصورة الثانية ✓'),
          ),
      ]),
      const SizedBox(height: 10),
      if (img != null)
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: AspectRatio(
            aspectRatio: aspect,
            child: LayoutBuilder(builder: (context, c) {
              return Stack(children: [
                Positioned.fill(child: Image.memory(img!, fit: BoxFit.fill)),
                for (final (i, p) in pins.indexed)
                  Positioned(
                    left: (((p['x'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0)) * c.maxWidth - 14,
                    top: (((p['y'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0)) * c.maxHeight - 14,
                    child: GestureDetector(
                      onTap: () {
                        setState(() => active = i);
                        Voice.I.say('${p['en']}');
                      },
                      child: _Pin(label: active == i || showAr ? '${p['en']}${showAr ? '\n${p['ar'] ?? ''}' : ''}' : '${p['en']}', active: active == i, index: i),
                    ),
                  ),
              ]);
            }),
          ),
        ),
      if (img2 != null) Padding(padding: const EdgeInsets.only(top: 8), child: ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.memory(img2!, height: 140, fit: BoxFit.cover))),
      const SizedBox(height: 10),
      if (m.ask) ...[
        if (question.isNotEmpty) En('❓ $question', style: const TextStyle(fontWeight: FontWeight.w700)),
        SpeechCapture(seconds: 12, startLabel: 'اسأل بصوتك', onDone: (x, _) => setState(() => question = x)),
        const SizedBox(height: 8),
      ],
      Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
        const Tx('المستوى:'),
        for (final l in const ['', 'a2', 'b1', 'b2', 'c1']) ChoiceChip(label: Tx(l.isEmpty ? 'مستواي' : l.toUpperCase()), selected: level == l, onSelected: (_) => setState(() => level = l)),
      ]),
      const SizedBox(height: 8),
      GradientButton(label: busy ? 'سُهيل ينظر…' : 'حلّل الصورة', icon: Icons.center_focus_strong_rounded, onPressed: busy ? null : _run),
      ErrorText(err),
      if (busy) const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator())),
      if (r != null) ...[
        SwitchListTile(contentPadding: EdgeInsets.zero, value: showAr, onChanged: (v) => setState(() => showAr = v), title: const Tx('أظهر العربية على الدبابيس')),
        if ('${r['text_en'] ?? ''}'.isNotEmpty)
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [const Spacer(), SpeakButton('${r['text_en']}')]),
              En('${r['text_en']}', style: const TextStyle(height: 1.6, fontSize: 16)),
              if ('${r['ar'] ?? ''}'.isNotEmpty) Text('${r['ar']}', style: const TextStyle(color: MC.muted, height: 1.6)),
            ]),
          ),
        for (final it in (r['items'] as List? ?? const []).whereType<Map>())
          Card(
            child: ListTile(
              title: En('${it['en'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${it['ar'] ?? ''}${'${it['note_ar'] ?? ''}'.isEmpty ? '' : '\n${it['note_ar']}'}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                SpeakButton('${it['en'] ?? ''}'),
                IconButton(
                  icon: const Icon(Icons.bookmark_add_rounded, color: MC.violet),
                  onPressed: () {
                    final s = AppScope.read(context);
                    final w = '${it['en'] ?? ''}'.split(RegExp(r'[—:(]')).first.trim();
                    s.addWords([Word(word: w, ar: '${it['ar'] ?? ''}', tip: '${it['note_ar'] ?? ''}', example: '${it['en'] ?? ''}', date: dayKey())]);
                    snack(context, 'حُفظت «$w» ✓');
                  },
                ),
              ]),
            ),
          ),
        for (final (i, q) in (r['questions'] as List? ?? const []).whereType<Map>().indexed)
          Panel(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              En('${i + 1}. ${q['q']}', style: const TextStyle(fontWeight: FontWeight.w700)),
              for (final (k, o) in (q['options'] as List? ?? const []).indexed)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      alignment: AlignmentDirectional.centerStart,
                      backgroundColor: picks[i] == null
                          ? null
                          : k == answerIndex(q)
                              ? MC.teal.withValues(alpha: 0.15)
                              : (picks[i] == k ? MC.coral.withValues(alpha: 0.12) : null),
                    ),
                    onPressed: picks[i] != null
                        ? null
                        : () {
                            setState(() => picks[i] = k);
                            if (k == answerIndex(q)) AppScope.read(context).addXp(1);
                          },
                    child: En('$o'),
                  ),
                ),
              if (picks[i] != null && '${q['why_ar'] ?? ''}'.isNotEmpty) Text('${q['why_ar']}', style: const TextStyle(color: MC.muted)),
            ]),
          ),
        if ('${r['tip_ar'] ?? ''}'.isNotEmpty) Panel(color: MC.goldPale, padding: const EdgeInsets.all(12), child: Text('💡 ${r['tip_ar']}')),
      ],
    ]);
  }
}

class _Pin extends StatelessWidget {
  final String label;
  final bool active;
  final int index;
  const _Pin({required this.label, required this.active, required this.index});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 400 + index * 120),
        curve: Curves.elasticOut,
        builder: (context, v, child) => Transform.scale(scale: v, alignment: Alignment.topLeft, child: child),
        child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? MC.coral : MC.teal,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 6)],
            ),
            child: Center(child: Text('${index + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12))),
          ),
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            constraints: const BoxConstraints(maxWidth: 160),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(10)),
            child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: MC.ink)),
          ),
        ]),
      );
}
