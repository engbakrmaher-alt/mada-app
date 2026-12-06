import 'state.dart';

// =====================================================================
// ✍️ كل التعليمات اللي بتتبعت للذكاء الاصطناعي هنا.
// لو عايز تغيّر أسلوب التصحيح أو عدد الكلمات أو شكل الشرح، عدّل هنا.
// =====================================================================

const levelNames = {
  'pa1': 'Pre-A1 (absolute beginner: use very simple words, explain everything)',
  'a1': 'A1 (beginner)',
  'a2': 'A2 (elementary)',
  'b1': 'B1 (intermediate)',
  'b2': 'B2 (upper-intermediate)',
  'c1': 'C1 (advanced)',
  'c2': 'C2 (proficient)',
};
const goalNames = {
  'work': 'English for work: emails, meetings, reports, talking to clients',
  'ielts': 'preparing for the IELTS exam',
  'daily': 'everyday conversation',
  'travel': 'travel and living abroad',
};

class Scenario {
  final String id, ar, role, opening;
  const Scenario(this.id, this.ar, this.role, this.opening);
  bool get ielts => id.startsWith('ielts');
}

const scenarios = [
  Scenario('interview', 'مقابلة عمل', 'a job interview; you are the interviewer',
      "Hi, thanks for coming in today. Could you start by telling me a little about yourself?"),
  Scenario('meeting', 'اجتماع عمل', 'a work meeting with a colleague about a project problem; you are the colleague',
      "Hey, do you have a minute? We have a problem with the project deadline. What do you think we should do?"),
  Scenario('call', 'مكالمة عميل', 'a phone call; you are a client asking about an order delay',
      "Hello, I'm calling about my order. It was supposed to arrive three days ago. Can you help me?"),
  Scenario('ielts1', 'المحادثة · الجزء الأول', 'IELTS Speaking Part 1; you are the examiner asking short personal questions',
      "Good morning. Can you tell me your full name, please? And do you work or are you a student?"),
  Scenario('ielts3', 'المحادثة · الجزء الثالث', 'IELTS Speaking Part 3; you are the examiner asking abstract discussion questions',
      "Let's talk about technology. Do you think technology has made people's lives better or worse?"),
  Scenario('travel', 'في الفندق', 'travel; you are an airport or hotel staff member',
      "Good evening, welcome to the hotel. Do you have a reservation with us?"),
  Scenario('free', 'تحدّث عن أي موضوع', 'a free, friendly conversation about anything the learner wants; ask them what they want to talk about and follow their lead',
      "Hi! I'm happy to chat with you. What would you like to talk about today?"),
  Scenario('restaurant', 'في المطعم', 'a restaurant; you are the waiter taking the order',
      "Good evening! Welcome. Are you ready to order, or would you like a few more minutes?"),
  Scenario('shopping', 'التسوّق', 'a clothes shop; you are the shop assistant',
      "Hi there! Can I help you find anything today?"),
  Scenario('doctor', 'عند الطبيب', 'a medical appointment; you are the doctor asking about symptoms',
      "Hello, please have a seat. What seems to be the problem today?"),
  Scenario('service', 'خدمة العملاء', 'customer service; you are an angry customer and the learner is the support agent who must solve your problem politely',
      "Hi. I bought your product last week and it already stopped working. I'm really not happy about this."),
  Scenario('present', 'تقديم عرض', 'a work presentation; you are a manager in the audience asking questions after the learner presents a project',
      "Thanks for joining. Could you start by giving us a quick overview of your project?"),
  Scenario('debate', 'مناظرة', 'a friendly debate; you take the opposite opinion of the learner and challenge their arguments politely',
      "Let's debate! Here's the topic: Working from home is better than working in an office. Do you agree or disagree?"),
  Scenario('debate', 'مناظرة مع سُهيل', 'a friendly debate: pick a light topic (e.g. city vs countryside, online vs classroom learning), take one side, ask the learner to defend the OPPOSITE side, and challenge their arguments politely one point at a time',
      "Let's debate! I think living in a big city is much better than living in the countryside. Can you convince me I'm wrong?"),
  Scenario('journalist', 'مقابلة صحفية عنك', 'a magazine interview; you are a curious journalist interviewing the learner about their life, work, hobbies and dreams; ask one open follow-up question at a time and encourage detailed answers',
      "Thank you for meeting me! Our readers would love to know more about you. Let's start: where are you from, and what do you do?"),
  Scenario('group', 'نقاش جماعي', 'a group conversation with THREE characters: Sam (enthusiastic), Lina (thoughtful) and Omar (funny). In each reply, write 1-3 short lines, each starting with the speaker name like "Sam: ...". They discuss weekend plans and include the learner, asking them questions',
      "Sam: Hey, welcome to the group! Lina: We're planning the weekend. Omar: And I vote for pizza, obviously. What do you think?"),
  Scenario('airport', 'في المطار', 'an airport check-in desk; you are the airline agent checking the passenger in (passport, bags, seat, gate)',
      "Good morning! Where are you flying to today? May I see your passport, please?"),
  Scenario('bank', 'في البنك', 'a bank; you are the bank clerk helping the customer open an account or solve a card problem',
      "Hello, welcome to City Bank. How can I help you today?"),
  Scenario('pharmacy', 'في الصيدلية', 'a pharmacy; you are the pharmacist asking about symptoms and advising',
      "Hi there, what can I get for you today?"),
  Scenario('taxi', 'في التاكسي', 'a taxi ride; you are the friendly driver making small talk and asking for directions',
      "Hello! Where would you like to go?"),
  Scenario('small', 'تعارف مع زميل', 'friendly small talk with a new foreign coworker',
      "Hi! I'm new here, I just joined the team this week. How long have you been working here?"),
];

class Prompts {
  static String who(Profile p) =>
      'The learner is an Arabic speaker, level ${levelNames[p.level]}, learning ${goalNames[p.goal]}'
      '${p.field.isNotEmpty && !p.kid ? ', who works/studies in: ${p.field}' : ''}. ${vocabRule(p)}${p.kid ? ' $kidRule' : ''}';

  /// وضع الصغار: محتوى آمن ومبسّط
  static const kidRule =
      'IMPORTANT: the learner is a CHILD (about 6-12 years old). Keep every text short, simple, warm and cheerful, and strictly child-safe: '
      'no violence, fear, romance, alcohol, gambling, brands, adult topics or anything a parent would object to. Use everyday child topics '
      '(family, school, animals, colours, food, games, nature). Arabic explanations must be very simple.';

  /// مستوى المفردات الذي اختاره المتعلّم للردود والأمثلة
  static String vocabRule(Profile p) => switch (p.vocab) {
        'easier' => 'Use English words a little EASIER than their level in every example and reply.',
        'harder' => 'Stretch them: use English words a little ABOVE their level, and gloss the hard ones.',
        _ => 'Use English vocabulary that matches their level.',
      };

  /// أسلوب الشرح الذي اختاره المتعلّم
  static String explainRule(Profile p) => switch (p.explain) {
        'detailed' => 'Explanation style: detailed and step by step, with the reason behind every rule.',
        'examples' => 'Explanation style: teach mainly through many short, real-life examples, with very little theory.',
        _ => 'Explanation style: short and simple, one idea at a time.',
      };

  /// الشرح دائمًا بالعربية الفصحى المبسطة (هوية مدى).
  static String arStyle(Profile p) =>
      'Write every Arabic explanation in clear, elegant, simple Modern Standard Arabic (الفصحى المبسطة), never in colloquial dialect. ${explainRule(p)}';

  /// مواضيع بتتغير كل مرة عشان الكلمات تبقى متنوعة. ضيف أي موضوع يعجبك.
  static const themes = [
    'meetings and discussions', 'writing emails', 'phone calls', 'numbers, dates and quantities',
    'problems and solutions', 'describing processes and steps', 'giving opinions politely',
    'time, deadlines and schedules', 'customer service', 'safety and rules', 'quality and mistakes',
    'teamwork', 'asking for help', 'agreeing and disagreeing', 'feelings and reactions',
    'travel and directions', 'food and restaurants', 'health and the body', 'technology and computers',
    'shopping and money', 'news and current events', 'phrasal verbs used at work', 'common idioms',
    'linking words for speaking and writing', 'describing people', 'describing places',
  ];

  static String words(Profile p, List<String> avoid, String theme) {
    return '''${who(p)} Give exactly 5 useful English words or short phrases for this learner today, chosen for their goal and field, at the right difficulty.
Today's theme: $theme. Pick varied, less obvious items, not the first words that come to mind.
NEVER use any of these words, they were already shown: ${avoid.isEmpty ? 'none' : avoid.join(', ')}.
${arStyle(p)}
Return ONLY JSON: an array of 5 objects with keys: "word" (English), "ar" (short Arabic meaning), "tip" (very short Arabic pronunciation or usage tip, max 8 words), "example" (one natural English sentence from their field/goal), "example_ar" (Arabic translation of the example).''';
  }

  static String chatTurn(Profile p, Scenario sc, List<(String, String)> talk) =>
      '''You are a friendly English conversation partner in a role-play: ${sc.role}. ${who(p)}
Keep your English at the learner's level. Reply in 1-2 short sentences and end with one question to keep the conversation going.
Also check the learner's LAST message. If it has a grammar, word-choice or naturalness mistake, give a corrected natural version and a one-sentence Arabic explanation; if it is fine, set "fix" to null. ${arStyle(p)}
Conversation so far:
${_transcript(talk)}
Return ONLY JSON: {"reply":"...","fix":{"better":"...","note_ar":"..."} or null}''';

  static String talkReport(Profile p, Scenario sc, List<(String, String)> talk) {
    final ielts = sc.ielts || p.goal == 'ielts';
    return '''You are an expert English speaking coach${ielts ? ' and IELTS examiner' : ''}. ${who(p)} Evaluate ONLY the learner's lines in this role-play (${sc.role}). Their text came from speech-to-text or typing, so judge fluency, vocabulary and grammar, not spelling or pronunciation.
${_transcript(talk)}
${arStyle(p)}
Return ONLY JSON: {"level":"${ielts ? 'estimated IELTS speaking band like 6.0' : 'CEFR level like B1'}","summary_ar":"2 sentences","strengths_ar":["..",".."],"tips_ar":["..","..",".."],"phrases":[{"en":"useful phrase for this situation","ar":"meaning"}]} with exactly 3 phrases.''';
  }

  static String topic(Profile p, String mode) {
    final kind = {
      'email': 'a realistic work email task (who to write to and why)',
      'ielts2': 'an IELTS Writing Task 2 essay question',
      'free': 'a short personal writing prompt (about 100 words)',
      'cover': 'a realistic job advert to write a cover letter for (job title, company type, two requirements)',
      'cv': 'a CV-writing task: which job they are applying for and what to highlight',
      'message': 'a short, polite work message task (a chat message or short note to a colleague or client)',
    }[mode] ?? 'a short writing task';
    return '${who(p)} Suggest $kind suited to this learner. ${arStyle(p)} '
        'Return ONLY JSON: {"topic":"the task in English","hint_ar":"one short Arabic tip on how to approach it"}';
  }

  static String grade(Profile p, String mode, String task, String text) {
    final ielts = mode == 'ielts2';
    final crit = ielts
        ? 'the 4 official IELTS Writing Task 2 criteria: Task Response, Coherence and Cohesion, Lexical Resource, Grammatical Range and Accuracy (band 0-9 each, halves allowed)'
        : '4 criteria: Task achievement, Organisation, Vocabulary, Grammar (score 0-9 each, using IELTS-like bands)';
    final type = {
      'email': 'work email',
      'ielts2': 'IELTS Writing Task 2',
      'free': 'free writing',
      'cover': 'cover letter for a job application (judge clarity, relevance to the job, strong achievements, polite professional tone)',
      'cv': 'CV / résumé in English (judge clear sections, strong action verbs, measurable achievements, consistent tense, no full sentences with "I"; any [placeholders] left in brackets must be pointed out)',
      'message': 'short polite work message',
    }[mode] ?? 'writing';
    final t = text.length > 6000 ? text.substring(0, 6000) : text;
    return '''You are a strict but encouraging ${ielts ? 'certified IELTS examiner' : 'English writing teacher'}. ${who(p)}
Task type: $type. Task: ${task.isEmpty ? '(not given — judge general quality)' : task}.
Score the text on $crit. Be realistic, do not inflate. ${arStyle(p)}
Text:
"""$t"""
Return ONLY JSON: {"overall":"${ielts ? 'overall band like 6.5' : 'CEFR level like B1+'}","criteria":[{"name":"...","score":6.5,"note_ar":"one sentence"}],"mistakes":[{"wrong":"exact wrong phrase","right":"corrected","why_ar":"short reason"}],"vocab":[{"basic":"word they used","better":"stronger alternative"}],"better_version":"the full text rewritten one level higher, keeping their ideas","next_ar":"the one thing to focus on next time"}
Give up to 8 mistakes (most important first) and up to 5 vocab upgrades.''';
  }

  /// جمل للاستماع أو النطق
  static String sentences(Profile p, String purpose, String theme) {
    final extra = purpose == 'pronounce'
        ? 'Include words with sounds that are hard for Arabic speakers (p vs b, v vs f, th, short vowels like ship/sheep, consonant clusters like "strengths").'
        : 'Use natural, everyday spoken English.';
    return '''${who(p)} Write 5 English sentences for $purpose practice, each 6 to 14 words, at the learner's level, about: $theme. $extra
Write numbers as words. No quotes or special symbols inside sentences. ${arStyle(p)}
Return ONLY JSON: an array of 5 objects {"en":"the sentence","ar":"Arabic translation"}''';
  }

  static String pronTips(Profile p, String sentence, List<String> missed) =>
      '''${who(p)} The learner read this sentence aloud: "$sentence". Speech recognition did not catch these words, so they were probably mispronounced: ${missed.join(', ')}.
For each word, explain how to pronounce it correctly, using Arabic letters to show the sounds and naming the common mistake Arabic speakers make. ${arStyle(p)}
Return ONLY JSON: {"tips":[{"word":"...","how_ar":"short explanation"}]}''';

  static String cueCard(Profile p) => '''${who(p)} Create one realistic IELTS Speaking Part 2 cue card suited to this learner.
Return ONLY JSON: {"topic":"Describe ...","points":["You should say: ...","...","...","and explain ..."]}''';

  static String part2Report(Profile p, String topic, String answer, int seconds) =>
      '''You are a certified IELTS Speaking examiner. ${who(p)}
Cue card: $topic
The candidate spoke for about $seconds seconds (target: 1 to 2 minutes). Their answer came from speech-to-text, so ignore spelling and punctuation:
"""$answer"""
Score on the 4 IELTS Speaking criteria: Fluency and Coherence, Lexical Resource, Grammatical Range and Accuracy, Pronunciation (for pronunciation, judge only from what can be inferred and say so). Be realistic. ${arStyle(p)}
Return ONLY JSON: {"band":"overall like 6.0","criteria":[{"name":"...","score":6.0,"note_ar":"one sentence"}],"summary_ar":"2 sentences","tips_ar":["..","..",".."],"better_answer":"a Band 7.5 version of their answer, keeping their ideas, about 180 words"}''';

  /// قصة جديدة من الذكاء الاصطناعي
  static String story(Profile p, String category) => '''${who(p)}
Write an ORIGINAL, warm, engaging short story for an English learner, in the category: $category.
The hero is Rahhal, a curious young Arab explorer; Sohail, a small friendly guiding star, may appear.
Use English at the learner's level, 3 short paragraphs (40 to 70 words each), vivid but simple, with a satisfying ending.
${arStyle(p)}
Return ONLY JSON: {"title":"English title","title_ar":"Arabic title","paragraphs":["...","...","..."],
"vocab":[{"en":"word or phrase used in the story","ar":"Arabic meaning"}] (exactly 5),
"question":{"q":"comprehension question in English","options":["...","...","..."],"answer":0},
"write_ar":"an Arabic writing task related to the story","write_starter":"first words of an English answer..."}''';

  /// تصحيح ما يكتبه المتعلم بعد القصة
  static String storyWrite(Profile p, String title, String task, String text) => '''${who(p)}
After reading the story "$title", the learner did this writing task: $task
Their text:
"""$text"""
Correct it kindly and precisely. ${arStyle(p)}
Return ONLY JSON: {"level":"CEFR level like B1","praise_ar":"one encouraging sentence","mistakes":[{"wrong":"...","right":"...","why_ar":"..."}],"better":"an improved version of their text"}
Give up to 6 mistakes.''';

  static String _transcript(List<(String, String)> talk) =>
      talk.map((m) => '${m.$1 == 'ai' ? 'Partner' : 'Learner'}: ${m.$2}').join('\n');

  // ------------------------------------------------------------ القاموس والترجمة
  static String dictionary(String q) =>
      '''You are a precise bilingual English-Arabic dictionary. The user looked up: "$q" (it may be English or Arabic).
If it is Arabic, give the best English equivalent as "word" and explain it.
Write every Arabic text in clear Modern Standard Arabic (الفصحى), never colloquial.
Return ONLY JSON: {"word":"English headword","pos":"part of speech in Arabic e.g. اسم، فعل، صفة","ar":["2-4 short Arabic meanings"],"def_en":"one short English definition","def_ar":"the same definition in Arabic","examples":[{"en":"..","ar":".."},{"en":"..","ar":".."}],"synonyms":["up to 4"],"antonyms":["up to 3"],"forms":"other word forms e.g. decide, decision, decisive","collocations":["up to 3 common word partners"],"tip_ar":"one short usage tip in Arabic"}''';

  /// mode: text | email | formal
  static String translate(String text, bool toArabic, String mode) {
    final target = toArabic ? 'Modern Standard Arabic (الفصحى), natural and elegant' : 'natural, fluent English';
    final how = switch (mode) {
      'email' =>
        'This is an email. Translate it as a complete, well-formatted professional email (greeting, body paragraphs, sign-off), keeping line breaks.',
      'formal' => 'Rewrite it while translating into a polished, formal and professional register suitable for work.',
      _ => 'Translate faithfully and naturally, keeping meaning and tone.',
    };
    return '''Translate the text below into $target. $how
Return ONLY JSON: {"translation":"...","alternatives":["up to 2 other natural ways, only if the text is short (under 12 words), else empty"],"note_ar":"one short note in Modern Standard Arabic about an idiom or tricky word, or empty string","literal":"ONLY if the text is under 25 words: a word-for-word literal translation that shows how a beginner would translate it badly; empty string if it would be the same as the natural one or the text is longer","literal_note_ar":"if literal is not empty: one short Modern Standard Arabic sentence explaining why the natural translation is better, else empty"}
TEXT:
$text''';
  }

  // ------------------------------------------------------------ القواعد
  static String grammarLesson(Profile p, String topic) =>
      '''You are an excellent English grammar teacher for Arabic speakers. ${who(p)}
Teach the grammar topic "$topic" briefly and clearly. ${arStyle(p)}
Return ONLY compact JSON: {"title_ar":"..","intro_ar":"two short sentences","rules":[{"name_ar":"..","form":"structure e.g. Subject + have/has + V3","explain_ar":"one or two sentences","examples":[{"en":"..","ar":".."},{"en":"..","ar":".."}]}],"mistakes":[{"wrong":"..","right":"..","note_ar":"short"}]}
Exactly 3 rules and 3 common mistakes that Arabic speakers make. Keep every text short.''';

  static String grammarQuiz(Profile p, String topic) =>
      '''${who(p)} Write exactly 5 multiple-choice questions to test the English grammar topic "$topic".
Each question: one English sentence with a blank ___ , 4 short options, one correct.
Return ONLY JSON: an array of 5 objects: {"q":"..","options":["a","b","c","d"],"answer":index of correct option (vary it),"why_ar":"one short reason in Modern Standard Arabic","why":["one short Modern Standard Arabic reason for EACH option, same order: why it is right, or exactly why it is wrong"]}''';

  static String grammarAsk(Profile p, String question) =>
      '''You are an English grammar teacher for Arabic speakers. ${who(p)} The learner asks: "$question"
${arStyle(p)} Answer briefly and clearly.
Return ONLY JSON: {"answer_ar":"3-5 sentences","form":"structure formula or empty","examples":[{"en":"..","ar":".."},{"en":"..","ar":".."},{"en":"..","ar":".."}]}''';

  // ------------------------------------------------------------ المفردات
  static String vocabSet(Profile p, String topic, List<String> avoid, String angle) =>
      '''${who(p)} Give exactly 5 useful English $angle about the topic "$topic", at the right difficulty for this learner.
NEVER use any of these words: ${avoid.isEmpty ? 'none' : avoid.join(', ')}.
${arStyle(p)}
Return ONLY JSON: an array of 5 objects with keys: "word","pos" (Arabic, e.g. فعل),"ar" (short Arabic meaning),"example" (short natural English sentence),"example_ar" (its Arabic translation).''';

  // ------------------------------------------------------------ المدرّس الذكي
  static String teacher(Profile p, List<(String, String)> history, String question) {
    final h = history.map((e) => '${e.$1 == 'me' ? 'Learner' : 'Teacher'}: ${e.$2}').join('\n');
    return '''You are "Suhail", a warm, expert English teacher for Arabic speakers, available any time. ${who(p)}
${arStyle(p)} Explain in Arabic, and put every English word or sentence in English. Be concise and clear.
If the learner writes an English sentence, correct it and explain the mistakes. If they ask for practice, give a short exercise.
Conversation so far:
$h
Learner: $question
Return ONLY JSON: {"reply":"your answer in Arabic with English inside, 2-6 short sentences or a short list using line breaks","examples":[{"en":"..","ar":".."}] (0-3 items),"practice":null or {"q":"English question with ___","options":["a","b","c","d"],"answer":index,"why_ar":"short"}}''';
  }

  // ------------------------------------------------------------ المحلّل الذكي
  static String analyst(Profile p, String stats, List<String> sample) =>
      '''You are an expert English learning coach for Arabic speakers. ${who(p)}
Learner statistics: $stats
A sample of the learner's recent mistakes (type: wrong -> right):
${sample.isEmpty ? 'none yet' : sample.join('\n')}
${arStyle(p)}
Detect the learner's weak points and build a personal 7-day plan.
Return ONLY JSON: {"summary_ar":"2 sentences","weak":[{"skill_ar":"..","why_ar":"..","tip_ar":".."}] (2-4 items),"plan":[{"day_ar":"اليوم الأول","task_ar":"short concrete task","section":"one of: grammar, vocab, speak, write, listen, pron, stories, review"}] (exactly 7)}''';

  // ------------------------------------------------------------ كلمة اليوم والتحدي اليومي
  static String wordOfDay(Profile p, List<String> avoid) =>
      '''${who(p)} Choose ONE useful, interesting English word for today, suitable for the learner.
Avoid: ${avoid.isEmpty ? 'none' : avoid.join(', ')}. ${arStyle(p)}
Return ONLY JSON: {"word":"..","pos":"Arabic part of speech","ar":"short Arabic meaning","example":"natural English sentence","example_ar":"..","tip_ar":"one short usage tip"}''';

  static String dailyChallenge(Profile p) =>
      '''${who(p)} Create ONE fun daily English challenge question (a common mistake, an idiom, a phrasal verb or a word choice), at the learner's level.
${arStyle(p)}
Return ONLY JSON: {"title_ar":"short catchy title","q":"the question (English sentence with ___ or an English question)","options":["a","b","c"],"answer":index,"why_ar":"short explanation"}''';

  // ------------------------------------------------------------ صوّر واعرف
  static String imageToEnglish(Profile p) =>
      '''${who(p)} Look at this photo. Name the main things in it in English for this learner.
${arStyle(p)}
Return ONLY JSON: {"description":"one or two simple English sentences describing the photo","description_ar":"its Arabic translation","items":[{"en":"word or short phrase","ar":"Arabic meaning","example":"short English sentence"}] (3-8 items, most visible first)}''';

  // ------------------------------------------------------------ مختبر سُهيل
  /// صيغة السؤال الموحّدة في المختبر: لكل خيار سبب صحته أو خطئه
  static const _mcq =
      '{"q":"English question, or an English sentence with ____ for the gap","options":["","","",""],"answer":index of the correct option (vary it),"why":["one short Arabic reason for EACH option, in the same order: why it is right, or exactly why it is wrong"]}';

  static String textToExercise(Profile p, String text) => '''${who(p)} The learner pasted this text. It may be English or Arabic; if it is Arabic, build English exercises about the same content.
"""
$text
"""
Build 6 multiple-choice exercises from this text that suit the learner: mix vocabulary in context, grammar gap-fills, and comprehension of the text.
${arStyle(p)}
Return ONLY JSON: {"title":"short Arabic title","words":[{"en":"useful word or phrase from the text","ar":"Arabic meaning"}] (up to 6),"items":[$_mcq] (exactly 6)}''';

  static String customLesson(Profile p, String topic, {bool quick = false, String weak = ''}) {
    final what = topic.trim().isNotEmpty
        ? 'Teach a lesson about: "$topic".'
        : 'Choose ONE small, very useful topic for this learner yourself${weak.isNotEmpty ? ', ideally one that fixes this weak point: $weak' : ''}.';
    return '''${who(p)} $what ${quick ? 'It is a QUICK five-minute lesson: keep it very short and focused.' : 'It is a complete but compact lesson.'}
${arStyle(p)}
Return ONLY JSON: {"title":"Arabic lesson title","topic_en":"the topic in English","intro":"2-3 Arabic sentences: what and why","points":[{"rule":"Arabic explanation of one idea","en":"English example sentence","ar":"its Arabic translation"}] (${quick ? 2 : 4} points),"tips":["one short Arabic warning about a common mistake"] (${quick ? 1 : 2}),"items":[$_mcq] (${quick ? 3 : 5} questions that test exactly what was taught)}''';
  }

  static String summaryText(Profile p, String theme) => '''${who(p)} Write a short, interesting, real-life English passage for a summarising exercise about: $theme.
110 to 150 words, suited to the learner's level, with 3 or 4 clear key ideas.
Return ONLY JSON: {"title":"short English title","title_ar":"Arabic title","text":"the passage","keys":["each key idea in one short English sentence"]}''';

  static String summaryGrade(Profile p, String text, List<String> keys, String summary, bool listened) => '''${who(p)} The learner ${listened ? 'LISTENED to' : 'read'} this passage and wrote a summary in English.
Passage: """$text"""
Key ideas: ${keys.join(' | ')}
Learner's summary: """$summary"""
Judge: did they cover the key ideas in their own words, briefly and correctly? Ignore small spelling slips.
${arStyle(p)}
Return ONLY JSON: {"score":0-10,"feedback":"2-3 encouraging Arabic sentences","covered":["key ideas they covered"],"missed":["key ideas they missed"],"fixes":[{"wrong":"their phrase","right":"better English","why":"short Arabic reason"}] (0-4),"model":"a model summary in 2-3 English sentences"}''';

  static String paraphraseSet(Profile p, String theme) => '''${who(p)} Give 5 English sentences for a paraphrasing exercise (saying the same meaning in other words), about: $theme.
Each sentence must be easy to rewrite in at least two ways at the learner's level.
Return ONLY JSON: {"items":[{"en":"sentence","ar":"Arabic translation","hint":"short Arabic hint: which word or structure they could change"}]}''';

  static String paraphraseGrade(Profile p, String original, String attempt) => '''${who(p)} Original sentence: "$original"
The learner rewrote it in other words: "$attempt"
Judge two things: does it keep the SAME meaning, and is it correct, natural English? It must not be a copy of the original.
${arStyle(p)}
Return ONLY JSON: {"same_meaning":true,"correct":true,"score":0-10,"feedback":"1-2 Arabic sentences","fixed":"their sentence corrected (or the same if fine)","alternatives":["three other natural ways to say it"]}''';

  /// قاموس بالسياق: معنى الكلمة كما جاءت في جملة المتعلّم
  static String inContext(Profile p, String word, String sentence) => '''${who(p)} In this sentence: "$sentence", what does "$word" mean exactly?
${arStyle(p)}
Return ONLY JSON: {"word":"$word","pos":"part of speech here","meaning_ar":"the Arabic meaning IN THIS sentence","explain":"one or two Arabic sentences: why it means this here","other_meanings":[{"ar":"another common meaning","en":"short example"}] (0-3),"sentence_ar":"natural Arabic translation of the whole sentence"}''';

  /// معنى كلمة واحدة من جملة فيلم (سريع)
  static String filmWord(String word, String sentence) => '''An Arabic-speaking learner tapped the English word "$word" in this sentence: "$sentence".
Write in simple Modern Standard Arabic.
Return ONLY JSON: {"word":"$word","base":"dictionary form","pos":"part of speech","ar":"Arabic meaning in this sentence","example":"another short, simple English example","example_ar":"its Arabic translation"}''';

  // ------------------------------------------------------------ الدفعة الثانية
  /// اختبار تشخيصي للمهارات الأربع في طلب واحد
  static String diagnostic(Profile p) => '''${who(p)} Build a short DIAGNOSTIC test of the four skills, pitched at the learner's level with some items a little above it.
${arStyle(p)}
Return ONLY JSON: {"reading":{"title":"short English title","text":"an English passage of 90-130 words","items":[$_mcq] (3 questions)},"listening":{"text":"a short English talk or dialogue of 60-90 words to be read aloud","items":[$_mcq] (3 questions)},"writing":{"task":"one short English writing task (40-70 words expected)","task_ar":"the task in Arabic"},"speaking":{"task":"one English speaking question to answer in 3-5 sentences","task_ar":"the question in Arabic"}}''';

  /// تصحيح سريع لإجابة كتابة أو تحدّث في الاختبار التشخيصي
  static String quickGrade(Profile p, String skill, String task, String answer) => '''${who(p)} Grade this ${skill == 'speak' ? 'spoken answer (transcribed from speech, so ignore punctuation and spelling)' : 'short piece of writing'} strictly but fairly.
Task: "$task"
Answer: """$answer"""
${arStyle(p)}
Return ONLY JSON: {"score":0-100,"cefr":"estimated CEFR level like B1","feedback":"2 short Arabic sentences","fix":{"wrong":"one important mistake or empty","right":"its correction or empty"}}''';

  /// بنك الأسئلة: category = tenses | prepositions | articles | confusing | phrasal | vocab | mixed
  static String questionBank(Profile p, String category, String level, int n) {
    final what = {
      'tenses': 'choosing the right verb tense (present simple/continuous, past, present perfect, future, conditionals)',
      'prepositions': 'prepositions (in/on/at, for/since, to/for, dependent prepositions)',
      'articles': 'articles a / an / the / no article',
      'confusing': 'commonly confused words (make/do, say/tell, borrow/lend, rise/raise, affect/effect…)',
      'phrasal': 'phrasal verbs and idioms in context',
      'vocab': 'vocabulary in context',
    }[category] ?? 'a mix of grammar, vocabulary and common mistakes';
    return '''You write questions for an English test for Arabic speakers. Level: ${levelNames[level] ?? level}.
Write exactly $n multiple-choice questions testing $what. Make the distractors the mistakes Arabic speakers really make. Vary the correct index.
${arStyle(p)}
Return ONLY JSON: {"items":[$_mcq]}''';
  }

  /// التقرير الأسبوعي
  static String weeklyReport(Profile p, String stats) => '''${who(p)} You are the learner's friendly coach. Here is their week in numbers:
$stats
Write their weekly report. ${arStyle(p)}
Return ONLY JSON: {"headline":"one short encouraging Arabic sentence","strengths":["2 Arabic points"],"weaknesses":["2 Arabic points"],"next":["3 concrete Arabic steps for next week, each naming a section of the app (المحادثة، الكتابة، الاستماع، القواعد، المفردات، الأفلام، مختبر سُهيل)"]}''';

  /// عائلة الكلمة واشتقاقاتها
  static String wordFamily(Profile p, String word) => '''${who(p)} Show the word family of "$word": the root and its useful derived forms.
${arStyle(p)}
Return ONLY JSON: {"root":"base word","note":"one Arabic sentence about how the family is built (suffixes/prefixes)","family":[{"word":"form","pos":"noun/verb/adjective/adverb","ar":"Arabic meaning","example":"short English example"}] (4-8 forms),"items":[$_mcq] (3 questions: choose the right form in a sentence)}''';

  /// الكلمات المتشابهة
  static String confusing(Profile p, String pair) => '''${who(p)} ${pair.trim().isEmpty ? 'Pick ONE pair of English words that Arabic speakers often confuse, suited to this learner.' : 'Explain the difference between: $pair.'}
${arStyle(p)}
Return ONLY JSON: {"title":"e.g. make ↔ do","words":[{"w":"word","use_ar":"when to use it, in Arabic","examples":["two short English examples"]}],"rule":"one short Arabic rule of thumb to remember the difference","items":[$_mcq] (4 questions)}''';

  /// الأفعال المركّبة والتعبيرات في حوار
  static String idiomsDialogue(Profile p, String theme) => '''${who(p)} Write a short, natural English dialogue (8-10 lines, two people) about: $theme, that uses 5 common phrasal verbs or idioms naturally.
${arStyle(p)}
Return ONLY JSON: {"title":"English title","people":["name A","name B"],"lines":[{"who":0 or 1,"en":"line","ar":"Arabic translation"}],"expressions":[{"en":"the phrasal verb or idiom","ar":"its meaning in Arabic","example":"another short example"}],"items":[$_mcq] (3 questions about the expressions)}''';

  /// مكتبة الحوارات المهنية
  static String workDialogue(Profile p, String domain) => '''${who(p)} Write a realistic English workplace dialogue for the domain: $domain. 10-12 lines, two people, natural and polite, at the learner's level.
${arStyle(p)}
Return ONLY JSON: {"title":"English title","title_ar":"Arabic title","people":["role A","role B"],"lines":[{"who":0 or 1,"en":"line","ar":"Arabic translation"}],"phrases":[{"en":"useful phrase from the dialogue","ar":"meaning"}] (5)}''';

  // ------------------------------------------------------------ الدفعة الثالثة
  /// تشخيص النطق: المقاطع والنبر والأصوات الضعيفة
  static String pronDiag(Profile p, String sentence, List<String> missed) => '''${who(p)} The learner read this sentence aloud: "$sentence". Speech recognition did not catch these words, so they were probably mispronounced: ${missed.join(', ')}.
For EACH word give its pronunciation, its syllables with the stressed one, and which difficult sounds are probably the problem. Use only these sound ids: p, v, th1 (/θ/), th2 (/ð/), ch, zh, ng, r, ih (/ɪ/), ee (/iː/), ae (/æ/), uh (/ʌ/), oo (/ʊ/), er (/ɜː/), schwa, ei, ou, cluster, silent, s_end, ed_end.
${arStyle(p)}
Return ONLY JSON: {"words":[{"word":"...","ipa":"/.../","syllables":["sy","lla","bles"],"stress":index of the stressed syllable,"sounds":["ids"],"how_ar":"short Arabic explanation of how to say it, naming the usual Arabic-speaker mistake"}],"pattern_ar":"one Arabic sentence about the pattern in these mistakes, or empty"}''';

  /// نص قراءة متدرّج. genre: story | news | article | academic
  static String gradedReading(Profile p, String level, String genre, String topic) {
    final g = {
      'story': 'a short story (narrative, past tenses, dialogue allowed)',
      'news': 'a news-style report (neutral, factual, invented but realistic)',
      'article': 'a magazine-style article with a clear opinion',
      'academic': 'an ACADEMIC text (formal register, topic sentences, hedging, linking words, an argument with evidence)',
    }[genre] ?? 'a short text';
    final len = {'pa1': '60-80', 'a1': '80-110', 'a2': '120-160', 'b1': '180-230', 'b2': '250-300', 'c1': '300-360', 'c2': '330-400'}[level] ?? '180-230';
    return '''${who(p)} Write $g in English about: ${topic.trim().isEmpty ? 'any interesting real-life topic' : topic}.
Level: ${levelNames[level] ?? level}. Length: $len words. Original text, never copied from a real publication.
${arStyle(p)}
Return ONLY JSON: {"title":"English title","title_ar":"Arabic title","text":"the text, paragraphs separated by \\n\\n","glossary":[{"en":"key word or phrase from the text","ar":"Arabic meaning"}] (5-8),"items":[$_mcq] (4 comprehension questions: main idea, detail, inference, vocabulary in context)}''';
  }

  /// قصة تفاعلية تتفرّع نهاياتها
  static String branchStory(Profile p, String theme) => '''${who(p)} Write an interactive English story about: ${theme.trim().isEmpty ? 'an adventure in everyday life' : theme}.
The story stops at a decision point; the reader chooses one of three choices; each choice has its own ending. Original, warm, suited to the learner's level.
${arStyle(p)}
Return ONLY JSON: {"title":"English title","title_ar":"Arabic title","start":"the beginning, 120-180 words, ending at the decision","question_ar":"the decision as an Arabic question","choices":[{"label":"short English choice","label_ar":"Arabic","ending":"the ending for this choice, 80-120 words","moral_ar":"one short Arabic line: what this ending teaches"}] (exactly 3),"items":[$_mcq] (2 questions about the beginning)}''';

  /// مهمة متكاملة: استماع ثم نقاش ثم كتابة
  static String integratedTask(Profile p, String topic) => '''${who(p)} Build ONE integrated skills task about: ${topic.trim().isEmpty ? 'a real-life topic that suits the learner' : topic}.
1) a short talk to LISTEN to (to be read aloud by text-to-speech), 2) comprehension questions, 3) two discussion questions to answer by SPEAKING, 4) a short WRITING task that uses ideas from the talk and the discussion.
${arStyle(p)}
Return ONLY JSON: {"title":"English title","title_ar":"Arabic title","talk":"English talk, 120-170 words","items":[$_mcq] (3),"discuss":["English question 1","English question 2"],"discuss_ar":["Arabic 1","Arabic 2"],"write":"English writing task (60-120 words expected)","write_ar":"the task in Arabic"}''';

  /// قسم قراءة أو استماع يحاكي آيلتس أو توفل (دون ادعاء الرسمية)
  static String examSection(Profile p, String exam, String part) {
    final ielts = exam == 'ielts';
    final what = part == 'reading'
        ? (ielts
            ? 'an IELTS-Academic-style reading passage of 280-340 words, then 6 questions: 3 True/False/Not Given (options exactly ["True","False","Not Given"]) and 3 multiple choice'
            : 'a TOEFL-iBT-style academic reading passage of 230-280 words, then 6 multiple-choice questions: vocabulary, factual detail, negative factual, inference, rhetorical purpose, and main idea')
        : (ielts
            ? 'an IELTS-style listening script (a conversation between two people about a practical everyday situation) of 200-260 words, written as one block with speaker names, then 5 multiple-choice questions'
            : 'a TOEFL-iBT-style short academic lecture of 200-260 words, then 5 multiple-choice questions on gist, detail, purpose and the speaker\'s attitude');
    return '''${who(p)} Write $what. Make it original practice material, not copied from a real test, at a level a little above the learner's.
${arStyle(p)}
Return ONLY JSON: {"title":"English title","text":"the passage or script","items":[$_mcq]}''';
  }

  /// مهمتا التحدّث والكتابة في محاكاة توفل
  static String toeflTasks(Profile p) => '''${who(p)} Write two TOEFL-iBT-style practice tasks (original, not copied):
1) an INDEPENDENT speaking question (personal preference / choice, answered in 45 seconds);
2) a WRITING FOR AN ACADEMIC DISCUSSION task: a professor's question and two short student posts with different views; the learner must add their own view in 100+ words.
${arStyle(p)}
Return ONLY JSON: {"speak":{"task":"English question","task_ar":"Arabic"},"write":{"professor":"the professor's post (60-90 words)","students":[{"name":"English first name","post":"40-60 words"}] (2),"task_ar":"Arabic explanation of what to do"}}''';

  /// مولّد اختبارات للمعلّم أو وليّ الأمر
  static String testMaker(String topic, String source, String level, int n, String kinds, bool kid) => '''You write a printable English test for Arabic-speaking students. Level: ${levelNames[level] ?? level}.${kid ? ' $kidRule' : ''}
${source.trim().isNotEmpty ? 'Base every question on this text:\n"""\n${source.trim()}\n"""' : 'Topic: ${topic.trim().isEmpty ? 'general English' : topic}.'}
Write exactly $n questions. Question types to mix: $kinds. For true/false use options exactly ["True","False"]. For gap-fill put ____ in the sentence and give 4 options. Vary the correct index.
Write the "why" reasons in simple Modern Standard Arabic.
Return ONLY JSON: {"title":"English test title","title_ar":"Arabic title","instructions_ar":"one Arabic line of instructions for the student","items":[{"type":"mcq or tf or gap","q":"the question or the sentence with ____","options":["..."],"answer":index of the correct option,"why":["one short Arabic reason for EACH option, in order"]}]}''';

  /// قصة قصيرة للصغار
  static String kidStory(String theme) => '''Write a very short, happy English story for a child (6-10 years old) learning English, about: $theme. $kidRule
5-7 very short sentences, present or past simple, repeated simple words. Each sentence with an Arabic translation and one emoji.
Return ONLY JSON: {"title":"English title","title_ar":"Arabic title","lines":[{"en":"sentence","ar":"Arabic","emoji":"one emoji"}],"words":[{"en":"word","ar":"Arabic","emoji":"emoji"}] (4),"q":{"q":"one easy English question","options":["","",""],"answer":index}}''';


  // ------------------------------------------------------------ الدفعة الرابعة
  /// حلقة بودكاست تعليمية: حوار بين مقدّمَين، مع مفردات وأسئلة
  static String podcast(Profile p, String topic, int minutes) => '''${who(p)} Write an episode of a friendly English-learning PODCAST about: ${topic.trim().isEmpty ? 'an interesting everyday topic' : topic}.
Two hosts, Maya and Sam, talk naturally (${minutes <= 3 ? '14-18' : '22-28'} short lines in total), at the learner's level, and explain 4-6 useful expressions in context. Original content.
${arStyle(p)}
Return ONLY JSON: {"title":"English episode title","title_ar":"Arabic title","summary_ar":"one Arabic sentence about the episode","lines":[{"who":"Maya or Sam","en":"line","ar":"Arabic translation"}],"vocab":[{"en":"expression","ar":"Arabic meaning","example":"short English example"}] (4-6),"items":[$_mcq] (3 questions about the episode)}''';

  // ------------------------------------------------------------ الخادم
  /// نشاط جماعي: حل مشكلة أو اتخاذ قرار أو مناظرة
  static String groupActivity(String level, String kind, String topic, bool kids) => '''You design a short GROUP activity in English for Arabic-speaking learners at level ${levelNames[level] ?? level}.${kids ? ' $kidRule' : ''}
Type: ${kind == 'decision' ? 'a group DECISION: a realistic situation with 3-4 options; each learner chooses one and justifies it' : kind == 'debate' ? 'a friendly DEBATE question with two sides' : 'a PROBLEM to solve together: a realistic situation where the group must propose solutions'}.
${topic.trim().isEmpty ? 'Choose an engaging everyday topic.' : 'Topic: $topic.'} Keep it safe and respectful.
Return ONLY JSON: {"title":"short English title","prompt":"the situation and the task in English, 50-90 words, then one line in Arabic explaining what to do","options":[${kind == 'problem' ? '' : '"option 1","option 2","option 3"'}]}''';
}
