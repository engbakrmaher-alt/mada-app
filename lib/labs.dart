import 'package:flutter/material.dart';

// =====================================================================
// 🧪 مختبرات مدى: أدوات ذكية قصيرة بصيغة موحّدة.
// كل مختبر يحدّد مدخلاته وطلبه للذكاء الاصطناعي، والرد يأتي دائمًا بالشكل:
// {title, intro_ar, text_en, items:[{en, ar, note_ar}], questions:[{q, options, answer, why_ar}], tip_ar}
// فتعرضه شاشة واحدة (نص يُسمع، كلمات تُحفظ، أسئلة تُحل).
// =====================================================================

class LabInput {
  final String key, label, hint;
  final bool multiline, optional, english;
  const LabInput(this.key, this.label, {this.hint = '', this.multiline = false, this.optional = false, this.english = true});
}

class Lab {
  final String id, title, emoji, group;
  final Color color;
  final List<LabInput> inputs;
  final List<String> choices; // اختيار واحد (مثل الأسلوب أو نوع القالب)
  final String choiceLabel;
  final bool image; // يحتاج صورة
  final int? wordTarget; // عدّاد كلمات (تحدي الخمسين)
  final bool listen; // تمرين استماع: النص مخفي، ملاحظات، ثم الأسئلة
  final double rate; // سرعة النطق الافتراضية لتمرين الاستماع
  final String Function(Map<String, String> v, String choice, String level, List<String> words) prompt;
  const Lab({
    required this.id,
    required this.title,
    required this.emoji,
    required this.group,
    required this.color,
    required this.prompt,
    this.inputs = const [],
    this.choices = const [],
    this.choiceLabel = '',
    this.image = false,
    this.wordTarget,
    this.listen = false,
    this.rate = 1.0,
  });
}

const _schema = '''
Return ONLY valid JSON with this shape (omit keys you do not need):
{"title":"short English title","intro_ar":"one or two sentences in Modern Standard Arabic","text_en":"main English text if any",
 "items":[{"en":"English word/phrase/sentence","ar":"Arabic meaning or label","note_ar":"short Arabic note"}],
 "questions":[{"q":"English question","options":["a","b","c","d"],"answer":0,"why_ar":"short Arabic explanation"}],
 "tip_ar":"one practical tip in Arabic"}
All Arabic must be clear Modern Standard Arabic. Keep English natural and correct.''';

String _lvl(String level) => 'The learner is an Arab learner at CEFR ${level.toUpperCase()}.';

final labs = <Lab>[
  // ------------------------------------------------------------------ قراءة واستماع
  Lab(
    id: 'news',
    title: 'مقالة اليوم المبسّطة',
    emoji: '📰',
    group: 'القراءة والاستماع',
    color: const Color(0xFF3D7BFF),
    inputs: const [LabInput('topic', 'الموضوع (اختياري)', hint: 'التقنية، الصحة، الرياضة…', optional: true, english: false)],
    choices: const ['سهل', 'متوسط', 'متقدم'],
    choiceLabel: 'المستوى',
    prompt: (v, c, l, w) => '''${_lvl(l)} Write a short news-style article (${c == 'سهل' ? '120 words, A2 language' : c == 'متوسط' ? '180 words, B1-B2 language' : '250 words, C1 language'}) about ${v['topic']?.isNotEmpty == true ? v['topic'] : 'an interesting everyday science, health or technology topic'}.
Do NOT invent specific real people, companies, dates or events; keep it general and factual.
Put the article in text_en, 6 useful words in items, and 3 comprehension questions. $_schema''',
  ),
  Lab(
    id: 'between',
    title: 'ما بين السطور',
    emoji: '🕵️',
    group: 'القراءة والاستماع',
    color: const Color(0xFF8F6BFF),
    prompt: (v, c, l, w) => '''${_lvl(l)} Write a short dialogue or message (6-10 lines) where the real meaning is IMPLIED (sarcasm, polite refusal, hint, irony).
Put it in text_en. Then 4 questions about what the speakers really mean (not the literal words), with Arabic explanations.
In items list 3 indirect expressions from the text with their real meaning in Arabic. $_schema''',
  ),
  Lab(
    id: 'podcast',
    title: 'بودكاستك الشخصي',
    emoji: '🎙️',
    group: 'القراءة والاستماع',
    color: const Color(0xFFE0569B),
    inputs: const [LabInput('topic', 'موضوع الحلقة (اختياري)', hint: 'السفر، العمل…', optional: true, english: false)],
    prompt: (v, c, l, w) => '''${_lvl(l)} Write a 5-minute podcast episode script (about 350 words) by host "Suhail" ${v['topic']?.isNotEmpty == true ? 'about ${v['topic']}' : 'about everyday life'}.
Naturally use these words the learner is reviewing: ${w.isEmpty ? '(none — choose 8 useful words)' : w.join(', ')}.
Put the script in text_en (plain paragraphs, no stage directions). List the target words in items with Arabic meanings. Add 3 questions. $_schema''',
  ),
  // ------------------------------------------------------------------ كتابة وقواعد
  Lab(
    id: 'style',
    title: 'محوّل الأسلوب',
    emoji: '🎭',
    group: 'الكتابة والقواعد',
    color: const Color(0xFFFF8A3D),
    inputs: const [LabInput('text', 'جملتك بالإنجليزية', hint: 'I want to leave early today.', multiline: true)],
    prompt: (v, c, l, w) => '''${_lvl(l)} Rewrite this sentence in 4 styles: formal, friendly, academic, very polite.
Sentence: "${v['text']}"
In items: en = the rewritten sentence, ar = style name in Arabic (رسمي، ودّي، أكاديمي، مهذّب جدًا), note_ar = when to use it.
If the original has a mistake, mention it in intro_ar. $_schema''',
  ),
  Lab(
    id: 'message',
    title: 'افحص رسالتك قبل الإرسال',
    emoji: '✉️',
    group: 'الكتابة والقواعد',
    color: const Color(0xFF00A3C4),
    inputs: const [LabInput('text', 'الصق رسالتك الإنجليزية', multiline: true)],
    prompt: (v, c, l, w) => '''Check this English message before it is sent: """${v['text']}"""
Put the corrected, natural version in text_en (keep the writer's meaning and length).
In items: each mistake → en = "wrong → right", ar = Arabic explanation.
In intro_ar: how the tone will sound to the reader (polite? too direct? rude?) and whether it suits its purpose.
In tip_ar: one tip to improve the tone. $_schema''',
  ),
  Lab(
    id: 'template',
    title: 'بنك القوالب',
    emoji: '📋',
    group: 'الكتابة والقواعد',
    color: const Color(0xFF6A5ACD),
    choices: const ['طلب إجازة', 'شكوى', 'اعتذار', 'متابعة', 'طلب معلومات', 'شكر'],
    choiceLabel: 'نوع الرسالة',
    inputs: const [LabInput('details', 'تفاصيلك (اختياري، بالعربية أو الإنجليزية)', multiline: true, optional: true, english: false)],
    prompt: (v, c, l, w) => '''${_lvl(l)} Write a ready-to-use English email template for: "$c".
Details to include if given: ${v['details']?.isNotEmpty == true ? v['details'] : '(none — use [placeholders])'}.
Put the email in text_en (with Subject line). In items list 6 key phrases from it with Arabic meanings. $_schema''',
  ),
  Lab(
    id: 'fifty',
    title: 'تحدي الخمسين كلمة',
    emoji: '🎯',
    group: 'الكتابة والقواعد',
    color: const Color(0xFFE5484D),
    wordTarget: 50,
    inputs: const [
      LabInput('topic', 'الفكرة التي تلخّصها', hint: 'لماذا نتعلّم لغة جديدة؟', english: false),
      LabInput('text', 'ملخّصك بالإنجليزية (50 كلمة بالضبط)', multiline: true),
    ],
    prompt: (v, c, l, w) => '''${_lvl(l)} The learner summarised the idea "${v['topic']}" in (supposedly) exactly 50 English words:
"""${v['text']}"""
Judge clarity, grammar and word economy. Put an improved version of EXACTLY 50 words in text_en.
In items list each mistake (en = "wrong → right", ar = explanation). In intro_ar give a score out of 10 and a short verdict. $_schema''',
  ),
  Lab(
    id: 'inductive',
    title: 'اكتشف القاعدة بنفسك',
    emoji: '🔍',
    group: 'الكتابة والقواعد',
    color: const Color(0xFF2EC4A6),
    inputs: const [LabInput('topic', 'القاعدة (اختياري)', hint: 'المضارع التام، أدوات التعريف…', optional: true, english: false)],
    prompt: (v, c, l, w) => '''${_lvl(l)} Teach a grammar rule INDUCTIVELY about ${v['topic']?.isNotEmpty == true ? v['topic'] : 'a rule suitable for this level'}.
In items give 6 example pairs: en = "❌ wrong sentence  →  ✅ right sentence", ar = what changed (do NOT state the rule yet).
Then 3 questions asking the learner to discover the rule and apply it. Reveal the rule only in tip_ar. $_schema''',
  ),
  // ------------------------------------------------------------------ مفردات
  Lab(
    id: 'family',
    title: 'عائلات الكلمات',
    emoji: '🌳',
    group: 'المفردات',
    color: const Color(0xFF22B07D),
    inputs: const [LabInput('word', 'الكلمة', hint: 'decide')],
    prompt: (v, c, l, w) => '''${_lvl(l)} Show the word family of "${v['word']}": noun, verb, adjective, adverb, opposite, and common prefixes/suffixes.
In items: en = form + a short example sentence, ar = part of speech and meaning in Arabic. Add 3 questions choosing the right form. $_schema''',
  ),
  Lab(
    id: 'colloc',
    title: 'المتلازمات اللفظية',
    emoji: '🧩',
    group: 'المفردات',
    color: const Color(0xFFB04BE0),
    inputs: const [LabInput('word', 'كلمة أو موضوع (اختياري)', hint: 'make / do، الطقس…', optional: true)],
    prompt: (v, c, l, w) => '''${_lvl(l)} Teach English collocations ${v['word']?.isNotEmpty == true ? 'around "${v['word']}"' : '(make/do, heavy rain, strong coffee…)'} that Arab learners often get wrong.
In items: en = "✅ correct collocation (❌ common wrong one)", ar = meaning, note_ar = why. 10 items. Add 4 questions. $_schema''',
  ),
  Lab(
    id: 'photo',
    title: 'كلمات من صورتك',
    emoji: '📸',
    group: 'المفردات',
    color: const Color(0xFFFF5FA8),
    image: true,
    prompt: (v, c, l, w) => '''${_lvl(l)} Look at the photo. Name 12 useful objects or actions you can see, in English.
In items: en = word + a short example sentence about the photo, ar = Arabic meaning. In text_en describe the photo in 3 simple sentences. $_schema''',
  ),
  Lab(
    id: 'ladder',
    title: 'سلّم المرادفات',
    emoji: '🪜',
    group: 'المفردات',
    color: const Color(0xFFF2B01E),
    inputs: const [LabInput('word', 'الكلمة', hint: 'good, big, angry…')],
    prompt: (v, c, l, w) => '''${_lvl(l)} Build a synonym ladder for "${v['word']}" from weakest to strongest (6-8 steps), e.g. good → great → excellent → outstanding.
In items: en = word + example, ar = Arabic meaning, note_ar = strength/register (عامّي، رسمي…). Add 3 questions. $_schema''',
  ),
  Lab(
    id: 'false',
    title: 'الكلمات الخادعة',
    emoji: '🪤',
    group: 'المفردات',
    color: const Color(0xFFE5484D),
    prompt: (v, c, l, w) => '''${_lvl(l)} List 10 English words or expressions that mislead Arab speakers (look/sound like Arabic words or are commonly mistranslated, e.g. "sympathetic", "actually", "eventually", "sensible").
In items: en = word + correct example, ar = the REAL meaning, note_ar = the common wrong meaning. Add 4 questions. $_schema''',
  ),
  Lab(
    id: 'idiom',
    title: 'تعبيرات بقصصها',
    emoji: '📜',
    group: 'المفردات',
    color: const Color(0xFF4FA3FF),
    inputs: const [LabInput('topic', 'موضوع (اختياري)', hint: 'المال، الوقت، العمل…', optional: true, english: false)],
    prompt: (v, c, l, w) => '''${_lvl(l)} Teach 6 common English idioms ${v['topic']?.isNotEmpty == true ? 'about ${v['topic']}' : ''}. For each, tell its origin story briefly (only well-documented origins; if unknown say so).
In items: en = idiom + example, ar = meaning, note_ar = origin story in Arabic. Add 3 questions. $_schema''',
  ),
  // ------------------------------------------------------------------ امتحانات
  Lab(
    id: 'toeic',
    title: 'أسئلة TOEIC',
    emoji: '💼',
    group: 'الامتحانات',
    color: const Color(0xFF3D7BFF),
    choices: const ['Incomplete sentences', 'Text completion', 'Reading'],
    choiceLabel: 'الجزء',
    prompt: (v, c, l, w) => '''Write a TOEIC-style practice set, part: "$c". ${c == 'Reading' ? 'Put a short business text (email/notice/ad) in text_en and 4 questions about it.' : '6 questions in a business context.'}
Each question has 4 options and an Arabic explanation. $_schema''',
  ),
  Lab(
    id: 'det',
    title: 'أسئلة Duolingo English Test',
    emoji: '🦉',
    group: 'الامتحانات',
    color: const Color(0xFF58CC02),
    choices: const ['Read and Select', 'Fill in the Blanks', 'Read and Complete'],
    choiceLabel: 'نوع السؤال',
    prompt: (v, c, l, w) => '''${_lvl(l)} Write a Duolingo-English-Test-style practice set of type "$c".
${c == 'Read and Select' ? 'Each question: "Is this a real English word?" with options ["Real word","Not a real word"].' : c == 'Fill in the Blanks' ? 'Each question: a sentence with a missing word and 4 options.' : 'Put a short paragraph in text_en with some words partly hidden like "be_ _ _ _" and ask questions to complete them.'}
6 questions with Arabic explanations. $_schema''',
  ),
  // ------------------------------------------------------------------ سريع
  Lab(
    id: 'micro',
    title: 'تمارين ومضة (دقيقتان)',
    emoji: '⚡',
    group: 'سريع',
    color: const Color(0xFFFF6A1A),
    prompt: (v, c, l, w) => '''${_lvl(l)} Make a 2-minute micro-drill for a learner who gets distracted easily: 5 very short, fun questions (one line each), mixing vocabulary${w.isEmpty ? '' : ' (use some of: ${w.take(6).join(', ')})'} and grammar.
Each explanation (why_ar) must be one short line. Add a motivating tip_ar. $_schema''',
  ),

  // ------------------------------------------------------------------ الاستماع (0.20)
  Lab(
    id: 'announce',
    title: 'إعلانات المطار والقطار',
    emoji: '📢',
    group: 'القراءة والاستماع',
    color: const Color(0xFF2E9BEA),
    listen: true,
    rate: 1.2,
    choices: const ['المطار', 'محطة القطار', 'المترو', 'مركز تسوّق'],
    choiceLabel: 'المكان',
    prompt: (v, c, l, w) => '''${_lvl(l)} Write 3 realistic public announcements at a ${{'المطار': 'airport', 'محطة القطار': 'train station', 'المترو': 'metro station', 'مركز تسوّق': 'shopping mall'}[c] ?? 'airport'}.
Each announcement 2–4 sentences with specific details: gate or platform numbers, times, flight/train numbers, delays, changes. Put them in text_en separated by new lines, each starting with "Announcer:".
Write 5 questions that test catching the exact details (numbers, times, places). In items list 5 key announcement phrases with Arabic meanings. $_schema''',
  ),
  Lab(
    id: 'voicemail',
    title: 'رسائل البريد الصوتي',
    emoji: '📞',
    group: 'القراءة والاستماع',
    color: const Color(0xFF22B07D),
    listen: true,
    prompt: (v, c, l, w) => '''${_lvl(l)} Write 3 short voicemail messages (from a doctor's office, a friend, a delivery company or a boss).
Each one includes a caller name (spell unusual names letter by letter), a phone number said digit by digit, and a clear request with a time.
Put them in text_en separated by new lines; start each with "Caller:". Write 6 questions: who called, the phone number, what they want, by when. $_schema''',
  ),
  Lab(
    id: 'gapdialog',
    title: 'الردّ الناقص في الحوار',
    emoji: '🧩',
    group: 'القراءة والاستماع',
    color: const Color(0xFF8F6BFF),
    listen: true,
    prompt: (v, c, l, w) => '''${_lvl(l)} Write a natural everyday dialogue of 8–10 lines between Sara and Tom, one line per row in text_en as "Sara: ..." / "Tom: ...".
Replace exactly 4 of Tom's lines with "Tom: (beep)". Write 4 questions, one per missing line, in order: "What is the best reply for gap 1?" with 4 options where only one fits the context and tone.
Explain in why_ar why it fits. $_schema''',
  ),
  Lab(
    id: 'connected',
    title: 'الكلام المتّصل (wanna, gonna)',
    emoji: '🔗',
    group: 'القراءة والاستماع',
    color: const Color(0xFFFF8A3D),
    prompt: (v, c, l, w) => '''${_lvl(l)} Teach connected speech as native speakers really say it.
In items give 10 reduced forms: en = "wanna = want to", ar = Arabic meaning, note_ar = how it sounds and when it is used (informal speech only, not in writing).
Include: wanna, gonna, gotta, lemme, gimme, kinda, dunno, didja, whatcha, shoulda.
In text_en write a casual dialogue (Sam: / Lina:) that uses them. Write 5 questions: "When you hear 'whatcha doing', the full form is…". $_schema''',
  ),
  Lab(
    id: 'numbers',
    title: 'الأرقام والتواريخ بسرعة',
    emoji: '🔢',
    group: 'القراءة والاستماع',
    color: const Color(0xFFE5484D),
    listen: true,
    rate: 1.15,
    prompt: (v, c, l, w) => '''${_lvl(l)} Write 8 short spoken sentences full of numbers: prices (\$14.50), phone numbers, years (1990 vs 19th), dates (the 13th of March), times (quarter to six), and tricky pairs (fifteen/fifty, thirteen/thirty).
Put them in text_en, one per line. Write 8 questions asking for the exact number in each sentence, with confusing options. In tip_ar explain how stress differs in 15 vs 50. $_schema''',
  ),
  Lab(
    id: 'lecture',
    title: 'محاضرة قصيرة وتدوين',
    emoji: '🎓',
    group: 'القراءة والاستماع',
    color: const Color(0xFF5B5BD6),
    listen: true,
    rate: 0.95,
    inputs: const [LabInput('topic', 'موضوع المحاضرة (اختياري)', hint: 'النوم، الفضاء، التسويق…', optional: true, english: false)],
    prompt: (v, c, l, w) => '''${_lvl(l)} Write a 3-minute university-style mini lecture (about 380 words) ${v['topic']?.isNotEmpty == true ? 'about ${v['topic']}' : 'on an interesting science or society topic'}.
Use signposting (First, Another key point, In contrast, To sum up). Put it in text_en as plain paragraphs starting with "Professor:".
Write 6 questions on main ideas and details that the learner must answer from their notes. In items list 6 signposting phrases with Arabic meanings.
In tip_ar give a note-taking tip (abbreviations, arrows). $_schema''',
  ),
  // ------------------------------------------------------------------ المحادثة (0.20)
  Lab(
    id: 'stress',
    title: 'الضغط يغيّر المعنى',
    emoji: '🔊',
    group: 'المحادثة والنطق',
    color: const Color(0xFFE0569B),
    prompt: (v, c, l, w) => '''${_lvl(l)} Teach sentence stress: the same sentence changes meaning depending on the stressed word.
Use the sentence "I didn't say she stole my money" and one more short sentence. In items: en = the sentence with the stressed word in CAPITALS, ar = the hidden meaning in Arabic, note_ar = when you would say it.
Write 5 questions: given a context in English, which stressed version fits? $_schema''',
  ),
];

/// للاستعمال من «رحلتي»: قالب الإخراج ووصف المستوى
String labSchema() => _schema;
String labLevel(String level) => _lvl(level);
