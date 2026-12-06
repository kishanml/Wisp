import 'package:flutter/foundation.dart';

/// The one-line "what just happened" shown on each group card at home,
/// e.g. `Meera ticked "Book the villa"`.
@immutable
class Activity {
  const Activity({
    required this.id,
    required this.groupId,
    required this.actorId,
    required this.verb,
    this.subject,
    this.place,
    required this.at,
  });

  final String id;
  final String groupId;
  final String actorId;

  /// "ticked", "added", "commented on".
  final String verb;

  /// The point title, quoted when present.
  final String? subject;

  /// The list it went into, when that is worth saying: `You added
  /// “Eggs” to Weekly`. Without it a group with several lists left you
  /// guessing which one changed.
  final String? place;
  final DateTime at;

  String describe(String actorName) {
    if (subject == null) return '$actorName $verb';
    final where = (place ?? '').trim();
    return where.isEmpty
        ? '$actorName $verb “$subject”'
        : '$actorName $verb “$subject” to $where';
  }
}
