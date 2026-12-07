import 'package:flutter/material.dart';

// =====================================================================
// 🌍 عوالم مدى: بيانات المناطق والشخصيات والمحاكاة
// =====================================================================

/// عنصر في المشهد: موضعه (x, y من 0 إلى 1) وحالتان اختياريتان (فعل يتغيّر)
class WObj {
  final String emoji, en, ar;
  final double x, y;
  final String? onEn, offEn; // مثال: The light is on / The light is off
  const WObj(this.emoji, this.en, this.ar, this.x, this.y, {this.onEn, this.offEn});
  bool get hasState => onEn != null;
}

class Zone {
  final String id, title, en, emoji, theme;
  final List<Color> sky;
  final Color ground;
  final int unlockXp;
  final List<WObj> objects;
  const Zone(this.id, this.title, this.en, this.emoji, this.theme, this.sky, this.ground, this.unlockXp, this.objects);
}

const zones = <Zone>[
  Zone('campus', 'حرم مدى الجامعي', 'Mada Campus', '🏫', 'a university campus with classes, labs and a library', [Color(0xFFBDE3FF), Color(0xFFFFF1D6)], Color(0xFF9ED39A), 0, [
    WObj('🏛️', 'library', 'المكتبة', 0.2, 0.3),
    WObj('🔬', 'laboratory', 'المختبر', 0.75, 0.28),
    WObj('🪑', 'chair', 'الكرسي', 0.45, 0.62),
    WObj('📚', 'books', 'الكتب', 0.3, 0.55),
    WObj('🧑‍🏫', 'teacher', 'المعلّم', 0.6, 0.45),
    WObj('🚪', 'door', 'الباب', 0.5, 0.22, onEn: 'The door is open.', offEn: 'The door is closed.'),
    WObj('💡', 'lamp', 'المصباح', 0.85, 0.6, onEn: 'The lamp is on.', offEn: 'The lamp is off.'),
    WObj('🖥️', 'computer', 'الحاسوب', 0.15, 0.7),
    WObj('🎒', 'backpack', 'الحقيبة المدرسية', 0.7, 0.75),
    WObj('⏰', 'clock', 'الساعة', 0.38, 0.18),
  ]),
  Zone('city', 'مدينة مدى', 'Mada City', '🏙️', 'a busy modern city street', [Color(0xFFCFE7FF), Color(0xFFFFE6D6)], Color(0xFFB9B9C9), 0, [
    WObj('🏦', 'bank', 'البنك', 0.15, 0.3),
    WObj('🏥', 'hospital', 'المستشفى', 0.82, 0.3),
    WObj('☕', 'café', 'المقهى', 0.45, 0.32),
    WObj('🚦', 'traffic light', 'إشارة المرور', 0.62, 0.5, onEn: 'The traffic light is green.', offEn: 'The traffic light is red.'),
    WObj('🚌', 'bus', 'الحافلة', 0.28, 0.6),
    WObj('🚲', 'bicycle', 'الدراجة', 0.72, 0.72),
    WObj('🏪', 'shop', 'المتجر', 0.9, 0.62),
    WObj('🌳', 'tree', 'الشجرة', 0.08, 0.66),
    WObj('🚶', 'pedestrian', 'المشاة', 0.5, 0.78),
    WObj('🏨', 'hotel', 'الفندق', 0.33, 0.25),
    WObj('🏫', 'school', 'المدرسة', 0.62, 0.2),
    WObj('🏟️', 'stadium', 'الملعب', 0.95, 0.15),
  ]),
  Zone('transport', 'شبكة المواصلات', 'Transport Network', '🚉', 'a train station and transport hub', [Color(0xFFD7F0FF), Color(0xFFEDE7FF)], Color(0xFFA8A8B8), 60, [
    WObj('🚆', 'train', 'القطار', 0.3, 0.4),
    WObj('🚇', 'metro', 'المترو', 0.7, 0.42),
    WObj('🎫', 'ticket', 'التذكرة', 0.5, 0.65),
    WObj('🧳', 'luggage', 'الأمتعة', 0.2, 0.7),
    WObj('🕒', 'timetable', 'جدول المواعيد', 0.5, 0.2),
    WObj('🚕', 'taxi', 'التاكسي', 0.85, 0.72),
    WObj('✈️', 'plane', 'الطائرة', 0.85, 0.15),
    WObj('🛗', 'lift', 'المصعد', 0.12, 0.35, onEn: 'The lift is going up.', offEn: 'The lift is going down.'),
    WObj('🗺️', 'map', 'الخريطة', 0.62, 0.78),
  ]),
  Zone('science', 'مختبر العلوم', 'Science Lab', '🧪', 'a safe school science laboratory', [Color(0xFFDFFBF2), Color(0xFFE6E3FF)], Color(0xFFCAD8E0), 120, [
    WObj('🔬', 'microscope', 'المجهر', 0.25, 0.35),
    WObj('🧪', 'test tube', 'أنبوب الاختبار', 0.5, 0.4),
    WObj('⚗️', 'flask', 'الدورق', 0.7, 0.38),
    WObj('🔥', 'burner', 'الموقد', 0.62, 0.6, onEn: 'The burner is lit.', offEn: 'The burner is turned off.'),
    WObj('🧲', 'magnet', 'المغناطيس', 0.2, 0.65),
    WObj('🥽', 'safety goggles', 'نظارات الأمان', 0.4, 0.7),
    WObj('🌡️', 'thermometer', 'مقياس الحرارة', 0.85, 0.55),
    WObj('🧫', 'petri dish', 'طبق بتري', 0.8, 0.78),
    WObj('🔋', 'battery', 'البطارية', 0.1, 0.45),
  ]),
  Zone('nature', 'الغابة والنظام البيئي', 'Nature Ecosystem', '🌲', 'a forest ecosystem with animals and plants', [Color(0xFFD9F7D9), Color(0xFFFFF4D6)], Color(0xFF7CC47F), 180, [
    WObj('🌲', 'pine tree', 'شجرة الصنوبر', 0.15, 0.3),
    WObj('🦊', 'fox', 'الثعلب', 0.4, 0.6),
    WObj('🐇', 'rabbit', 'الأرنب', 0.6, 0.7),
    WObj('🦉', 'owl', 'البومة', 0.2, 0.18),
    WObj('🐝', 'bee', 'النحلة', 0.7, 0.3),
    WObj('🌻', 'sunflower', 'دوّار الشمس', 0.82, 0.55),
    WObj('🍄', 'mushroom', 'الفطر', 0.3, 0.78),
    WObj('🏞️', 'river', 'النهر', 0.55, 0.42),
    WObj('🐻', 'bear', 'الدب', 0.88, 0.25),
    WObj('🦋', 'butterfly', 'الفراشة', 0.48, 0.2),
  ]),
  Zone('space', 'مهمة فضائية', 'Space Mission', '🚀', 'a space station orbiting Earth', [Color(0xFF2B2A5C), Color(0xFF6A3FD8)], Color(0xFF3B3570), 250, [
    WObj('🚀', 'rocket', 'الصاروخ', 0.2, 0.4),
    WObj('🛰️', 'satellite', 'القمر الصناعي', 0.75, 0.2),
    WObj('🌍', 'Earth', 'الأرض', 0.5, 0.25),
    WObj('🌙', 'Moon', 'القمر', 0.88, 0.45),
    WObj('🧑‍🚀', 'astronaut', 'رائد الفضاء', 0.45, 0.62),
    WObj('☄️', 'comet', 'المذنّب', 0.1, 0.15),
    WObj('🔭', 'telescope', 'التلسكوب', 0.68, 0.7),
    WObj('🪐', 'Saturn', 'زُحل', 0.3, 0.75),
    WObj('📡', 'antenna', 'الهوائي', 0.85, 0.75, onEn: 'The antenna is sending a signal.', offEn: 'The antenna is silent.'),
  ]),
  Zone('history', 'رحلة عبر التاريخ', 'History Journey', '🏺', 'ancient history: pyramids, castles and old markets', [Color(0xFFFFEBC2), Color(0xFFFFD6C2)], Color(0xFFE3C48A), 320, [
    WObj('🔺', 'pyramid', 'الهرم', 0.2, 0.3),
    WObj('🏰', 'castle', 'القلعة', 0.75, 0.28),
    WObj('🏺', 'vase', 'الجرّة', 0.45, 0.65),
    WObj('📜', 'scroll', 'اللفافة', 0.3, 0.7),
    WObj('🐪', 'camel', 'الجمل', 0.6, 0.48),
    WObj('⚱️', 'urn', 'الإناء الأثري', 0.85, 0.62),
    WObj('🗿', 'statue', 'التمثال', 0.1, 0.55),
    WObj('🪔', 'oil lamp', 'المصباح الزيتي', 0.55, 0.8, onEn: 'The oil lamp is burning.', offEn: 'The oil lamp has gone out.'),
    WObj('⛵', 'sailing ship', 'السفينة الشراعية', 0.88, 0.18),
  ]),
  Zone('architecture', 'مستكشف العمارة', 'Architecture Explorer', '🏗️', 'a building and its parts', [Color(0xFFE3EEFF), Color(0xFFF2E8FF)], Color(0xFFC9C3B6), 400, [
    WObj('🧱', 'brick wall', 'الجدار الطوبي', 0.2, 0.5),
    WObj('🪟', 'window', 'النافذة', 0.45, 0.3, onEn: 'The window is open.', offEn: 'The window is shut.'),
    WObj('🚪', 'entrance', 'المدخل', 0.5, 0.62),
    WObj('🪜', 'staircase', 'الدرج', 0.7, 0.55),
    WObj('🏠', 'roof', 'السقف', 0.48, 0.12),
    WObj('🏛️', 'column', 'العمود', 0.15, 0.25),
    WObj('🌉', 'bridge', 'الجسر', 0.85, 0.3),
    WObj('🗼', 'tower', 'البرج', 0.88, 0.7),
    WObj('🔩', 'steel beam', 'العارضة الفولاذية', 0.3, 0.78),
  ]),
  Zone('industry', 'المصنع', 'The Factory', '🏭', 'a safe modern factory production line', [Color(0xFFE6EEF2), Color(0xFFFFEFE0)], Color(0xFFB0B8C0), 480, [
    WObj('🏭', 'factory', 'المصنع', 0.2, 0.25),
    WObj('⚙️', 'gear', 'الترس', 0.45, 0.45, onEn: 'The gear is turning.', offEn: 'The gear has stopped.'),
    WObj('🤖', 'robot arm', 'الذراع الآلية', 0.7, 0.4),
    WObj('📦', 'box', 'الصندوق', 0.3, 0.68),
    WObj('🦺', 'safety vest', 'سترة السلامة', 0.6, 0.72),
    WObj('⛑️', 'hard hat', 'الخوذة', 0.85, 0.6),
    WObj('🚚', 'truck', 'الشاحنة', 0.88, 0.25),
    WObj('🔧', 'wrench', 'مفتاح الربط', 0.12, 0.6),
    WObj('📋', 'checklist', 'قائمة الفحص', 0.48, 0.18),
  ]),
  Zone('construction', 'موقع البناء', 'Construction Site', '🚧', 'a construction site', [Color(0xFFFFF0C9), Color(0xFFE3EEFF)], Color(0xFFD9B98A), 560, [
    WObj('🏗️', 'crane', 'الرافعة', 0.2, 0.25),
    WObj('🧱', 'bricks', 'الطوب', 0.45, 0.68),
    WObj('🚜', 'digger', 'الحفّار', 0.7, 0.6),
    WObj('🪚', 'saw', 'المنشار', 0.3, 0.5),
    WObj('🔨', 'hammer', 'المطرقة', 0.6, 0.38),
    WObj('🪣', 'bucket', 'الدلو', 0.82, 0.78),
    WObj('📐', 'set square', 'المثلث القائم', 0.12, 0.72),
    WObj('🚧', 'barrier', 'الحاجز', 0.88, 0.35),
    WObj('🪵', 'wood', 'الخشب', 0.5, 0.2),
  ]),
  Zone('business', 'شركتك', 'Your Company', '💼', 'a modern business office', [Color(0xFFE5F3FF), Color(0xFFFFE8F2)], Color(0xFFD5CCE6), 650, [
    WObj('💼', 'briefcase', 'الحقيبة', 0.2, 0.6),
    WObj('📊', 'chart', 'الرسم البياني', 0.45, 0.25),
    WObj('🤝', 'handshake', 'المصافحة', 0.65, 0.45),
    WObj('📈', 'growth', 'النمو', 0.85, 0.25),
    WObj('🧾', 'invoice', 'الفاتورة', 0.3, 0.35),
    WObj('☎️', 'phone', 'الهاتف', 0.75, 0.72, onEn: 'The phone is ringing.', offEn: 'The phone is quiet.'),
    WObj('🗂️', 'files', 'الملفات', 0.12, 0.3),
    WObj('💳', 'credit card', 'بطاقة الائتمان', 0.5, 0.75),
    WObj('🖨️', 'printer', 'الطابعة', 0.92, 0.55),
  ]),
  Zone('emergency', 'مركز الطوارئ', 'Emergency Centre', '🚑', 'a safety training centre (educational only)', [Color(0xFFFFE0E0), Color(0xFFE6F0FF)], Color(0xFFD0C8C8), 740, [
    WObj('🚑', 'ambulance', 'الإسعاف', 0.2, 0.35),
    WObj('🚒', 'fire engine', 'سيارة الإطفاء', 0.75, 0.35),
    WObj('🧯', 'fire extinguisher', 'طفاية الحريق', 0.45, 0.6),
    WObj('🩹', 'bandage', 'الضمادة', 0.3, 0.72),
    WObj('🚨', 'siren', 'صفارة الإنذار', 0.5, 0.18, onEn: 'The siren is wailing.', offEn: 'The siren is off.'),
    WObj('📞', 'emergency call', 'اتصال الطوارئ', 0.65, 0.75),
    WObj('🧰', 'first-aid kit', 'حقيبة الإسعافات', 0.88, 0.6),
    WObj('🚪', 'emergency exit', 'مخرج الطوارئ', 0.12, 0.6),
  ]),
  Zone('geography', 'تضاريس العالم', 'World Geography', '🗻', 'landforms and geography', [Color(0xFFD6F0FF), Color(0xFFE9FFE0)], Color(0xFF9CCB8E), 840, [
    WObj('🗻', 'mountain', 'الجبل', 0.2, 0.25),
    WObj('🌋', 'volcano', 'البركان', 0.75, 0.25),
    WObj('🏜️', 'desert', 'الصحراء', 0.45, 0.55),
    WObj('🏝️', 'island', 'الجزيرة', 0.85, 0.65),
    WObj('🌊', 'ocean', 'المحيط', 0.65, 0.8),
    WObj('🏞️', 'valley', 'الوادي', 0.25, 0.65),
    WObj('🧊', 'glacier', 'النهر الجليدي', 0.08, 0.45),
    WObj('🌧️', 'rain', 'المطر', 0.5, 0.15),
    WObj('🧭', 'compass', 'البوصلة', 0.35, 0.82),
  ]),
];

// ------------------------------------------------------------------ الشخصيات
class WCharacter {
  final String id, name, emoji, roleAr, persona;
  final double pitch;
  final Color color;
  const WCharacter(this.id, this.name, this.emoji, this.roleAr, this.persona, this.pitch, this.color);
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'emoji': emoji, 'role': roleAr, 'persona': persona, 'pitch': pitch, 'color': color.toARGB32()};
  static WCharacter fromJson(Map m) => WCharacter('${m['id']}', '${m['name']}', '${m['emoji'] ?? '🙂'}', '${m['role'] ?? ''}', '${m['persona'] ?? ''}',
      (m['pitch'] as num?)?.toDouble() ?? 1.0, Color((m['color'] as num?)?.toInt() ?? 0xFF7C5CFF));
}

const worldCharacters = [
  WCharacter('emma', 'Emma', '👩‍🍳', 'نادلة مرحة في مقهى المدينة', 'Emma, a cheerful barista at the Mada City café who loves gossip about the neighbourhood and new coffee recipes', 1.25, Color(0xFFFF8A3D)),
  WCharacter('lee', 'Mr. Lee', '👨‍💼', 'مدير صارم لكنه عادل', 'Mr. Lee, a strict but fair manager at a tech company who values punctuality and clear reports', 0.85, Color(0xFF3D7BFF)),
  WCharacter('sara', 'Dr. Sara', '👩‍⚕️', 'طبيبة لطيفة في المستشفى', 'Dr. Sara, a kind doctor at the city hospital who explains health topics simply (never gives real diagnoses)', 1.1, Color(0xFF22B07D)),
  WCharacter('leo', 'Leo', '👦', 'طفل فضولي عمره ٨ سنوات', 'Leo, a curious 8-year-old who asks "why?" about everything and loves dinosaurs and football', 1.5, Color(0xFFE0569B)),
  WCharacter('nova', 'Captain Nova', '🧑‍🚀', 'رائدة فضاء في محطة مدى', 'Captain Nova, an astronaut on the Mada space station who describes life in space with excitement', 1.15, Color(0xFF6A3FD8)),
  WCharacter('joe', 'Grandpa Joe', '👴', 'جدّ حكّاء يحب القصص القديمة', 'Grandpa Joe, a warm storyteller who remembers the old days and shares wise sayings', 0.75, Color(0xFF8B5E3C)),
];

const worldExperts = [
  ('🩺', 'Doctor', 'طبيب', 'medical vocabulary for patients (general education only, no diagnosis)'),
  ('⚖️', 'Lawyer', 'محامٍ', 'legal vocabulary and contracts (general education only, not legal advice)'),
  ('🛠️', 'Engineer', 'مهندس', 'engineering and technical vocabulary'),
  ('👨‍🍳', 'Chef', 'طاهٍ', 'cooking and kitchen vocabulary'),
  ('💻', 'Programmer', 'مبرمج', 'software and IT vocabulary'),
  ('✈️', 'Pilot', 'طيّار', 'aviation vocabulary (educational, not operational training)'),
  ('📈', 'Economist', 'اقتصادي', 'business, money and economics vocabulary'),
  ('🎨', 'Designer', 'مصمّم', 'design, colours and creativity vocabulary'),
];

// ------------------------------------------------------------------ محاكاة المهن
class CareerSim {
  final String id, title, emoji, roleEn, setting, disclaimer;
  final List<(String, String)> kpis; // (key, عربي)
  final Color color;
  const CareerSim(this.id, this.title, this.emoji, this.color, this.roleEn, this.setting, this.kpis, {this.disclaimer = ''});
}

const careerSims = [
  CareerSim('corporate', 'إدارة شركة', '🏢', Color(0xFF3D7BFF), 'the CEO of a small company', 'running a growing company and making strategic decisions', [('profit', 'الأرباح'), ('team', 'رضا الفريق'), ('reputation', 'السمعة')]),
  CareerSim('assessment', 'مركز تقييم الوظائف', '📝', Color(0xFF14A3B8), 'a job candidate at an assessment centre', 'group tasks, an in-tray exercise and interview questions', [('clarity', 'الوضوح'), ('teamwork', 'العمل الجماعي'), ('confidence', 'الثقة')]),
  CareerSim('project', 'إدارة مشروع مع فريق', '📅', Color(0xFF8F6BFF), 'a project manager leading a team of three (Mia the designer, Raj the developer, Tom the tester)', 'delivering an app project from planning to launch', [('time', 'الالتزام بالوقت'), ('budget', 'الميزانية'), ('quality', 'الجودة')]),
  CareerSim('negotiation', 'ساحة التفاوض', '🤝', Color(0xFFE0569B), 'a buyer negotiating with a supplier', 'a negotiation where the other side changes position', [('deal', 'قيمة الصفقة'), ('relation', 'العلاقة'), ('clarity', 'الوضوح')]),
  CareerSim('finance', 'ميزانيتك الشخصية', '💰', Color(0xFF22B07D), 'a young professional managing a monthly budget', 'a pretend monthly budget with rent, bills and savings (fictional numbers only)', [('savings', 'المدّخرات'), ('needs', 'تلبية الاحتياجات'), ('stress', 'راحة البال')]),
  CareerSim('engineering', 'ورشة هندسية', '🛠️', Color(0xFF8B5E3C), 'a junior engineer in a workshop and factory', 'solving technical problems on a production line safely', [('safety', 'السلامة'), ('output', 'الإنتاج'), ('cost', 'التكلفة')]),
  CareerSim('customer', 'خدمة العملاء', '🎧', Color(0xFFFF8A3D), 'a customer service agent', 'handling customer tickets by phone and email', [('satisfaction', 'رضا العميل'), ('speed', 'السرعة'), ('policy', 'الالتزام بالسياسة')]),
  CareerSim('legal', 'بيئة قانونية تعليمية', '⚖️', Color(0xFF5B5BD6), 'a trainee at a law firm', 'reading fictional contracts and learning legal vocabulary', [('accuracy', 'الدقة'), ('client', 'رضا العميل'), ('time', 'الوقت')],
      disclaimer: 'محاكاة تعليمية للمفردات، وليست استشارة قانونية.'),
  CareerSim('trade', 'التجارة الدولية', '🚢', Color(0xFF2E9BEA), 'an export manager', 'orders, shipping, customs and negotiation with foreign partners (fictional data)', [('profit', 'الربح'), ('delivery', 'التسليم'), ('partners', 'الشركاء')]),
  CareerSim('aviation', 'عمليات الطيران', '✈️', Color(0xFF1D4ED8), 'an airline operations assistant', 'flight delays, passengers and ground crew communication', [('punctuality', 'الدقة في المواعيد'), ('passengers', 'رضا الركاب'), ('safety', 'السلامة')],
      disclaimer: 'محاكاة تعليمية للّغة، وليست تدريبًا معتمدًا على الطيران.'),
  CareerSim('hotel', 'إدارة فندق', '🏨', Color(0xFFB04BE0), 'a hotel duty manager', 'bookings, guest complaints and staff coordination (fictional bookings)', [('guests', 'رضا النزلاء'), ('occupancy', 'نسبة الإشغال'), ('staff', 'رضا الموظفين')]),
  CareerSim('supply', 'سلسلة التوريد', '📦', Color(0xFFD97706), 'a supply chain coordinator', 'stock levels, shipping delays and suppliers (fictional data)', [('stock', 'المخزون'), ('cost', 'التكلفة'), ('delivery', 'التسليم')]),
  CareerSim('leadership', 'محاكي القيادة', '🧭', Color(0xFF0FA39A), 'a new team leader', 'motivating a team, giving feedback and resolving conflicts', [('morale', 'معنويات الفريق'), ('results', 'النتائج'), ('trust', 'الثقة')]),
  CareerSim('innovation', 'مصنع الابتكار', '💡', Color(0xFFF2B01E), 'a product designer', 'taking a product from idea to prototype and pitching it in English', [('creativity', 'الإبداع'), ('feasibility', 'قابلية التنفيذ'), ('pitch', 'قوة العرض')]),
  CareerSim('crisis', 'إدارة الأزمات', '📣', Color(0xFFE5484D), 'a communications manager', 'a fictional company crisis (a product recall rumour) and public communication', [('trust', 'ثقة الجمهور'), ('speed', 'سرعة الاستجابة'), ('accuracy', 'دقة المعلومات')]),
  CareerSim('emergency', 'التدريب على الطوارئ', '🚨', Color(0xFFFF5FA8), 'a volunteer at a safety training day', 'calm communication during a pretend fire drill or minor accident',
      [('calm', 'الهدوء'), ('clarity', 'وضوح التعليمات'), ('teamwork', 'التعاون')],
      disclaimer: 'محاكاة لغوية فقط، ولا تغني عن تدريب السلامة الرسمي. في الطوارئ الحقيقية اتصل بالرقم الرسمي.'),
];

// ------------------------------------------------------------------ مستكشف النماذج والإيماءات
const layerSubjects = [
  ('🫀', 'The human body', 'جسم الإنسان'),
  ('🚗', 'A car', 'السيارة'),
  ('💻', 'A computer', 'الحاسوب'),
  ('🏠', 'A house', 'البيت'),
  ('🌋', 'A volcano', 'البركان'),
  ('🌳', 'A tree', 'الشجرة'),
  ('👁️', 'The eye', 'العين'),
  ('🚲', 'A bicycle', 'الدراجة'),
  ('📱', 'A smartphone', 'الهاتف الذكي'),
  ('⚙️', 'A washing machine', 'الغسالة'),
];

const timeSubjects = [
  ('🦋', 'The life cycle of a butterfly', 'دورة حياة الفراشة'),
  ('🏙️', 'A city over 200 years', 'مدينة عبر ٢٠٠ عام'),
  ('📱', 'The history of the telephone', 'تاريخ الهاتف'),
  ('🌱', 'From seed to apple', 'من البذرة إلى التفاحة'),
  ('🍞', 'A day in the life of a baker', 'يوم في حياة خبّاز'),
  ('🌍', 'How continents moved', 'كيف تحرّكت القارات'),
];

const assemblySubjects = [
  ('📚', 'a simple bookshelf', 'رف كتب بسيط'),
  ('🥪', 'a club sandwich', 'ساندويتش'),
  ('🚲', 'a bicycle from a box', 'دراجة من صندوقها'),
  ('🖥️', 'a desktop computer setup', 'تركيب حاسوب مكتبي'),
  ('⛺', 'a camping tent', 'خيمة تخييم'),
  ('🪁', 'a paper kite', 'طائرة ورقية'),
];

/// الإيماءات وما تعنيه بالإنجليزية
const gestures = [
  ('👍', 'Thumbs up', 'Well done! / Great!', 'أحسنت / رائع'),
  ('👋', 'Waving', 'Hello! / Goodbye!', 'مرحبًا / وداعًا'),
  ('🤞', 'Fingers crossed', 'Good luck! I hope so.', 'بالتوفيق / أتمنى ذلك'),
  ('🤷', 'Shrugging', 'I don\'t know. / Whatever.', 'لا أعرف'),
  ('🤫', 'Finger on lips', 'Be quiet, please. / Shh!', 'اهدأ من فضلك'),
  ('👌', 'OK sign', 'Perfect! / Everything\'s OK.', 'تمام'),
  ('🙏', 'Hands together', 'Please. / Thank you so much.', 'من فضلك / شكرًا جزيلًا'),
  ('✋', 'Raised hand', 'Stop! / Wait a moment.', 'توقّف / انتظر'),
  ('🤙', 'Call me', 'Call me later.', 'اتصل بي'),
  ('🫡', 'Salute', 'Yes, sir! / Respect.', 'حاضر / احترام'),
  ('🤝', 'Handshake', 'Nice to meet you. / It\'s a deal.', 'تشرّفت / اتفقنا'),
  ('👏', 'Clapping', 'Bravo! Well said!', 'برافو'),
  ('🙌', 'Raising both hands', 'Hooray! We did it!', 'هيّا! نجحنا'),
  ('🤦', 'Facepalm', 'Oh no, how silly of me!', 'يا لي من مغفّل'),
  ('☝️', 'Index finger up', 'Just a second. / One moment.', 'لحظة واحدة'),
  ('👉', 'Pointing', 'Over there. / It\'s your turn.', 'هناك / دورك'),
];

// ------------------------------------------------------------------ خريطة المهارات (المتطلبات السابقة)
/// (المعرّف، العربي، الإنجليزي، المتطلبات، المهارة المرتبطة في السجل)
const skillGraph = [
  ('letters', 'الحروف والأصوات', 'Letters & sounds', <String>[], 'pron'),
  ('basicVocab', 'المفردات الأساسية', 'Basic vocabulary', ['letters'], 'vocab'),
  ('present', 'المضارع البسيط', 'Present simple', ['basicVocab'], 'grammar'),
  ('questions', 'تكوين الأسئلة', 'Making questions', ['present'], 'grammar'),
  ('past', 'الماضي البسيط', 'Past simple', ['present'], 'grammar'),
  ('listenBasic', 'الاستماع للجمل القصيرة', 'Listening to short sentences', ['basicVocab'], 'listen'),
  ('readBasic', 'قراءة النصوص القصيرة', 'Reading short texts', ['basicVocab', 'present'], 'read'),
  ('future', 'المستقبل', 'Future forms', ['present'], 'grammar'),
  ('perfect', 'المضارع التام', 'Present perfect', ['past'], 'grammar'),
  ('linkers', 'أدوات الربط', 'Linking words', ['past', 'readBasic'], 'write'),
  ('conversation', 'المحادثة اليومية', 'Everyday conversation', ['questions', 'listenBasic'], 'speak'),
  ('paragraph', 'كتابة الفقرة', 'Writing a paragraph', ['linkers', 'past'], 'write'),
  ('conditionals', 'الجمل الشرطية', 'Conditionals', ['future', 'perfect'], 'grammar'),
  ('passive', 'المبني للمجهول', 'The passive', ['perfect'], 'grammar'),
  ('discussion', 'النقاش وإبداء الرأي', 'Discussion & opinions', ['conversation', 'linkers'], 'speak'),
  ('essay', 'كتابة المقال', 'Essay writing', ['paragraph', 'conditionals', 'passive'], 'write'),
  ('academic', 'الاستماع الأكاديمي', 'Academic listening', ['listenBasic', 'linkers'], 'listen'),
];
