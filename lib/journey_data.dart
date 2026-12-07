// =====================================================================
// 🧭 منهج «رحلتي»: سبعة مستويات × ثماني وحدات، ولكل وحدة موضوع وقاعدة
// (الموضوع بالإنجليزية، بالعربية، القاعدة بالإنجليزية، بالعربية)
// =====================================================================

class JUnit {
  final String topicEn, topicAr, grammarEn, grammarAr;
  const JUnit(this.topicEn, this.topicAr, this.grammarEn, this.grammarAr);
}

/// ماذا ستستطيع أن تفعل في نهاية كل مستوى
const levelGoalAr = {
  'pa1': 'تعرف الحروف وأصواتها وتقول كلمات وجملًا قصيرة جدًا عن نفسك.',
  'a1': 'تعرّف بنفسك، وتسأل وتجيب عن أشياء يومية بسيطة.',
  'a2': 'تتعامل مع مواقف السفر والتسوّق والعمل البسيطة، وتحكي ما حدث.',
  'b1': 'تعبّر عن رأيك وخططك، وتفهم النقاط الرئيسية في الكلام الواضح.',
  'b2': 'تناقش بطلاقة في العمل والدراسة، وتكتب نصوصًا واضحة ومفصّلة.',
  'c1': 'تستعمل اللغة بمرونة وفعالية في المواقف المهنية والأكاديمية.',
  'c2': 'تفهم كل شيء تقريبًا وتعبّر بدقة ورقيّ كالمتحدثين الأصليين.',
};

const journeyUnits = <String, List<JUnit>>{
  'pa1': [
    JUnit('The alphabet and sounds', 'الحروف والأصوات', 'Letters A–Z', 'الحروف من A إلى Z'),
    JUnit('Hello and goodbye', 'التحية والوداع', 'Hello / Hi / Goodbye', 'عبارات التحية'),
    JUnit('My name', 'اسمي', 'My name is… / I am…', 'تعريف النفس'),
    JUnit('Numbers 1–20', 'الأرقام من ١ إلى ٢٠', 'How many…?', 'السؤال عن العدد'),
    JUnit('Colours', 'الألوان', 'It is red.', 'وصف اللون بـ It is'),
    JUnit('My family', 'عائلتي', 'This is my…', 'الإشارة بـ This is'),
    JUnit('Things in the classroom', 'أدوات الفصل', 'a / an', 'أداتا النكرة a و an'),
    JUnit('Food I like', 'طعام أحبه', 'I like…', 'التعبير عن الحب بـ I like'),
  ],
  'a1': [
    JUnit('Introducing yourself', 'التعريف بنفسك', 'The verb "to be"', 'فعل الكينونة am / is / are'),
    JUnit('Countries and nationalities', 'البلدان والجنسيات', 'Where are you from?', 'السؤال عن البلد'),
    JUnit('Daily routine', 'روتينك اليومي', 'Present simple', 'المضارع البسيط'),
    JUnit('Telling the time', 'معرفة الوقت', 'Prepositions of time: at / on / in', 'حروف الجر الزمنية'),
    JUnit('My home', 'بيتي', 'There is / There are', 'يوجد ويوجد (جمع)'),
    JUnit('Shopping and prices', 'التسوّق والأسعار', 'How much…? / Countable and uncountable', 'السؤال عن السعر والمعدود وغير المعدود'),
    JUnit('Free time and hobbies', 'وقت الفراغ والهوايات', 'Can / can\'t for ability', 'القدرة بـ can'),
    JUnit('The weather', 'الطقس', 'Present continuous (now)', 'المضارع المستمر'),
  ],
  'a2': [
    JUnit('Last weekend', 'عطلة الأسبوع الماضي', 'Past simple (regular and irregular)', 'الماضي البسيط'),
    JUnit('Travel and transport', 'السفر والمواصلات', 'Going to for plans', 'التعبير عن الخطط بـ going to'),
    JUnit('At the restaurant', 'في المطعم', 'Would like / some and any', 'الطلب المهذّب وsome وany'),
    JUnit('Health and the body', 'الصحة والجسم', 'Should / shouldn\'t for advice', 'النصيحة بـ should'),
    JUnit('Jobs and work', 'الوظائف والعمل', 'Present simple vs present continuous', 'المقارنة بين المضارعين'),
    JUnit('Comparing places', 'المقارنة بين الأماكن', 'Comparatives and superlatives', 'صيغ المقارنة والتفضيل'),
    JUnit('Asking for directions', 'السؤال عن الطريق', 'Imperatives and prepositions of place', 'الأمر وحروف الجر المكانية'),
    JUnit('Experiences', 'التجارب', 'Present perfect with ever / never', 'المضارع التام للتجارب'),
  ],
  'b1': [
    JUnit('Life stories', 'قصص الحياة', 'Past continuous vs past simple', 'الماضي المستمر والبسيط'),
    JUnit('Future plans and predictions', 'الخطط والتوقعات', 'Will / going to / present continuous for future', 'صيغ المستقبل'),
    JUnit('Technology in our lives', 'التكنولوجيا في حياتنا', 'First conditional', 'الشرط الأول'),
    JUnit('Work and studies', 'العمل والدراسة', 'Present perfect: for / since / already / yet', 'المضارع التام مع for وsince'),
    JUnit('Giving opinions', 'إبداء الرأي', 'Linking words: however, although, because', 'أدوات الربط'),
    JUnit('Environment', 'البيئة', 'The passive (present and past)', 'المبني للمجهول'),
    JUnit('Relationships', 'العلاقات', 'Relative clauses: who / which / that', 'الجمل الموصولة'),
    JUnit('Dreams and wishes', 'الأحلام والأمنيات', 'Second conditional', 'الشرط الثاني'),
  ],
  'b2': [
    JUnit('The world of work', 'عالم العمل', 'Modals of obligation and permission', 'أفعال الإلزام والإذن'),
    JUnit('Media and news', 'الإعلام والأخبار', 'Reported speech', 'الكلام المنقول'),
    JUnit('Education debates', 'قضايا التعليم', 'Third conditional and mixed conditionals', 'الشرط الثالث والمختلط'),
    JUnit('Science and discovery', 'العلم والاكتشاف', 'Advanced passive forms', 'صيغ المجهول المتقدمة'),
    JUnit('Money and business', 'المال والأعمال', 'Future continuous and future perfect', 'المستقبل المستمر والتام'),
    JUnit('Culture and society', 'الثقافة والمجتمع', 'Gerunds and infinitives', 'المصدر والفعل بعد to'),
    JUnit('Problems and solutions', 'المشكلات والحلول', 'Modals of deduction (must have, can\'t have)', 'أفعال الاستنتاج'),
    JUnit('Presentations and persuasion', 'العروض والإقناع', 'Discourse markers for structure', 'روابط تنظيم الكلام'),
  ],
  'c1': [
    JUnit('Leadership', 'القيادة', 'Inversion for emphasis', 'التقديم والتأخير للتوكيد'),
    JUnit('Global issues', 'القضايا العالمية', 'Cleft sentences (What I need is…)', 'جمل التوكيد المنقسمة'),
    JUnit('Academic writing', 'الكتابة الأكاديمية', 'Hedging language', 'لغة التحفّظ الأكاديمي'),
    JUnit('Psychology and behaviour', 'علم النفس والسلوك', 'Wish / if only / would rather', 'التمنّي والتفضيل'),
    JUnit('Negotiation', 'التفاوض', 'Advanced modals and softening', 'التلطيف بالأفعال المساعدة'),
    JUnit('Innovation and the future', 'الابتكار والمستقبل', 'Participle clauses', 'الجمل بصيغة اسم الفاعل'),
    JUnit('Arts and criticism', 'الفنون والنقد', 'Nominalisation', 'التحويل إلى أسماء'),
    JUnit('Ethics and dilemmas', 'الأخلاق والمعضلات', 'Complex conditionals', 'الشروط المركّبة'),
  ],
  'c2': [
    JUnit('Idiomatic English', 'التعبيرات الاصطلاحية', 'Idioms and fixed expressions', 'التعابير الثابتة'),
    JUnit('Rhetoric and speeches', 'البلاغة والخطابة', 'Rhetorical devices', 'الأساليب البلاغية'),
    JUnit('Literature', 'الأدب', 'Narrative tenses for style', 'الأزمنة في السرد الأدبي'),
    JUnit('Law and politics (concepts)', 'مفاهيم القانون والسياسة', 'Formal register', 'اللغة الرسمية'),
    JUnit('Philosophy of language', 'فلسفة اللغة', 'Ellipsis and substitution', 'الحذف والاستبدال'),
    JUnit('Humour and irony', 'الفكاهة والسخرية', 'Understatement and irony', 'التهوين والسخرية'),
    JUnit('Professional mastery', 'الإتقان المهني', 'Collocations at native level', 'المتلازمات المتقدمة'),
    JUnit('Your own voice', 'صوتك الخاص', 'Style and register shifting', 'تغيير الأسلوب حسب المقام'),
  ],
};

/// خطوات كل وحدة بالترتيب: (المعرّف، الاسم، الرمز، دقائق تقريبية)
const journeySteps = [
  ('vocab', 'كلمات الوحدة', '📚', 8),
  ('grammar', 'قاعدة الوحدة', '🧩', 8),
  ('listen', 'استماع', '🎧', 7),
  ('read', 'قراءة', '📖', 8),
  ('speak', 'محادثة', '🗣️', 6),
  ('write', 'كتابة', '✍️', 8),
  ('test', 'اختبار الوحدة', '✅', 6),
];

/// الحد الأدنى للنجاح في اختبار الوحدة واختبار المستوى
const journeyPass = 70;
