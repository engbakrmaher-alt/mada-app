import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// =====================================================================
// 🎨 هوية «مدى»: الألوان والتدرجات والخطوط. غيّر من هنا وكل التطبيق يتغير.
// =====================================================================

// الهوية: «غزل البنات» · بمبي ولافندر وسماوي سكّرية ناعمة على خلفية وردية فاتحة
// (أسماء الألوان القديمة باقية حتى لا تتغير الشاشات، لكن قيمها الجديدة هنا)
class MC {
  static const night = Color(0xFF2E2140); // بنفسجي داكن جدًا للخلفيات الداكنة
  static const deep = Color(0xFF6A4BC4); // لافندر عميق: اللون الأساسي للعناوين والخلفيات
  static const teal = Color(0xFF8E5CF0); // لافندر: أزرار وعناصر نشطة
  static const sea = Color(0xFFFF7AB6); // بمبي
  static const tealSoft = Color(0xFFF1E8FF);
  static const tealText = Color(0xFFEDE3FF); // نص فاتح فوق اللافندر
  static const rim = Color(0xFFD9C6FF);

  // ذهبي سكّري للنقاط والنجوم
  static const gold = Color(0xFFFFC94D);
  static const goldLight = Color(0xFFFFDE7A);
  static const goldPale = Color(0xFFFFF0B8);
  static const goldDeep = Color(0xFFF2A516);
  static const goldSoft = Color(0xFFFFF6DC);
  static const goldText = Color(0xFF8A5A00);

  static const coral = Color(0xFFFF5FA8); // بمبي قوي
  static const coralLight = Color(0xFFFF9BC9);
  static const coralSoft = Color(0xFFFFE3F1);

  static const mint = Color(0xFF2EC4A0); // نعناعي للنجاح
  static const mintSoft = Color(0xFFDDF7EF);
  static const plum = Color(0xFF5B3FA8);
  static const violet = Color(0xFFB57BFF);
  static const sky = Color(0xFF5FB8FF);
  static const skySoft = Color(0xFFDDF3FF);
  static const peach = Color(0xFFF29B2E);
  static const peachSoft = Color(0xFFFFF0D9);

  static const ok = Color(0xFF16A37F);
  static const bad = Color(0xFFE0245E);

  static const ink = Color(0xFF4A3B5C); // نص أساسي بنفسجي داكن
  static const body = Color(0xFF5E4F73);
  static const muted = Color(0xFF9787AD);
  static const bg = Color(0xFFFFF9FD); // أبيض وردي
  static const line = Color(0xFFF1E4F5);
}

class MG {
  static const ocean = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF05FA6), Color(0xFFA66BF2), Color(0xFF6D8BF5)],
    stops: [0, 0.55, 1],
  );
  static const gold = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [MC.goldPale, MC.gold, MC.goldDeep],
    stops: [0, 0.55, 1],
  );
  static const goldSoft = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFF5DA), Color(0xFFFFE6A8)],
  );
  static const coral = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF8FC4), MC.coral],
  );
  static const mint = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [MC.mint, Color(0xFF6FE0C2)],
  );
  static const plum = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [MC.plum, MC.violet],
  );
  static const ink = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4A3B5C), MC.night],
  );
  static const royal = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [MC.teal, MC.sea],
  );
  /// تدرّج «غزل البنات»: بمبي إلى سماوي فاتح
  static const candy = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFB5D8), Color(0xFFB5C8FF)],
  );
  static const welcome = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [MC.night, Color(0xFF5B3FA8), Color(0xFFC0569A)],
    stops: [0, 0.5, 1],
  );
}

class MS {
  static const soft = [BoxShadow(color: Color(0x1FB58CDC), blurRadius: 22, offset: Offset(0, 8))];
  static List<BoxShadow> glow(Color c) =>
      [BoxShadow(color: c.withValues(alpha: 0.3), blurRadius: 28, offset: const Offset(0, 12))];
}

class AppSizes {
  static const double radius = 26;
  static const double maxWidth = double.infinity; // الصفحات تملأ عرض النافذة كله
}

/// تكبير كل الخطوط في التطبيق (1.0 = الحجم العادي)
const double textBoost = 1.0;

// الخطوط
/// خط العناوين: «بلو بهيجان» المستدير المرح
TextStyle display(double size, {FontWeight weight = FontWeight.w700, Color? color, double? height}) =>
    GoogleFonts.getFont('Baloo Bhaijaan 2', fontSize: size, fontWeight: weight, color: color, height: height);

TextStyle enText(double size, {FontWeight weight = FontWeight.w500, Color? color, double? height}) =>
    GoogleFonts.getFont('Inter', fontSize: size, fontWeight: weight, color: color, height: height);

TextStyle ruqaa(double size, {Color? color}) =>
    GoogleFonts.getFont('Aref Ruqaa', fontSize: size, fontWeight: FontWeight.w700, color: color, height: 1.2);

// للتوافق مع الشاشات القديمة
Color paperOf(BuildContext c) => Colors.white;
Color lineOf(BuildContext c) => MC.line;
Color mutedOf(BuildContext c) => MC.muted;

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: MC.teal,
    brightness: Brightness.light,
    primary: MC.teal,
    onPrimary: Colors.white,
    secondary: MC.coral,
    surface: MC.bg,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(99));
  return base.copyWith(
    scaffoldBackgroundColor: MC.bg,
    // انتقال خفيف وسريع بين الصفحات (أسرع من التكبير الافتراضي على ويندوز)
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.windows: _QuickFade(),
      TargetPlatform.linux: _QuickFade(),
      TargetPlatform.macOS: _QuickFade(),
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
    }),
    textTheme: GoogleFonts.getTextTheme('Baloo Bhaijaan 2', base.textTheme)
        .apply(bodyColor: MC.ink, displayColor: MC.ink),
    appBarTheme: const AppBarTheme(backgroundColor: MC.bg, foregroundColor: MC.ink, elevation: 0, scrolledUnderElevation: 0),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 50),
        shape: shape,
        backgroundColor: MC.teal,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: shape,
        foregroundColor: MC.ink,
        side: const BorderSide(color: MC.line, width: 1.5),
        backgroundColor: Colors.white,
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: MC.teal, textStyle: const TextStyle(fontWeight: FontWeight.w700)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: const BorderSide(color: MC.line)),
      enabledBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: const BorderSide(color: MC.line)),
      focusedBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: const BorderSide(color: MC.teal, width: 2)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: MC.tealSoft,
      surfaceTintColor: Colors.white,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
            color: s.contains(WidgetState.selected) ? MC.teal : MC.muted,
          )),
      iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(color: s.contains(WidgetState.selected) ? MC.teal : MC.muted)),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: Colors.white,
      indicatorColor: MC.tealSoft,
      selectedIconTheme: IconThemeData(color: MC.teal),
      unselectedIconTheme: IconThemeData(color: MC.muted),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
      side: BorderSide.none,
      backgroundColor: Colors.white,
      selectedColor: MC.teal,
      labelStyle: const TextStyle(color: MC.ink),
      secondaryLabelStyle: const TextStyle(color: Colors.white),
      checkmarkColor: Colors.white,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: MC.ink,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
  );
}

/// أسماء قديمة للألوان (للتوافق مع بعض الشاشات)
class AppColors {
  static const passport = MC.teal;
  static const passportDark = MC.deep;
  static const stamp = MC.coral;
  static const gold = MC.gold;
  static const ok = MC.ok;
  static const bad = MC.bad;
}


// =====================================================================
// 🌙 الوضع الداكن: نقلب الإضاءة مع الإبقاء على الألوان (عكس ذكي)،
// ونعيد الصور والأفلام والشخصيات إلى ألوانها الأصلية بـ KeepColors.
// =====================================================================
const smartInvert = ColorFilter.matrix(<double>[
  0.574, -1.430, -0.144, 0, 255, //
  -0.426, -0.430, -0.144, 0, 255, //
  -0.426, -1.430, 0.856, 0, 255, //
  0, 0, 0, 1, 0,
]);

class DarkScope extends InheritedWidget {
  final bool dark;
  const DarkScope({super.key, required this.dark, required super.child});
  static bool of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<DarkScope>()?.dark ?? false;
  @override
  bool updateShouldNotify(DarkScope old) => old.dark != dark;
}

class _Kept extends InheritedWidget {
  const _Kept({required super.child});
  @override
  bool updateShouldNotify(_Kept old) => false;
}

/// يُبقي الصور والأفلام والشخصيات بألوانها الأصلية في الوضع الداكن
class KeepColors extends StatelessWidget {
  final Widget child;
  const KeepColors({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    if (!DarkScope.of(context) || context.dependOnInheritedWidgetOfExactType<_Kept>() != null) return child;
    return ColorFiltered(colorFilter: smartInvert, child: _Kept(child: child));
  }
}


/// التباين العالي: يزيد الفرق بين الألوان الفاتحة والداكنة مع الحفاظ على الألوان
const highContrastFilter = ColorFilter.matrix(<double>[
  1.35, 0, 0, 0, -30, //
  0, 1.35, 0, 0, -30, //
  0, 0, 1.35, 0, -30, //
  0, 0, 0, 1, 0,
]);


/// انتقال تلاشٍ قصير جدًا بين الصفحات على الحاسوب
class _QuickFade extends PageTransitionsBuilder {
  const _QuickFade();
  // ignore: override_on_non_overriding_member
  Duration get transitionDuration => const Duration(milliseconds: 140);
  // ignore: override_on_non_overriding_member
  Duration get reverseTransitionDuration => const Duration(milliseconds: 110);
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) =>
      FadeTransition(opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut), child: child);
}
