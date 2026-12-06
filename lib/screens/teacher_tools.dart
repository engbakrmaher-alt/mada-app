import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../ai.dart';
import '../cloud.dart';
import '../exporter.dart';
import '../placement_data.dart' show levelAr;
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

// =====================================================================
// 👩‍🏫 أدوات المعلّم ووليّ الأمر:
//  • الواجبات بمواعيد تسليم وتصحيح تلقائي على الخادم
//  • تقرير الفصل PDF
//  • إرسال تقرير المتعلّم لوليّ الأمر (واتساب أو مشاركة)
// =====================================================================

/// يرسل نصًّا عبر واتساب، أو عبر نافذة المشاركة في الجهاز
Future<void> shareReport(BuildContext context, String text, {bool whatsapp = false}) async {
  if (whatsapp) {
    final ok = await launchUrl(Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}'), mode: LaunchMode.externalApplication);
    if (ok) return;
  }
  try {
    await Share.share(text);
  } catch (_) {
    if (context.mounted) snack(context, 'تعذّرت المشاركة على هذا الجهاز');
  }
}

/// نص تقرير متعلّم من ملخص تقدّمه (يصلح لوليّ الأمر)
String memberReportText(String name, Map? s) {
  if (s == null) return 'تقرير مدى الأسبوعي · $name\nلم يزامن تقدّمه بعد.';
  final skills = (s['skills'] as Map?) ?? {};
  final lines = [
    for (final k in AppState.skills)
      if (skills[k] != null) '• ${AppState.skillAr[k]}: ${skills[k]}٪',
  ];
  return '''📊 تقرير «مدى» الأسبوعي · $name
المستوى: ${levelAr['${s['level']}'] ?? s['level'] ?? '—'}
النقاط هذا الأسبوع: ${s['week_xp'] ?? 0}
دقائق التعلّم هذا الأسبوع: ${s['minutes_week'] ?? 0}
السلسلة: ${s['streak'] ?? 0} يومًا
الكلمات المحفوظة: ${s['words'] ?? 0}
${lines.isEmpty ? '' : 'المهارات:\n${lines.join('\n')}'}''';
}

// ------------------------------------------------------------------ الواجبات
class AssignmentsTab extends StatefulWidget {
  final String groupId;
  final bool owner;
  const AssignmentsTab({super.key, required this.groupId, required this.owner});
  @override
  State<AssignmentsTab> createState() => _AssignmentsTabState();
}

class _AssignmentsTabState extends State<AssignmentsTab> {
  late Future<(List, Map<String, Map>)> data = _load();

  Future<(List, Map<String, Map>)> _load() async {
    final list = await Cloud.db
        .from('assignments')
        .select('id, title, instructions, questions, due_at, created_at')
        .eq('group_id', widget.groupId)
        .order('due_at', ascending: false);
    final mine = await Cloud.db.from('submissions').select('assignment_id, score, result, late').eq('user_id', Cloud.uid);
    return (list as List, {for (final m in mine) '${m['assignment_id']}': Map<String, dynamic>.from(m)});
  }

  void _reload() => setState(() => data = _load());

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: data,
        builder: (context, snap) {
          if (snap.hasError) return PageBody(children: [ErrorText(Cloud.err(snap.error!))]);
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final (list, mine) = snap.data!;
          final now = DateTime.now();
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: PageBody(children: [
              if (widget.owner) ...[
                GradientButton(
                  label: 'واجب جديد',
                  icon: Icons.add_task_rounded,
                  onPressed: () async {
                    await openPage(context, 'واجب جديد', NewAssignmentScreen(groupId: widget.groupId));
                    _reload();
                  },
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46), shape: const StadiumBorder()),
                  onPressed: () async {
                    await openPage(context, 'بنك المعلّمين', SharedBankScreen(groupId: widget.groupId));
                    _reload();
                  },
                  icon: const Icon(Icons.library_books_rounded),
                  label: const Tx('استورد من بنك المعلّمين'),
                ),
              ],
              const SizedBox(height: 12),
              if (list.isEmpty)
                Panel(child: Muted(widget.owner ? 'لا واجبات بعد. أضف واجبًا: أسئلة اختيار من متعدد تُصحَّح تلقائيًا.' : 'لا واجبات بعد.')),
              for (final a in list)
                Builder(builder: (context) {
                  final due = DateTime.tryParse('${a['due_at']}')?.toLocal() ?? now;
                  final sub = mine['${a['id']}'];
                  final over = now.isAfter(due);
                  final left = due.difference(now);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                        leading: CircleAvatar(
                          backgroundColor: sub != null ? MC.tealSoft : (over ? MC.coralSoft : MC.goldPale),
                          child: Icon(sub != null ? Icons.check_rounded : (over ? Icons.timer_off_rounded : Icons.assignment_rounded),
                              color: sub != null ? MC.teal : (over ? MC.coral : MC.goldDeep)),
                        ),
                        title: Text('${a['title']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text(
                          '${(a['questions'] as List).length} ${tr('سؤال')} · ' +
                              (over
                                  ? tr('انتهى الموعد')
                                  : left.inHours < 48
                                      ? '${tr('باقي')} ${left.inHours} ${tr('ساعة')}'
                                      : '${tr('باقي')} ${left.inDays} ${tr('أيام')}'),
                          style: TextStyle(color: over ? MC.coral : MC.muted),
                        ),
                        trailing: widget.owner
                            ? const Icon(Icons.bar_chart_rounded, color: MC.violet)
                            : sub != null
                                ? Text('${sub['score']}%', style: display(20, color: MC.teal))
                                : const Icon(Icons.chevron_left_rounded),
                        onTap: () async {
                          if (widget.owner) {
                            await openPage(context, '${a['title']}', SubmissionsScreen(assignment: Map<String, dynamic>.from(a), groupId: widget.groupId));
                          } else {
                            await openPage(context, '${a['title']}', AnswerAssignmentScreen(assignment: Map<String, dynamic>.from(a), submission: sub));
                          }
                          _reload();
                        },
                      ),
                    ),
                  );
                }),
            ]),
          );
        },
      );
}

class NewAssignmentScreen extends StatefulWidget {
  final String groupId;
  const NewAssignmentScreen({super.key, required this.groupId});
  @override
  State<NewAssignmentScreen> createState() => _NewAssignmentScreenState();
}

class _NewAssignmentScreenState extends State<NewAssignmentScreen> {
  final title = TextEditingController(), instructions = TextEditingController(), topic = TextEditingController();
  DateTime due = DateTime.now().add(const Duration(days: 3));
  String level = 'b1';
  int count = 8;
  final questions = <Map<String, dynamic>>[]; // {q, options, answer}
  bool busy = false, shared = false;
  String err = '';

  @override
  void dispose() {
    title.dispose();
    instructions.dispose();
    topic.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson('''Write $count multiple-choice English questions for Arab learners at CEFR ${level.toUpperCase()}.
Topic: ${topic.text.trim().isEmpty ? 'mixed grammar and vocabulary' : topic.text.trim()}.
Each question has exactly 4 short options and one correct answer. Vary the position of the correct answer.
Return ONLY JSON: {"title":"short English title","questions":[{"q":"...","options":["..","..","..",".."],"answer":0}]}''');
      if (r is Map) {
        if (title.text.trim().isEmpty) title.text = '${r['title'] ?? ''}';
        for (final q in (r['questions'] as List? ?? const []).whereType<Map>()) {
          final opts = (q['options'] as List? ?? const []).map((e) => '$e').toList();
          if (opts.length == 4) questions.add({'q': '${q['q']}', 'options': opts, 'answer': (q['answer'] as num?)?.toInt().clamp(0, 3) ?? 0});
        }
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _addManual() async {
    final q = TextEditingController();
    final o = List.generate(4, (_) => TextEditingController());
    var ans = 0;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Tx('سؤال جديد'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(controller: q, textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: tr('السؤال'))),
                for (var i = 0; i < 4; i++)
                  Row(children: [
                    Radio<int>(value: i, groupValue: ans, onChanged: (v) => set(() => ans = v!)),
                    Expanded(child: TextField(controller: o[i], textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: '${tr('اختيار')} ${i + 1}'))),
                  ]),
                const Tx('اختر الدائرة بجوار الإجابة الصحيحة.', style: TextStyle(color: MC.muted, fontSize: 12)),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Tx('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Tx('أضف')),
          ],
        ),
      ),
    );
    if (ok == true && q.text.trim().isNotEmpty && o.every((e) => e.text.trim().isNotEmpty)) {
      setState(() => questions.add({'q': q.text.trim(), 'options': [for (final e in o) e.text.trim()], 'answer': ans}));
    }
  }

  Future<void> _publish() async {
    if (title.text.trim().isEmpty || questions.isEmpty) {
      setState(() => err = 'اكتب عنوانًا وأضف سؤالًا واحدًا على الأقل.');
      return;
    }
    setState(() => busy = true);
    try {
      await Cloud.db.from('assignments').insert({
        'group_id': widget.groupId,
        'title': title.text.trim(),
        'instructions': instructions.text.trim(),
        'questions': [for (final q in questions) {'q': q['q'], 'options': q['options']}],
        'answer_key': [for (final q in questions) q['answer']],
        'due_at': due.toUtc().toIso8601String(),
        'shared': shared,
      });
      if (mounted) {
        snack(context, 'نُشر الواجب ✓');
        Navigator.of(context).maybePop();
      }
    } catch (e) {
      if (mounted) setState(() => err = Cloud.err(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(controller: title, decoration: InputDecoration(labelText: tr('عنوان الواجب'))),
            const SizedBox(height: 8),
            TextField(controller: instructions, maxLines: 2, decoration: InputDecoration(labelText: tr('تعليمات للطلاب (اختياري)'))),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_rounded, color: MC.coral),
              title: const Tx('آخر موعد للتسليم'),
              subtitle: Text('${due.year}/${due.month}/${due.day} · ${due.hour.toString().padLeft(2, '0')}:${due.minute.toString().padLeft(2, '0')}'),
              onTap: () async {
                final d = await showDatePicker(context: context, initialDate: due, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 180)));
                if (d == null || !context.mounted) return;
                final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(due));
                setState(() => due = DateTime(d.year, d.month, d.day, t?.hour ?? 23, t?.minute ?? 59));
              },
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Tx('أسئلة بالذكاء الاصطناعي', style: display(16)),
            const SizedBox(height: 8),
            TextField(controller: topic, decoration: InputDecoration(labelText: tr('الموضوع (مثل: الماضي البسيط، كلمات السفر)'))),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              for (final l in const ['a1', 'a2', 'b1', 'b2', 'c1']) ChoiceChip(label: Text(l.toUpperCase()), selected: level == l, onSelected: (_) => setState(() => level = l)),
              const SizedBox(width: 8),
              for (final n in const [5, 8, 12]) ChoiceChip(label: Tx('$n أسئلة'), selected: count == n, onSelected: (_) => setState(() => count = n)),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: busy ? null : _generate,
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: Tx(busy ? 'جارٍ التوليد…' : 'ولّد الأسئلة'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(onPressed: _addManual, icon: const Icon(Icons.add_rounded), label: const Tx('سؤال يدوي')),
            ]),
          ]),
        ),
        ErrorText(err),
        if (questions.isNotEmpty) ...[
          const SizedBox(height: 12),
          SectionTitle('الأسئلة (${questions.length})'),
          for (final (i, q) in questions.indexed)
            Panel(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: En('${i + 1}. ${q['q']}', style: const TextStyle(fontWeight: FontWeight.w700))),
                  IconButton(onPressed: () => setState(() => questions.removeAt(i)), icon: const Icon(Icons.delete_outline_rounded, color: MC.muted)),
                ]),
                for (final (k, o) in (q['options'] as List).indexed)
                  En('${k == q['answer'] ? '✓' : '○'} $o', style: TextStyle(color: k == q['answer'] ? MC.teal : MC.ink, fontWeight: k == q['answer'] ? FontWeight.w800 : FontWeight.w400)),
              ]),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: shared,
            onChanged: (v) => setState(() => shared = v),
            title: const Tx('شاركه في بنك المعلّمين'),
            subtitle: const Tx('يستطيع معلّمون آخرون استيراده لفصولهم (دون أسماء طلابك أو نتائجهم).'),
          ),
          const SizedBox(height: 8),
          GradientButton(label: 'انشر الواجب', icon: Icons.send_rounded, onPressed: busy ? null : _publish),
        ],
      ]);
}

class AnswerAssignmentScreen extends StatefulWidget {
  final Map<String, dynamic> assignment;
  final Map? submission;
  const AnswerAssignmentScreen({super.key, required this.assignment, this.submission});
  @override
  State<AnswerAssignmentScreen> createState() => _AnswerAssignmentScreenState();
}

class _AnswerAssignmentScreenState extends State<AnswerAssignmentScreen> {
  late final List qs = widget.assignment['questions'] as List;
  late final picks = List<int?>.filled(qs.length, null);
  Map? sub;
  bool busy = false;
  String err = '';

  @override
  void initState() {
    super.initState();
    sub = widget.submission;
  }

  Future<void> _submit() async {
    if (picks.contains(null)) {
      setState(() => err = 'أجب عن كل الأسئلة أولًا.');
      return;
    }
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await Cloud.db
          .from('submissions')
          .insert({'assignment_id': widget.assignment['id'], 'answers': picks})
          .select('score, result, late')
          .single();
      final s = AppScope.read(context);
      s.addXp(((r['score'] as num?) ?? 0) ~/ 10 + 5);
      setState(() => sub = r);
    } catch (e) {
      setState(() => err = Cloud.err(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final res = (sub?['result'] as List?) ?? const [];
    return PageBody(children: [
      if ('${widget.assignment['instructions'] ?? ''}'.isNotEmpty)
        Panel(color: MC.goldPale, padding: const EdgeInsets.all(12), child: Text('${widget.assignment['instructions']}')),
      if (sub != null)
        Panel(
          child: Row(children: [
            BigScore('${sub!['score']}%', sub!['late'] == true ? 'سُلّم بعد الموعد' : 'درجتك'),
          ]),
        ),
      const SizedBox(height: 10),
      for (var i = 0; i < qs.length; i++)
        Panel(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: En('${i + 1}. ${qs[i]['q']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
              if (i < res.length) Icon(res[i] == true ? Icons.check_circle_rounded : Icons.cancel_rounded, color: res[i] == true ? MC.teal : MC.coral),
            ]),
            const SizedBox(height: 6),
            for (final (k, o) in (qs[i]['options'] as List).indexed)
              RadioListTile<int>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: k,
                groupValue: picks[i],
                onChanged: sub != null ? null : (v) => setState(() => picks[i] = v),
                title: En('$o'),
              ),
          ]),
        ),
      ErrorText(err),
      if (sub == null) GradientButton(label: busy ? 'جارٍ التسليم…' : 'سلّم الواجب', icon: Icons.send_rounded, onPressed: busy ? null : _submit),
    ]);
  }
}

class SubmissionsScreen extends StatelessWidget {
  final Map<String, dynamic> assignment;
  final String groupId;
  const SubmissionsScreen({super.key, required this.assignment, required this.groupId});

  Future<(List, List<String>)> _load() async {
    final subs = await Cloud.db.from('submissions').select('user_id, score, late, submitted_at').eq('assignment_id', assignment['id']).order('score', ascending: false);
    final members = await Cloud.db.from('group_members').select('user_id, role').eq('group_id', groupId);
    final ids = [for (final m in members) if (m['role'] != 'owner') '${m['user_id']}'];
    await Cloud.people([...ids, for (final s in subs) '${s['user_id']}']);
    return (subs as List, ids);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _load(),
        builder: (context, snap) {
          if (snap.hasError) return PageBody(children: [ErrorText(Cloud.err(snap.error!))]);
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final (subs, ids) = snap.data!;
          final done = {for (final s in subs) '${s['user_id']}'};
          final missing = ids.where((i) => !done.contains(i)).toList();
          final avg = subs.isEmpty ? 0 : (subs.map((s) => (s['score'] as num)).reduce((a, b) => a + b) / subs.length).round();
          return PageBody(children: [
            Wrap(spacing: 10, runSpacing: 10, children: [
              Pill('${tr('سلّم')} ${subs.length}/${ids.length}', icon: Icons.assignment_turned_in_rounded),
              Pill('${tr('المتوسط')} $avg%', bg: MC.goldPale, fg: MC.goldDeep, icon: Icons.bar_chart_rounded),
            ]),
            const SizedBox(height: 12),
            Panel(
              child: Column(children: [
                for (final s in subs)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Text('${Cloud.person('${s['user_id']}')?['avatar'] ?? '🙂'}', style: const TextStyle(fontSize: 24)),
                    title: Text('${Cloud.person('${s['user_id']}')?['display_name'] ?? '…'}'),
                    subtitle: s['late'] == true ? const Tx('متأخر', style: TextStyle(color: MC.coral)) : null,
                    trailing: Text('${s['score']}%', style: display(18, color: (s['score'] as num) >= 60 ? MC.teal : MC.coral)),
                  ),
                for (final id in missing)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Text('${Cloud.person(id)?['avatar'] ?? '🙂'}', style: const TextStyle(fontSize: 24)),
                    title: Text('${Cloud.person(id)?['display_name'] ?? '…'}'),
                    trailing: const Tx('لم يسلّم', style: TextStyle(color: MC.muted)),
                  ),
              ]),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                await Cloud.db.from('assignments').delete().eq('id', assignment['id']);
                if (context.mounted) Navigator.of(context).maybePop();
              },
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Tx('احذف الواجب'),
            ),
          ]);
        },
      );
}

// ------------------------------------------------------------------ تقرير الفصل PDF
class ClassReportScreen extends StatefulWidget {
  final String groupName;
  final List<Map> members; // {name, avatar, s}
  const ClassReportScreen({super.key, required this.groupName, required this.members});
  @override
  State<ClassReportScreen> createState() => _ClassReportScreenState();
}

class _ClassReportScreenState extends State<ClassReportScreen> {
  static const perPage = 9;
  late final pages = List.generate((widget.members.length / perPage).ceil().clamp(1, 20), (_) => GlobalKey());
  bool busy = false;

  Widget _row(Map m) {
    final s = m['s'] as Map?;
    final skills = (s?['skills'] as Map?) ?? {};
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: const Color(0xFFFFF6FB), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFF1E1EC))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 130, child: Text('${m['avatar']} ${m['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11))),
        Expanded(
          child: Text(
            s == null
                ? 'لم يزامن بعد'
                : 'المستوى ${s['level'] ?? '—'} · أسبوع ${s['week_xp']} نقطة · ${s['minutes_week']} دقيقة · سلسلة ${s['streak']} · ${s['words']} كلمة\n'
                    '${AppState.skills.where((k) => skills[k] != null).map((k) => '${AppState.skillAr[k]} ${skills[k]}٪').join(' · ')}',
            style: const TextStyle(fontSize: 9.5, height: 1.5),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return PageBody(children: [
      GradientButton(
        label: busy ? 'جارٍ التجهيز…' : 'حفظ PDF أو مشاركته',
        icon: Icons.picture_as_pdf_rounded,
        onPressed: busy
            ? null
            : () async {
                setState(() => busy = true);
                await exportPdf(context, pages, 'Mada-class-${dayKey(now)}');
                if (mounted) setState(() => busy = false);
              },
      ),
      const SizedBox(height: 16),
      for (var p = 0; p < pages.length; p++)
        A4Page(
          boundary: pages[p],
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('تقرير الفصل · ${widget.groupName}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF2B1E46))),
                  Text('${dayKey(now)} · ${widget.members.length} متعلّمًا · صفحة ${p + 1} من ${pages.length}', style: const TextStyle(fontSize: 10, color: Color(0xFF6B5C80))),
                ]),
              ),
              const Text('مدى', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFFFF5FA8))),
            ]),
            const Divider(height: 18),
            for (final m in widget.members.skip(p * perPage).take(perPage)) _row(m),
          ]),
        ),
    ]);
  }
}


// ------------------------------------------------------------------ بنك المعلّمين
class SharedBankScreen extends StatefulWidget {
  final String groupId;
  const SharedBankScreen({super.key, required this.groupId});
  @override
  State<SharedBankScreen> createState() => _SharedBankScreenState();
}

class _SharedBankScreenState extends State<SharedBankScreen> {
  late final Future<List> data = Cloud.db.rpc('shared_bank').then((r) => r as List);
  final done = <String>{};

  Future<void> _import(Map a) async {
    try {
      await Cloud.db.rpc('import_shared', params: {
        'p_id': a['id'],
        'p_group': widget.groupId,
        'p_due': DateTime.now().add(const Duration(days: 3)).toUtc().toIso8601String(),
      });
      setState(() => done.add('${a['id']}'));
      if (mounted) snack(context, 'استُورد الواجب، وموعد تسليمه بعد ٣ أيام ✓');
    } catch (e) {
      if (mounted) snack(context, Cloud.err(e));
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: data,
        builder: (context, snap) {
          if (snap.hasError) return PageBody(children: [ErrorText(Cloud.err(snap.error!))]);
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final list = snap.data!;
          return PageBody(children: [
            if (list.isEmpty) const Panel(child: Muted('البنك فارغ الآن. كن أول من يشارك واجبًا!')),
            for (final a in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  child: ListTile(
                    title: Text('${a['title']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('${a['n']} ${tr('سؤال')} · ${a['author'] ?? '—'}'),
                    trailing: done.contains('${a['id']}')
                        ? const Icon(Icons.check_circle_rounded, color: MC.teal)
                        : FilledButton.tonal(onPressed: () => _import(Map<String, dynamic>.from(a as Map)), child: const Tx('استورد')),
                  ),
                ),
              ),
          ]);
        },
      );
}

/// متوسط كل مهارة في الفصل، وأضعفها (لتقرير المقارنة)
(Map<String, int>, String?) classSkillAverages(List<Map?> summaries) {
  final sums = <String, List<num>>{};
  for (final s in summaries) {
    final sk = (s?['skills'] as Map?) ?? {};
    for (final e in sk.entries) {
      if (e.value is num) sums.putIfAbsent('${e.key}', () => []).add(e.value as num);
    }
  }
  final avg = {for (final e in sums.entries) e.key: (e.value.reduce((a, b) => a + b) / e.value.length).round()};
  String? weakest;
  for (final e in avg.entries) {
    if (weakest == null || e.value < avg[weakest]!) weakest = e.key;
  }
  return (avg, weakest);
}

class ClassCompareCard extends StatelessWidget {
  final List<Map?> summaries;
  const ClassCompareCard({super.key, required this.summaries});

  @override
  Widget build(BuildContext context) {
    final (avg, weakest) = classSkillAverages(summaries);
    if (avg.isEmpty) return const SizedBox.shrink();
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Tx('مقارنة الفصل: متوسط كل مهارة', style: display(16)),
        const SizedBox(height: 8),
        for (final k in AppState.skills.where(avg.containsKey))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              SizedBox(width: 80, child: Tx(AppState.skillAr[k]!, style: TextStyle(fontWeight: k == weakest ? FontWeight.w900 : FontWeight.w600))),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(value: avg[k]! / 100, minHeight: 10, backgroundColor: MC.line, color: k == weakest ? MC.coral : MC.teal),
                ),
              ),
              SizedBox(width: 48, child: Text('${avg[k]}%', textAlign: TextAlign.end)),
            ]),
          ),
        if (weakest != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Tx('أضعف مهارة في الفصل: ${AppState.skillAr[weakest]} — جرّب واجبًا جماعيًا عليها.', style: const TextStyle(color: MC.coral, fontWeight: FontWeight.w700)),
          ),
      ]),
    );
  }
}
