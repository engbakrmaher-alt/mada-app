import 'package:flutter/material.dart';

import '../ai.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import 'reading_lab.dart';
import 'studio.dart';

// =====================================================================
// 🎧 بودكاست مدى (10.4): حلقات حوارية قصيرة بنصّ مكتوب وتمارين.
// الحلقات يكتبها الذكاء الاصطناعي ويقرؤها صوت التطبيق، فلا تحتاج محتوى مرخّصًا.
// =====================================================================

const _topics = ['السفر بميزانية صغيرة', 'العادات الصحية', 'العمل عن بُعد', 'الأفلام والمسلسلات', 'الطبخ', 'التقنية الحديثة', 'الرياضة', 'المدن حول العالم'];

/// حلقة مضمّنة تعمل دون إنترنت
final Map<String, dynamic> _starter = {
  'title': 'Small Talk That Works',
  'title_ar': 'أحاديث قصيرة ناجحة',
  'summary_ar': 'كيف تبدأ حديثًا قصيرًا مع زميل جديد وتنهيه بلطف.',
  'lines': [
    {'who': 'Maya', 'en': "Hi everyone, and welcome back to Mada Talks! I'm Maya.", 'ar': 'مرحبًا بالجميع، وأهلًا بكم من جديد في «أحاديث مدى»! أنا مايا.'},
    {'who': 'Sam', 'en': "And I'm Sam. Today we're talking about small talk.", 'ar': 'وأنا سام. نتحدث اليوم عن الأحاديث القصيرة.'},
    {'who': 'Maya', 'en': 'Small talk is the short, friendly chat you have before the real conversation.', 'ar': 'الحديث القصير هو الدردشة الودية التي تسبق الحديث الحقيقي.'},
    {'who': 'Sam', 'en': 'Right. A great way to start is with a question about the situation, like "How was your weekend?"', 'ar': 'صحيح. من أفضل البدايات سؤال عن الموقف، مثل: «كيف كانت عطلتك؟»'},
    {'who': 'Maya', 'en': 'Or "Have you been working here long?" It shows you\'re interested.', 'ar': 'أو: «هل تعمل هنا منذ مدة طويلة؟» هذا يُظهر اهتمامك.'},
    {'who': 'Sam', 'en': "And here's a tip: don't just answer yes or no. Add one detail.", 'ar': 'وهذه نصيحة: لا تجب بنعم أو لا فقط، بل أضف تفصيلًا واحدًا.'},
    {'who': 'Maya', 'en': 'So instead of "Yes", say "Yes, about two years. I started in sales."', 'ar': 'فبدلًا من «نعم»، قل: «نعم، منذ عامين تقريبًا. بدأت في المبيعات.»'},
    {'who': 'Sam', 'en': 'Exactly. That gives the other person something to pick up on.', 'ar': 'بالضبط. هكذا تعطي الطرف الآخر شيئًا يبني عليه.'},
    {'who': 'Maya', 'en': 'And when you want to finish, you can say, "Anyway, I\'d better get going. Nice talking to you!"', 'ar': 'وعندما تريد الإنهاء، يمكنك أن تقول: «على أي حال، يجب أن أذهب. سُررت بالحديث معك!»'},
    {'who': 'Sam', 'en': "Perfect. Polite and natural. That's all for today. See you next time!", 'ar': 'رائع. مهذّب وطبيعي. هذا كل شيء لليوم. نراكم في المرة القادمة!'},
  ],
  'vocab': [
    {'en': 'small talk', 'ar': 'حديث قصير ودّي', 'example': 'I am not very good at small talk.'},
    {'en': 'pick up on', 'ar': 'يلتقط فكرة ويبني عليها', 'example': 'She picked up on my comment about football.'},
    {'en': "I'd better get going", 'ar': 'يجب أن أذهب الآن', 'example': "It's late. I'd better get going."},
    {'en': 'stay in touch', 'ar': 'نبقى على تواصل', 'example': "Let's stay in touch after the course."},
  ],
  'items': [
    {
      'q': 'What is a good way to start small talk?',
      'options': ['Talk about yourself for a long time', 'Ask a question about the situation', 'Say nothing', 'Answer only yes or no'],
      'answer': 1,
      'why': ['الحلقة تنصح بالعكس.', 'صحيح: مثل «كيف كانت عطلتك؟».', 'الصمت لا يبدأ حديثًا.', 'الحلقة تنصح بإضافة تفصيل.'],
    },
    {
      'q': 'Why should you add one detail to your answer?',
      'options': ['To end the chat', 'To give the other person something to pick up on', 'To sound formal', 'To show you are busy'],
      'answer': 1,
      'why': ['التفصيل يطيل الحديث لا ينهيه.', 'صحيح.', 'ليس الهدف الرسمية.', 'لا علاقة له بالانشغال.'],
    },
    {
      'q': '"I\'d better get going" means…',
      'options': ['I am starting now', 'I should leave now', 'I am getting better', 'I want to go with you'],
      'answer': 1,
      'why': ['المعنى المقصود المغادرة.', 'صحيح: عبارة مهذّبة لإنهاء الحديث.', 'لا علاقة بالتحسّن.', 'ليست دعوة للمرافقة.'],
    },
  ],
};

class PodcastScreen extends StatefulWidget {
  const PodcastScreen({super.key});
  @override
  State<PodcastScreen> createState() => _PodcastScreenState();
}

class _PodcastScreenState extends State<PodcastScreen> {
  final topic = TextEditingController();
  int minutes = 3;
  bool busy = false;
  String err = '';

  @override
  void dispose() {
    topic.dispose();
    super.dispose();
  }

  Future<void> make() async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.podcast(s.profile ?? Profile(), topic.text, minutes));
      if (r is! Map || r['lines'] is! List) throw AiError('لم تصل الحلقة. حاول مرة أخرى.');
      final ep = Map<String, dynamic>.from(r)..['d'] = dayKey();
      s.savePodcast(ep);
      if (mounted) openPage(context, 'بودكاست مدى', EpisodePage(ep: ep));
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _ep(Map ep) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => openPage(context, 'بودكاست مدى', EpisodePage(ep: Map<String, dynamic>.from(ep))),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(gradient: MG.candy, borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.podcasts_rounded, color: MC.plum),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Directionality(textDirection: TextDirection.ltr, child: Text('${ep['title'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: enText(15.5, weight: FontWeight.w800))),
                    Text('${ep['title_ar'] ?? ''} · ${((ep['lines'] as List?) ?? []).length} مقطعًا', style: const TextStyle(color: MC.muted, fontSize: 12.5)),
                  ]),
                ),
                const Icon(Icons.play_circle_fill_rounded, color: MC.coral, size: 34),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return PageBody(children: [
      Panel(
        gradient: MG.candy,
        child: Row(children: [
          const Icon(Icons.podcasts_rounded, color: MC.plum, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx('بودكاست مدى', style: display(22, weight: FontWeight.w800)),
              const Tx('حلقات حوارية قصيرة بين مايا وسام، بنصّ مكتوب وترجمة ومفردات وأسئلة فهم.', style: TextStyle(color: MC.body, fontSize: 13, height: 1.5)),
            ]),
          ),
        ]),
      ),
      const SectionTitle('حلقة جديدة على مقاسك'),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(controller: topic, decoration: const InputDecoration(hintText: 'الموضوع (اختياري)')),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final t in _topics) ActionChip(label: Text(t), onPressed: () => setState(() => topic.text = t)),
          ]),
          const SizedBox(height: 10),
          Choice<int>(options: const [(3, 'قصيرة (٣ دقائق)'), (5, 'أطول (٥ دقائق)')], value: minutes, onChanged: (v) => setState(() => minutes = v)),
          const SizedBox(height: 12),
          GradientButton(label: 'سجّل الحلقة', icon: Icons.mic_external_on_rounded, busy: busy, onPressed: make),
          ErrorText(err),
        ]),
      ),
      const SectionTitle('الحلقات'),
      _ep(_starter),
      for (final ep in s.podcasts) _ep(ep),
    ]);
  }
}

// ------------------------------------------------------------ مشغّل الحلقة
class EpisodePage extends StatefulWidget {
  final Map<String, dynamic> ep;
  const EpisodePage({super.key, required this.ep});
  @override
  State<EpisodePage> createState() => _EpisodePageState();
}

class _EpisodePageState extends State<EpisodePage> {
  int cur = -1; // المقطع الجاري
  bool playing = false, showAr = false, showText = true, quiz = false;
  int runId = 0;

  List<Map> get lines => ((widget.ep['lines'] as List?) ?? []).whereType<Map>().toList();

  @override
  void dispose() {
    runId++;
    Voice.I.stopSpeaking();
    super.dispose();
  }

  Future<void> play([int from = 0]) async {
    final id = ++runId;
    setState(() => playing = true);
    for (var i = from; i < lines.length; i++) {
      if (!mounted || id != runId) return;
      setState(() => cur = i);
      await Voice.I.say('${lines[i]['en']}');
      await Future.delayed(const Duration(milliseconds: 250));
    }
    if (!mounted || id != runId) return;
    setState(() {
      playing = false;
      cur = -1;
    });
    final s = AppScope.read(context);
    s.track('listen');
    s.addXp(6);
  }

  void pause() {
    runId++;
    Voice.I.stopSpeaking();
    setState(() => playing = false);
  }

  @override
  Widget build(BuildContext context) {
    final ep = widget.ep;
    final vocab = ((ep['vocab'] as List?) ?? []).whereType<Map>().toList();
    final items = ((ep['items'] as List?) ?? []).whereType<Map>().toList();
    return PageBody(children: [
      Directionality(textDirection: TextDirection.ltr, child: Text('${ep['title'] ?? ''}', style: enText(22, weight: FontWeight.w800))),
      Text('${ep['title_ar'] ?? ''}', style: const TextStyle(color: MC.muted)),
      if ('${ep['summary_ar'] ?? ''}'.isNotEmpty) Muted('${ep['summary_ar']}', size: 13),
      const SizedBox(height: 10),
      Panel(
        gradient: MG.candy,
        child: Row(children: [
          IconButton.filled(
            tooltip: playing ? 'إيقاف مؤقت' : 'تشغيل',
            iconSize: 38,
            onPressed: playing ? pause : () => play(cur < 0 ? 0 : cur),
            icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(playing ? 'يُشغَّل الآن: ${cur + 1} من ${lines.length}' : 'اضغط للتشغيل، أو اضغط أي سطر لتبدأ منه',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: lines.isEmpty ? 0 : ((cur < 0 ? 0 : cur + 1) / lines.length),
                  minHeight: 6,
                  backgroundColor: Colors.white,
                  valueColor: const AlwaysStoppedAnimation(MC.coral),
                ),
              ),
            ]),
          ),
        ]),
      ),
      Wrap(spacing: 8, children: [
        FilterChip(label: const Tx('النص'), selected: showText, onSelected: (v) => setState(() => showText = v)),
        FilterChip(label: const Tx('الترجمة'), selected: showAr, onSelected: (v) => setState(() => showAr = v)),
      ]),
      const SizedBox(height: 8),
      if (showText)
        for (final (i, l) in lines.indexed)
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => play(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: i == cur ? MC.coral.withValues(alpha: 0.12) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: i == cur ? MC.coral : MC.line),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                      width: 52,
                      child: Text('${l['who']}', style: enText(13, weight: FontWeight.w800, color: '${l['who']}' == 'Maya' ? MC.coral : MC.teal)),
                    ),
                    Expanded(child: TappableText('${l['en'] ?? ''}', size: 15.5)),
                  ]),
                ),
                if (showAr) Text('${l['ar'] ?? ''}', style: const TextStyle(color: MC.muted, fontSize: 13)),
              ]),
            ),
          )
      else
        const Panel(child: Muted('النص مخفي: استمع وحاول أن تفهم دون قراءة. يمكنك إظهاره في أي وقت.')),
      if (vocab.isNotEmpty) ...[
        const SectionTitle('تعبيرات الحلقة'),
        for (final v in vocab)
          Panel(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Directionality(textDirection: TextDirection.ltr, child: Text('${v['en']}', style: enText(16, weight: FontWeight.w800))),
                  Text('${v['ar']}', style: const TextStyle(color: MC.violet, fontWeight: FontWeight.w700)),
                  if ('${v['example'] ?? ''}'.isNotEmpty)
                    Directionality(textDirection: TextDirection.ltr, child: Text('${v['example']}', style: enText(13.5, color: MC.muted))),
                ]),
              ),
              SpeakButton('${v['en']}'),
            ]),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () {
              AppScope.read(context).addWords([for (final v in vocab) Word(word: '${v['en']}', ar: '${v['ar']}', example: '${v['example'] ?? ''}', date: dayKey())]);
              snack(context, 'أُضيفت التعبيرات إلى كلماتك');
            },
            icon: const Icon(Icons.library_add_rounded),
            label: const Tx('احفظ التعبيرات'),
          ),
        ),
      ],
      if (items.isNotEmpty) ...[
        const SectionTitle('أسئلة الحلقة'),
        if (!quiz)
          GradientButton(label: 'اختبر فهمك', icon: Icons.quiz_rounded, onPressed: () => setState(() => quiz = true))
        else
          McqList(items: items, skill: 'listen', mistakeType: 'listen'),
      ],
    ]);
  }
}
