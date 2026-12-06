import 'package:flutter/material.dart';

import '../extras.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';

// =====================================================================
// 🛍️ متجر النقاط: إطارات للصورة ونبرات لصوت سُهيل، تُشترى بنقاط التعلّم
// =====================================================================

const shopFrames = [
  ('frame_gold', 'إطار ذهبي', 150, [Color(0xFFFFD36E), Color(0xFFF29B2E)]),
  ('frame_rainbow', 'إطار قوس قزح', 300, [Color(0xFFFF5FA8), Color(0xFFFFD36E), Color(0xFF22B07D), Color(0xFF4FA3FF)]),
  ('frame_night', 'إطار الليل', 250, [Color(0xFF2B1E46), Color(0xFF8F6BFF)]),
  ('frame_mint', 'إطار النعناع', 120, [Color(0xFF2EC4A6), Color(0xFFB8F2E6)]),
];
const shopVoices = [
  ('voice_deep', 'سُهيل الهادئ', 200, 0.85),
  ('voice_bright', 'سُهيل المرح', 200, 1.25),
];

List<Color>? frameColors(String id) {
  for (final f in shopFrames) {
    if (f.$1 == id) return f.$4;
  }
  return null;
}

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return ListenableBuilder(
      listenable: Extras.I,
      builder: (context, _) {
        final x = Extras.I;
        final balance = s.xp - x.spent;
        Widget buyBtn(String id, int price, VoidCallback onUse, bool inUse) {
          if (x.owned.contains(id)) {
            return inUse ? const Tx('مُستخدم ✓', style: TextStyle(color: MC.teal, fontWeight: FontWeight.w800)) : OutlinedButton(onPressed: onUse, child: const Tx('استخدم'));
          }
          return FilledButton(
            onPressed: balance >= price
                ? () {
                    if (x.buy(id, price, s.xp)) {
                      onUse();
                      snack(context, 'تم الشراء ✓');
                    }
                  }
                : null,
            child: Text('$price ⭐'),
          );
        }

        return PageBody(children: [
          Panel(
            gradient: const LinearGradient(colors: [Color(0xFFFFF0C9), Color(0xFFFFE0EE)]),
            child: Row(children: [
              const Text('⭐', style: TextStyle(fontSize: 34)),
              const SizedBox(width: 10),
              Expanded(child: Tx('رصيدك: $balance نقطة', style: display(20))),
            ]),
          ),
          const SizedBox(height: 14),
          const SectionTitle('إطارات الصورة'),
          for (final (id, name, price, colors) in shopFrames)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                child: ListTile(
                  leading: Container(
                    width: 44,
                    height: 44,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: colors)),
                    child: const CircleAvatar(backgroundColor: Colors.white, child: Text('🙂')),
                  ),
                  title: Tx(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  trailing: buyBtn(id, price, () => x.setFrame(id), x.frame == id),
                ),
              ),
            ),
          const SizedBox(height: 10),
          const SectionTitle('صوت سُهيل'),
          for (final (id, name, price, pitch) in shopVoices)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                child: ListTile(
                  leading: IconButton(
                    icon: const Icon(Icons.play_circle_rounded, color: MC.violet, size: 32),
                    onPressed: () => Voice.I.sayWith('Hello! I am Suhail, your English friend.', tone: pitch),
                  ),
                  title: Tx(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  trailing: buyBtn(id, price, () {
                    x.setPitch(pitch);
                    Voice.I.pitch = pitch;
                  }, x.sohailPitch == pitch),
                ),
              ),
            ),
          if (x.sohailPitch != 1.0)
            TextButton(
              onPressed: () {
                x.setPitch(1.0);
                Voice.I.pitch = 1.0;
              },
              child: const Tx('ارجع إلى صوت سُهيل العادي'),
            ),
          if (x.frame.isNotEmpty) TextButton(onPressed: () => x.setFrame(''), child: const Tx('بلا إطار')),
          const Padding(padding: EdgeInsets.all(8), child: Muted('النقاط التي تنفقها هنا لا تُنقص مستواك ولا ترتيبك؛ هي رصيد للمكافآت فقط.')),
        ]);
      },
    );
  }
}
