import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Push, for the half local reminders cannot cover: somebody *else*
/// changed something while your app was shut.
///
/// The client's whole job is to get a token and keep it on the user's
/// profile. Deciding who to tell, and saying it, happens server-side —
/// a phone cannot be trusted to send notifications to other people,
/// and has no way to reach them anyway.
class PushService {
  PushService({FirebaseMessaging? messaging})
    : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  /// Every token this install is known by: one on registering, and
  /// another whenever it is rotated, which happens on reinstall and
  /// occasionally on its own. A stale token is a silent phone, so the
  /// caller stores each one it sees.
  Stream<String> get tokens => _messaging.onRegistered;

  /// Tokens that have stopped being valid and should be dropped.
  Stream<String> get expired => _messaging.onUnregistered;

  /// Asks for permission and registers. Returns whether it is on.
  Future<bool> start() async {
    if (kIsWeb) return false;
    try {
      final settings = await _messaging.requestPermission();
      final allowed =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
      if (!allowed) return false;

      await _messaging.register();
      return true;
    } catch (error) {
      debugPrint('wisp: push unavailable: $error');
      return false;
    }
  }

  /// Dropped on sign-out, so the next person to use the phone does not
  /// get the last one's notifications.
  Future<void> stop() async {
    try {
      await _messaging.unregister();
    } catch (_) {
      // Unregistering something never registered is not an error.
    }
  }
}
