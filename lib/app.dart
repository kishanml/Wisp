import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'core/theme_controller.dart';
import 'screens/home_screen.dart';
import 'screens/join_screen.dart';
import 'screens/login_screen.dart';
import 'screens/public_view_screen.dart';
import 'state/app_state.dart';

class WispApp extends StatelessWidget {
  const WispApp({super.key, this.state, this.theme, this.initialRoute});

  /// Lets a test, or a deep-link debug run, start from a known store and
  /// a known route. Production passes neither.
  final AppState? state;

  /// Null means "whatever the platform opened us with" — the browser's
  /// path on the web, the deep link on Android. Setting it to '/' here
  /// would throw that away and always land on the groups list.
  final String? initialRoute;

  /// Production passes one loaded from storage. Tests and the first
  /// frame get a fresh one, which follows the phone.
  final ThemeController? theme;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>(create: (_) => state ?? AppState()),
        ChangeNotifierProvider<ThemeController>(
          create: (_) => theme ?? ThemeController(),
        ),
      ],
      child: _ThemedApp(initialRoute: initialRoute),
    );
  }
}

/// Rebuilds the whole app when the palette changes.
///
/// The colours are global rather than threaded through a context, so a
/// switch is only visible once something above every screen rebuilds —
/// which is exactly what this does.
class _ThemedApp extends StatefulWidget {
  const _ThemedApp({this.initialRoute});

  final String? initialRoute;

  @override
  State<_ThemedApp> createState() => _ThemedAppState();
}

class _ThemedAppState extends State<_ThemedApp> with WidgetsBindingObserver {
  late final ThemeController _theme = context.read<ThemeController>();
  late bool _wasDark;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _theme.prime(WidgetsBinding.instance.platformDispatcher.platformBrightness);
    _wasDark = _theme.isDark;
    _theme.addListener(_repaintEverything);
  }

  @override
  void dispose() {
    _theme.removeListener(_repaintEverything);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Rebuilds every widget in the app after a theme switch.
  ///
  /// The palette is read straight from [KColors], not through a
  /// context, so nothing registers a dependency on it — and Flutter only
  /// rebuilds what depends on something that changed. Rebuilding
  /// MaterialApp with a new theme reaches the widgets that read Theme
  /// (the page background) and stops there. Every card, text style and
  /// bar kept its old colour: a dark page under cream cards, dark text
  /// on a dark page.
  ///
  /// Marking every element dirty is what a hot reload does. It keeps
  /// all state — the navigation stack, scroll positions, half-typed
  /// text — and costs one full rebuild, once, on a switch somebody
  /// makes perhaps twice a day. Routes below the top one are included,
  /// so the screen you go back to is right as well.
  void _repaintEverything() {
    final dark = _theme.isDark;
    if (dark == _wasDark) return;
    _wasDark = dark;

    void mark(Element element) {
      element.markNeedsBuild();
      element.visitChildren(mark);
    }

    (context as Element).visitChildren(mark);
  }

  /// The phone was switched to dark (or back) while the app was open.
  @override
  void didChangePlatformBrightness() {
    context.read<ThemeController>().platformBrightnessChanged(
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ThemeController>();
    final dark = controller.isDark;

    // The status and navigation bars are drawn by the system, so they
    // have to be told separately — otherwise dark mode leaves a cream
    // navigation bar and black icons on a near-black screen.
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: KColors.cream,
        systemNavigationBarIconBrightness: dark
            ? Brightness.light
            : Brightness.dark,
      ),
    );

    return MaterialApp(
      title: 'Wisp',
      debugShowCheckedModeBanner: false,
      theme: buildWispTheme(),
      initialRoute: widget.initialRoute,
      onGenerateRoute: _onGenerateRoute,
    );
  }
}

/// `/` lands on the groups list and `/join/{CODE}` on the join screen;
/// both go through the gate, so a link opened while signed out shows
/// sign-in first and continues once you are in.
///
/// `/view/{token}` does not. A view link has to open for someone with no
/// account at all, so it skips the gate and never asks who you are.
Route<dynamic> _onGenerateRoute(RouteSettings settings) {
  final uri = Uri.parse(settings.name ?? '/');
  final segments = uri.pathSegments;

  if (segments.length == 2 && segments.first == 'view') {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => PublicViewScreen(token: segments[1]),
    );
  }

  if (segments.length == 2 && segments.first == 'join') {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => _AuthGate(child: JoinScreen(code: segments[1])),
    );
  }

  return MaterialPageRoute<void>(
    settings: settings,
    builder: (_) => const _AuthGate(),
  );
}

class _AuthGate extends StatelessWidget {
  const _AuthGate({this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final signedIn = context.select<AppState, bool>((s) => s.isSignedIn);

    return AnimatedSwitcher(
      duration: KMotion.fast,
      switchInCurve: KMotion.curve,
      switchOutCurve: KMotion.curve,
      child: signedIn
          ? (child ?? const HomeScreen())
          : const LoginScreen(key: ValueKey('login')),
    );
  }
}
