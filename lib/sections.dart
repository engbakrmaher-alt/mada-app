import 'screens/world3d.dart' show Worlds3DHub;
import 'screens/journey.dart';
import 'screens/kids_play.dart' show FunPark;
import 'screens/world.dart';
import 'screens/lens.dart';
import 'screens/characters_world.dart';
import 'screens/career_sim.dart';
import 'screens/explorer.dart';
import 'screens/learning_intel.dart';
import 'screens/theater.dart';
import 'screens/labs.dart';
import 'screens/call.dart';
import 'screens/handwrite.dart';
import 'screens/ielts_plan.dart';
import 'prompts.dart' show Scenario;
import 'package:flutter/material.dart';

import 'characters.dart';
import 'screens/calendar.dart';
import 'screens/certificates.dart';
import 'screens/community.dart';
import 'screens/events.dart';
import 'screens/exam_sim.dart';
import 'screens/podcast.dart';
import 'screens/games.dart';
import 'screens/integrated.dart';
import 'screens/kids.dart';
import 'screens/reading_lab.dart';
import 'screens/sounds.dart';
import 'screens/test_maker.dart';
import 'screens/grammar.dart';
import 'screens/learning_path.dart';
import 'screens/professional.dart';
import 'screens/review.dart';
import 'screens/stories.dart';
import 'screens/ielts.dart';
import 'screens/listen.dart';
import 'screens/pronounce.dart';
import 'screens/speak.dart';
import 'screens/studio.dart';
import 'screens/progress.dart';
import 'screens/tests.dart';
import 'screens/notes.dart';
import 'screens/practice.dart';
import 'screens/vocab.dart';
import 'screens/write.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

// =====================================================================
// 🗺️ خريطة أقسام «مدى»: كل قسم بصورته ولونه ووصفه في مكان واحد.
// لتغيير صورة قسم: بدّل المسار في characters.dart (الصنف Img).
// =====================================================================

Section _s(BuildContext context, String image, String title, IconData icon, Color tint, Widget page, {String? badge}) =>
    Section(image, title, '', icon, tint, () => openPage(context, title, page), badge: badge);

/// أجزاء صفحة «التعلّم»: كل جزء بأقسامه، بأسماء فصيحة مختصرة
List<(String, List<Section>)> learnParts(BuildContext context) {
  final due = AppScope.of(context).dueWords().length;
  return [
    ('١ · ابدأ هنا', [
      _s(context, 'art:journey', 'رحلتي', Icons.route_rounded, MC.violet, const JourneyScreen()),
      _s(context, 'art:dayplan', 'خطة اليوم', Icons.today_rounded, MC.coral, const DailyPlanScreen()),
      Section('art:placement', 'تحديد المستوى', '', Icons.flag_rounded, MC.deep, () => PracticeScreen.placement(context)),
      _s(context, Img.leaf, 'المراجعة', Icons.replay_circle_filled_rounded, MC.mint, const ReviewScreen(), badge: due > 0 ? '$due' : null),
      _s(context, 'art:certs', 'الشهادات', Icons.workspace_premium_rounded, MC.goldDeep, const CertificatesScreen()),
    ]),
    ('٢ · المهارات الست', [
      _s(context, Img.vocab, 'المفردات', Icons.style_rounded, MC.coral, const VocabScreen()),
      _s(context, Img.grammar, 'القواعد', Icons.account_tree_rounded, MC.teal, const GrammarScreen()),
      _s(context, Img.listen, 'الاستماع', Icons.headphones_rounded, MC.deep, const ListenScreen()),
      _s(context, 'art:reading', 'القراءة', Icons.menu_book_rounded, MC.teal, const ReadingLabScreen()),
      _s(context, Img.speak, 'المحادثة', Icons.mic_rounded, MC.teal, const SpeakScreen()),
      _s(context, Img.writing, 'الكتابة', Icons.edit_rounded, MC.goldDeep, const WriteScreen()),
    ]),
    ('٣ · تدريب إضافي', [
      _s(context, Img.pronounce, 'النطق', Icons.graphic_eq_rounded, MC.violet, const PronounceScreen()),
      _s(context, 'art:sounds', 'الأصوات', Icons.record_voice_over_rounded, MC.teal, const SoundsScreen()),
      _s(context, Img.stories, 'القصص والأفلام', Icons.auto_stories_rounded, MC.violet, const StoriesScreen()),
      _s(context, 'art:podcast', 'البودكاست', Icons.podcasts_rounded, MC.plum, const PodcastScreen()),
      _s(context, 'art:labs', 'مختبرات مدى', Icons.science_rounded, MC.teal, const LabsHub()),
      _s(context, Img.reading, 'مختبر سُهيل', Icons.science_rounded, MC.coral, const StudioScreen()),
      _s(context, 'art:theater', 'مسرح مدى', Icons.theater_comedy_rounded, MC.violet, const TheaterHub()),
      _s(context, 'art:call', 'مكالمة سُهيل', Icons.call_rounded, const Color(0xFF22B07D), const CallScreen(scenario: Scenario('free', 'مكالمة سُهيل', 'a free, friendly phone call about anything the learner wants; ask them what they want to talk about and follow their lead', "Hi! It's Suhail. I'm so happy you called. How's your day going?"))),
      _s(context, 'art:life', 'مواقف الحياة', Icons.flight_takeoff_rounded, const Color(0xFF3D7BFF), const LifeScenariosScreen()),
      _s(context, 'art:integrated', 'مهام متكاملة', Icons.hub_rounded, MC.deep, const IntegratedScreen()),
      _s(context, 'art:handwrite', 'الكتابة باليد', Icons.draw_rounded, const Color(0xFFB04BE0), const HandwriteScreen()),
      _s(context, Img.account, 'إنجليزية العمل', Icons.business_center_rounded, MC.goldDeep, const ProfessionalScreen()),
    ]),
    ('٤ · الامتحانات', [
      _s(context, Img.ielts, 'الآيلتس', Icons.workspace_premium_rounded, MC.goldDeep, const IeltsHub()),
      _s(context, 'art:ieltsplan', 'خطة الآيلتس', Icons.flag_rounded, const Color(0xFFE5484D), const IeltsPlanScreen()),
      _s(context, 'art:examsim', 'محاكاة الامتحانات', Icons.school_rounded, MC.violet, const ExamPickHub()),
      _s(context, Img.placement, 'الاختبارات', Icons.fact_check_rounded, MC.coral, const TestsScreen()),
      _s(context, 'art:testmaker', 'صانع الاختبارات', Icons.assignment_rounded, MC.teal, const TestMakerScreen()),
    ]),
    ('٥ · العب واستكشف', [
      _s(context, 'art:world3d', 'عوالم ثلاثية الأبعاد', Icons.view_in_ar_rounded, MC.violet, const Worlds3DHub()),
      _s(context, 'art:funpark', 'مدينة الألعاب', Icons.toys_rounded, MC.coral, const FunPark()),
      _s(context, Img.growth, 'الألعاب', Icons.sports_esports_rounded, const Color(0xFFFF6A1A), const GamesScreen()),
      _s(context, 'art:world', 'عوالم مدى', Icons.public_rounded, const Color(0xFF2E9BEA), const WorldHub()),
      _s(context, 'art:lens', 'عدسة مدى', Icons.center_focus_strong_rounded, const Color(0xFF14A3B8), const LensHub()),
      _s(context, 'art:characters', 'شخصيات مدى', Icons.diversity_3_rounded, MC.coral, const CharactersHub()),
      _s(context, 'art:careers', 'محاكاة المهن', Icons.business_center_rounded, const Color(0xFF3D7BFF), const CareerHub()),
      _s(context, 'art:explorer', 'المستكشف', Icons.explore_rounded, const Color(0xFFFF8A3D), const ExplorerHub()),
      _s(context, 'art:events', 'الفعاليات', Icons.celebration_rounded, MC.goldDeep, const EventsScreen(), badge: activeEvents().isNotEmpty ? 'جارية' : null),
      _s(context, 'art:community', 'المجتمع', Icons.public_rounded, MC.coral, const CommunityScreen()),
      _s(context, Img.boyFull, 'ركن الصغار', Icons.child_care_rounded, MC.peach, const KidsScreen()),
    ]),
    ('٦ · تابع تقدّمك', [
      _s(context, 'art:progress', 'التقدّم', Icons.insights_rounded, MC.violet, const ProgressScreen()),
      _s(context, 'art:insights', 'ذكاء التعلّم', Icons.psychology_rounded, MC.violet, const InsightsHub()),
      _s(context, 'art:calendar', 'التقويم', Icons.calendar_month_rounded, MC.coral, const CalendarScreen()),
      _s(context, 'art:notes', 'الملاحظات', Icons.edit_note_rounded, MC.peach, const NotesScreen()),
      _s(context, Img.homeBanner, 'المسارات', Icons.map_rounded, MC.deep, const LearningPathScreen()),
    ]),
  ];
}

/// وصف كل جزء: متى تستعمله
const learnPartHints = {
  '١ · ابدأ هنا': 'كل يوم: افتح «خطة اليوم» أو «رحلتي» واضغط «ابدأ». هذا هو طريقك الأساسي من أول المستوى إلى آخره.',
  '٢ · المهارات الست': 'دروس كل مهارة على حدة، حين تريد التعمّق في مهارة بعينها.',
  '٣ · تدريب إضافي': 'تمارين إضافية بعد خطة اليوم، أو حين يقترح عليك المرشد مهارة ضعيفة.',
  '٤ · الامتحانات': 'حين تستعد لامتحان رسمي أو تريد قياس مستواك.',
  '٥ · العب واستكشف': 'للمتعة والمكافأة بعد الدرس، وللصغار.',
  '٦ · تابع تقدّمك': 'مرة في الأسبوع: راجع تقدّمك وعدّل خطتك.',
};

Section _find(BuildContext context, String title) => learnParts(context).expand((p) => p.$2).firstWhere((s) => s.title == title);

/// اختصارات الصفحة الرئيسية: ثمانية أقسام بنفس المقاس
List<Section> homeSections(BuildContext context) => [
      for (final n in const ['رحلتي', 'خطة اليوم', 'المراجعة', 'المحادثة', 'القواعد', 'المفردات', 'عوالم ثلاثية الأبعاد', 'مدينة الألعاب']) _find(context, n),
    ];

/// صفحة الآيلتس: كل محتوى الامتحان في مكان واحد
class IeltsHub extends StatelessWidget {
  const IeltsHub({super.key});
  @override
  Widget build(BuildContext context) => PageBody(padding: const EdgeInsets.fromLTRB(18, 8, 18, 40), children: [
        const ImageBanner(
          image: Img.ielts,
          title: 'استعد للآيلتس بثقة',
          desc: 'محاكاة حقيقية للامتحان مع درجة تقديرية وشرح بالعربية',
          height: 150,
        ),
        const SizedBox(height: 18),
        const SectionTitle('المحادثة · Speaking'),
        SectionGrid([
          Section('art:ielts1', 'الجزء الأول', 'أسئلة قصيرة عنك وعن حياتك', Icons.person_rounded, MC.coral,
              () => openPage(context, 'آيلتس · المحادثة ١', const SpeakScreen(scenarioId: 'ielts1'))),
          Section('art:ielts2', 'الجزء الثاني', 'بطاقة موضوع ودقيقتان من الكلام', Icons.timer_rounded, MC.mint,
              () => openPage(context, 'آيلتس · المحادثة ٢', const IeltsSpeakingScreen())),
          Section('art:ielts3', 'الجزء الثالث', 'نقاش أعمق في قضايا عامة', Icons.forum_rounded, MC.deep,
              () => openPage(context, 'آيلتس · المحادثة ٣', const SpeakScreen(scenarioId: 'ielts3'))),
        ]),
        const SizedBox(height: 22),
        const SectionTitle('الكتابة · Writing'),
        SectionGrid([
          Section('art:ieltswrite', 'المهمة الثانية', 'مقال من 250 كلمة في 40 دقيقة', Icons.edit_note_rounded, MC.goldDeep,
              () => openPage(context, 'آيلتس · الكتابة', const WriteScreen(initialMode: 'ielts2'))),
        ]),
      ]);
}

/// اختيار الامتحان في المحاكاة
class ExamPickHub extends StatelessWidget {
  const ExamPickHub({super.key});
  @override
  Widget build(BuildContext context) => PageBody(children: [
        const Panel(
          color: MC.goldPale,
          child: Tx('محاكاة تدريبية بنمط الامتحانين ووقتهما، وليست اختبارًا رسميًا. الدرجات تقديرية.', style: TextStyle(height: 1.6, fontWeight: FontWeight.w600)),
        ),
        SectionGrid([
          Section('art:ieltssim', 'IELTS', 'القراءة والاستماع بنمط الآيلتس الأكاديمي', Icons.workspace_premium_rounded, MC.goldDeep,
              () => openPage(context, 'محاكاة IELTS', const ExamSimScreen(exam: 'ielts'))),
          Section('art:toeflsim', 'TOEFL iBT', 'القراءة والاستماع والتحدّث والكتابة', Icons.school_rounded, MC.violet,
              () => openPage(context, 'محاكاة TOEFL', const ExamSimScreen(exam: 'toefl'))),
        ]),
      ]);
}
