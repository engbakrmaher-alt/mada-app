import 'package:flutter/material.dart';

import '../placement_data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'speak.dart';
import 'vocab.dart';
import 'write.dart';

// =====================================================================
// 💼 الإنجليزية المهنية: فصول ودروس بطابع أزرق، كل درس موقف حقيقي
// (مقابلة، اجتماع، مراسلة، عميل، عرض، مصطلحات، سفر).
// =====================================================================

class _Lesson {
  final String id, title, en, desc;
  final IconData icon;
  final Widget Function() page;
  const _Lesson(this.id, this.title, this.en, this.desc, this.icon, this.page);
}

class ProfessionalScreen extends StatelessWidget {
  const ProfessionalScreen({super.key});

  static const blue = Color(0xFF1F6FEB);
  static const sky = Color(0xFFE8F1FF);

  static final chapters = <(String, String, List<_Lesson>)>[
    ('الفصل الأول', 'العمل والشركات', [
      _Lesson('interview', 'الاستعداد لمقابلة العمل', 'Preparing for an interview', 'أجب عن أسئلة المقابلة بثقة', Icons.badge_rounded,
          () => const SpeakScreen(scenarioId: 'interview')),
      _Lesson('meeting', 'محاكاة اجتماع العمل', 'Meeting simulator', 'ناقش مشكلة واقترح حلًا', Icons.groups_rounded,
          () => const SpeakScreen(scenarioId: 'meeting')),
      _Lesson('email', 'المراسلات الرسمية', 'Formal emails', 'اكتب رسالة واحصل على تصحيح كامل', Icons.mail_rounded,
          () => const WriteScreen(initialMode: 'email')),
      _Lesson('present', 'تقديم العروض', 'Presentation training', 'اعرض مشروعك وأجب عن الأسئلة', Icons.co_present_rounded,
          () => const SpeakScreen(scenarioId: 'present')),
    ]),
    ('الفصل الثاني', 'العملاء والمصطلحات', [
      _Lesson('service', 'خدمة العملاء', 'Customer service', 'تعامل مع عميل غاضب بلباقة', Icons.support_agent_rounded,
          () => const SpeakScreen(scenarioId: 'service')),
      _Lesson('call', 'مكالمات العملاء', 'Client calls', 'مكالمة عن طلب متأخر', Icons.call_rounded,
          () => const SpeakScreen(scenarioId: 'call')),
      _Lesson('biz', 'إنجليزية الأعمال', 'Business English', 'مفردات الاجتماعات والتفاوض', Icons.business_center_rounded,
          () => VocabSetScreen(topic: vocabTopics[0])),
      _Lesson('tech', 'المصطلحات التقنية', 'Technical English', 'الهندسة والتقنية والصناعة', Icons.engineering_rounded,
          () => const VocabSetScreen(
              topic: VTopic('technical, engineering and industrial terms', 'المصطلحات التقنية والهندسية', Icons.engineering_rounded, MG.ocean))),
      _Lesson('med', 'المصطلحات الطبية', 'Medical English', 'الصحة والعيادات والمستشفيات', Icons.medical_services_rounded,
          () => const VocabSetScreen(
              topic: VTopic('medical terms for hospitals and clinics', 'المصطلحات الطبية', Icons.medical_services_rounded, MG.coral))),
    ]),
    ('الفصل الثالث', 'السفر والحياة اليومية', [
      _Lesson('travel', 'في المطار والفندق', 'Travel English', 'تسجيل الدخول والحجوزات', Icons.flight_rounded,
          () => const SpeakScreen(scenarioId: 'travel')),
      _Lesson('restaurant', 'في المطعم', 'At the restaurant', 'اطلب طعامك بثقة', Icons.restaurant_rounded,
          () => const SpeakScreen(scenarioId: 'restaurant')),
      _Lesson('shopping', 'التسوّق', 'Shopping', 'المقاسات والأسعار والاستبدال', Icons.shopping_bag_rounded,
          () => const SpeakScreen(scenarioId: 'shopping')),
      _Lesson('doctor', 'عند الطبيب', 'At the doctor', 'صِف الأعراض واسأل عن العلاج', Icons.local_hospital_rounded,
          () => const SpeakScreen(scenarioId: 'doctor')),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    bool done(_Lesson l) => s.cache.containsKey('pro:${l.id}');
    void open(_Lesson l) {
      s.putCache('pro:${l.id}', dayKey());
      openPage(context, l.title, l.page());
    }

    final all = [for (final c in chapters) ...c.$3];
    final finished = all.where(done).length;
    final next = all.firstWhere((l) => !done(l), orElse: () => all.first);

    return Container(
      color: const Color(0xFFF4F8FF),
      child: PageBody(padding: const EdgeInsets.fromLTRB(18, 12, 18, 40), children: [
        // رأس المسار
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26), boxShadow: MS.soft),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(color: sky, borderRadius: BorderRadius.circular(99)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(levelAr[s.profile?.level ?? ''] ?? 'B1', style: const TextStyle(color: blue, fontWeight: FontWeight.w800, fontSize: 12.5)),
                  const Icon(Icons.expand_more_rounded, color: blue, size: 18),
                ]),
              ),
              const Spacer(),
              const Icon(Icons.cloud_done_rounded, color: blue),
            ]),
            const SizedBox(height: 12),
            Tx('الإنجليزية المهنية', style: display(22)),
            Text('$finished/${all.length} دروس مكتملة', style: const TextStyle(color: MC.muted)),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: LinearProgressIndicator(
                value: all.isEmpty ? 0 : finished / all.length,
                minHeight: 8,
                backgroundColor: sky,
                valueColor: const AlwaysStoppedAnimation(MC.mint),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        // الدرس التالي بطاقة زرقاء كبيرة
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [blue, Color(0xFF3B8BFF)]),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [BoxShadow(color: blue.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 12))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(99)),
                child: const Tx('الدرس التالي', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
              const Spacer(),
              const Tx('8 دقائق', style: TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Icon(next.icon, color: Colors.white, size: 34),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(next.title, style: display(19, color: Colors.white)),
                  Text(next.en, textDirection: TextDirection.ltr, style: enText(13, color: Colors.white70)),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: blue, minimumSize: const Size(0, 48)),
                onPressed: () => open(next),
                child: const Tx('هيا بنا', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 20),
        for (final c in chapters) ...[
          Row(children: [
            Text(c.$1, style: const TextStyle(color: blue, fontWeight: FontWeight.w800)),
            const SizedBox(width: 8),
            Expanded(child: Text(c.$2, style: display(17))),
            Text('${c.$3.where(done).length}/${c.$3.length}', textDirection: TextDirection.ltr, style: const TextStyle(color: MC.muted)),
          ]),
          const SizedBox(height: 10),
          for (final l in c.$3)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => open(l),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: done(l) ? MC.mintSoft : sky,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(done(l) ? Icons.check_rounded : l.icon, color: done(l) ? MC.ok : blue),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(l.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          Text(l.desc, style: const TextStyle(color: MC.muted, fontSize: 12.5)),
                        ]),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: done(l) ? MC.mintSoft : blue, borderRadius: BorderRadius.circular(99)),
                        child: Text(done(l) ? 'أعِد' : 'ابدأ',
                            style: TextStyle(color: done(l) ? MC.ok : Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5)),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
        ],
      ]),
    );
  }
}
