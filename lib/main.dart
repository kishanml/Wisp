import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/emulator.dart';
import 'core/theme.dart';
import 'core/theme_controller.dart';
import 'core/url_strategy.dart';
import 'data/firestore_repository.dart';
import 'data/showcase.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'services/auth_service.dart';
import 'services/emoji_support.dart';
import 'services/push_service.dart';
import 'services/reminder_service.dart';
import 'state/app_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureUrlStrategy();
  // Starts drawing straight away, so the loading screen covers the
  // Firebase handshake instead of a blank frame.
  runApp(const WispBootstrap());
}

/// Brings Firebase up, showing [SplashScreen] while it happens, then
/// hands over to the app proper.
class WispBootstrap extends StatefulWidget {
  const WispBootstrap({super.key});

  @override
  State<WispBootstrap> createState() => _WispBootstrapState();
}

/// What the bootstrap has to finish before the app proper can start.
typedef _Boot = ({AppState state, ThemeController theme});

class _WispBootstrapState extends State<WispBootstrap> {
  late final Future<_Boot> _ready = _start();

  Future<_Boot> _start() async {
    AuthService? auth;
    FirestoreRepository? repository;
    PushService? push;
    // `--dart-define=WISP_DEMO=true` runs on the sample data with no
    // Firebase at all — for design review and screenshots, where a real
    // Google sign-in is in the way.
    if (const bool.fromEnvironment('WISP_DEMO')) {
      debugPrint('wisp: demo mode, sample data only');
    } else {
      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        await connectToEmulatorIfAsked();
        auth = AuthService();
        repository = FirestoreRepository();
        push = PushService();
      } catch (error, stack) {
        // The app still runs without a reachable Firebase project — it
        // falls back to the sample data so the UI can be worked on
        // offline.
        debugPrint('Firebase is not available, running on sample data: $error');
        debugPrintStack(stackTrace: stack);
      }
    }
    // Reminders are local to the phone, so they come up whether or not
    // Firebase did.
    // Which emoji this phone can draw, asked now so the panel has the
    // answer ready. Nothing waits on it.
    unawaited(EmojiSupport.groups());

    final reminders = ReminderService();
    await reminders.start();

    // Settled before the first real frame so the app never flashes
    // light on its way to dark.
    final theme = await ThemeController.load();
    theme.prime(WidgetsBinding.instance.platformDispatcher.platformBrightness);

    return (
      state: AppState(
        auth: auth,
        repository: repository,
        reminders: reminders,
        push: push,
        // `--dart-define=WISP_SHOWCASE=true`, with WISP_DEMO: the Goa trip
        // used for public screenshots instead of the usual sample data.
        seed: const bool.fromEnvironment('WISP_SHOWCASE')
            ? buildShowcaseData()
            : null,
      ),
      theme: theme,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_Boot>(
      future: _ready,
      builder: (context, snapshot) {
        final boot = snapshot.data;
        if (boot == null) {
          return MaterialApp(
            title: 'Wisp',
            debugShowCheckedModeBanner: false,
            theme: buildWispTheme(),
            home: const SplashScreen(),
          );
        }
        return WispApp(state: boot.state, theme: boot.theme);
      },
    );
  }
}
