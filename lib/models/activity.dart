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
    required this.at,
  });

  final String id;
  final String groupId;
  final String actorId;

  /// "ticked", "added", "commented on".
  final String verb;

  /// The point title, quoted when present.
  final String? subject;
  final DateTime at;

  String describe(String actorName) =>
      subject == null ? '$actorName $verb' : '$actorName $verb “$subject”';
}
