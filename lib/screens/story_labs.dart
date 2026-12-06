import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ai.dart';
import '../characters.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

// =====================================================================
// ✍️ قصة نكتبها معًا، 📔 مذكراتي، 📖 رحلة سُهيل (قصة تكبر مع مستواك)
// =====================================================================

// ------------------------------------------------------------------ قصة نكتبها معًا
class CoStoryScreen extends StatefulWidget {
  const CoStoryScreen({super.key});
  @override
  State<CoStoryScreen> createState() => _CoStoryScreenState();
}

class _CoStoryScreenState extends State<CoStoryScreen> {
  final lines = <(String, String, String)>[]; // (من، الجملة، ملاحظة)
  final c = TextEditingController();
  bool busy = false;
  String err = '';

  @override
  void initState() {
    super.initState();
    lines.add(('ai', 'On a rainy evening, a small cat knocked on the door of an old bookshop.', ''));
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final t = c.text.trim();
    if (t.isEmpty || busy) return;
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final story = lines.map((l) => l.$2).join(' ');
      final r = await AiService(s.settings).askJson('''We are writing a story together, one sentence each. The learner is an Arab English learner at CEFR ${(s.profile?.level ?? 'b1').toUpperCase()}.
Story so far: """$story"""
Learner's new sentence: "$t"
1) If the learner's sentence has mistakes, give a corrected version and a one-line Arabic note (Modern Standard Arabic); otherwise "better" = "".
2) Continue the story with ONE vivid sentence of your own that builds on theirs (level-appropriate).
Return ONLY JSON: {"better":"...","note_ar":"...","next":"..."}''', quick: true);
      if (r is Map) {
        final better = '${r['better'] ?? ''}'.trim();
        lines.add(('me', better.isEmpty ? t : better, better.isEmpty ? '' : '${tr('كتبتَ')}: $t\n${r['note_ar'] ?? ''}'));
        lines.add(('ai', '${r['next'] ?? ''}', ''));
        c.clear();
        s.addXp(2);
        if (better.isNotEmpty) s.addMistake('write', t, better, '${r['note_ar'] ?? ''}');
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        const Panel(color: MC.goldPale, child: Tx('أكتب جملة، ويكتب سُهيل جملة… حتى تكتمل القصة. يصحّح جملتك بلطف قبل أن يكمل.', style: TextStyle(height: 1.6))),
        const SizedBox(height: 10),
        for (final (who, text, note) in lines)
          Align(
            alignment: who == 'ai' ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              constraints: const BoxConstraints(maxWidth: 560),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: who == 'ai' ? Colors.white : MC.coral.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(18)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                En(text, style: const TextStyle(fontSize: 16)),
                if (note.isNotEmpty) Text(note, style: const TextStyle(color: MC.muted, fontSize: 12.5)),
              ]),
            ),
          ),
        ErrorText(err),
        Row(children: [
          Expanded(
            child: TextField(
              controller: c,
              textDirection: TextDirection.ltr,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText: 'Your sentence…',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide.none),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: busy ? null : _send, icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send_rounded)),
        ]),
        const SizedBox(height: 10),
        if (lines.length > 4)
          OutlinedButton.icon(
            onPressed: () => showDialog(
              context: context,
              builder: (d) => AlertDialog(
                title: const Tx('قصتنا'),
                content: SingleChildScrollView(child: En(lines.map((l) => l.$2).join(' '), style: const TextStyle(height: 1.7))),
                actions: [SpeakButton(lines.map((l) => l.$2).join(' ')), TextButton(onPressed: () => Navigator.pop(d), child: const Tx('إغلاق'))],
              ),
            ),
            icon: const Icon(Icons.menu_book_rounded),
            label: const Tx('اقرأ القصة كاملة'),
          ),
      ]);
}

// ------------------------------------------------------------------ مذكراتي
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});
  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  static const _k = 'mada_journal';
  List<Map<String, dynamic>> entries = [];
  final c = TextEditingController();
  bool busy = false;
  String err = '';

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      try {
        entries = (jsonDecode(p.getString(_k) ?? '[]') as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (_) {}
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Future<void> _save() async => (await SharedPreferences.getInstance()).setString(_k, jsonEncode(entries));

  Future<void> _write() async {
    final t = c.text.trim();
    if (t.split(RegExp(r'[.!?]')).where((x) => x.trim().isNotEmpty).length < 2) {
      setState(() => err = 'اكتب جملتين أو ثلاثًا على الأقل.');
      return;
    }
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson('''An Arab English learner (CEFR ${(s.profile?.level ?? 'b1').toUpperCase()}) wrote today's diary entry: """$t"""
Correct it gently, keeping their voice. Return ONLY JSON: {"fixed":"corrected entry","note_ar":"one or two short notes in Modern Standard Arabic about the main mistakes","reply":"one warm English sentence responding to what they wrote"}''', quick: true);
      if (r is Map) {
        entries.insert(0, {'d': dayKey(), 'text': t, 'fixed': '${r['fixed'] ?? t}', 'note': '${r['note_ar'] ?? ''}', 'reply': '${r['reply'] ?? ''}'});
        await _save();
        c.clear();
        s.addXp(6);
        s.logSkill('write', 70, 'journal');
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = entries.isNotEmpty && entries.first['d'] == dayKey();
    final months = <String, List<Map<String, dynamic>>>{};
    for (final e in entries) {
      months.putIfAbsent('${e['d']}'.substring(0, 7), () => []).add(e);
    }
    return PageBody(children: [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Text('📔', style: TextStyle(fontSize: 30)),
            const SizedBox(width: 8),
            Expanded(child: Tx(today ? 'كتبت مذكرات اليوم ✓ يمكنك إضافة المزيد.' : 'ثلاث جمل عن يومك بالإنجليزية.', style: display(16))),
          ]),
          const SizedBox(height: 8),
          TextField(
            controller: c,
            minLines: 3,
            maxLines: 6,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Today I…'),
          ),
          const SizedBox(height: 8),
          GradientButton(label: busy ? 'لحظة…' : 'احفظ وصحّح', icon: Icons.edit_note_rounded, onPressed: busy ? null : _write),
          ErrorText(err),
        ]),
      ),
      for (final m in months.entries) ...[
        const SizedBox(height: 12),
        SectionTitle('${tr('كتاب شهر')} ${m.key} · ${m.value.length}'),
        for (final e in m.value)
          Panel(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${e['d']}', style: enText(12, color: MC.muted)),
              En('${e['fixed']}', style: const TextStyle(fontSize: 15.5)),
              if ('${e['note']}'.isNotEmpty) Text('✏️ ${e['note']}', style: const TextStyle(color: MC.muted, fontSize: 13)),
              if ('${e['reply']}'.isNotEmpty)
                Row(children: [
                  const Sohail(size: 26, talking: false),
                  const SizedBox(width: 6),
                  Expanded(child: En('${e['reply']}', style: const TextStyle(color: MC.violet, fontSize: 14))),
                ]),
            ]),
          ),
      ],
    ]);
  }
}

// ------------------------------------------------------------------ رحلة سُهيل
const _sagaLevels = ['a1', 'a2', 'b1', 'b2', 'c1', 'c2'];
const _sagaTitles = [
  'نجمة تسقط في المدينة',
  'خريطة في السوق القديم',
  'القطار الليلي إلى الشمال',
  'المدينة التي نسيت أسماءها',
  'محكمة الرياح',
  'العودة إلى السماء',
];

class SagaScreen extends StatefulWidget {
  const SagaScreen({super.key});
  @override
  State<SagaScreen> createState() => _SagaScreenState();
}

class _SagaScreenState extends State<SagaScreen> {
  static const _k = 'mada_saga';
  Map<String, String> chapters = {};
  int? busy;
  String err = '';

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      try {
        chapters = Map<String, String>.from(jsonDecode(p.getString(_k) ?? '{}') as Map);
      } catch (_) {}
      if (mounted) setState(() {});
    });
  }

  Future<void> _gen(int i) async {
    final s = AppScope.read(context);
    setState(() {
      busy = i;
      err = '';
    });
    try {
      final prev = i > 0 ? chapters['${i - 1}'] ?? '' : '';
      final text = await AiService(s.settings).ask('''Write chapter ${i + 1} of 6 of an adventure story for Arab learners of English.
Heroes: Rahhal (a curious young traveller) and Suhail (a small talking star who fell from the sky and wants to return home).
Chapter title idea (Arabic): "${_sagaTitles[i]}". Language level: CEFR ${_sagaLevels[i].toUpperCase()} — vocabulary and grammar must match it exactly; about ${180 + i * 60} words.
${prev.isEmpty ? 'This is the first chapter.' : 'Previous chapter (continue from it): """${prev.length > 1200 ? prev.substring(prev.length - 1200) : prev}"""'}
End with a small cliffhanger (except the last chapter, which ends happily). Return ONLY the English chapter text, no title.''');
      chapters['$i'] = text.trim();
      await (await SharedPreferences.getInstance()).setString(_k, jsonEncode(chapters));
      s.addXp(5);
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final lv = _sagaLevels.indexOf((s.profile?.level ?? 'a1') == 'pa1' ? 'a1' : (s.profile?.level ?? 'a1'));
    return PageBody(children: [
      const Panel(
        color: MC.goldPale,
        child: Tx('قصة من ستة فصول، كل فصل بمستوى أعلى. يُفتح الفصل حين تصل إلى مستواه، فتكبر القصة معك.', style: TextStyle(height: 1.6)),
      ),
      ErrorText(err),
      for (var i = 0; i < 6; i++)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                CircleAvatar(
                  backgroundColor: i <= lv ? MC.coralSoft : MC.line,
                  child: i <= lv ? Text('${i + 1}', style: const TextStyle(color: MC.coral, fontWeight: FontWeight.w900)) : const Icon(Icons.lock_rounded, color: MC.muted),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Tx(_sagaTitles[i], style: display(16)),
                    Text(_sagaLevels[i].toUpperCase(), style: enText(12, color: MC.muted)),
                  ]),
                ),
                if (chapters['$i'] != null) SpeakButton(chapters['$i']!),
              ]),
              if (i > lv)
                Padding(padding: const EdgeInsets.only(top: 6), child: Tx('يُفتح عند وصولك إلى ${_sagaLevels[i].toUpperCase()}', style: const TextStyle(color: MC.muted)))
              else if (chapters['$i'] != null)
                ExpansionTile(tilePadding: EdgeInsets.zero, title: const Tx('اقرأ الفصل'), children: [En(chapters['$i']!, style: const TextStyle(height: 1.75, fontSize: 16))])
              else
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: busy != null || (i > 0 && chapters['${i - 1}'] == null) ? null : () => _gen(i),
                    icon: busy == i ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.auto_stories_rounded),
                    label: Tx(i > 0 && chapters['${i - 1}'] == null ? 'اقرأ الفصل السابق أولًا' : 'افتح الفصل'),
                  ),
                ),
            ]),
          ),
        ),
    ]);
  }
}
