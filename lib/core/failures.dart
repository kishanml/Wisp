import 'package:flutter/widgets.dart';

import '../widgets/toast.dart';

/// Turns an exception into something worth reading.
///
/// A write that fails and says nothing is the worst kind: the screen
/// just sits there and nobody knows whether it worked. Every one of
/// these has actually happened during this build.
String readableFailure(Object error, {String? fallback}) {
  final text = error.toString().toLowerCase();

  if (text.contains('permission-denied') || text.contains('permission_denied')) {
    return "That wasn't allowed. Check you are still signed in.";
  }
  if (text.contains('unavailable') ||
      text.contains('network') ||
      text.contains('failed-precondition')) {
    return "Couldn't reach the server. Check the connection.";
  }
  if (text.contains('not-found')) {
    return "That isn't there any more.";
  }
  if (text.contains('unauthenticated')) {
    return 'You have been signed out. Sign in again to continue.';
  }
  if (text.contains('resource-exhausted')) {
    return 'Too many changes at once. Try again in a moment.';
  }
  return fallback ?? "That didn't work. Please try again.";
}

/// Runs [action] and shows a readable toast if it throws.
///
/// Returns true when it succeeded, so callers can decide whether to
/// navigate or show their own confirmation.
Future<bool> guard(
  BuildContext context,
  Future<void> Function() action, {
  String? fallback,
}) async {
  try {
    await action();
    return true;
  } catch (error) {
    if (context.mounted) {
      showToast(context, readableFailure(error, fallback: fallback));
    }
    return false;
  }
}
