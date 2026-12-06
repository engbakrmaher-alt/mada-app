import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

// =====================================================================
// 🎯 خطة الآيلتس حتى موعد الامتحان: تحدّد التاريخ والدرجة المطلوبة،
// فتُبنى خطة يومية متدرّجة (مهارة كل يوم، ومحاكاة أسبوعية، ومراجعة خفيفة
// قبل الامتحان) وتُضاف إلى «التقويم» بضغطة.
// =====================================================================

class IeltsPlan {
  final DateTime date;
  final double target, current;
  const IeltsPlan(this.date, this.target, this.current);

  Map<String, dynamic> toJson() => {'d': date.toIso8601String(), 't': target, 'c': current};
  static IeltsPlan? fromJson(Map? j) {
    final d = DateTime.tryParse('${j?['d'] ?? ''}');
    if (d == null) return null;
    return IeltsPlan(d, (j!['t'] as num).toDouble(), (j['c'] as num).toDouble());
  }

  static const _k = 'mada_ielts_plan';
  static Future<IeltsPlan?> load() async {
    final p = await SharedPreferences.getInstance();
    try {
      return fromJson(jsonDecode(p.getString(_k) ?? 'null') as Map?);
    } catch (_) {
      return null;
    }
  }

  Future<void> save() async => (await SharedPreferences.getInstance()).setString(_k, jsonEncode(toJson()));
  static Future<void> clear() async => (await SharedPreferences.getInstance()).remove(_k);

  int daysLeft([DateTime? now]) {
    final n = now ?? DateTime.now();
    return DateTime(date.year, date.month, date.day).difference(DateTime(n.year, n.month, n.day)).inDays;
  }
}

/// المهام اليومية حتى الامتحان: (بعد كم يوم، المهمة)
List<(int, String)> buildIeltsPlan(IeltsPlan p, [DateTime? now]) {
  final days = p.daysLeft(now);
  if (days <= 0) return const [];
  final gap = p.target - p.current;
  // مهارات الدورة الأسبوعية؛ نكثّف الكتابة والمحادثة إن كانت الفجوة كبيرة
  final cycle = <String>[
    'الاستماع: اختبار Section كامل من «الآيلتس» ثم راجع أخطاءك',
    'القراءة: قطعة أكاديمية واحدة بوقت ٢٠ دقيقة',
    'الكتابة Task 1: صف رسمًا بيانيًا (١٥٠ كلمة) واطلب التصحيح',
    'المحادثة: مكالمة «المحادثة · الجزء الأول» مع سُهيل',
    'الكتابة Task 2: مقال (٢٥٠ كلمة) في ٤٠ دقيقة واطلب التصحيح',
    'المفردات: راجع كلماتك المستحقة + ١٠ كلمات أكاديمية جديدة',
    'محاكاة كاملة من «محاكاة الامتحانات» وسجّل درجتك',
  ];
  if (gap >= 1.5) {
    cycle[5] = 'المحادثة: «المحادثة · الجزء الثالث» + مراجعة المفردات المستحقة';
  }
  final out = <(int, String)>[];
  final limit = days.clamp(0, 120);
  for (var d = 1; d <= limit; d++) {
    final toExam = days - d;
    if (toExam == 0) {
      out.add((d, 'يوم الامتحان 🎯 نم جيدًا، وراجع قائمة نصائح الآيلتس فقط. بالتوفيق!'));
    } else if (toExam <= 2) {
      out.add((d, 'مراجعة خفيفة: أخطاؤك الشائعة + عبارات الكتابة والمحادثة. لا تحاكِ امتحانًا كاملًا.'));
    } else {
      out.add((d, cycle[(d - 1) % cycle.length]));
    }
  }
  return out;
}

/// تقدير تقريبي لدرجة الآيلتس من آخر درجات المهارات الأربع (null إن كانت البيانات قليلة)
(double, int)? predictBand(AppState s) {
  const skills = ['listen', 'read', 'write', 'speak'];
  final vals = <double>[];
  var n = 0;
  for (final k in skills) {
    final v = s.skillLog.where((e) => e['k'] == k).map((e) => (e['v'] as num).toDouble()).toList();
    if (v.isEmpty) continue;
    final last = v.length > 10 ? v.sublist(v.length - 10) : v;
    vals.add(last.reduce((a, b) => a + b) / last.length);
    n += last.length;
  }
  if (vals.length < 2 || n < 6) return null;
  final pct = vals.reduce((a, b) => a + b) / vals.length;
  const steps = [(30, 3.5), (40, 4.5), (50, 5.0), (60, 5.5), (70, 6.0), (78, 6.5), (85, 7.0), (90, 7.5), (95, 8.0)];
  for (final (lim, band) in steps) {
    if (pct < lim) return (band, n);
  }
  return (8.5, n);
}

class IeltsPlanScreen extends StatefulWidget {
  const IeltsPlanScreen({super.key});
  @override
  State<IeltsPlanScreen> createState() => _IeltsPlanScreenState();
}

class _IeltsPlanScreenState extends State<IeltsPlanScreen> {
  IeltsPlan? plan;
  bool loaded = false;
  DateTime date = DateTime.now().add(const Duration(days: 60));
  double target = 6.5, current = 5.5;

  @override
  void initState() {
    super.initState();
    IeltsPlan.load().then((p) {
      if (!mounted) return;
      setState(() {
        plan = p;
        loaded = true;
        if (p != null) {
          date = p.date;
          target = p.target;
          current = p.current;
        }
      });
    });
  }

  Future<void> _save() async {
    final p = IeltsPlan(date, target, current);
    await p.save();
    final s = AppScope.read(context);
    final now = DateTime.now();
    final tasks = buildIeltsPlan(p);
    for (final (d, task) in tasks) {
      s.addPlan(dayKey(DateTime(now.year, now.month, now.day + d)), '🎯 $task');
    }
    if (!mounted) return;
    setState(() => plan = p);
    snack(context, 'أُضيفت ${tasks.length} مهمة إلى «التقويم» حتى يوم الامتحان.');
  }

  Widget _bandPicker(String label, double v, ValueChanged<double> on) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Tx(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final b in const [4.0, 4.5, 5.0, 5.5, 6.0, 6.5, 7.0, 7.5, 8.0, 8.5])
            ChoiceChip(label: Text(b.toStringAsFixed(1)), selected: v == b, onSelected: (_) => on(b)),
        ]),
      ]);

  @override
  Widget build(BuildContext context) {
    if (!loaded) return const Center(child: CircularProgressIndicator());
    final p = plan;
    final left = p?.daysLeft() ?? 0;
    final pred = predictBand(AppScope.of(context));
    return PageBody(children: [
      if (pred != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Panel(
            child: Row(children: [
              Text(pred.$1.toStringAsFixed(1), style: display(40, color: MC.violet)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Tx('درجتك المتوقعة الآن (تقدير)', style: display(16)),
                  Tx('مبنية على آخر ${pred.$2} تمرينًا في المهارات الأربع. التقدير يقرّبك من الصورة، ولا يغني عن محاكاة كاملة.',
                      style: const TextStyle(color: MC.muted, height: 1.5, fontSize: 13)),
                ]),
              ),
            ]),
          ),
        ),
      if (p != null && left >= 0)
        Panel(
          gradient: const LinearGradient(colors: [Color(0xFFFFE3E0), Color(0xFFE6DDFF)]),
          child: Row(children: [
            Column(children: [
              Text('$left', style: display(54, color: MC.coral)),
              const Tx('يومًا', style: TextStyle(fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(width: 18),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Tx('حتى امتحان الآيلتس', style: display(20)),
                Tx('هدفك ${p.target.toStringAsFixed(1)} · مستواك الآن نحو ${p.current.toStringAsFixed(1)}', style: const TextStyle(color: MC.muted)),
                const SizedBox(height: 6),
                Tx(
                  p.target - p.current <= 0.5
                      ? 'الفجوة صغيرة: ركّز على الثبات وإدارة الوقت.'
                      : p.target - p.current <= 1.5
                          ? 'فجوة متوسطة: الكتابة والمحادثة يوميًا تقريبًا.'
                          : 'فجوة كبيرة: الخطة مكثّفة، ولا تفوّت يومًا.',
                  style: const TextStyle(height: 1.5),
                ),
              ]),
            ),
          ]),
        ),
      const SizedBox(height: 16),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Tx(p == null ? 'اصنع خطتك' : 'عدّل خطتك', style: display(18)),
          const SizedBox(height: 10),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_rounded, color: MC.coral),
            title: const Tx('موعد الامتحان'),
            subtitle: Text('${date.year}/${date.month}/${date.day}'),
            trailing: const Icon(Icons.edit_calendar_rounded),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: date,
                firstDate: DateTime.now().add(const Duration(days: 3)),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (d != null) setState(() => date = d);
            },
          ),
          const SizedBox(height: 6),
          _bandPicker('الدرجة المطلوبة', target, (v) => setState(() => target = v)),
          const SizedBox(height: 12),
          _bandPicker('مستواك الآن تقريبًا', current, (v) => setState(() => current = v)),
          const SizedBox(height: 16),
          GradientButton(label: 'ابنِ الخطة وأضفها إلى التقويم', icon: Icons.auto_awesome_rounded, onPressed: _save),
          if (p != null)
            TextButton(
              onPressed: () async {
                await IeltsPlan.clear();
                setState(() => plan = null);
              },
              child: const Tx('احذف الخطة'),
            ),
        ]),
      ),
      if (p != null) ...[
        const SizedBox(height: 16),
        const SectionTitle('الأيام السبعة القادمة'),
        Panel(
          child: Column(children: [
            for (final (d, task) in buildIeltsPlan(p).take(7))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(backgroundColor: MC.coralSoft, child: Text('$d', style: const TextStyle(color: MC.coral, fontWeight: FontWeight.w800))),
                title: Tx(task),
              ),
          ]),
        ),
      ],
    ]);
  }
}
