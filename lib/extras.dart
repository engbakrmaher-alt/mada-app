import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

// =====================================================================
// ⚙️ إعدادات إضافية (منفصلة عن AppSettings حتى لا تتأثر النسخ الاحتياطية):
// وضع عُسر القراءة، شخصية المدرّس، ساعات الاستخدام للتذكير الذكي،
// مشتريات متجر النقاط، والعنصر المختار منها.
// =====================================================================

class Extras extends ChangeNotifier {
  Extras._();
  static final Extras I = Extras._();

  bool dyslexia = false;
  String persona = 'friendly'; // friendly | strict | funny | patient
  List<int> openHours = []; // آخر ساعات فتح التطبيق
  List<String> owned = []; // مشتريات المتجر
  int spent = 0; // نقاط أُنفقت في المتجر
  String frame = ''; // إطار الصورة المختار
  double sohailPitch = 1.0; // نبرة صوت سُهيل

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    dyslexia = p.getBool('x_dys') ?? false;
    persona = p.getString('x_persona') ?? 'friendly';
    openHours = (p.getStringList('x_hours') ?? []).map(int.parse).toList();
    owned = p.getStringList('x_owned') ?? [];
    spent = p.getInt('x_spent') ?? 0;
    frame = p.getString('x_frame') ?? '';
    sohailPitch = p.getDouble('x_pitch') ?? 1.0;
    openHours = [...openHours, DateTime.now().hour];
    if (openHours.length > 60) openHours = openHours.sublist(openHours.length - 60);
    await p.setStringList('x_hours', openHours.map((e) => '$e').toList());
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('x_dys', dyslexia);
    await p.setString('x_persona', persona);
    await p.setStringList('x_owned', owned);
    await p.setInt('x_spent', spent);
    await p.setString('x_frame', frame);
    await p.setDouble('x_pitch', sohailPitch);
    notifyListeners();
  }

  void setDyslexia(bool v) => (dyslexia = v, _save());
  void setPersona(String v) => (persona = v, _save());
  void setFrame(String v) => (frame = v, _save());
  void setPitch(double v) => (sohailPitch = v, _save());

  /// يشتري عنصرًا إن كفت النقاط المتاحة
  bool buy(String id, int price, int xp) {
    if (owned.contains(id) || xp - spent < price) return false;
    owned = [...owned, id];
    spent += price;
    _save();
    return true;
  }

  /// أكثر ساعة يفتح فيها المتعلّم التطبيق (للتذكير الذكي)
  int? get bestHour => bestHourOf(openHours);

  /// تعليمات شخصية المدرّس تُضاف إلى بداية كل طلب للذكاء الاصطناعي
  String get personaPrompt => switch (persona) {
        'strict' => 'TUTOR STYLE: strict and precise; point out every mistake briefly; no small talk.\n',
        'funny' => 'TUTOR STYLE: playful and funny; light jokes and emojis, but stay accurate.\n',
        'patient' => 'TUTOR STYLE: very patient and gentle; simple words, short sentences, lots of encouragement.\n',
        _ => '',
      };
}

int? bestHourOf(List<int> hours) {
  if (hours.length < 5) return null;
  final count = <int, int>{};
  for (final h in hours) {
    count[h] = (count[h] ?? 0) + 1;
  }
  final best = (count.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
  return best;
}
