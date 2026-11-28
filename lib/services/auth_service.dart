import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

import '../models/app_user.dart';

/// Google sign-in, bridged into Firebase Auth.
///
/// The two platforms take different routes. On Android and iOS
/// `google_sign_in` runs the native flow and hands back an ID token that
/// Firebase exchanges for a session. On the web that package cannot draw
/// its own button from application code, so Firebase's own popup does the
/// whole thing in one call.
class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;
  bool _initialised = false;

  /// Fires on sign-in, sign-out and token refresh.
  Stream<AppUser?> get changes =>
      _auth.authStateChanges().map(_toAppUser);

  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  Future<void> _ensureInitialised() async {
    if (_initialised || kIsWeb) return;
    // On Android the server client id comes from google-services.json,
    // which only carries it once Google sign-in is switched on for the
    // project — until then the native flow returns no ID token.
    await GoogleSignIn.instance.initialize();
    _initialised = true;
  }

  /// On the web the popup is tried first because it keeps the user on
  /// the page, but plenty of browsers block it — Brave's shields, Safari
  /// on iOS, anything embedded in a webview. A blocked popup falls back
  /// to a full-page redirect, which always works; the result is picked
  /// up by [completeRedirect] on the way back.
  Future<AppUser?> signInWithGoogle() async {
    if (kIsWeb) {
      try {
        final result = await _auth.signInWithPopup(GoogleAuthProvider());
        return _toAppUser(result.user);
      } on FirebaseAuthException catch (error) {
        if (!_popupUnavailable(error.code)) rethrow;
        await _auth.signInWithRedirect(GoogleAuthProvider());
        return null;
      } catch (_) {
        await _auth.signInWithRedirect(GoogleAuthProvider());
        return null;
      }
    }

    await _ensureInitialised();
    // Ask for the profile claims explicitly. Version 7 split
    // authentication from authorization, and without this the ID token
    // can come back with no name or email on it at all.
    final account = await GoogleSignIn.instance.authenticate(
      scopeHint: const ['email', 'profile'],
    );
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw FirebaseAuthException(
        code: 'missing-id-token',
        message: 'Google returned no ID token. Check that Google sign-in is '
            'enabled for the project and that this build\'s SHA-1 is '
            'registered.',
      );
    }

    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final result = await _auth.signInWithCredential(credential);
    final user = result.user;
    if (user == null) return null;

    // Even with the scope hint the token does not always carry a name,
    // which leaves every avatar showing "S" for "Someone". Google has
    // already told us who this is, so take it from there and write it
    // onto the account so the next launch has it too.
    final googleName = (account.displayName ?? '').trim();
    if ((user.displayName ?? '').trim().isEmpty && googleName.isNotEmpty) {
      await user.updateDisplayName(googleName);
      if (user.photoURL == null && account.photoUrl != null) {
        await user.updatePhotoURL(account.photoUrl);
      }
      await user.reload();
    }

    return _toAppUser(_auth.currentUser) ??
        AppUser(
          uid: user.uid,
          name: googleName.isNotEmpty
              ? googleName
              : account.email.split('@').first,
          photoUrl: account.photoUrl,
        );
  }

  static bool _popupUnavailable(String code) => const {
    'popup-blocked',
    'popup-closed-by-user',
    'cancelled-popup-request',
    'operation-not-supported-in-this-environment',
    'web-storage-unsupported',
    'internal-error',
  }.contains(code);

  /// Finishes a redirect sign-in. Harmless to call when there was none.
  Future<AppUser?> completeRedirect() async {
    if (!kIsWeb) return null;
    try {
      final result = await _auth.getRedirectResult();
      return _toAppUser(result.user);
    } catch (_) {
      return null;
    }
  }

  Future<void> signOut() async {
    if (!kIsWeb && _initialised) {
      await GoogleSignIn.instance.signOut();
    }
    await _auth.signOut();
  }

  AppUser? _toAppUser(User? user) {
    if (user == null) return null;
    final name = (user.displayName ?? '').trim();
    return AppUser(
      uid: user.uid,
      // Falls back to the part of the email before the @, so a member
      // without a Google display name still shows something sensible.
      name: name.isNotEmpty
          ? name
          : (user.email ?? 'Someone').split('@').first,
      photoUrl: user.photoURL,
    );
  }
}
