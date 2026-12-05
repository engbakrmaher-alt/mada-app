import 'package:flutter/material.dart';

import '../characters.dart';

import '../placement_data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

/// اختبار تحديد المستوى من A1 إلى C2. يرجع المستوى (pa1 … c2) عند الضغط على «استخدم هذا المستوى».
class PlacementScreen extends StatefulWidget {
  const PlacementScreen({super.key});
  @override
  State<PlacementScreen> createState() => _PlacementScreenState();
}

class _PlacementScreenState extends State<PlacementScreen> {
  late final AdaptivePlacement test;
  bool done = false;

  @override
  void initState() {
    super.initState();
    final lv = AppScope.read(context).profile?.level ?? 'b1';
    test = AdaptivePlacement(start: lv == 'pa1' ? 'a1' : lv);
  }

  void answer(int k) {
    test.answer(k);
    if (test.done) {
      final s = AppScope.read(context);
      final pct = test.correctTotal / test.count * 100;
      s.addTest('placement', pct, {'grammar': pct});
      // شهادة المستوى الذي وصلت إليه
      s.addCert('level', pct.round(), level: test.result);
    }
    setState(() => done = test.done);
  }

  @override
  Widget build(BuildContext context) {
    final n = test.total;
    final i = test.count;
    if (done) {
      final level = test.result;
      return PageBody(children: [
        Container(
          padding: const EdgeInsets.all(22),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(gradient: MG.ocean, borderRadius: BorderRadius.circular(28), boxShadow: MS.glow(MC.deep)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Sohail(size: 70, talking: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Tx('مستواك', style: TextStyle(color: MC.tealText)),
                  Text(levelAr[level]!, style: display(30, color: Colors.white)),
                  Text('${test.correctTotal} إجابات صحيحة من ${test.count}', style: const TextStyle(color: MC.goldLight)),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            Text(levelDescAr[level]!, style: const TextStyle(fontSize: 16, height: 1.7, color: Colors.white)),
            const SizedBox(height: 18),
            GradientButton(
              label: 'اعتمد هذا المستوى',
              icon: Icons.check_rounded,
              gradient: MG.gold,
              textColor: MC.night,
              onPressed: () => Navigator.of(context).pop(level),
            ),
          ]),
        ),
        const Muted('هذا الاختبار سريع وتقديري، وسيتكيّف التطبيق مع مستواك أكثر مع كل تمرين.'),
      ]);
    }

    final q = test.current!;
    return PageBody(children: [
      if (i == 0) ...[
        const ImageBanner(
          image: 'art:placement',
          title: 'اختبار تحديد المستوى',
          desc: '',
          height: 140,
        ),
        const SizedBox(height: 16),
      ],
      Row(children: [
        Text('السؤال ${i + 1} · حتى $n', style: display(14, color: MC.muted)),
        const SizedBox(width: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: (i + 1) / n,
              minHeight: 8,
              backgroundColor: MC.line,
              valueColor: const AlwaysStoppedAnimation(MC.gold),
            ),
          ),
        ),
      ]),
      const SizedBox(height: 20),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Muted('اختر الكلمة الصحيحة لملء الفراغ:'),
          const SizedBox(height: 8),
          En(q.q, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, height: 1.4)),
          const SizedBox(height: 18),
          for (var k = 0; k < q.options.length; k++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: MC.bg,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => answer(k),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(children: [
                        Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: MC.line)),
                          child: Text(String.fromCharCode(65 + k), style: display(13, color: MC.teal)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(q.options[k], style: enText(18, color: MC.ink))),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ),
      const Muted('إن لم تكن متأكدًا، فاختر ما تشعر أنه صحيح، ولا تبحث عن الإجابة.'),
    ]);
  }
}
