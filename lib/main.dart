import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/emulator.dart';
import 'core/theme.dart';
import 'core/url_strategy.dart';
import 'data/firestore_repository.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'services/auth_service.dart';
import 'state/app_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureUrlStrategy();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: KColors.cream,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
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

class _WispBootstrapState extends State<WispBootstrap> {
  late final Future<AppState> _ready = _start();

  Future<AppState> _start() async {
    AuthService? auth;
    FirestoreRepository? repository;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      await connectToEmulatorIfAsked();
      auth = AuthService();
      repository = FirestoreRepository();
    } catch (error, stack) {
      // The app still runs without a reachable Firebase project — it
      // falls back to the sample data so the UI can be worked on
      // offline.
      debugPrint('Firebase is not available, running on sample data: $error');
      debugPrintStack(stackTrace: stack);
    }
    return AppState(auth: auth, repository: repository);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppState>(
      future: _ready,
      builder: (context, snapshot) {
        final state = snapshot.data;
        if (state == null) {
          return MaterialApp(
            title: 'Wisp',
            debugShowCheckedModeBanner: false,
            theme: buildWispTheme(),
            home: const SplashScreen(),
          );
        }
        return WispApp(state: state);
      },
    );
  }
}
