import 'dart:math';

final _random = Random();

const _codeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// A six-character invite code, e.g. `GOA4K2`. Ambiguous characters
/// (I, O, 0, 1) are left out so codes read cleanly over a phone.
String newInviteCode() => List.generate(
  6,
  (_) => _codeAlphabet[_random.nextInt(_codeAlphabet.length)],
).join();

var _counter = 0;

/// A document id. Firestore would hand these out; locally a timestamp and
/// a counter are enough to stay unique and ordered.
String newId(String prefix) =>
    '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_counter++}';

const _tokenAlphabet =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';

final _secureRandom = Random.secure();

/// A 20-character view-link token, the same shape and length as a
/// Firestore auto-ID. The token is the only thing standing between a
/// stranger and the list, so it comes from a secure source and is never
/// derived from the group.
String newShareToken() => List.generate(
  20,
  (_) => _tokenAlphabet[_secureRandom.nextInt(_tokenAlphabet.length)],
).join();
