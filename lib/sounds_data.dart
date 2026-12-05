// =====================================================================
// 🔤 دليل أصوات الإنجليزية لمتعلّمي العربية
//   • لكل صوت: رمزه، وطريقة نطقه، والخطأ الشائع، وأمثلة، وأزواج متقاربة
//   • دروس النبر والتنغيم والربط
// =====================================================================

class Sound {
  final String id, ipa, ar, how, trap;
  final List<String> words;
  final List<(String, String)> pairs; // أزواج تختلف في هذا الصوت وحده
  final List<String> hard; // كلمات صعبة النطق فيها هذا الصوت
  final String group; // consonant | vowel | other
  const Sound(this.id, this.ipa, this.ar, this.how, this.trap, this.words, this.pairs, this.hard, this.group);
}

const soundGroups = {'consonant': 'الأصوات الساكنة', 'vowel': 'أصوات العلة', 'other': 'قواعد نطق مهمة'};

const sounds = <Sound>[
  // ------------------------------------------------ الساكنة
  Sound('p', '/p/', 'صوت P', 'أطبق الشفتين ثم افتحهما بدفعة هواء قوية دون أن يهتز حلقك. ضع ورقة أمام فمك: يجب أن تتحرك.',
      'يُنطق باءً عربية، فتصبح park «بارك» كأنها bark.',
      ['park', 'pen', 'happy', 'stop', 'people'], [('pin', 'bin'), ('pear', 'bear'), ('cap', 'cab'), ('pack', 'back')],
      ['purple', 'paper', 'opportunity', 'pepper', 'pipeline'], 'consonant'),
  Sound('v', '/v/', 'صوت V', 'ضع أسنانك العليا على شفتك السفلى برفق، ثم أخرج الهواء مع اهتزاز الحلق.',
      'يُنطق فاءً، فتصبح very «فيري».', ['very', 'video', 'never', 'live', 'travel'],
      [('fan', 'van'), ('fine', 'vine'), ('safe', 'save'), ('ferry', 'very')], ['vivid', 'vegetables', 'everyday', 'evolve', 'valve'], 'consonant'),
  Sound('th1', '/θ/', 'TH المهموسة', 'أخرج طرف لسانك قليلًا بين الأسنان وانفخ هواءً بلا صوت، مثل الثاء العربية.',
      'تُنطق سينًا أو تاءً، فتصبح think «سِنك» أو «تِنك».', ['think', 'three', 'thank', 'month', 'health'],
      [('think', 'sink'), ('thin', 'tin'), ('path', 'pass'), ('three', 'tree')], ['months', 'sixth', 'strength', 'thoroughly', 'arithmetic'], 'consonant'),
  Sound('th2', '/ð/', 'TH المجهورة', 'الوضع نفسه بين الأسنان، لكن مع اهتزاز الحلق، مثل الذال العربية.',
      'تُنطق زايًا أو دالًا، فتصبح this «زِس» أو «دِس».', ['this', 'that', 'mother', 'with', 'they'],
      [('then', 'zen'), ('they', 'day'), ('breathe', 'breeze'), ('those', 'doze')], ['clothes', 'although', 'smoothly', 'rhythm', 'weather'], 'consonant'),
  Sound('ch', '/tʃ/', 'صوت CH', 'ابدأ بتاء ثم انتقل فورًا إلى شين في دفعة واحدة: «تش».',
      'يُنطق شينًا فقط، فتصبح chair «شير» مثل share.', ['chair', 'teacher', 'watch', 'question', 'kitchen'],
      [('chair', 'share'), ('cheap', 'sheep'), ('watch', 'wash'), ('match', 'mash')], ['architecture', 'kitchen', 'nature', 'picture', 'choice'], 'consonant'),
  Sound('zh', '/ʒ/', 'صوت ZH', 'مثل الجيم الشامية الناعمة في «جميل»: شين مع اهتزاز الحلق.',
      'يُنطق جيمًا مصرية أو زايًا، فتصبح vision «فيزن».', ['vision', 'measure', 'usually', 'television', 'garage'],
      [('pleasure', 'pledger'), ('Asia', 'acer')], ['usually', 'leisure', 'decision', 'treasure', 'beige'], 'consonant'),
  Sound('ng', '/ŋ/', 'صوت NG', 'صوت أنفي واحد يخرج من مؤخرة اللسان على سقف الحلق، دون أن تُظهر الجيم في النهاية.',
      'تُنطق «نج» بجيم واضحة، فتصبح sing «سِنج».', ['sing', 'thing', 'morning', 'long', 'English'],
      [('sin', 'sing'), ('ran', 'rang'), ('thin', 'thing'), ('win', 'wing')], ['strengthening', 'ringing', 'singer', 'longer', 'tongue'], 'consonant'),
  Sound('r', '/r/', 'صوت R', 'اثنِ طرف لسانك إلى الخلف قليلًا دون أن يلمس سقف الحلق، ولا تكرّره.',
      'يُنطق راءً عربية مكرّرة قوية، أو يُنطق في نهاية الكلمة في اللكنة البريطانية حيث يُحذف غالبًا.', ['red', 'right', 'very', 'world', 'car'],
      [('light', 'right'), ('lock', 'rock'), ('long', 'wrong'), ('fly', 'fry')], ['rural', 'library', 'February', 'mirror', 'squirrel'], 'consonant'),
  // ------------------------------------------------ العلة
  Sound('ih', '/ɪ/', 'I القصيرة', 'كسرة قصيرة مرتخية، أقصر وأرخى من الياء الممدودة.',
      'تُمدّ فتصبح ship «شيب» مثل sheep.', ['sit', 'ship', 'big', 'live', 'this'],
      [('ship', 'sheep'), ('sit', 'seat'), ('live', 'leave'), ('fill', 'feel')], ['business', 'minute', 'women', 'build', 'village'], 'vowel'),
  Sound('ee', '/iː/', 'I الطويلة', 'ياء ممدودة واضحة مع ابتسامة خفيفة.', 'تُقصَّر فتصبح leave «لِف» مثل live.',
      ['see', 'eat', 'people', 'teacher', 'machine'], [('sheep', 'ship'), ('leave', 'live'), ('feet', 'fit'), ('heat', 'hit')],
      ['receipt', 'people', 'police', 'unique', 'achieve'], 'vowel'),
  Sound('ae', '/æ/', 'A المفتوحة', 'افتح فمك كثيرًا وأنزل فكّك: فتحة عريضة بين الفتحة والكسرة.',
      'تُنطق «إ» فتصبح bad مثل bed.', ['cat', 'bad', 'apple', 'man', 'happy'], [('bad', 'bed'), ('man', 'men'), ('sad', 'said'), ('pan', 'pen')],
      ['actually', 'family', 'Saturday', 'happened', 'manager'], 'vowel'),
  Sound('uh', '/ʌ/', 'U القصيرة', 'فتحة قصيرة في وسط الفم، كأنك تقول «أَ» باختصار.', 'تُنطق ضمّة فتصبح cut «كُت» مثل could.',
      ['cut', 'bus', 'love', 'money', 'come'], [('cut', 'cat'), ('luck', 'lock'), ('cup', 'cop'), ('fun', 'fan')],
      ['country', 'company', 'Monday', 'enough', 'double'], 'vowel'),
  Sound('oo', '/ʊ/', 'U القصيرة المضمومة', 'ضمّة قصيرة مرتخية دون مدّ.', 'تُمدّ فتصبح full مثل fool.',
      ['book', 'good', 'put', 'could', 'woman'], [('full', 'fool'), ('pull', 'pool'), ('look', 'Luke')], ['woman', 'sugar', 'cookie', 'wolf', 'should'], 'vowel'),
  Sound('er', '/ɜː/', 'صوت ER', 'صوت وسطي ممدود بين الفتحة والكسرة، والشفتان مسترخيتان، دون راء واضحة في اللكنة البريطانية.',
      'يُنطق «وِرك» أو «وورك»، فتختلط work بـ walk.', ['work', 'bird', 'learn', 'first', 'world'],
      [('work', 'walk'), ('bird', 'bored'), ('first', 'fast'), ('heard', 'hard')], ['journey', 'worse', 'thirty', 'purpose', 'early'], 'vowel'),
  Sound('schwa', '/ə/', 'الشوا (الصوت المختزل)', 'أكثر صوت شائع في الإنجليزية: «أ» خفيفة جدًا في المقاطع غير المنبورة.',
      'ينطق المتعلّم كل حرف علة كاملًا كما يُكتب، فيضيع إيقاع الجملة.', ['about', 'banana', 'teacher', 'today', 'problem'],
      [], ['comfortable', 'chocolate', 'vegetable', 'different', 'temperature'], 'vowel'),
  Sound('ei', '/eɪ/', 'صوت AY', 'ابدأ بـ «إ» وانزلق إلى «ي»: «إي».', 'يُنطق «إ» ممدودة فقط، فتصبح late مثل let.',
      ['day', 'name', 'late', 'great', 'eight'], [('late', 'let'), ('pain', 'pen'), ('sale', 'sell')], ['eighty', 'straight', 'weigh', 'neighbour', 'nation'], 'vowel'),
  Sound('ou', '/əʊ/', 'صوت OH', 'ابدأ بـ «أ» وانزلق إلى «و»: «أو».', 'يُنطق ضمة ممدودة فتصبح coat مثل caught.',
      ['go', 'home', 'phone', 'know', 'open'], [('coat', 'caught'), ('low', 'law'), ('boat', 'bought')], ['although', 'shoulder', 'stomach', 'focus', 'notice'], 'vowel'),
  // ------------------------------------------------ قواعد مهمة
  Sound('cluster', 'CCC', 'تجمّع الساكن', 'انطق الحروف الساكنة متتالية بلا حرف علة بينها: str, spr, xt, nths.',
      'يُضاف همزة أو كسرة: street «إستريت» أو spring «سِبرنج».', ['street', 'spring', 'next', 'school', 'explain'],
      [('sport', 'es-port'), ('street', 'is-treet')], ['strengths', 'texts', 'sixths', 'asked', 'world'], 'other'),
  Sound('silent', '∅', 'الحروف الصامتة', 'حروف تُكتب ولا تُنطق: k في know، w في write، b في climb، gh في night.',
      'نطق كل حرف مكتوب: know «كنو»، climb «كلايمب».', ['know', 'write', 'climb', 'night', 'listen'], [],
      ['knowledge', 'answer', 'Wednesday', 'island', 'receipt'], 'other'),
  Sound('s_end', '-s', 'نهاية الجمع -s', 'تُنطق /s/ بعد الأصوات المهموسة (cats)، و/z/ بعد المجهورة (dogs)، و/ɪz/ بعد s, z, sh, ch (buses).',
      'نطقها سينًا دائمًا أو حذفها.', ['cats', 'dogs', 'buses', 'books', 'watches'], [('cat', 'cats'), ('bus', 'buses')],
      ['months', 'clothes', 'texts', 'tests', 'beaches'], 'other'),
  Sound('ed_end', '-ed', 'نهاية الماضي -ed', 'تُنطق /t/ بعد الأصوات المهموسة (worked)، و/d/ بعد المجهورة (played)، و/ɪd/ بعد t و d فقط (wanted).',
      'نطقها «إد» دائمًا: worked «وركِد».', ['worked', 'played', 'wanted', 'asked', 'needed'], [('work', 'worked'), ('play', 'played')],
      ['asked', 'watched', 'decided', 'laughed', 'helped'], 'other'),
];

Sound? soundById(String id) {
  for (final s in sounds) {
    if (s.id == id) return s;
  }
  return null;
}

/// تخمين سريع للأصوات الصعبة في كلمة من طريقة كتابتها (دون إنترنت)
List<String> guessSounds(String word) {
  final w = word.toLowerCase().replaceAll(RegExp(r"[^a-z']"), '');
  if (w.isEmpty) return const [];
  final out = <String>[];
  if (RegExp(r'p(?!h)').hasMatch(w)) out.add('p');
  if (w.contains('v')) out.add('v');
  if (w.contains('th')) {
    out.add(RegExp(r'^(the|this|that|these|those|they|them|their|there|then|than|though|with)$').hasMatch(w) || w.contains('ther') ? 'th2' : 'th1');
  }
  if (RegExp(r'(t?ch|ture)').hasMatch(w)) out.add('ch');
  if (RegExp(r'(sion|sure|sual)').hasMatch(w) && !w.endsWith('ssion')) out.add('zh');
  if (RegExp(r'ng').hasMatch(w)) out.add('ng');
  if (RegExp(r'(ir|ur|er|or)').hasMatch(w) && RegExp(r'(w[oa]r|ir|ur|ear)').hasMatch(w)) out.add('er');
  if (RegExp(r'[^aeiouy]{3}').hasMatch(w.replaceAll(RegExp(r'(th|ch|sh|ph|gh|ck|ng)'), 'X'))) out.add('cluster');
  if (RegExp(r'^(kn|wr)|mb$|igh|stle|^ps').hasMatch(w)) out.add('silent');
  if (RegExp(r'[^aeiou]ed$').hasMatch(w) && w.length > 4) out.add('ed_end');
  if (w.length > 3 && RegExp(r'[^su]s$').hasMatch(w)) out.add('s_end');
  if (out.isEmpty) {
    if (RegExp(r'(ee|ea|ie)').hasMatch(w)) {
      out.add('ee');
    } else if (RegExp(r'^[^aeiou]*a[^aeiou]+$').hasMatch(w)) {
      out.add('ae');
    } else if (RegExp(r'^[^aeiou]*u[^aeiou]+$').hasMatch(w)) {
      out.add('uh');
    } else if (RegExp(r'^[^aeiou]*i[^aeiou]+$').hasMatch(w)) {
      out.add('ih');
    } else if (w.length >= 3 && RegExp(r'[^aeiou]r').hasMatch(w)) {
      out.add('r');
    }
  }
  return out;
}

// ------------------------------------------------------------ النبر
class StressWord {
  final String word, note;
  final List<String> syl;
  final int stress;
  const StressWord(this.word, this.syl, this.stress, [this.note = '']);
}

const stressWords = [
  StressWord('photograph', ['pho', 'to', 'graph'], 0),
  StressWord('photography', ['pho', 'to', 'gra', 'phy'], 1, 'اللاحقة -phy تنقل النبر إلى المقطع قبلها بمقطعين'),
  StressWord('photographer', ['pho', 'to', 'gra', 'pher'], 1),
  StressWord('record', ['re', 'cord'], 0, 'اسم: «سِجلّ»'),
  StressWord('record', ['re', 'cord'], 1, 'فعل: «يسجّل»'),
  StressWord('present', ['pre', 'sent'], 0, 'اسم: «هدية» أو صفة: «حاضر»'),
  StressWord('present', ['pre', 'sent'], 1, 'فعل: «يقدّم»'),
  StressWord('hotel', ['ho', 'tel'], 1),
  StressWord('develop', ['de', 'vel', 'op'], 1),
  StressWord('economy', ['e', 'con', 'o', 'my'], 1),
  StressWord('economic', ['e', 'co', 'nom', 'ic'], 2, 'الكلمات المنتهية بـ -ic: النبر قبلها مباشرة'),
  StressWord('information', ['in', 'for', 'ma', 'tion'], 2, 'الكلمات المنتهية بـ -tion: النبر قبلها مباشرة'),
  StressWord('important', ['im', 'por', 'tant'], 1),
  StressWord('engineer', ['en', 'gi', 'neer'], 2, 'اللاحقة -eer تأخذ النبر'),
  StressWord('Japanese', ['Ja', 'pa', 'nese'], 2, 'اللاحقة -ese تأخذ النبر'),
  StressWord('computer', ['com', 'pu', 'ter'], 1),
  StressWord('comfortable', ['comf', 'ta', 'ble'], 0, 'تُنطق ثلاثة مقاطع لا أربعة'),
  StressWord('vegetable', ['veg', 'ta', 'ble'], 0, 'تُنطق ثلاثة مقاطع لا أربعة'),
  StressWord('decide', ['de', 'cide'], 1),
  StressWord('banana', ['ba', 'na', 'na'], 1),
  StressWord('interesting', ['in', 'tres', 'ting'], 0),
  StressWord('employee', ['em', 'ploy', 'ee'], 2, 'اللاحقة -ee تأخذ النبر'),
];

const stressRules = [
  ('الأسماء والصفات ذات المقطعين', 'النبر غالبًا على المقطع الأول: TA-ble, HAP-py, PRE-sent'),
  ('الأفعال ذات المقطعين', 'النبر غالبًا على المقطع الثاني: de-CIDE, re-LAX, pre-SENT'),
  ('-tion, -sion, -ic, -ical', 'النبر على المقطع الذي قبلها مباشرة: in-for-MA-tion, e-co-NOM-ic'),
  ('-ee, -eer, -ese, -ique', 'اللاحقة نفسها تأخذ النبر: em-ploy-EE, en-gi-NEER, u-NIQUE'),
  ('الكلمات المركّبة', 'النبر على الجزء الأول غالبًا: BLACK-board, AIR-port, BED-room'),
];

// ------------------------------------------------------------ التنغيم
class ToneLine {
  final String en, ar, tone; // tone: fall | rise | fallrise
  const ToneLine(this.en, this.ar, this.tone);
}

const toneLines = [
  ToneLine('I live in Cairo.', 'جملة خبرية: نغمة هابطة في النهاية', 'fall'),
  ToneLine('Where do you work?', 'سؤال بأداة استفهام (wh-): نغمة هابطة', 'fall'),
  ToneLine('Do you like coffee?', 'سؤال إجابته نعم أو لا: نغمة صاعدة', 'rise'),
  ToneLine('You finished already?', 'دهشة أو تأكّد: نغمة صاعدة', 'rise'),
  ToneLine('I bought apples, oranges, and bananas.', 'القائمة: صعود مع كل عنصر وهبوط في الأخير', 'rise'),
  ToneLine("It's nice, but...", 'تحفّظ أو رأي غير مكتمل: هبوط ثم صعود', 'fallrise'),
  ToneLine("You're coming tomorrow, aren't you?", 'سؤال ذيلي للتأكيد (متأكد): نغمة هابطة', 'fall'),
  ToneLine('Could you help me, please?', 'طلب مهذّب: صعود خفيف يُظهر اللطف', 'rise'),
];

const sentenceStress = [
  ('I WANT to GO to the BEACH.', 'كلمات المحتوى (أفعال وأسماء وصفات) منبورة، وكلمات الوظيفة (to, the) مختزلة.'),
  ('She BOUGHT a NEW CAR last WEEK.', 'الإيقاع: المقاطع المنبورة تأتي على مسافات زمنية متقاربة.'),
  ('I didn\'t say SHE took it.', 'تغيير الكلمة المنبورة يغيّر المعنى: هنا نؤكّد أن شخصًا آخر أخذه.'),
  ('I didn\'t SAY she took it.', 'هنا نؤكّد أنني لم أقلها صراحة، ربما لمّحت فقط.'),
];

// ------------------------------------------------------------ الربط
class LinkLine {
  final String written, linked, rule;
  const LinkLine(this.written, this.linked, this.rule);
}

const linkLines = [
  LinkLine('Turn it off.', 'tur-ni-toff', 'ساكن يليه حرف علة: الساكن ينتقل إلى الكلمة التالية'),
  LinkLine('Pick it up.', 'pi-ki-tup', 'ساكن يليه حرف علة'),
  LinkLine('Not at all.', 'no-ta-tall', 'ساكن يليه حرف علة'),
  LinkLine('Big game', 'bi-game', 'ساكنان متماثلان: يُنطقان مرة واحدة ممدودة قليلًا'),
  LinkLine('Want to', 'wan-ta', 'ساكنان متماثلان أو متقاربان يندمجان'),
  LinkLine('I am', 'I-(y)am', 'علة يليها علة: تظهر ياء خفيفة بينهما'),
  LinkLine('Go out', 'go-(w)out', 'علة يليها علة: تظهر واو خفيفة بينهما'),
  LinkLine('Did you?', 'di-jew', 'd + you تصبح «جو»'),
  LinkLine("What do you want?", 'wad-ya-want', 'الكلمات الوظيفية تُختزل في الكلام السريع'),
  LinkLine('a cup of tea', 'a cup-ə tea', 'of تُنطق /əv/ أو /ə/ مختزلة'),
  LinkLine('going to', 'gonna', 'اختزال غير رسمي في الكلام فقط، لا في الكتابة الرسمية'),
  LinkLine('I don\'t know', 'I dunno', 'اختزال غير رسمي في الكلام فقط'),
];
