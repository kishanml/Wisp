import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'screens/home_screen.dart';
import 'screens/join_screen.dart';
import 'screens/login_screen.dart';
import 'screens/public_view_screen.dart';
import 'state/app_state.dart';

class WispApp extends StatelessWidget {
  const WispApp({super.key, this.state, this.initialRoute});

  /// Lets a test, or a deep-link debug run, start from a known store and
  /// a known route. Production passes neither.
  final AppState? state;

  /// Null means "whatever the platform opened us with" — the browser's
  /// path on the web, the deep link on Android. Setting it to '/' here
  /// would throw that away and always land on the groups list.
  final String? initialRoute;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>(
      create: (_) => state ?? AppState(),
      child: MaterialApp(
        title: 'Wisp',
        debugShowCheckedModeBanner: false,
        theme: buildWispTheme(),
        initialRoute: initialRoute,
        onGenerateRoute: _onGenerateRoute,
      ),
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
