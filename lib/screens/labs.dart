import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../ai.dart';
import '../labs.dart';
import '../usage.dart';
import '../noise.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import 'audio_labs.dart';
import 'story_labs.dart';
import 'quick_plan.dart';
import 'shop.dart';
import 'listen_speak.dart';
import 'theater.dart';

// =====================================================================
// 🧪 مختبرات مدى: المعرض + الشاشة الموحّدة لكل مختبر
// =====================================================================

/// أدوات لها شاشات خاصة (غير المختبرات الموحّدة)
List<(String, String, String, Color, Widget Function())> specialTools() => [
      ('القراءة والاستماع', '🎧', 'كتاب صوتي مظلَّل', const Color(0xFF8F6BFF), () => const AudiobookScreen()),
      ('القراءة والاستماع', '🗣️', 'وضع الظل (Shadowing)', const Color(0xFFFF5FA8), () => const ShadowingScreen()),
      ('القراءة والاستماع', '⏩', 'إملاء متدرّج السرعة', const Color(0xFF3D7BFF), () => const SpeedDictationScreen()),
      ('القراءة والاستماع', '🌙', 'مراجعة قبل النوم', const Color(0xFF5B4B8A), () => const BedtimeScreen()),
      ('القراءة والاستماع', '🚗', 'وضع السيارة', const Color(0xFF22B07D), () => const CarModeScreen()),
      ('المحادثة والنطق', '🎵', 'مختبر التنغيم', const Color(0xFFE0569B), () => const IntonationScreen()),
      ('المحادثة والنطق', '⏱️', 'مقياس الطلاقة', const Color(0xFFF2B01E), () => const FluencyScreen()),
      ('المحادثة والنطق', '🎬', 'مثّل مشهدًا من فيلم', const Color(0xFF6A5ACD), () => const FilmRoleScreen()),
      ('الكتابة والقواعد', '✍️', 'قصة نكتبها معًا', const Color(0xFF2EC4A6), () => const CoStoryScreen()),
      ('الكتابة والقواعد', '📔', 'مذكراتي بالإنجليزية', const Color(0xFFFF8A3D), () => const JournalScreen()),
      ('الكتابة والقواعد', '📖', 'رحلة سُهيل (قصة بفصول)', const Color(0xFF4FA3FF), () => const SagaScreen()),
      ('القراءة والاستماع', '🌍', 'اللهجات الأربع', const Color(0xFF2A6BD8), () => const AccentsScreen()),
      ('القراءة والاستماع', '☕', 'الاستماع وسط الضوضاء', const Color(0xFF8B5E3C), () => const NoisyListeningScreen()),
      ('القراءة والاستماع', '💡', 'الفكرة في جملة', const Color(0xFF14A37F), () => const GistScreen()),
      ('القراءة والاستماع', '🔢', 'كم كلمة سمعت؟', const Color(0xFFD97706), () => const WordCountScreen()),
      ('المحادثة والنطق', '⚡', 'ردّ في ٥ ثوانٍ', const Color(0xFFE5484D), () => const QuickReplyScreen()),
      for (final t in speakTasks) ('المحادثة والنطق', t.emoji, t.title, t.color, () => SpeakTaskScreen(task: t)),
      ('المحادثة والنطق', '📈', 'قارن نفسك بنفسك', const Color(0xFF22B07D), () => const SelfCompareScreen()),
      ('المحادثة والنطق', '🎭', 'مسرح مدى', const Color(0xFF6A3FD8), () => const TheaterHub()),
      ('سريع', '⏳', 'عندي دقائق قليلة', const Color(0xFFE5484D), () => const QuickPlanScreen()),
      ('سريع', '🛍️', 'متجر النقاط', const Color(0xFFB04BE0), () => const ShopScreen()),
    ];

class LabsHub extends StatelessWidget {
  const LabsHub({super.key});

  static const groups = ['سريع', 'القراءة والاستماع', 'المحادثة والنطق', 'الكتابة والقواعد', 'المفردات', 'الامتحانات'];

  Widget _tile(BuildContext context, String emoji, String title, Color c, VoidCallback onTap) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: c.withValues(alpha: 0.14)),
                child: Text(emoji, style: const TextStyle(fontSize: 28)),
              ),
              const SizedBox(height: 8),
              Tx(title, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final special = specialTools();
    final titles = {for (final t in special) t.$3: t, for (final l in labs) l.title: l};
    return PageBody(children: [
      FutureBuilder<List<String>>(
        future: UsageCounter.top(titles.keys),
        builder: (context, snap) {
          final top = snap.data ?? const [];
          if (top.length < 2) return const SizedBox.shrink();
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SectionTitle('⭐ الأكثر استخدامًا لديك'),
            SizedBox(
              height: 46,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final t in top)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ActionChip(
                      label: Tx(t, style: const TextStyle(fontWeight: FontWeight.w800)),
                      onPressed: () {
                        final x = titles[t];
                        if (x is Lab) {
                          openPage(context, x.title, LabScreen(lab: x));
                        } else if (x is (String, String, String, Color, Widget Function())) {
                          openPage(context, x.$3, x.$5());
                        }
                      },
                    ),
                  ),
              ]),
            ),
          ]);
        },
      ),
      for (final g in groups) ...[
        const SizedBox(height: 10),
        SectionTitle(g),
        LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth >= 1000 ? 6 : c.maxWidth >= 700 ? 5 : c.maxWidth >= 480 ? 4 : 3;
          final tiles = [
            for (final t in special.where((t) => t.$1 == g))
              _tile(context, t.$2, t.$3, t.$4, () => openPage(context, t.$3, t.$5())),
            for (final l in labs.where((l) => l.group == g))
              _tile(context, l.emoji, l.title, l.color, () => openPage(context, l.title, LabScreen(lab: l))),
          ];
          return GridView.count(
            crossAxisCount: cols,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.95,
            children: tiles,
          );
        }),
      ],
    ]);
  }
}

/// طلبات تجهيز مسبق جارية (حتى لا نكرّر الطلب نفسه إن فتح المتعلّم الدرس قبل اكتماله)
final labInFlight = <String?, Future<dynamic>>{};

class LabScreen extends StatefulWidget {
  final Lab lab;
  /// يُستدعى مرة واحدة بعد الإجابة عن كل الأسئلة (النسبة المئوية) — تستعمله «رحلتي»
  final void Function(int pct)? onComplete;
  /// يبدأ التوليد فورًا دون انتظار ضغط الزر (حين لا توجد مدخلات)
  final bool autoStart;
  /// مفتاح حفظ الدرس الجاهز (يُجهَّز مسبقًا في الخلفية فيفتح فورًا)
  final String? cacheKey;
  const LabScreen({super.key, required this.lab, this.onComplete, this.autoStart = false, this.cacheKey});
  @override
  State<LabScreen> createState() => _LabScreenState();
}

class _LabScreenState extends State<LabScreen> {
  late final ctrls = {for (final i in widget.lab.inputs) i.key: TextEditingController()};
  late String choice = widget.lab.choices.isEmpty ? '' : widget.lab.choices.first;
  Uint8List? image;
  bool busy = false;
  String err = '';
  Map? res;
  final picks = <int, int>{};
  bool _reported = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoStart) WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  void _maybeComplete(List<Map> qs) {
    if (_reported || widget.onComplete == null || qs.isEmpty || picks.length < qs.length) return;
    _reported = true;
    var ok = 0;
    for (final (i, q) in qs.indexed) {
      if (picks[i] == answerIndex(q)) ok++;
    }
    widget.onComplete!((ok * 100 / qs.length).round());
  }

  // وضع الاستماع
  final notes = TextEditingController();
  late double rate = widget.lab.rate;
  bool showQs = false, reveal = false, noise = false, playing = false;
  double noiseVol = 0.25;
  int plays = 0;

  Future<void> _listen(String text) async {
    if (playing) {
      await Voice.I.stopSpeaking();
      setState(() => playing = false);
      return;
    }
    setState(() {
      playing = true;
      plays++;
    });
    if (noise) await NoiseBox.I.start(noiseVol);
    await Voice.I.sayDialogue(text, rate: rate);
    await NoiseBox.I.stop();
    if (mounted) setState(() => playing = false);
  }

  @override
  void dispose() {
    for (final c in ctrls.values) {
      c.dispose();
    }
    notes.dispose();
    Voice.I.stopSpeaking();
    NoiseBox.I.stop();
    super.dispose();
  }

  int get words => (ctrls['text']?.text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length) ?? 0;

  Future<void> _pick(ImageSource src) async {
    try {
      final x = await ImagePicker().pickImage(source: src, maxWidth: 1024, maxHeight: 1024, imageQuality: 80);
      if (x != null) {
        final b = await x.readAsBytes();
        setState(() => image = b);
      }
    } catch (_) {
      setState(() => err = 'تعذّر فتح الصورة على هذا الجهاز.');
    }
  }

  Future<void> _run() async {
    final lab = widget.lab;
    for (final i in lab.inputs) {
      if (!i.optional && ctrls[i.key]!.text.trim().isEmpty) {
        setState(() => err = 'املأ: ${i.label}');
        return;
      }
    }
    if (lab.image && image == null) {
      setState(() => err = 'اختر صورة أولًا.');
      return;
    }
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
      res = null;
      picks.clear();
      showQs = false;
      reveal = false;
      plays = 0;
      notes.clear();
    });
    try {
      final values = {for (final e in ctrls.entries) e.key: e.value.text.trim()};
      final due = [...s.dueWords(), ...s.words.reversed].map((w) => w.word).toSet().take(10).toList();
      final ck = widget.cacheKey;
      dynamic r;
      if (ck != null && s.cache[ck] != null) {
        try {
          r = jsonDecode(s.cache[ck]!);
        } catch (_) {}
      }
      r ??= await (labInFlight[ck] ??
          AiService(s.settings).askJson(
            lab.prompt(values, choice, s.profile?.level ?? 'b1', due),
            image: image,
          ));
      if (ck != null && r is Map) s.putCache(ck, jsonEncode(r));
      if (r is Map) {
        res = r;
        s.addXp(5);
        s.track('lab');
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _save(Map it) {
    final s = AppScope.read(context);
    final en = '${it['en'] ?? ''}'.split(RegExp(r'[:—(→]')).first.replaceAll(RegExp(r'[✅❌]'), '').trim();
    if (en.isEmpty) return;
    s.addWords([Word(word: en, ar: '${it['ar'] ?? ''}', tip: '${it['note_ar'] ?? ''}', example: '${it['en'] ?? ''}', date: dayKey())]);
    snack(context, 'حُفظت «$en» في كلماتك ✓');
  }

  @override
  Widget build(BuildContext context) {
    final lab = widget.lab;
    final r = res;
    return PageBody(children: [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Text(lab.emoji, style: const TextStyle(fontSize: 34)),
            const SizedBox(width: 10),
            Expanded(child: Tx(lab.title, style: display(20))),
          ]),
          const SizedBox(height: 10),
          if (lab.choices.isNotEmpty) ...[
            Tx(lab.choiceLabel, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final c in lab.choices) ChoiceChip(label: Tx(c), selected: choice == c, onSelected: (_) => setState(() => choice = c)),
            ]),
            const SizedBox(height: 10),
          ],
          for (final i in lab.inputs) ...[
            TextField(
              controller: ctrls[i.key],
              minLines: i.multiline ? 3 : 1,
              maxLines: i.multiline ? 8 : 1,
              textDirection: i.english ? TextDirection.ltr : null,
              onChanged: lab.wordTarget != null ? (_) => setState(() {}) : null,
              decoration: InputDecoration(labelText: tr(i.label), hintText: i.hint, border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
          ],
          if (lab.wordTarget != null)
            Tx('عدد الكلمات: $words / ${lab.wordTarget}',
                style: TextStyle(fontWeight: FontWeight.w800, color: words == lab.wordTarget ? MC.teal : MC.coral)),
          if (lab.image) ...[
            if (image != null)
              ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.memory(image!, height: 180, fit: BoxFit.cover)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              OutlinedButton.icon(onPressed: () => _pick(ImageSource.camera), icon: const Icon(Icons.photo_camera_rounded), label: const Tx('صوّر')),
              OutlinedButton.icon(onPressed: () => _pick(ImageSource.gallery), icon: const Icon(Icons.photo_library_rounded), label: const Tx('من المعرض')),
            ]),
          ],
          const SizedBox(height: 10),
          GradientButton(
            label: busy ? 'لحظة…' : (r == null ? 'ابدأ' : 'مرة أخرى'),
            icon: Icons.auto_awesome_rounded,
            onPressed: busy ? null : _run,
          ),
        ]),
      ),
      ErrorText(err),
      if (busy) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
      if (r != null) ..._result(r),
    ]);
  }

  Widget _listenPanel(String text) => Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Tx('🎧 النص مخفي: استمع جيدًا، ودوّن ما تحتاجه، ثم أجب.', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: () => _listen(text),
            icon: Icon(playing ? Icons.stop_rounded : Icons.play_arrow_rounded),
            label: Tx(playing ? 'أوقف' : (plays == 0 ? 'استمع' : 'استمع مرة أخرى ($plays)')),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            const Tx('السرعة:'),
            for (final v in const [0.8, 1.0, 1.2, 1.4])
              ChoiceChip(label: Text('×$v'), selected: rate == v, onSelected: (_) => setState(() => rate = v)),
          ]),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: noise,
            onChanged: (v) => setState(() => noise = v),
            title: const Tx('ضجيج في الخلفية (كافيه)'),
          ),
          if (noise)
            Slider(
              value: noiseVol,
              min: 0.05,
              max: 0.8,
              label: '${(noiseVol * 100).round()}%',
              divisions: 15,
              onChanged: (v) {
                setState(() => noiseVol = v);
                NoiseBox.I.volume(v);
              },
            ),
          TextField(
            controller: notes,
            minLines: 2,
            maxLines: 8,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(labelText: tr('ملاحظاتك أثناء الاستماع'), border: const OutlineInputBorder()),
          ),
          if (!showQs) ...[
            const SizedBox(height: 8),
            GradientButton(label: 'انتهيت، أرني الأسئلة', icon: Icons.quiz_rounded, onPressed: plays == 0 ? null : () => setState(() => showQs = true)),
          ],
        ]),
      );

  List<Widget> _result(Map r) {
    final items = (r['items'] as List? ?? const []).whereType<Map>().toList();
    final qs = (r['questions'] as List? ?? const []).whereType<Map>().toList();
    final text = '${r['text_en'] ?? ''}'.trim();
    return [
      const SizedBox(height: 12),
      if ('${r['title'] ?? ''}'.isNotEmpty) En('${r['title']}', style: display(20)),
      if ('${r['intro_ar'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${r['intro_ar']}', style: const TextStyle(height: 1.6))),
      if (text.isNotEmpty && widget.lab.listen) ...[
        const SizedBox(height: 10),
        _listenPanel(text),
      ],
      if (text.isNotEmpty && (!widget.lab.listen || reveal)) ...[
        const SizedBox(height: 10),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Spacer(),
              SpeakButton(text),
            ]),
            SelectableText(text, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 16.5, height: 1.7)),
          ]),
        ),
      ],
      if (items.isNotEmpty) ...[
        const SizedBox(height: 10),
        for (final it in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      En('${it['en'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                      if ('${it['ar'] ?? ''}'.isNotEmpty) Text('${it['ar']}', style: const TextStyle(color: MC.coral, fontWeight: FontWeight.w700)),
                      if ('${it['note_ar'] ?? ''}'.isNotEmpty) Text('${it['note_ar']}', style: const TextStyle(color: MC.muted, fontSize: 13)),
                    ]),
                  ),
                  SpeakButton('${it['en'] ?? ''}'.replaceAll(RegExp(r'[✅❌]'), '')),
                  IconButton(tooltip: tr('احفظ في كلماتي'), onPressed: () => _save(it), icon: const Icon(Icons.bookmark_add_rounded, color: MC.violet)),
                ]),
              ),
            ),
          ),
      ],
      if (qs.isNotEmpty && (!widget.lab.listen || showQs)) ...[
        const SizedBox(height: 10),
        for (final (i, q) in qs.indexed)
          Panel(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              En('${i + 1}. ${q['q']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
              const SizedBox(height: 6),
              for (final (k, o) in (q['options'] as List? ?? const []).indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      alignment: AlignmentDirectional.centerStart,
                      backgroundColor: picks[i] == null
                          ? null
                          : k == answerIndex(q)
                              ? MC.teal.withValues(alpha: 0.15)
                              : k == picks[i]
                                  ? MC.coral.withValues(alpha: 0.12)
                                  : null,
                    ),
                    onPressed: picks[i] != null
                        ? null
                        : () {
                            setState(() => picks[i] = k);
                            if (k == answerIndex(q)) AppScope.read(context).addXp(1);
                            _maybeComplete(qs);
                          },
                    child: En('$o'),
                  ),
                ),
              if (picks[i] != null && '${q['why_ar'] ?? ''}'.isNotEmpty) Text('${q['why_ar']}', style: const TextStyle(color: MC.muted)),
            ]),
          ),
      ],
      if (widget.lab.listen && showQs && !reveal)
        OutlinedButton.icon(
          onPressed: () => setState(() => reveal = true),
          icon: const Icon(Icons.visibility_rounded),
          label: const Tx('أظهر النص المسموع'),
        ),
      if ('${r['tip_ar'] ?? ''}'.isNotEmpty) Panel(color: MC.goldPale, padding: const EdgeInsets.all(12), child: Text('💡 ${r['tip_ar']}')),
    ];
  }
}
