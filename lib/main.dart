import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'ai.dart';
import 'cloud.dart';
import 'brand.dart';
import 'characters.dart';
import 'i18n.dart';
import 'placement_data.dart';
import 'screens/account.dart';
import 'screens/dictionary.dart';
import 'screens/calendar.dart';
import 'screens/focus.dart';
import 'screens/kids.dart';
import 'screens/reading_lab.dart';
import 'screens/users.dart';
import 'screens/notes.dart';
import 'screens/progress.dart';
import 'screens/studio.dart';
import 'screens/placement.dart';
import 'screens/practice.dart';
import 'screens/settings.dart';
import 'screens/search.dart';
import 'screens/teacher.dart';
import 'screens/today.dart';
import 'screens/welcome.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';
import 'updater.dart';
import 'film_store.dart';
import 'extras.dart';
import 'reminders.dart';
import 'voice.dart';
import 'mada_widget.dart';
import 'package:home_widget/home_widget.dart';
import 'screens/journey.dart' show JourneyScreen, DailyPlanScreen;
import 'screens/world3d.dart' show Suhail3DScreen;
import 'screens/community.dart' show CommunityScreen;
import 'screens/shop.dart' show frameColors;
import 'word_of_day.dart';
import 'whats_new.dart';

/// رسائل قصيرة من أي مكان في التطبيق (نقاط الجودة، الشهادات…)
final messenger = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.load();
  await Cloud.init();
  await FilmStore.init();
  await startupMigration();
  await Extras.I.load();
  Voice.I.pitch = Extras.I.sohailPitch;
  await Updater.loadPrefs();
  // كل تغيير محلي يُعلَّم للرفع، ويُرفع تلقائيًا عند توفّر الاتصال
  AppState.onChange = () {
    if (Cloud.signedIn) Cloud.markDirty(state);
  };
  AiService.onUsage = state.logAi;
  AiService.allowed = () => state.aiAllowed;
  AppState.toast = (msg) => messenger.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 3)));
  // تقارير الأعطال: أي خطأ غير متوقَّع يُرسل وصفه إلى الخادم لإصلاحه
  final prevOnError = FlutterError.onError;
  FlutterError.onError = (d) {
    prevOnError?.call(d);
    Cloud.reportCrash(d.exception, d.stack, appVersion);
  };
  PlatformDispatcher.instance.onError = (e, st) {
    Cloud.reportCrash(e, st, appVersion);
    return true;
  };
  runApp(MadaApp(state: state));
}

class MadaApp extends StatelessWidget {
  final AppState state;
  const MadaApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) => AppScope(
        state: state,
        child: ListenableBuilder(
          listenable: Listenable.merge([state, Extras.I]),
          builder: (context, _) => MaterialApp(
            title: Brand.nameEn,
            debugShowCheckedModeBanner: false,
            scaffoldMessengerKey: messenger,
            theme: buildTheme(),
            builder: (context, child) {
              uiEn = state.settings.uiLang == 'en';
              final body = Directionality(
                textDirection: uiEn ? TextDirection.ltr : TextDirection.rtl,
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(state.settings.textScale * textBoost * (Extras.I.dyslexia ? 1.12 : 1)),
                    boldText: state.settings.highContrast,
                    highContrast: state.settings.highContrast,
                  ),
                  // وضع عُسر القراءة: مسافات أوسع بين الحروف والأسطر
                  child: Extras.I.dyslexia
                      ? DefaultTextStyle.merge(style: const TextStyle(letterSpacing: 0.9, height: 1.8, wordSpacing: 2.5), child: child!)
                      : child!,
                ),
              );
              // الألوان الفاتحة دائمًا (أُلغي الوضع الداكن)
              return DarkScope(
                dark: false,
                child: state.settings.highContrast ? ColorFiltered(colorFilter: highContrastFilter, child: body) : body,
              );
            },
            home: const HomeShell(),
          ),
        ),
      );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int index = 0;
  final _visited = <int>{0}; // الأقسام تُبنى عند أول زيارة فقط
  bool skipWelcome = false;
  final pager = PageController();
  Timer? _minutes; // يحسب دقائق التعلّم ما دام التطبيق ظاهرًا
  bool _visible = true;
  // الشريطان العلوي والسفلي يختفيان عند النزول ويظهران عند الصعود
  // (ValueNotifier حتى لا تُعاد بناء الصفحات كلها مع كل حركة تمرير)
  final _nav = ValueNotifier<bool>(true);
  double _dragAcc = 0;

  /// يُخفي/يُظهر الشريطين مع أول حركة عمودية واضحة للإصبع (دون انتظار التمرير)
  void _navDrag(Offset d) {
    if (d.dy.abs() <= d.dx.abs()) return; // سحب أفقي (تبديل الصفحات)
    _dragAcc = (_dragAcc.sign == d.dy.sign ? _dragAcc : 0) + d.dy;
    if (_dragAcc < -6) {
      _nav.value = false;
    } else if (_dragAcc > 6) {
      _nav.value = true;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // حدّ أقصى أصغر لذاكرة الصور (الافتراضي ١٠٠ ميجابايت)
    PaintingBinding.instance.imageCache.maximumSizeBytes = 48 << 20;
    // تحميل صور الأقسام مسبقًا حتى تفتح الصفحات فورًا
    // فحص التحديثات و«الجديد في مدى» بعد ثوانٍ من الفتح، حتى لا يبطئ التشغيل
    Future.delayed(const Duration(seconds: 4), () async {
      if (!mounted) return;
      await WhatsNew.showIfUpdated(context);
      if (mounted) Updater.autoCheck(context);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) pushWordWidget(AppScope.read(context));
      if (mounted) pushMadaWidget(AppScope.read(context));
      // تجديد تذكيرات الأيام القادمة بصمت عند كل فتح
      if (mounted && AppScope.read(context).settings.reminder) applyReminder(AppScope.read(context).settings);
    });
    // رابط من إضافة المتصفح: ‎/app/?q=word يفتح القاموس على الكلمة
    if (kIsWeb) {
      final q = Uri.base.queryParameters['q']?.trim();
      if (q != null && q.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) openPage(context, 'القاموس', DictionaryScreen(query: q));
        });
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final img in const [Img.homeBanner, Img.speak, Img.writing, Img.listen, Img.pronounce, Img.grammar, Img.vocab, Img.dictionary,
        Img.reading, Img.stories, Img.ielts, Img.placement, Img.account, Img.growth, Img.leaf, Img.boyFull, Img.star]) {
        precacheImage(AssetImage(img), context);
        final spec = artSpecs[img];
        if (spec != null) {
          precacheImage(AssetImage(spec.bg), context);
          for (final l in spec.layers) {
            precacheImage(AssetImage(l.asset), context);
          }
        }
      }
    });
    var tick = 0;
    _minutes = Timer.periodic(const Duration(minutes: 1), (_) {
      if (_visible && mounted && AppScope.read(context).profile != null) AppScope.read(context).addMinutes(1);
      // مزامنة تلقائية كل ١٠ دقائق والتطبيق ظاهر (توفيرًا لحصة Supabase)
      if (++tick % 10 == 0 && _visible && mounted && Cloud.signedIn) Cloud.sync(AppScope.read(context));
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && Cloud.signedIn) Cloud.sync(AppScope.read(context));
    });
    // الضغط على خانات ويدجيت Mada في الشاشة الرئيسية
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _widgetSub = HomeWidget.widgetClicked.listen(_onWidget);
      HomeWidget.initiallyLaunchedFromHomeWidget().then((u) {
        if (u != null) WidgetsBinding.instance.addPostFrameCallback((_) => _onWidget(u));
      }).catchError((_) {});
    }
  }

  StreamSubscription<Uri?>? _widgetSub;

  Future<void> _onWidget(Uri? u) async {
    if (u == null || !mounted) return;
    switch (u.host) {
      case 'speak':
        final w = await widgetCurrentWord();
        if (w != null) Voice.I.say(w);
      case 'plan':
        openPage(context, 'خطة اليوم', const DailyPlanScreen());
      case 'journey':
        openPage(context, 'رحلتي', const JourneyScreen());
      case 'league':
        openPage(context, 'المجتمع', const CommunityScreen());
      case 'suhail':
        openPage(context, 'سُهيل', const Suhail3DScreen());
      case 'word':
        final w = await widgetCurrentWord();
        if (w != null && mounted) openPage(context, 'القاموس', DictionaryScreen(query: w));
      default:
        break;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    _visible = st == AppLifecycleState.resumed;
    if (st == AppLifecycleState.paused) {
      // نُفرغ ذاكرة الصور فور الخروج: التطبيق يترك الذاكرة للشاشة الرئيسية
      // فلا يضطر النظام لإعادة بنائها (وهو سبب اختفاء الويدجيت لحظات)
      PaintingBinding.instance.imageCache
        ..clear()
        ..clearLiveImages();
    }
    if (mounted && st == AppLifecycleState.paused) pushMadaWidget(AppScope.read(context), delay: const Duration(milliseconds: 2500));
    if (st == AppLifecycleState.resumed) cancelPendingWidget();
    // عند العودة إلى التطبيق أو الخروج منه: نزامن
    if (Cloud.signedIn && mounted && (st == AppLifecycleState.resumed || st == AppLifecycleState.paused)) Cloud.sync(AppScope.read(context));
  }

  /// اختصارات لوحة المفاتيح على الحاسوب
  Map<ShortcutActivator, VoidCallback> get _keys => {
        for (var i = 0; i < 5; i++) SingleActivator(LogicalKeyboardKey(LogicalKeyboardKey.digit1.keyId + i), control: true): () => go(i),
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () => go(3),
        const SingleActivator(LogicalKeyboardKey.comma, control: true): openSettings,
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): () => openPage(context, 'بحث', const SearchScreen()),
        const SingleActivator(LogicalKeyboardKey.keyF, control: true, shift: true): () =>
            Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const FocusScreen())),
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): () => openPage(context, 'ملاحظاتي', const NotesScreen()),
        const SingleActivator(LogicalKeyboardKey.keyL, control: true): () => openPage(context, 'مختبر سُهيل', const StudioScreen()),
        const SingleActivator(LogicalKeyboardKey.keyP, control: true): () => openPage(context, 'مركز التقدّم', const ProgressScreen()),
        const SingleActivator(LogicalKeyboardKey.slash, control: true): _showKeys,
        const SingleActivator(LogicalKeyboardKey.keyR, control: true): () => openPage(context, 'القراءة المتدرّجة', const ReadingLabScreen()),
        const SingleActivator(LogicalKeyboardKey.keyD, control: true): () => openPage(context, 'تقويم التعلّم', const CalendarScreen()),
        const SingleActivator(LogicalKeyboardKey.keyU, control: true): () => showUsersSheet(context),
      };

  void _showKeys() => showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Tx('اختصارات لوحة المفاتيح'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final k in const [
              ('Ctrl + 1…5', 'التنقّل بين الأقسام الخمسة'),
              ('Ctrl + K', 'القاموس'),
              ('Ctrl + F', 'البحث في التطبيق كله'),
              ('Ctrl + L', 'مختبر سُهيل'),
              ('Ctrl + P', 'مركز التقدّم'),
              ('Ctrl + N', 'ملاحظاتي'),
              ('Ctrl + R', 'القراءة المتدرّجة'),
              ('Ctrl + D', 'تقويم التعلّم'),
              ('Ctrl + U', 'تبديل المتعلّم'),
              ('Ctrl + Shift + F', 'وضع التركيز'),
              ('Ctrl + ,', 'الإعدادات'),
              ('Ctrl + /', 'هذه القائمة'),
            ])
              ListTile(
                dense: true,
                title: Text(k.$2),
                trailing: Text(k.$1, textDirection: TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
          ]),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Tx('حسنًا'))],
        ),
      );

  // ترتيب التبويبات
  static const dests = [
    (Icons.home_outlined, Icons.home_rounded, 'الرئيسية'),
    (Icons.school_outlined, Icons.school_rounded, 'التعلّم'),
    (Icons.psychology_outlined, Icons.psychology_rounded, 'المدرّس'),
    (Icons.translate_outlined, Icons.translate_rounded, 'القاموس'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'حسابي'),
  ];

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _minutes?.cancel();
    _widgetSub?.cancel();
    _nav.dispose();
    pager.dispose();
    super.dispose();
  }

  void go(int i) {
    if (i == index) return;
    final far = (i - index).abs() > 1;
    setState(() {
      index = i;
      _visited.add(i);
      _nav.value = true;
    });
    if (pager.hasClients) {
      if (far) {
        pager.jumpToPage(i);
      } else {
        pager.animateToPage(i, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
      }
    }
  }

  void openSettings() =>
      openPage(context, 'الإعدادات', SettingsScreen(onDone: () => Navigator.of(context).maybePop()));

  Future<void> _startPlacement() async {
    final s = AppScope.read(context);
    final lvl = await openPage<String>(context, 'اختبار المستوى', const PlacementScreen());
    if (lvl == null || !mounted) return;
    s.saveProfile(Profile(level: lvl));
    snack(context, 'مستواك: ${levelAr[lvl]}. يمكنك إكمال بياناتك من «الإعدادات».');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);

    if (s.profile == null && !skipWelcome) {
      return WelcomeScreen(
        onPlacement: _startPlacement,
        onManual: () {
          setState(() => skipWelcome = true);
          WidgetsBinding.instance.addPostFrameCallback((_) => openSettings());
        },
      );
    }

    // وضع الصغار: واجهة مبسّطة وآمنة
    if (s.isKid) {
      return KidsShell(onParent: openSettings, onUsers: () => showUsersSheet(context));
    }

    final pages = [
      TodayScreen(onGo: go),
      const PracticeScreen(),
      const TeacherScreen(),
      const DictionaryScreen(),
      AccountScreen(onSettings: openSettings),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final appBar = PreferredSize(
      preferredSize: Size.fromHeight(wide ? 84 : 76),
      child: _TopCapsule(
        wide: wide,
        title: dests[index].$3,
        icon: dests[index].$2,
        streak: s.streak,
        xp: s.xp,
        onSettings: openSettings,
        onSearch: () => openPage(context, 'بحث', const SearchScreen()),
        avatar: Tooltip(
          message: s.users.length > 1 ? 'حسابي · اضغط مطوّلًا لتبديل المتعلّم' : 'حسابي',
          child: GestureDetector(onTap: () => go(4), onLongPress: () => showUsersSheet(context), child: UserAvatar(size: wide ? 44 : 38, profile: s.profile)),
        ),
      ),
    );

    final Widget body;
    if (wide) {
      body = Row(children: [
        _SideRail(index: index, onTap: go, items: dests, onSettings: openSettings),
        Expanded(
          child: Stack(fit: StackFit.expand, children: [
            for (var i = 0; i < pages.length; i++)
              if (_visited.contains(i))
                KeyedSubtree(
                  key: ValueKey('page$i'),
                  // الأقسام المخفية لا تُرسم ولا تتحرك رسومها، فلا تستهلك المعالج
                  child: Offstage(offstage: i != index, child: TickerMode(enabled: i == index, child: pages[i])),
                ),
          ]),
        ),
      ]);
    } else {
      // على الهاتف: التنقل بين الأقسام بالسحب يمينًا ويسارًا
      body = PageView(
        controller: pager,
        onPageChanged: (i) => setState(() {
          index = i;
          _visited.add(i);
          _nav.value = true;
        }),
        children: [
          for (var i = 0; i < pages.length; i++) _KeepAlive(child: TickerMode(enabled: i == index, child: pages[i])),
        ],
      );
    }

    return PopScope(
      // زر الرجوع: من أي قسم يعود إلى الرئيسية، ومن الرئيسية يخرج من التطبيق
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) go(0);
      },
      child: CallbackShortcuts(
        bindings: _keys,
        child: Focus(
          autofocus: true,
          child: Scaffold(
            appBar: wide ? appBar : null,
            extendBody: !wide,
            body: wide
                ? body
                : NotificationListener<UserScrollNotification>(
                    onNotification: (n) {
                      // في أعلى الصفحة يظهر الشريطان دائمًا
                      if (n.metrics.axis == Axis.vertical && n.direction == ScrollDirection.idle && n.metrics.pixels <= 0) _nav.value = true;
                      return false;
                    },
                    child: Column(children: [
                      // الشريط العلوي ينطوي لأعلى مع اختفاء الشريط السفلي
                      ValueListenableBuilder<bool>(
                        valueListenable: _nav,
                        builder: (context, shown, child) => TweenAnimationBuilder<double>(
                          tween: Tween(end: shown ? 1 : 0),
                          duration: const Duration(milliseconds: 170),
                          curve: Curves.easeOutCubic,
                          child: child,
                          builder: (context, f, child) => Padding(
                            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top * (1 - f)),
                            child: ClipRect(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                heightFactor: f,
                                child: Opacity(opacity: f.clamp(0.0, 1.0), child: child),
                              ),
                            ),
                          ),
                        ),
                        child: SizedBox(height: appBar.preferredSize.height + MediaQuery.paddingOf(context).top, child: appBar),
                      ),
                      Expanded(
                        // حركة الإصبع في أي مكان: لأعلى يُخفي الشريطين فورًا، ولأسفل يُظهرهما
                        child: Listener(
                          onPointerMove: (e) => _navDrag(e.delta),
                          child: MediaQuery.removePadding(context: context, removeTop: true, child: body),
                        ),
                      ),
                    ]),
                  ),
            bottomNavigationBar: wide
                ? null
                : ValueListenableBuilder<bool>(
                    valueListenable: _nav,
                    child: _CandyNav(index: index, onTap: go, items: dests),
                    builder: (context, shown, child) => AnimatedSlide(
                      offset: shown ? Offset.zero : const Offset(0, 1.3),
                      duration: const Duration(milliseconds: 170),
                      curve: Curves.easeOutCubic,
                      child: AnimatedOpacity(
                        opacity: shown ? 1 : 0,
                        duration: const Duration(milliseconds: 150),
                        child: IgnorePointer(ignoring: !shown, child: child),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// 🎀 الشريط العلوي: كبسولة وردية شفافة تجمع اسم القسم والتاريخ والإنجازات والإعدادات والصورة
class _TopCapsule extends StatelessWidget {
  final bool wide;
  final String title;
  final IconData icon;
  final int streak, xp;
  final VoidCallback onSettings, onSearch;
  final Widget avatar;
  const _TopCapsule({required this.wide, required this.title, required this.icon, required this.streak, required this.xp, required this.onSettings, required this.onSearch, required this.avatar});

  static const _days = ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
  static const _months = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];

  String _greet() {
    final h = DateTime.now().hour;
    return h < 12 ? 'صباح الخير' : h < 18 ? 'نهارك سعيد' : 'مساء الخير';
  }

  Widget _pill(String text, IconData ic, Color fg) => Container(
        margin: const EdgeInsetsDirectional.only(start: 6),
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.72), borderRadius: BorderRadius.circular(99)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(ic, size: 17, color: fg),
          const SizedBox(width: 4),
          Text(text, style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 13.5)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final date = '${_days[now.weekday - 1]} ${now.day} ${_months[now.month - 1]}';
    return Material(
      color: MC.bg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(wide ? 20 : 10, 8, wide ? 20 : 10, 6),
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 8, 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              gradient: LinearGradient(colors: [
                const Color(0xFFFF9BC9).withValues(alpha: 0.30),
                const Color(0xFFFFC7DF).withValues(alpha: 0.22),
                const Color(0xFFC9B8FF).withValues(alpha: 0.25),
              ]),
              border: Border.all(color: Colors.white.withValues(alpha: 0.9), width: 1.4),
              boxShadow: const [BoxShadow(color: Color(0x26FF7AB6), blurRadius: 22, offset: Offset(0, 8))],
            ),
            child: Row(children: [
              Container(
                width: wide ? 50 : 44,
                height: wide ? 50 : 44,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [Color(0xFFFF9BC9), Color(0xFF9FB4FF)]),
                  boxShadow: [BoxShadow(color: Color(0x40FF7AB6), blurRadius: 10, offset: Offset(0, 4))],
                ),
                child: wide ? Icon(icon, color: Colors.white, size: 25) : const Center(child: Sohail(size: 34, talking: false)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(wide ? tr(title) : Brand.nameEn,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: display(wide ? 22 : 20, color: MC.ink, weight: FontWeight.w800, height: 1.15)),
                  Text('${tr(_greet())} · $date',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: MC.muted, fontWeight: FontWeight.w600)),
                ]),
              ),
              _pill('$streak', Icons.local_fire_department_rounded, MC.coral),
              if (wide || MediaQuery.sizeOf(context).width > 380) _pill('$xp', Icons.star_rounded, MC.teal),
              const SizedBox(width: 4),
              Material(
                color: Colors.white.withValues(alpha: 0.72),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: tr('بحث'),
                  visualDensity: VisualDensity.compact,
                  onPressed: onSearch,
                  icon: const Icon(Icons.search_rounded, color: MC.muted, size: 21),
                ),
              ),
              const SizedBox(width: 4),
              Material(
                color: Colors.white.withValues(alpha: 0.72),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: tr('الإعدادات'),
                  visualDensity: VisualDensity.compact,
                  onPressed: onSettings,
                  icon: const Icon(Icons.settings_rounded, color: MC.muted, size: 21),
                ),
              ),
              const SizedBox(width: 6),
              // إطار الصورة (يُشترى من متجر النقاط)
              ListenableBuilder(
                listenable: Extras.I,
                builder: (_, __) => Container(
                  padding: EdgeInsets.all(Extras.I.frame.isEmpty ? 2 : 3.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: frameColors(Extras.I.frame) ?? const [Color(0xFFFF9BC9), Color(0xFF9FB4FF)]),
                  ),
                  child: avatar,
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// 🍬 شريط التنقل السفلي: كبسولة بيضاء عائمة، والقسم النشط دائرة بتدرّج «غزل البنات»
class _CandyNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final List<(IconData, IconData, String)> items;
  const _CandyNav({required this.index, required this.onTap, required this.items});

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
          child: Container(
            height: 68,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(34),
              boxShadow: const [BoxShadow(color: Color(0x4DB58CDC), blurRadius: 30, offset: Offset(0, 10))],
            ),
            child: Row(children: [
              for (final (i, d) in items.indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    label: tr(d.$3),
                    child: InkResponse(
                      onTap: () => onTap(i),
                      radius: 30,
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 320),
                          curve: Curves.easeOutBack,
                          width: i == index ? 48 : 36,
                          height: i == index ? 48 : 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: i == index ? const LinearGradient(colors: [Color(0xFFFF9BC9), Color(0xFF9FB4FF)]) : null,
                            boxShadow: i == index
                                ? const [BoxShadow(color: Color(0x59FF7AB6), blurRadius: 14, offset: Offset(0, 6))]
                                : null,
                          ),
                          child: Icon(i == index ? d.$2 : d.$1, color: i == index ? Colors.white : MC.muted, size: 24),
                        ),
                        if (i != index)
                          Text(tr(d.$3), style: const TextStyle(fontSize: 10.5, color: MC.muted, fontWeight: FontWeight.w600, height: 1.3)),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      );
}

/// يحفظ حالة كل قسم عند السحب بين الأقسام
class _KeepAlive extends StatefulWidget {
  final Widget child;
  const _KeepAlive({required this.child});
  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// 🍬 الشريط الجانبي على الحاسوب: لوحة بيضاء بفقاعات «غزل البنات»، وسُهيل متحرك،
/// وعناصر بأيقونات دائرية ملوّنة، والنشط كبسولة متدرّجة، وبطاقة المتعلّم في الأسفل.
class _SideRail extends StatefulWidget {
  final int index;
  final ValueChanged<int> onTap;
  final List<(IconData, IconData, String)> items;
  final VoidCallback onSettings;
  const _SideRail({required this.index, required this.onTap, required this.items, required this.onSettings});
  @override
  State<_SideRail> createState() => _SideRailState();
}

class _SideRailState extends State<_SideRail> with SingleTickerProviderStateMixin {
  late final AnimationController tw = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();

  static const _tint = [MC.coral, MC.teal, MC.sky, MC.peach, MC.mint];
  static const _subs = ['لوحة اليوم', 'المسارات والمهارات', 'اسأل أي سؤال', 'القاموس والترجمة', 'تقدّمي وملفي'];

  @override
  void dispose() {
    tw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final full = MediaQuery.sizeOf(context).width >= 1200;
    final w = full ? 264.0 : 116.0;
    return Container(
      width: w,
      margin: const EdgeInsetsDirectional.only(start: 14, bottom: 14, top: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(34),
        boxShadow: const [BoxShadow(color: Color(0x40B58CDC), blurRadius: 34, offset: Offset(0, 14))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        // نجوم متلألئة في الخلفية
        Positioned.fill(
          child: RepaintBoundary(child: CustomPaint(painter: _Twinkle(tw))),
        ),
        // فقاعتا «غزل البنات» خلف الشعار
        const Positioned(top: -70, left: -60, child: _Blob(190, Color(0xFFFFD1E8))),
        const Positioned(top: -30, right: -70, child: _Blob(170, Color(0xFFCDE7FF))),
        Column(children: [
          const SizedBox(height: 20),
          // الشعار
          if (full)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(children: [
                const Sohail(size: 58),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ShaderMask(
                      shaderCallback: (r) => const LinearGradient(colors: [MC.coral, MC.teal]).createShader(r),
                      child: Text(Brand.nameEn, style: display(40, color: Colors.white, weight: FontWeight.w800, height: 1.1)),
                    ),
                    Text('MADA · ENGLISH', style: enText(10.5, color: MC.muted, weight: FontWeight.w600).copyWith(letterSpacing: 3)),
                  ]),
                ),
              ]),
            )
          else
            const Sohail(size: 56),
          const SizedBox(height: 22),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: full ? 14 : 10),
              child: Column(children: [
                for (final (i, d) in widget.items.indexed)
                  _RailItem(
                    selected: i == widget.index,
                    full: full,
                    icon: d.$1,
                    iconOn: d.$2,
                    label: tr(d.$3),
                    sub: _subs[i % _subs.length],
                    tint: _tint[i % _tint.length],
                    onTap: () => widget.onTap(i),
                  ),
              ]),
            ),
          ),
          // بطاقة المتعلّم
          Padding(
            padding: EdgeInsets.all(full ? 14 : 10),
            child: full
                ? Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFFFE3F1), Color(0xFFE6E0FF)]),
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [
                        GestureDetector(onTap: () => widget.onTap(4), child: UserAvatar(size: 44, profile: s.profile)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(
                              (s.profile?.name.trim().isNotEmpty ?? false) ? s.profile!.name.trim() : 'متعلّم مدى',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: MC.ink, fontWeight: FontWeight.w800),
                            ),
                            Text(levelAr[s.profile?.level ?? ''] ?? '', style: const TextStyle(color: MC.teal, fontSize: 12)),
                          ]),
                        ),
                        IconButton(
                          tooltip: 'الإعدادات',
                          onPressed: widget.onSettings,
                          icon: const Icon(Icons.settings_rounded, color: MC.muted),
                        ),
                      ]),
                      const SizedBox(height: 10),
                      Row(children: [
                        const Tx('هدف الأسبوع', style: TextStyle(color: MC.body, fontSize: 11.5)),
                        const Spacer(),
                        Text('${s.weekXp}/150', textDirection: TextDirection.ltr, style: const TextStyle(color: MC.ink, fontSize: 11.5, fontWeight: FontWeight.w700)),
                      ]),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: LinearProgressIndicator(
                          value: (s.weekXp / 150).clamp(0, 1).toDouble(),
                          minHeight: 7,
                          backgroundColor: Colors.white,
                          valueColor: const AlwaysStoppedAnimation(MC.coral),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(child: _stat(Icons.local_fire_department_rounded, '${s.streak}', MC.coral)),
                        const SizedBox(width: 8),
                        Expanded(child: _stat(Icons.star_rounded, '${s.xp}', MC.teal)),
                      ]),
                    ]),
                  )
                : Column(children: [
                    _stat(Icons.local_fire_department_rounded, '${s.streak}', MC.coral),
                    const SizedBox(height: 8),
                    GestureDetector(onTap: () => widget.onTap(4), child: UserAvatar(size: 46, profile: s.profile)),
                  ]),
          ),
        ]),
      ]),
    );
  }

  Widget _stat(IconData i, String v, Color c) => Container(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(99)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
            Icon(i, color: c, size: 17),
            const SizedBox(width: 4),
            Text(v, style: TextStyle(color: c, fontWeight: FontWeight.w800)),
          ]),
      );


}

/// فقاعة لون ناعمة
class _Blob extends StatelessWidget {
  final double size;
  final Color color;
  const _Blob(this.size, this.color);
  @override
  Widget build(BuildContext context) =>
      Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: color));
}

/// نقاط سكّرية ملوّنة تتلألأ ببطء
class _Twinkle extends CustomPainter {
  final Animation<double> anim;
  // يُعاد رسم النجوم وحدها مع الحركة، دون إعادة بناء الشريط
  _Twinkle(this.anim) : super(repaint: anim);
  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    final rnd = math.Random(11);
    for (var k = 0; k < 38; k++) {
      final p = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      final a = 0.15 + 0.6 * (0.5 + 0.5 * math.sin(2 * math.pi * (t + k / 9)));
      const cs = [Color(0xFFFFB5D8), Color(0xFFC9B6FF), Color(0xFFA8D8FF)];
      canvas.drawCircle(p, 1 + rnd.nextDouble() * 1.6, Paint()..color = cs[k % 3].withValues(alpha: a * 0.8));
    }
  }

  @override
  bool shouldRepaint(_Twinkle o) => o.anim != anim;
}

/// عنصر في الشريط الجانبي بحالة مرور مستقلة: المرور بالماوس يعيد رسم العنصر وحده لا الشريط كله
class _RailItem extends StatefulWidget {
  final bool selected, full;
  final IconData icon, iconOn;
  final String label, sub;
  final Color tint;
  final VoidCallback onTap;
  const _RailItem({
    required this.selected,
    required this.full,
    required this.icon,
    required this.iconOn,
    required this.label,
    required this.sub,
    required this.tint,
    required this.onTap,
  });
  @override
  State<_RailItem> createState() => _RailItemState();
}

class _RailItemState extends State<_RailItem> {
  bool hover = false;

  @override
  Widget build(BuildContext context) {
    final sel = widget.selected;
    final hov = hover && !sel;
    final full = widget.full;
    final tile = Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: sel ? Colors.white : widget.tint.withValues(alpha: hov ? 0.26 : 0.16), shape: BoxShape.circle),
      child: Icon(sel ? widget.iconOn : widget.icon, color: sel ? MC.coral : widget.tint, size: 24),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Semantics(
        button: true,
        selected: sel,
        label: widget.label,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => hover = true),
          onExit: (_) => setState(() => hover = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            // يُنفَّذ الانتقال لحظة الضغط لاستجابة أسرع
            onTapDown: (_) => widget.onTap(),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: full ? 10 : 0, vertical: full ? 8 : 10),
              decoration: BoxDecoration(
                gradient: sel ? const LinearGradient(colors: [Color(0xFFFF9BC9), Color(0xFFA9B6FF)]) : null,
                color: sel ? null : (hov ? MC.bg : Colors.transparent),
                borderRadius: BorderRadius.circular(26),
                boxShadow: sel ? const [BoxShadow(color: Color(0x4DFF7AB6), blurRadius: 18, offset: Offset(0, 8))] : null,
              ),
              child: full
                  ? Row(children: [
                      tile,
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(widget.label,
                              style: TextStyle(color: sel ? Colors.white : MC.ink, fontSize: 15.5, fontWeight: sel ? FontWeight.w800 : FontWeight.w600)),
                          Text(tr(widget.sub), style: TextStyle(color: sel ? Colors.white.withValues(alpha: 0.85) : MC.muted, fontSize: 11.5)),
                        ]),
                      ),
                      if (sel) const Icon(Icons.chevron_left_rounded, color: Colors.white),
                    ])
                  : Column(children: [
                      tile,
                      const SizedBox(height: 6),
                      Text(widget.label,
                          style: TextStyle(color: sel ? Colors.white : MC.body, fontSize: 12.5, fontWeight: sel ? FontWeight.w800 : FontWeight.w500)),
                    ]),
            ),
          ),
        ),
      ),
    );
  }
}
