// =====================================================================
// 📖 نصوص القراءة المتدرّجة والقصص التفاعلية المضمّنة (تعمل دون إنترنت)
// كل النصوص مكتوبة خصيصًا لتطبيق «مدى».
// =====================================================================

Map<String, dynamic> _q(String q, List<String> o, int a, List<String> why) => {'q': q, 'options': o, 'answer': a, 'why': why};

final builtInReadings = <Map<String, dynamic>>[
  {
    'id': 'r_a1_market',
    'level': 'a1',
    'genre': 'story',
    'title': 'At the Market',
    'title_ar': 'في السوق',
    'text': 'Sara goes to the market every Friday. She takes a big bag and a small list.\n\n'
        'Today she wants tomatoes, bread and eggs. The tomatoes are red and cheap. The bread is hot. '
        'The man at the egg shop is happy. He says, "Good morning, Sara!"\n\n'
        'Sara pays and walks home. Her bag is heavy, but she is happy too.',
    'glossary': [
      {'en': 'market', 'ar': 'سوق'},
      {'en': 'list', 'ar': 'قائمة'},
      {'en': 'cheap', 'ar': 'رخيص'},
      {'en': 'pays', 'ar': 'تدفع'},
      {'en': 'heavy', 'ar': 'ثقيل'},
    ],
    'items': [
      _q('When does Sara go to the market?', ['Every Monday', 'Every Friday', 'Every day', 'Never'], 1,
          ['لم يُذكر الاثنين.', 'صحيح: «every Friday».', 'النص يحدّد يومًا واحدًا.', 'هي تذهب كل أسبوع.']),
      _q('The bread is ____.', ['cold', 'red', 'hot', 'heavy'], 2,
          ['البارد ليس في النص.', 'الأحمر وصف الطماطم.', 'صحيح: «The bread is hot».', 'الثقيل وصف الحقيبة.']),
      _q('How does Sara feel at the end?', ['Sad', 'Tired', 'Angry', 'Happy'], 3,
          ['لا يوجد ما يدل على الحزن.', 'الحقيبة ثقيلة لكن النص لم يقل إنها متعبة.', 'لا غضب في النص.', 'صحيح: «she is happy too».']),
    ],
  },
  {
    'id': 'r_a2_library',
    'level': 'a2',
    'genre': 'news',
    'title': 'A New Library Opens by the River',
    'title_ar': 'مكتبة جديدة على ضفة النهر',
    'text': 'A new public library opened last Saturday next to the river. More than five hundred people visited it on the first day.\n\n'
        'The library has three floors. The first floor is for children, with games and picture books. '
        'The second floor has computers and quiet rooms for students. On the top floor, there is a small café with a view of the water.\n\n'
        '"We wanted a place for everyone," said the manager, Omar Haddad. The library is free and it is open every day from nine in the morning until eight in the evening.',
    'glossary': [
      {'en': 'public', 'ar': 'عامّ'},
      {'en': 'floor', 'ar': 'طابق'},
      {'en': 'quiet', 'ar': 'هادئ'},
      {'en': 'view', 'ar': 'إطلالة'},
      {'en': 'free', 'ar': 'مجّاني'},
    ],
    'items': [
      _q('Where is the new library?', ['In a school', 'Next to the river', 'In a café', 'Near the airport'], 1,
          ['لم يُذكر مدرسة.', 'صحيح: «next to the river».', 'المقهى داخل المكتبة.', 'لم يُذكر المطار.']),
      _q('What can students find on the second floor?', ['Games', 'A café', 'Computers and quiet rooms', 'Picture books'], 2,
          ['الألعاب في الطابق الأول.', 'المقهى في الطابق الأعلى.', 'صحيح.', 'كتب الصور للأطفال في الطابق الأول.']),
      _q('The word "free" here means:', ['not busy', 'you do not pay', 'open all night', 'very big'], 1,
          ['هذا معنى آخر للكلمة لا يناسب السياق.', 'صحيح: الدخول بلا مقابل.', 'المكتبة تغلق الثامنة مساءً.', 'لا علاقة له بالحجم.']),
    ],
  },
  {
    'id': 'r_b1_phones',
    'level': 'b1',
    'genre': 'article',
    'title': 'Should We Put Our Phones Away at Dinner?',
    'title_ar': 'هل نترك هواتفنا أثناء العشاء؟',
    'text': 'In many homes, dinner used to be the one time when the whole family talked about their day. Today, it is common to see everyone at the table looking at a screen.\n\n'
        'Some people say this is not a problem. Phones help us share photos, check the news and stay in touch with friends who live far away. '
        'However, researchers have found that even a phone lying on the table can make conversations shorter and less personal.\n\n'
        'I believe a simple rule can help: one meal a day without phones. It does not need to be strict. '
        'If we try it for a week, we may discover that our families have more interesting stories than our screens.',
    'glossary': [
      {'en': 'used to be', 'ar': 'كان في الماضي'},
      {'en': 'stay in touch', 'ar': 'يبقى على تواصل'},
      {'en': 'however', 'ar': 'ومع ذلك'},
      {'en': 'researchers', 'ar': 'باحثون'},
      {'en': 'strict', 'ar': 'صارم'},
      {'en': 'discover', 'ar': 'يكتشف'},
    ],
    'items': [
      _q('What is the writer\'s main suggestion?', ['Never use phones', 'Have one meal a day without phones', 'Buy smaller phones', 'Eat alone'], 1,
          ['الكاتب لا يطلب منعًا كاملًا.', 'صحيح: «one meal a day without phones».', 'لم يُذكر حجم الهاتف.', 'عكس فكرة النص.']),
      _q('According to researchers, a phone on the table can ____.', ['make food cold', 'make conversations shorter', 'help families talk more', 'break easily'], 1,
          ['لا علاقة له بالطعام.', 'صحيح.', 'العكس هو ما وجده الباحثون.', 'لم يُذكر.']),
      _q('Which word is closest to "strict" in the text?', ['very hard to follow', 'expensive', 'funny', 'short'], 0,
          ['صحيح: القاعدة الصارمة صعبة الالتزام.', 'لا علاقة بالسعر.', 'لا علاقة بالمزاح.', 'لا علاقة بالطول.']),
    ],
  },
  {
    'id': 'r_b2_cities',
    'level': 'b2',
    'genre': 'article',
    'title': 'Why Some Cities Are Paying People to Move There',
    'title_ar': 'لماذا تدفع بعض المدن للناس كي ينتقلوا إليها؟',
    'text': 'Across the world, a number of small towns are facing the same problem: young people leave for big cities, and the population slowly gets older and smaller. '
        'Schools close, shops lose customers, and the towns struggle to keep basic services running.\n\n'
        'To reverse this trend, some local governments have started offering money, cheap houses or free land to newcomers. '
        'Remote workers are a particular target, since they can keep their jobs while enjoying a quieter and cheaper life.\n\n'
        'Critics argue that money alone rarely makes people stay. Without good internet, healthcare and a sense of community, many newcomers leave within a few years. '
        'The most successful programmes, it seems, are those that combine financial support with real investment in the quality of everyday life.',
    'glossary': [
      {'en': 'population', 'ar': 'عدد السكان'},
      {'en': 'struggle to', 'ar': 'يكافح من أجل'},
      {'en': 'reverse this trend', 'ar': 'يعكس هذا الاتجاه'},
      {'en': 'newcomers', 'ar': 'القادمون الجدد'},
      {'en': 'remote workers', 'ar': 'العاملون عن بُعد'},
      {'en': 'critics argue', 'ar': 'يرى المنتقدون'},
    ],
    'items': [
      _q('Why are small towns getting smaller?', ['Houses are too expensive', 'Young people move to big cities', 'There are too many shops', 'The weather is bad'], 1,
          ['النص يقول إن البيوت رخيصة كحافز.', 'صحيح: الشباب يرحلون إلى المدن الكبيرة.', 'المتاجر تخسر زبائنها، لا تكثر.', 'لم يُذكر الطقس.']),
      _q('Why are remote workers a "particular target"?', ['They are rich', 'They can keep their jobs anywhere', 'They like big cities', 'They have children'], 1,
          ['لم يُذكر ثراؤهم.', 'صحيح: يحتفظون بوظائفهم أينما عاشوا.', 'العكس.', 'لم يُذكر.']),
      _q('What do the critics believe?', ['Money is enough', 'Towns should close', 'Money alone rarely works', 'Newcomers never leave'], 2,
          ['هذا عكس رأي المنتقدين.', 'لم يقترح أحد ذلك.', 'صحيح: «money alone rarely makes people stay».', 'النص يقول إن كثيرين يرحلون.']),
    ],
  },
  {
    'id': 'r_c1_sleep',
    'level': 'c1',
    'genre': 'academic',
    'locked': 'reading_academic',
    'title': 'Sleep and Memory: A Brief Review',
    'title_ar': 'النوم والذاكرة: مراجعة موجزة',
    'text': 'It is widely accepted that sleep plays a central role in the consolidation of memory. '
        'Early studies suggested that sleep merely protected new memories from interference; more recent evidence, however, indicates that the sleeping brain actively reorganises information.\n\n'
        'During slow-wave sleep, patterns of neural activity recorded while learning appear to be "replayed", which is thought to strengthen the connections that support long-term storage. '
        'Rapid eye movement (REM) sleep, by contrast, has been associated with the integration of new information into existing knowledge, a process that may underlie creative problem-solving.\n\n'
        'Nevertheless, several questions remain open. The extent to which these findings apply outside the laboratory is unclear, and the effects of short naps are still debated. '
        'What the evidence does suggest is that sacrificing sleep in order to study longer may, paradoxically, reduce how much is actually remembered.',
    'glossary': [
      {'en': 'consolidation', 'ar': 'تثبيت (الذاكرة)'},
      {'en': 'interference', 'ar': 'تداخل'},
      {'en': 'by contrast', 'ar': 'في المقابل'},
      {'en': 'underlie', 'ar': 'يكمن وراء'},
      {'en': 'nevertheless', 'ar': 'ومع ذلك'},
      {'en': 'paradoxically', 'ar': 'على نحو مفارق'},
    ],
    'items': [
      _q('What do recent studies add to the early view?', ['Sleep has no effect on memory', 'The brain actively reorganises information during sleep', 'Only naps matter', 'REM sleep erases memories'], 1,
          ['النص يؤكد العكس.', 'صحيح: «actively reorganises information».', 'تأثير القيلولة ما زال موضع نقاش.', 'لم يُذكر المحو.']),
      _q('REM sleep is linked to ____.', ['replaying activity', 'integrating new information with existing knowledge', 'forgetting', 'physical growth'], 1,
          ['هذا مرتبط بالنوم العميق.', 'صحيح.', 'لم يُذكر.', 'لم يُذكر.']),
      _q('The writer\'s tone in the last paragraph is best described as ____.', ['certain and final', 'cautious', 'angry', 'humorous'], 1,
          ['الكاتب يذكر أسئلة مفتوحة.', 'صحيح: «remain open», «unclear», «may».', 'لا غضب.', 'لا مزاح.']),
    ],
  },
  {
    'id': 'r_c2_language',
    'level': 'c2',
    'genre': 'academic',
    'locked': 'reading_academic',
    'title': 'Does Language Shape Thought?',
    'title_ar': 'هل تشكّل اللغة تفكيرنا؟',
    'text': 'The proposition that the language one speaks shapes the way one thinks has had a turbulent intellectual history. '
        'In its strongest form, often labelled linguistic determinism, the claim holds that thought is confined by the categories one\'s language provides; this version has largely been abandoned.\n\n'
        'A weaker formulation, linguistic relativity, has fared considerably better. Experimental work on colour perception, spatial orientation and the grammatical marking of time suggests that habitual linguistic distinctions can subtly bias attention and memory, '
        'even if they do not render alternative thoughts impossible.\n\n'
        'Sceptics counter that many such effects are small, task-dependent and difficult to disentangle from culture. '
        'Perhaps the most defensible position is that language functions less as a prison than as a set of well-worn paths: we can step off them, but we seldom do so without effort.',
    'glossary': [
      {'en': 'proposition', 'ar': 'فرضية'},
      {'en': 'turbulent', 'ar': 'مضطرب'},
      {'en': 'confined by', 'ar': 'محصور في'},
      {'en': 'fared better', 'ar': 'كان حظّه أفضل'},
      {'en': 'disentangle', 'ar': 'يفصل بين'},
      {'en': 'defensible', 'ar': 'يمكن الدفاع عنه'},
    ],
    'items': [
      _q('Which view has "largely been abandoned"?', ['Linguistic relativity', 'Linguistic determinism', 'The prison metaphor', 'Cultural theory'], 1,
          ['هذه النسخة الأضعف «fared better».', 'صحيح.', 'الاستعارة يستخدمها الكاتب لرأيه.', 'لم تُطرح كنظرية متروكة.']),
      _q('What do sceptics argue?', ['The effects are huge', 'The effects are small and hard to separate from culture', 'Language is a prison', 'Colour has no name'], 1,
          ['العكس.', 'صحيح.', 'الكاتب ينفي ذلك.', 'لم يُذكر.']),
      _q('The "well-worn paths" metaphor suggests that language ____.', ['makes some thoughts impossible', 'guides thinking but does not imprison it', 'has no effect', 'changes every day'], 1,
          ['الكاتب يرفض فكرة السجن.', 'صحيح: يمكن الخروج عن الطريق بجهد.', 'الطرق المطروقة تؤثر فعلًا.', 'لم يُذكر.']),
    ],
  },
];

// ------------------------------------------------------------ قصص بنهايات تفاعلية
final builtInBranches = <Map<String, dynamic>>[
  {
    'id': 'b_wallet',
    'title': 'The Lost Wallet',
    'title_ar': 'المحفظة الضائعة',
    'start': 'Karim was late for work. As he ran to the bus stop, he saw a brown wallet on the ground. '
        'He picked it up. Inside, there was a lot of money, a bank card and a small photo of a girl with her grandmother. '
        'There was also a business card with a phone number.\n\n'
        'The bus was coming. If Karim missed it, his manager would be angry again. He looked at the wallet, then at the bus, then at the wallet again.',
    'question_ar': 'ماذا يفعل كريم؟',
    'choices': [
      {
        'label': 'Call the number on the card',
        'label_ar': 'يتصل بالرقم المكتوب على البطاقة',
        'ending': 'Karim let the bus go and called the number. An old woman answered, almost crying. The wallet belonged to her, and the photo was of her granddaughter. '
            'Twenty minutes later she arrived in a taxi and hugged him. When Karim finally got to work, he told his manager the story. To his surprise, the manager smiled and said, "Next time, call me too. I\'ll tell the team."',
        'moral_ar': 'الأمانة قد تكلّف وقتًا، لكنها تكسب ثقة الناس.',
      },
      {
        'label': 'Take it to the police later',
        'label_ar': 'يأخذها إلى الشرطة لاحقًا',
        'ending': 'Karim jumped on the bus with the wallet in his pocket. All day he felt it there, heavy like a stone. After work, he went to the police station and handed it in. '
            'The officer thanked him and wrote down his name. A week later, Karim received a letter with a drawing from a little girl: a man running with a wallet, and the words "Thank you".',
        'moral_ar': 'لا يهمّ متى تفعل الصواب، المهمّ أن تفعله.',
      },
      {
        'label': 'Leave it where it was',
        'label_ar': 'يتركها مكانها',
        'ending': 'Karim put the wallet back on the ground and caught the bus. He arrived on time, but he could not stop thinking about the photo of the girl and her grandmother. '
            'At lunch he went back to the bus stop. The wallet was gone. He never knew who had taken it, and he promised himself that next time he would not hesitate.',
        'moral_ar': 'التردّد قد يضيّع فرصة لفعل الخير.',
      },
    ],
    'items': [
      _q('Why was Karim running?', ['He was late for work', 'He lost his wallet', 'He saw his friend', 'It was raining'], 0,
          ['صحيح.', 'هو وجد محفظة، ولم يفقدها.', 'لم يُذكر صديق.', 'لم يُذكر المطر.']),
      _q('What was NOT in the wallet?', ['Money', 'A photo', 'A key', 'A business card'], 2,
          ['المال كان فيها.', 'الصورة كانت فيها.', 'صحيح: لم يُذكر مفتاح.', 'البطاقة كانت فيها.']),
    ],
  },
  {
    'id': 'b_oasis',
    'locked': 'story_oasis',
    'title': 'The Secret of the Oasis',
    'title_ar': 'سرّ الواحة',
    'start': 'After three days in the desert, Lina\'s team reached a tiny oasis that was not on any map. There was a well, a few palm trees and an old stone door half covered by sand. '
        'Their guide, Saleh, said the local stories warned travellers never to open it.\n\n'
        'The water in their bottles was almost finished. The well was deep, the rope was short, and the sun was going down. Behind the door, Lina could hear something like running water.',
    'question_ar': 'ماذا تقرّر لينا؟',
    'choices': [
      {
        'label': 'Open the stone door',
        'label_ar': 'تفتح الباب الحجري',
        'ending': 'Lina and Saleh pushed the door together. Behind it, stairs led down to an underground stream, cold and clear. On the walls were ancient drawings of travellers sharing water. '
            'Saleh laughed: the warning had been a way to protect the spring from careless people. They filled their bottles and promised to keep the secret.',
        'moral_ar': 'بعض التحذيرات تحمي شيئًا ثمينًا، والفضول المسؤول يكشف الحقيقة.',
      },
      {
        'label': 'Make the rope longer',
        'label_ar': 'تطيل الحبل',
        'ending': 'Lina tied their scarves and belts to the rope. It took an hour, but finally the bucket touched the water. Everyone drank, tired and proud. '
            'In the morning they noticed the door had moved slightly in the wind, and sand was falling inside. They decided some doors are better left for another day.',
        'moral_ar': 'العمل الجماعي والإبداع يحلّان مشكلات تبدو مستحيلة.',
      },
      {
        'label': 'Leave and find another oasis',
        'label_ar': 'ترحل بحثًا عن واحة أخرى',
        'ending': 'Lina chose to be careful. The team walked through the cool night using the stars. At sunrise they reached a village where people welcomed them with tea and dates. '
            'When Lina described the stone door, an old man smiled and said, "So you found it. Not many people do."',
        'moral_ar': 'الحذر خيار حكيم أحيانًا، والطريق نفسه مغامرة.',
      },
    ],
    'items': [
      _q('Why was the team worried?', ['They were lost in a city', 'Their water was almost finished', 'They had no guide', 'It was raining'], 1,
          ['هم في الصحراء.', 'صحيح.', 'صالح كان دليلهم.', 'لم يُذكر المطر.']),
      _q('What did Lina hear behind the door?', ['Music', 'Voices', 'Something like running water', 'Animals'], 2,
          ['لم يُذكر.', 'لم يُذكر.', 'صحيح.', 'لم يُذكر.']),
    ],
  },
  {
    'id': 'b_robot',
    'locked': 'story_robot',
    'title': 'The Robot Who Wanted a Holiday',
    'title_ar': 'الروبوت الذي أراد إجازة',
    'start': 'Unit 7 had cleaned the same office building every night for five years. One evening, a worker left a travel magazine on her desk, open at a photo of a blue sea. '
        'Unit 7 looked at it for eleven minutes, which was a very long time for a robot.\n\n'
        'At midnight, its program reminded it to clean the fourth floor. But the door to the street was open, and the sea was only forty kilometres away.',
    'question_ar': 'ماذا يفعل الروبوت؟',
    'choices': [
      {
        'label': 'Go to the sea',
        'label_ar': 'يذهب إلى البحر',
        'ending': 'Unit 7 rolled out into the night. It reached the beach at sunrise, just as the sky turned pink. It did not swim, of course, but it recorded the sound of the waves. '
            'When it came back, the office was a mess, but the workers found a new file on the main computer: "Waves.mp3 — for everyone who needs a holiday."',
        'moral_ar': 'التجربة الجديدة تستحق المخاطرة أحيانًا، خاصة إذا شاركتها مع الآخرين.',
      },
      {
        'label': 'Ask for a holiday',
        'label_ar': 'يطلب إجازة',
        'ending': 'Unit 7 cleaned the fourth floor and then wrote a polite email to the manager: "Request: one day off. Reason: the sea." '
            'The manager was so surprised that she said yes. The next Saturday, the whole team took Unit 7 to the beach on a small truck, and everyone agreed it was the best day of the year.',
        'moral_ar': 'الطلب المهذّب بالطريقة الصحيحة يفتح أبوابًا غير متوقعة.',
      },
      {
        'label': 'Stay and keep working',
        'label_ar': 'يبقى ويواصل عمله',
        'ending': 'Unit 7 cleaned the fourth floor as usual. But before sunrise, it carefully cut out the photo of the sea and put it on the wall of its charging station. '
            'Every night after work, it looked at it for eleven minutes. Sometimes a dream is enough to make a routine feel lighter.',
        'moral_ar': 'الحلم الصغير يمنح الروتين معنى.',
      },
    ],
    'items': [
      _q('What did Unit 7 see in the magazine?', ['A mountain', 'A blue sea', 'A city', 'Another robot'], 1,
          ['لم يُذكر.', 'صحيح.', 'لم يُذكر.', 'لم يُذكر.']),
      _q('"Eleven minutes" was a long time because ____.', ['robots usually act very fast', 'the magazine was long', 'it was broken', 'the light was off'], 0,
          ['صحيح: بالنسبة لروبوت تعدّ مدة طويلة.', 'لم يُذكر.', 'لم يُذكر.', 'لم يُذكر.']),
    ],
  },
];
