import 'dart:async';

import 'package:flutter/material.dart';

import 'package:flutter/services.dart';

import '../ai.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

const _modes = [
  ('email', 'رسالة عمل'),
  ('cover', 'خطاب تقديم'),
  ('cv', 'سيرة ذاتية'),
  ('message', 'رسالة قصيرة'),
  ('free', 'كتابة حرة'),
];

/// قوالب جاهزة يبدأ منها المتعلّم، ثم يصحّحها سُهيل ويشرح كل تعديل
const _templates = {
  'email': 'Subject: [topic of your email]\n\nDear [Name],\n\nI am writing to [reason for writing].\n\n[Details: what happened, what you need, and by when.]\n\nPlease let me know if you have any questions.\n\nKind regards,\n[Your name]\n[Your job title]',
  'cover': 'Dear Hiring Manager,\n\nI am writing to apply for the position of [Job Title] at [Company]. I have [number] years of experience in [field].\n\nIn my current role at [Company], I [one strong achievement with a number].\n\nI am excited about this role because [reason connected to the company].\n\nThank you for your time. I would welcome the chance to discuss my application.\n\nSincerely,\n[Your name]',
  'cv': '[YOUR NAME]\n[City, Country] · [email] · [phone]\n\nPROFILE\n[Job title] with [number] years of experience in [field]. Skilled in [skill], [skill] and [skill].\n\nEXPERIENCE\n[Job Title], [Company] — [Year]–[Year]\n• Improved [what] by [number]% by [how].\n• Led [project or team] to [result].\n\nEDUCATION\n[Degree], [University] — [Year]\n\nSKILLS\n• [skill]  • [skill]  • [skill]\n\nLANGUAGES\nArabic (native) · English ([level])',
  'message': 'Hi [Name],\n\nJust a quick message to [reason].\n\n[One or two sentences with the details.]\n\nThanks,\n[Your name]',
};

class WriteScreen extends StatefulWidget {
  final String initialMode;
  const WriteScreen({super.key, this.initialMode = 'email'});
  @override
  State<WriteScreen> createState() => _WriteScreenState();
}

class _WriteScreenState extends State<WriteScreen> {
  late String mode = widget.initialMode;
  Timer? timer;
  int left = 40 * 60;
  final topic = TextEditingController();
  final essay = TextEditingController();
  final scroll = ScrollController();
  String hint = '', err = '';
  bool suggesting = false, grading = false;
  Map? report;

  int get wordCount => RegExp(r'\S+').allMatches(essay.text).length;

  @override
  void initState() {
    super.initState();
    essay.addListener(() => setState(() {}));
    if (mode == 'ielts2') hint = _ieltsHint;
  }

  static const _ieltsHint = 'المطلوب في المهمة الثانية مقال من 250 كلمة على الأقل، خلال 40 دقيقة.';

  void toggleTimer() {
    if (timer != null) {
      timer!.cancel();
      setState(() => timer = null);
      return;
    }
    if (left <= 0) left = 40 * 60;
    setState(() {
      timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        setState(() => left--);
        if (left <= 0) {
          t.cancel();
          setState(() => timer = null);
          snack(context, '⏰ انتهى الوقت! اضغط «صحّح كتابتي».');
        }
      });
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    topic.dispose();
    essay.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> suggest() async {
    final s = AppScope.read(context);
    setState(() {
      suggesting = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.topic(s.profile ?? Profile(), mode), quick: true);
      if (r is Map) {
        topic.text = '${r['topic'] ?? ''}';
        hint = '${r['hint_ar'] ?? ''}';
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => suggesting = false);
    }
  }

  Future<void> grade() async {
    if (wordCount < 15) {
      setState(() => err = 'اكتب خمس عشرة كلمة على الأقل ليكون التصحيح مفيدًا.');
      return;
    }
    final s = AppScope.read(context);
    setState(() {
      grading = true;
      err = '';
    });
    timer?.cancel();
    timer = null;
    try {
      final r = await AiService(s.settings)
          .askJson(Prompts.grade(s.profile ?? Profile(), mode, topic.text.trim(), essay.text.trim()));
      if (r is Map) {
        report = r;
        s.addHistory(mode, '${r['overall'] ?? ''}');
        for (final m in (r['mistakes'] is List ? r['mistakes'] as List : const []).whereType<Map>().take(8)) {
          s.addMistake('write', '${m['wrong'] ?? ''}', '${m['right'] ?? ''}', '${m['why_ar'] ?? ''}');
        }
        if (!s.done('write')) {
          if (mounted) snack(context, s.award(20, 'write'));
        } else {
          s.addXp(5);
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (scroll.hasClients) {
            scroll.animateTo(scroll.position.maxScrollExtent,
                duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
          }
        });
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => grading = false);
    }
  }

  static const _ink = Color(0xFF15171C);
  static const _panel = Color(0xFF1E2128);
  static const _accent = Color(0xFF4F8CFF);

  InputDecoration _dark(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.35)),
        filled: true,
        fillColor: _panel,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _accent, width: 1.5)),
        contentPadding: const EdgeInsets.all(16),
      );

  Widget _editor() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _ink,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 30, offset: const Offset(0, 14))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // شريط الأدوات
          Row(children: [
            for (final c in [const Color(0xFFFF5F57), const Color(0xFFFEBC2E), const Color(0xFF28C840)])
              Container(width: 11, height: 11, margin: const EdgeInsetsDirectional.only(end: 6), decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(mode == 'ielts2' ? 'IELTS · Task 2' : 'Writing Studio',
                  style: enText(13, color: Colors.white70, weight: FontWeight.w600)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(99)),
              child: Text('$wordCount كلمة', style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ),
          ]),
          const SizedBox(height: 14),
          if (mode != 'ielts2')
            Wrap(spacing: 8, children: [
              for (final m in _modes)
                ChoiceChip(
                  label: Text(m.$2),
                  selected: mode == m.$1,
                  showCheckmark: false,
                  selectedColor: _accent,
                  backgroundColor: _panel,
                  side: BorderSide.none,
                  labelStyle: TextStyle(color: mode == m.$1 ? Colors.white : Colors.white70, fontWeight: FontWeight.w600),
                  onSelected: (_) => setState(() {
                    final wasTemplate = essay.text.trim().isEmpty || _templates.values.contains(essay.text);
                    mode = m.$1;
                    if (wasTemplate) essay.text = _templates[mode] ?? '';
                  }),
                ),
            ])
          else
            Row(children: [
              Icon(Icons.timer_outlined, color: left < 300 ? MC.coralLight : Colors.white70),
              const SizedBox(width: 8),
              Text(mmss(left),
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: left < 300 ? MC.coralLight : Colors.white,
                      fontFeatures: const [FontFeature.tabularFigures()])),
              const Spacer(),
              TextButton.icon(
                onPressed: toggleTimer,
                style: TextButton.styleFrom(foregroundColor: _accent),
                icon: Icon(timer == null ? Icons.play_arrow : Icons.pause),
                label: Text(timer == null ? (left == 40 * 60 ? 'ابدأ المؤقّت' : 'تابِع') : 'إيقاف'),
              ),
            ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: TextField(
                  controller: topic,
                  maxLines: 3,
                  minLines: 1,
                  style: enText(15, color: Colors.white, weight: FontWeight.w600),
                  decoration: _dark('Topic: write the task or question here'),
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: suggesting ? null : suggest,
              style: TextButton.styleFrom(foregroundColor: MC.goldLight),
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: Text(suggesting ? '…' : 'اقترح'),
            ),
          ]),
          if (hint.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(hint, style: const TextStyle(color: Colors.white54, fontSize: 12.5))),
          if (_templates.containsKey(mode))
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: MC.goldLight),
                onPressed: () => setState(() => essay.text = _templates[mode]!),
                icon: const Icon(Icons.description_rounded, size: 18),
                label: const Tx('ابدأ من قالب جاهز، واستبدل ما بين الأقواس [ ]'),
              ),
            ),
          const SizedBox(height: 10),
          Directionality(
            textDirection: TextDirection.ltr,
            child: TextField(
              controller: essay,
              minLines: 12,
              maxLines: 30,
              style: enText(16, color: Colors.white, height: 1.7),
              cursorColor: _accent,
              decoration: _dark('Start writing in English…'),
            ),
          ),
          const SizedBox(height: 14),
          GradientButton(
            label: grading ? 'جارٍ التصحيح…' : 'صحّح كتابتي وحسّن أسلوبي',
            icon: Icons.fact_check_rounded,
            busy: grading,
            gradient: const LinearGradient(colors: [Color(0xFF6EA8FF), _accent]),
            onPressed: grade,
          ),
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err, style: const TextStyle(color: MC.coralLight))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 1000;
      final r = report;
      final side = r == null
          ? Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: MS.soft),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.tips_and_updates_rounded, color: _accent),
                  const SizedBox(width: 8),
                  Tx('اقتراحات المصحّح', style: display(16)),
                ]),
                const SizedBox(height: 10),
                const Tx('اكتب نصّك ثم اضغط «صحّح». ستظهر هنا درجتك، وأخطاؤك مصنّفة بالألوان، ومفردات أقوى، ونسخة أفضل من نصّك.',
                    style: TextStyle(color: MC.body, height: 1.7)),
                const SizedBox(height: 12),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  _tag('القواعد', MC.coral),
                  _tag('المفردات', const Color(0xFF8B5CF6)),
                  _tag('الأسلوب', MC.mint),
                ]),
              ]),
            )
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _reportWidgets(context, r));
      if (wide) {
        return SingleChildScrollView(
          controller: scroll,
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: double.infinity),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 3, child: _editor()),
                const SizedBox(width: 18),
                Expanded(flex: 2, child: side),
              ]),
            ),
          ),
        );
      }
      return PageBody(controller: scroll, children: [
        _editor(),
        const SizedBox(height: 16),
        side,
      ]);
    });
  }

  Widget _tag(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(99)),
        child: Text(t, style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12)),
      );

  List<Widget> _reportWidgets(BuildContext context, Map r) {
    final crit = (r['criteria'] is List ? r['criteria'] as List : const []).whereType<Map>().toList();
    final mistakes = (r['mistakes'] is List ? r['mistakes'] as List : const []).whereType<Map>().toList();
    final vocab = (r['vocab'] is List ? r['vocab'] as List : const []).whereType<Map>().toList();
    final better = '${r['better_version'] ?? ''}';
    return [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF6EA8FF), _accent]),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(children: [
          Text('${r['overall'] ?? ''}', textDirection: TextDirection.ltr, style: enText(46, color: Colors.white, weight: FontWeight.w800)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Tx('درجتك التقديرية', style: TextStyle(color: Colors.white70, fontSize: 12)),
              Text('${r['next_ar'] ?? ''}', style: const TextStyle(color: Colors.white, height: 1.5, fontSize: 13)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      if (crit.isNotEmpty) Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final c in crit) CritBar(c)])),
      Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: MS.soft),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Tx('اقتراحات المصحّح', style: display(16)),
            const Spacer(),
            _tag('${mistakes.length + vocab.length}', _accent),
          ]),
          const SizedBox(height: 10),
          if (mistakes.isEmpty) const Tx('لا توجد أخطاء واضحة. عمل ممتاز 👏'),
          for (final m in mistakes)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: MC.coralSoft.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(14),
                border: const BorderDirectional(start: BorderSide(color: MC.coral, width: 4)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _tag('القواعد', MC.coral),
                const SizedBox(height: 6),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text.rich(TextSpan(children: [
                    TextSpan(text: '${m['wrong'] ?? ''}', style: const TextStyle(color: MC.bad, decoration: TextDecoration.lineThrough)),
                    const TextSpan(text: '  →  '),
                    TextSpan(text: '${m['right'] ?? ''}', style: const TextStyle(color: MC.ok, fontWeight: FontWeight.w700)),
                  ])),
                ),
                Muted('${m['why_ar'] ?? ''}', size: 12.5),
              ]),
            ),
          for (final v in vocab)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF3EEFF),
                borderRadius: BorderRadius.circular(14),
                border: const BorderDirectional(start: BorderSide(color: Color(0xFF8B5CF6), width: 4)),
              ),
              child: Row(children: [
                _tag('المفردات', const Color(0xFF8B5CF6)),
                const SizedBox(width: 8),
                Expanded(child: En('${v['basic'] ?? ''}  →  ${v['better'] ?? ''}', style: enText(14, color: MC.ink))),
              ]),
            ),
        ]),
      ),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: MC.mintSoft,
          borderRadius: BorderRadius.circular(22),
          border: const BorderDirectional(start: BorderSide(color: MC.mint, width: 4)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _tag('الأسلوب', MC.mint),
            const SizedBox(width: 8),
            Expanded(child: Tx('نسخة أفضل من نصّك', style: display(15))),
            IconButton(
              tooltip: 'نسخ',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: better));
                snack(context, 'تم النسخ ✓');
              },
              icon: const Icon(Icons.copy_rounded, color: MC.ok),
            ),
          ]),
          En(better, style: enText(15, color: MC.ink, height: 1.7)),
        ]),
      ),
    ];
  }
}
