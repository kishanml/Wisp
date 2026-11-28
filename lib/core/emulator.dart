import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Points Firebase at the local emulator suite when the app is built
/// with `--dart-define=USE_EMULATOR=true`.
///
/// Off by default, so a normal build always talks to the real project.
const useEmulator = bool.fromEnvironment('USE_EMULATOR');

Future<void> connectToEmulatorIfAsked({String host = 'localhost'}) async {
  if (!useEmulator) return;
  debugPrint('Firebase: using the local emulator suite on $host');
  FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
  await FirebaseAuth.instance.useAuthEmulator(host, 9099);
}
