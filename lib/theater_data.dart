// =====================================================================
// 🎭 مسرح مدى: سكريبتات الحوارات والمسرحيات
// كل سطر: (الشخصية، الإنجليزية، العربية). الشخصية «_» = عنوان مشهد.
// =====================================================================

class ScriptLine {
  final String role, en, ar;
  const ScriptLine(this.role, this.en, [this.ar = '']);
  bool get isScene => role == '_';
  Map<String, dynamic> toJson() => {'r': role, 'en': en, 'ar': ar};
  static ScriptLine fromJson(Map m) => ScriptLine('${m['r'] ?? m['role'] ?? '_'}', '${m['en'] ?? ''}', '${m['ar'] ?? ''}');
}

class Script {
  final String id, title, titleAr, level, kind, emoji; // kind: dialogue | play | classic | mine
  final List<ScriptLine> lines;
  const Script(this.id, this.title, this.titleAr, this.level, this.kind, this.emoji, this.lines);

  List<String> get roles {
    final r = <String>[];
    for (final l in lines) {
      if (!l.isScene && !r.contains(l.role)) r.add(l.role);
    }
    return r;
  }

  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, 'title_ar': titleAr, 'level': level, 'kind': kind, 'emoji': emoji, 'lines': [for (final l in lines) l.toJson()]};

  static Script fromJson(Map m, {String kind = 'mine'}) => Script(
        '${m['id'] ?? DateTime.now().millisecondsSinceEpoch}',
        '${m['title'] ?? 'My play'}',
        '${m['title_ar'] ?? ''}',
        '${m['level'] ?? 'b1'}',
        '${m['kind'] ?? kind}',
        '${m['emoji'] ?? '🎭'}',
        [for (final l in (m['lines'] as List? ?? const [])) if (l is Map) ScriptLine.fromJson(l)],
      );
}

const kindAr = {'dialogue': 'حوارات اثنين', 'play': 'مسرحيات بفصول', 'classic': 'كلاسيكيات مبسّطة', 'mine': 'مسرحياتي'};

const builtInScripts = <Script>[
  // ------------------------------------------------------------------ حوارات A1
  Script('bakery', 'At the Bakery', 'في المخبز', 'a1', 'dialogue', '🥐', [
    ScriptLine('Baker', 'Good morning! What can I get you?', 'صباح الخير! ماذا أحضر لك؟'),
    ScriptLine('Customer', 'Good morning. Two croissants, please.', 'صباح النور. قطعتا كرواسون من فضلك.'),
    ScriptLine('Baker', 'Anything else?', 'هل تريد شيئًا آخر؟'),
    ScriptLine('Customer', 'Yes, a loaf of brown bread.', 'نعم، رغيف خبز أسمر.'),
    ScriptLine('Baker', 'Sliced or not sliced?', 'مقطّع أم غير مقطّع؟'),
    ScriptLine('Customer', 'Sliced, please. How much is that?', 'مقطّع من فضلك. كم الحساب؟'),
    ScriptLine('Baker', 'That is six dollars fifty.', 'ستة دولارات وخمسون سنتًا.'),
    ScriptLine('Customer', 'Here you are. Thank you!', 'تفضّل. شكرًا!'),
    ScriptLine('Baker', 'Thank you. Have a nice day!', 'شكرًا لك. يومًا سعيدًا!'),
  ]),
  Script('taxi', 'In the Taxi', 'في التاكسي', 'a1', 'dialogue', '🚕', [
    ScriptLine('Driver', 'Hello. Where to?', 'مرحبًا. إلى أين؟'),
    ScriptLine('Passenger', 'To the City Hotel, please.', 'إلى فندق المدينة من فضلك.'),
    ScriptLine('Driver', 'No problem. Is this your first time here?', 'لا مشكلة. هل هذه أول مرة لك هنا؟'),
    ScriptLine('Passenger', 'Yes, it is. The city is beautiful!', 'نعم. المدينة جميلة!'),
    ScriptLine('Driver', 'Thank you. The traffic is bad today.', 'شكرًا. الزحام شديد اليوم.'),
    ScriptLine('Passenger', 'How long will it take?', 'كم سيستغرق الطريق؟'),
    ScriptLine('Driver', 'About twenty minutes.', 'نحو عشرين دقيقة.'),
    ScriptLine('Passenger', 'OK. Can I pay by card?', 'حسنًا. هل أستطيع الدفع بالبطاقة؟'),
    ScriptLine('Driver', 'Yes, of course.', 'نعم بالطبع.'),
  ]),
  // ------------------------------------------------------------------ حوارات B1
  Script('trip', 'Planning the Trip', 'خلاف على خطة السفر', 'b1', 'dialogue', '🗺️', [
    ScriptLine('Maya', 'So, I was thinking we could spend the whole week at the beach.', 'كنت أفكر أن نقضي الأسبوع كله على الشاطئ.'),
    ScriptLine('Adam', 'The whole week? I would get bored after two days.', 'الأسبوع كله؟ سأملّ بعد يومين.'),
    ScriptLine('Maya', 'Bored? There is swimming, diving, and great seafood!', 'تملّ؟ هناك سباحة وغوص ومأكولات بحرية رائعة!'),
    ScriptLine('Adam', 'I know, but I really want to see the mountains too.', 'أعرف، لكنني أريد أن أرى الجبال أيضًا.'),
    ScriptLine('Maya', 'The mountains are six hours away by car.', 'الجبال على بعد ست ساعات بالسيارة.'),
    ScriptLine('Adam', 'What if we take the train and stay there for two nights?', 'ماذا لو أخذنا القطار وبقينا هناك ليلتين؟'),
    ScriptLine('Maya', 'Hmm. Five days at the beach and two in the mountains?', 'همم. خمسة أيام على الشاطئ ويومان في الجبال؟'),
    ScriptLine('Adam', 'Deal! And you choose the hotel.', 'اتفقنا! وأنتِ تختارين الفندق.'),
    ScriptLine('Maya', 'Now you are talking!', 'الآن تتكلّم بمنطق!'),
  ]),
  Script('late', 'Late Again', 'موظف متأخر', 'b1', 'dialogue', '⏰', [
    ScriptLine('Manager', 'Daniel, can I have a word with you?', 'دانيال، هل يمكنني أن أكلّمك قليلًا؟'),
    ScriptLine('Daniel', 'Sure. Is everything OK?', 'بالتأكيد. هل كل شيء على ما يرام؟'),
    ScriptLine('Manager', 'You have been late three times this week.', 'تأخّرت ثلاث مرات هذا الأسبوع.'),
    ScriptLine('Daniel', 'I am really sorry. My bus keeps breaking down.', 'أنا آسف جدًا. الحافلة تتعطّل باستمرار.'),
    ScriptLine('Manager', 'I understand, but the team needs you at nine.', 'أفهم، لكن الفريق يحتاجك في التاسعة.'),
    ScriptLine('Daniel', 'Could I start at nine thirty and stay until six?', 'هل يمكنني أن أبدأ التاسعة والنصف وأبقى حتى السادسة؟'),
    ScriptLine('Manager', 'That might work. Let us try it for a month.', 'قد ينجح هذا. لنجرّبه شهرًا.'),
    ScriptLine('Daniel', 'Thank you. I will not let you down.', 'شكرًا. لن أخذلك.'),
  ]),
  // ------------------------------------------------------------------ حوارات C1
  Script('salary', 'The Salary Negotiation', 'التفاوض على الراتب', 'c1', 'dialogue', '💼', [
    ScriptLine('Recruiter', 'We are delighted to offer you the position. The starting salary would be fifty thousand.', 'يسعدنا أن نعرض عليك الوظيفة. الراتب المبدئي خمسون ألفًا.'),
    ScriptLine('Lina', 'Thank you, I am genuinely excited about the role. However, I was expecting something closer to sixty.', 'شكرًا، أنا متحمّسة جدًا للدور. لكنني كنت أتوقع ما يقارب الستين.'),
    ScriptLine('Recruiter', 'I see. Could you walk me through how you arrived at that figure?', 'فهمت. هل توضّحين لي كيف وصلتِ إلى هذا الرقم؟'),
    ScriptLine('Lina', 'Given my five years of experience and the market rate for similar roles, sixty seems fair.', 'بالنظر إلى خبرتي خمس سنوات وأجور السوق لأدوار مشابهة، الستون رقم عادل.'),
    ScriptLine('Recruiter', 'Our budget is fairly tight, but we might be able to stretch to fifty-five.', 'ميزانيتنا محدودة، لكن ربما نصل إلى خمسة وخمسين.'),
    ScriptLine('Lina', 'Would you consider fifty-five plus an extra week of annual leave?', 'هل تقبلون خمسة وخمسين مع أسبوع إجازة سنوية إضافي؟'),
    ScriptLine('Recruiter', 'That sounds reasonable. Let me run it past the director.', 'يبدو هذا معقولًا. دعيني أعرضه على المدير.'),
    ScriptLine('Lina', 'I appreciate your flexibility. I look forward to hearing from you.', 'أقدّر مرونتكم. أنتظر ردّكم.'),
  ]),
  Script('science', 'A Scientific Debate', 'نقاش علمي', 'c1', 'dialogue', '🔬', [
    ScriptLine('Dr. Reed', 'The data clearly suggests that remote work boosts productivity.', 'البيانات تشير بوضوح إلى أن العمل عن بُعد يرفع الإنتاجية.'),
    ScriptLine('Dr. Khan', 'I would be cautious about that conclusion. Correlation is not causation.', 'سأتحفّظ على هذا الاستنتاج. الارتباط لا يعني السببية.'),
    ScriptLine('Dr. Reed', 'Fair point, but the sample covered over ten thousand employees.', 'ملاحظة وجيهة، لكن العيّنة شملت أكثر من عشرة آلاف موظف.'),
    ScriptLine('Dr. Khan', 'A large sample does not eliminate selection bias. Who chose to work remotely?', 'كِبر العيّنة لا يلغي تحيّز الاختيار. من اختار العمل عن بُعد؟'),
    ScriptLine('Dr. Reed', 'Admittedly, the participants volunteered. We should control for that.', 'أعترف أن المشاركين تطوّعوا. علينا ضبط هذا العامل.'),
    ScriptLine('Dr. Khan', 'A randomised trial would give us far more reliable evidence.', 'التجربة العشوائية ستعطينا دليلًا أوثق بكثير.'),
    ScriptLine('Dr. Reed', 'Agreed. Shall we propose one for next year?', 'متفق. هل نقترح واحدة للعام القادم؟'),
  ]),
  // ------------------------------------------------------------------ مسرحيات بفصول
  Script('suitcase', 'The Wrong Suitcase', 'الشنطة الغلط', 'b1', 'play', '🧳', [
    ScriptLine('_', 'Scene 1 — The airport baggage belt', 'المشهد الأول: سير الحقائب في المطار'),
    ScriptLine('Sara', 'Excuse me, I think you took my suitcase.', 'عفوًا، أظنك أخذت حقيبتي.'),
    ScriptLine('Tom', 'Really? It looks exactly like mine!', 'حقًا؟ إنها تشبه حقيبتي تمامًا!'),
    ScriptLine('Sara', 'Mine has a red ribbon on the handle.', 'حقيبتي عليها شريط أحمر في المقبض.'),
    ScriptLine('Tom', 'Oh no, you are right. I am so sorry!', 'يا إلهي، معك حق. أنا آسف جدًا!'),
    ScriptLine('_', 'Scene 2 — Ten minutes later, at the taxi stand', 'المشهد الثاني: بعد عشر دقائق عند موقف التاكسي'),
    ScriptLine('Tom', 'Excuse me again… I think you have MY suitcase now.', 'عفوًا مرة أخرى… أظن أن حقيبتي معك الآن.'),
    ScriptLine('Sara', 'That is impossible. This one has a red ribbon!', 'مستحيل. هذه عليها شريط أحمر!'),
    ScriptLine('Tom', 'So does mine. My mother ties a red ribbon on everything.', 'وحقيبتي كذلك. أمي تربط شريطًا أحمر على كل شيء.'),
    ScriptLine('Sara', 'Let us open it. If there are cat books inside, it is mine.', 'لنفتحها. إن كان فيها كتب عن القطط فهي لي.'),
    ScriptLine('Tom', 'Cat books? Mine is full of cat books too!', 'كتب عن القطط؟ حقيبتي مليئة بكتب القطط أيضًا!'),
    ScriptLine('_', 'Scene 3 — A café', 'المشهد الثالث: مقهى'),
    ScriptLine('Sara', 'Two red ribbons, two cat lovers… what are the chances?', 'شريطان أحمران، ومحبّان للقطط… ما احتمال ذلك؟'),
    ScriptLine('Tom', 'Maybe it is a sign. Would you like a coffee?', 'ربما هي علامة. هل تشربين قهوة؟'),
    ScriptLine('Sara', 'Only if you promise to check the luggage tag this time.', 'بشرط أن تعدني بأن تتحقّق من بطاقة الحقيبة هذه المرة.'),
  ]),
  Script('hotel', 'The Hotel Mystery', 'لغز الفندق', 'b2', 'play', '🕵️', [
    ScriptLine('_', 'Scene 1 — The hotel lobby, midnight', 'المشهد الأول: بهو الفندق منتصف الليل'),
    ScriptLine('Guest', 'Someone has stolen my grandmother\'s necklace from my room!', 'سرق أحدهم قلادة جدّتي من غرفتي!'),
    ScriptLine('Manager', 'Please calm down, madam. When did you last see it?', 'اهدئي من فضلك يا سيدتي. متى رأيتها آخر مرة؟'),
    ScriptLine('Guest', 'At dinner. I left it on the desk before I went to the pool.', 'وقت العشاء. تركتها على المكتب قبل أن أذهب إلى المسبح.'),
    ScriptLine('Detective', 'Good evening. Who else had a key to room 214?', 'مساء الخير. من غيرك كان معه مفتاح الغرفة ٢١٤؟'),
    ScriptLine('Manager', 'Only the cleaner and the receptionist on duty.', 'عاملة النظافة وموظف الاستقبال المناوب فقط.'),
    ScriptLine('_', 'Scene 2 — The investigation', 'المشهد الثاني: التحقيق'),
    ScriptLine('Detective', 'The cleaner says she finished at eight. The pool closed at nine.', 'عاملة النظافة تقول إنها أنهت عملها الثامنة، والمسبح أُغلق التاسعة.'),
    ScriptLine('Guest', 'Then it must have been the receptionist!', 'إذن لا بد أنه موظف الاستقبال!'),
    ScriptLine('Detective', 'Not so fast. Your towel is dry, madam. Did you really go swimming?', 'مهلًا. منشفتك جافة يا سيدتي. هل ذهبتِ فعلًا إلى المسبح؟'),
    ScriptLine('Guest', 'I… I sat by the pool. I did not swim.', 'أنا… جلست بجانب المسبح. لم أسبح.'),
    ScriptLine('_', 'Scene 3 — The truth', 'المشهد الثالث: الحقيقة'),
    ScriptLine('Detective', 'And yet the necklace was found in your coat pocket. The insurance is worth a fortune, isn\'t it?', 'ومع ذلك وُجدت القلادة في جيب معطفك. والتأمين عليها يساوي ثروة، أليس كذلك؟'),
    ScriptLine('Guest', 'I can explain everything!', 'أستطيع أن أشرح كل شيء!'),
    ScriptLine('Manager', 'I think you had better explain it to the police.', 'أظن أن الأفضل أن تشرحيه للشرطة.'),
  ]),
  Script('firstday', 'First Day at Work', 'أول يوم شغل', 'a2', 'play', '🏢', [
    ScriptLine('_', 'Scene 1 — Reception', 'المشهد الأول: الاستقبال'),
    ScriptLine('Omar', 'Hi, I am Omar. It is my first day.', 'مرحبًا، أنا عمر. هذا أول يوم لي.'),
    ScriptLine('Nora', 'Welcome, Omar! I am Nora. I will show you around.', 'أهلًا يا عمر! أنا نورة. سأريك المكان.'),
    ScriptLine('Omar', 'Thank you. I am a little nervous.', 'شكرًا. أنا متوتر قليلًا.'),
    ScriptLine('Nora', 'Don\'t worry. Everyone here is friendly.', 'لا تقلق. الجميع هنا لطفاء.'),
    ScriptLine('_', 'Scene 2 — The kitchen', 'المشهد الثاني: المطبخ'),
    ScriptLine('Nora', 'This is the kitchen. The coffee is free.', 'هذا المطبخ. القهوة مجانية.'),
    ScriptLine('Omar', 'Great! Where is my desk?', 'رائع! أين مكتبي؟'),
    ScriptLine('Nora', 'Next to the window, near the printer.', 'بجانب النافذة، قرب الطابعة.'),
    ScriptLine('_', 'Scene 3 — Five o\'clock', 'المشهد الثالث: الساعة الخامسة'),
    ScriptLine('Nora', 'So, how was your first day?', 'كيف كان يومك الأول؟'),
    ScriptLine('Omar', 'Busy but fun. I learned a lot.', 'مزدحم لكنه ممتع. تعلّمت الكثير.'),
    ScriptLine('Nora', 'See you tomorrow, then!', 'أراك غدًا إذن!'),
  ]),
  Script('neighbours', 'The New Neighbours', 'الجيران الجدد', 'a2', 'play', '🏡', [
    ScriptLine('_', 'Scene 1 — A knock on the door', 'المشهد الأول: طرق على الباب'),
    ScriptLine('Mrs. Hill', 'Hello! We just moved in next door. I am Mrs. Hill.', 'مرحبًا! انتقلنا للتو إلى البيت المجاور. أنا السيدة هِل.'),
    ScriptLine('Karim', 'Welcome to the street! I am Karim. Would you like to come in?', 'أهلًا بكم في الشارع! أنا كريم. هل تتفضّلين بالدخول؟'),
    ScriptLine('Mrs. Hill', 'Thank you, but I just wanted to bring you this cake.', 'شكرًا، أردت فقط أن أحضر لك هذه الكعكة.'),
    ScriptLine('_', 'Scene 2 — One week later, a loud noise', 'المشهد الثاني: بعد أسبوع، ضجيج عالٍ'),
    ScriptLine('Karim', 'Excuse me, Mrs. Hill. Is everything all right? I heard a lot of banging.', 'عفوًا يا سيدة هِل. هل كل شيء بخير؟ سمعت طرقًا كثيرًا.'),
    ScriptLine('Mrs. Hill', 'Oh, I am so sorry! My husband is building a bookshelf.', 'آسفة جدًا! زوجي يصنع مكتبة.'),
    ScriptLine('Karim', 'Do you need any help? I have a drill.', 'هل تحتاجان مساعدة؟ عندي مثقاب.'),
    ScriptLine('_', 'Scene 3 — The bookshelf is finished', 'المشهد الثالث: اكتملت المكتبة'),
    ScriptLine('Mrs. Hill', 'Karim, you saved us! Please, stay for dinner.', 'يا كريم، لقد أنقذتنا! ابقَ للعشاء من فضلك.'),
    ScriptLine('Karim', 'With pleasure. Good neighbours are worth more than gold.', 'بكل سرور. الجار الطيب أغلى من الذهب.'),
  ]),
  // ------------------------------------------------------------------ كلاسيكيات مبسّطة (أعمال ملكية عامة، بإنجليزية حديثة)
  Script('romeo', 'Romeo and Juliet: The Balcony', 'روميو وجولييت: مشهد الشرفة', 'b2', 'classic', '🌹', [
    ScriptLine('_', 'A garden at night. Juliet appears on her balcony. (Shakespeare, retold in modern English)', 'حديقة ليلًا، وجولييت تطلّ من شرفتها. (شكسبير بإنجليزية حديثة)'),
    ScriptLine('Romeo', 'Look, there she is. She is brighter than the sun.', 'انظر، ها هي. إنها أشد إشراقًا من الشمس.'),
    ScriptLine('Juliet', 'Oh Romeo, why do you have to be a Montague?', 'آه يا روميو، لماذا كان عليك أن تكون من آل مونتاغيو؟'),
    ScriptLine('Juliet', 'A name is just a name. A rose would smell as sweet with any other name.', 'الاسم مجرد اسم. الوردة ستبقى عطرة بأي اسم آخر.'),
    ScriptLine('Romeo', 'Then call me "love", and I will never be Romeo again.', 'إذن ناديني «حبيبي» ولن أكون روميو بعد اليوم.'),
    ScriptLine('Juliet', 'Who is there? How did you get over the wall?', 'من هناك؟ كيف عبرت السور؟'),
    ScriptLine('Romeo', 'Love gave me wings. Walls cannot stop love.', 'الحب منحني أجنحة. والأسوار لا توقف الحب.'),
    ScriptLine('Juliet', 'If my family sees you, they will kill you!', 'إن رآك أهلي فسيقتلونك!'),
    ScriptLine('Romeo', 'I am more afraid of your eyes than of their swords.', 'أخاف من عينيك أكثر من سيوفهم.'),
    ScriptLine('Juliet', 'Good night, good night! Parting is such sweet sorrow.', 'تصبح على خير! الفراق حزن عذب.'),
  ]),
  Script('holmes', 'Sherlock Holmes Meets Watson', 'شيرلوك هولمز يلتقي واطسن', 'b2', 'classic', '🔎', [
    ScriptLine('_', 'A laboratory in London. (Arthur Conan Doyle, retold)', 'مختبر في لندن. (آرثر كونان دويل، بتصرّف)'),
    ScriptLine('Stamford', 'Holmes, this is Dr. Watson. He is looking for a place to live.', 'هولمز، هذا الدكتور واطسن. يبحث عن مكان يسكنه.'),
    ScriptLine('Holmes', 'How do you do? You have been in Afghanistan, I see.', 'تشرّفت. أرى أنك كنت في أفغانستان.'),
    ScriptLine('Watson', 'How on earth did you know that?', 'كيف عرفت ذلك بحق السماء؟'),
    ScriptLine('Holmes', 'Your face is tanned, but your wrists are pale. You hold your arm stiffly — an injury. A doctor with a military air.', 'وجهك أسمر لكن معصميك فاتحان، وذراعك متيبّسة؛ إصابة. طبيب بهيئة عسكرية.'),
    ScriptLine('Watson', 'Remarkable! It sounds simple when you explain it.', 'مدهش! يبدو الأمر بسيطًا حين تشرحه.'),
    ScriptLine('Holmes', 'It is simple. You see, but you do not observe.', 'إنه بسيط. أنت ترى لكنك لا تلاحظ.'),
    ScriptLine('Watson', 'Well, I hear you need someone to share your rooms in Baker Street.', 'سمعت أنك تحتاج شريكًا في مسكنك في شارع بيكر.'),
    ScriptLine('Holmes', 'I play the violin and I am sometimes silent for days. Do you mind?', 'أعزف الكمان وأصمت أحيانًا أيامًا. هل يزعجك ذلك؟'),
    ScriptLine('Watson', 'Not at all. I think we will get along very well.', 'إطلاقًا. أظننا سنتفاهم جيدًا.'),
  ]),
  Script('carol', 'A Christmas Carol: Scrooge', 'ترنيمة عيد الميلاد: سكروج', 'b1', 'classic', '🕯️', [
    ScriptLine('_', 'A cold office. Christmas Eve. (Charles Dickens, retold)', 'مكتب بارد ليلة عيد الميلاد. (تشارلز ديكنز، بتصرّف)'),
    ScriptLine('Fred', 'Merry Christmas, Uncle! Come and have dinner with us tomorrow.', 'عيدًا سعيدًا يا عمي! تعالَ وتناول العشاء معنا غدًا.'),
    ScriptLine('Scrooge', 'Christmas? Nonsense! It is a waste of time and money.', 'عيد الميلاد؟ هراء! إنه مضيعة للوقت والمال.'),
    ScriptLine('Fred', 'But it is a time to be kind and to help others.', 'لكنه وقت للّطف ومساعدة الآخرين.'),
    ScriptLine('Scrooge', 'Help others? Let them help themselves. Good afternoon!', 'أساعد الآخرين؟ ليساعدوا أنفسهم. طاب يومك!'),
    ScriptLine('Bob', 'Mr. Scrooge, may I have tomorrow off? It is Christmas.', 'سيد سكروج، هل لي أن آخذ إجازة غدًا؟ إنه العيد.'),
    ScriptLine('Scrooge', 'Fine. But come in early the day after!', 'حسنًا. لكن تعالَ مبكرًا في اليوم التالي!'),
    ScriptLine('_', 'That night, a ghost appears.', 'في تلك الليلة يظهر شبح.'),
    ScriptLine('Ghost', 'Ebenezer! Change your ways, or you will end up lonely like me.', 'إبنيزر! غيّر طباعك، وإلا انتهيت وحيدًا مثلي.'),
    ScriptLine('Scrooge', 'Please, spirit, tell me there is still time!', 'أرجوك أيها الروح، قل لي إن الوقت لم يفت!'),
  ]),
];

/// جمل لتمرين «التمثيل بالمشاعر»
const emotionLines = [
  'I can\'t believe you did that.',
  'We are going to the beach tomorrow.',
  'The door is open.',
  'You\'re late again.',
  'I got the job.',
  'Where have you been?',
  'It\'s raining again.',
  'Look what I found.',
];

/// المشاعر: (الاسم، الرمز، الإنجليزية، النبرة، السرعة، نصيحة)
const emotions = [
  ('غاضب', '😠', 'angry', 0.95, 1.2, 'صوت أقوى، كلمات مضغوطة، ووقفة قصيرة قبل الكلمة المهمة.'),
  ('فرحان', '😄', 'happy', 1.3, 1.1, 'نبرة أعلى، وابتسم وأنت تتكلم؛ الابتسامة تُسمع!'),
  ('خائف', '😨', 'scared', 1.4, 1.25, 'أسرع قليلًا، بصوت منخفض ومتقطّع.'),
  ('حزين', '😢', 'sad', 0.8, 0.8, 'أبطأ وأخفض، مع وقفات أطول.'),
  ('مندهش', '😲', 'surprised', 1.5, 1.0, 'ارفع النبرة في آخر الجملة.'),
  ('ملول', '😑', 'bored', 0.85, 0.75, 'نبرة مسطّحة بلا ارتفاع، ونهاية ممدودة.'),
];

/// مواقف الارتجال
const improvScenes = [
  'You are a customer and Suhail is a shop assistant. You want to return a jacket without a receipt.',
  'You and Suhail are stuck in a lift between floors.',
  'Suhail is a tourist who is lost and asks you for directions to the museum.',
  'You are a detective and Suhail is a suspect with a strange alibi.',
  'Suhail is your old friend you have not seen for ten years. You meet at the airport.',
  'You are a chef and Suhail is a very picky restaurant critic.',
  'You are a radio host and Suhail calls in with a funny problem.',
  'Suhail is an alien who just landed and wants to understand coffee.',
];
