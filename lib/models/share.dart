import 'package:flutter/foundation.dart';

import 'section.dart';

/// The sentinel in `sectionIds` that means "the whole board".
const kShareAll = 'all';

/// A read-only view link. One document per link, holding a snapshot copy
/// of the board as it stood when it was last updated — so the public page
/// is a single read, and editing the group does not change what viewers
/// see until the owner refreshes it.
@immutable
class Share {
  const Share({
    required this.token,
    required this.groupId,
    required this.sectionIds,
    required this.showNames,
    required this.active,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    required this.snapshot,
  });

  /// The document id, and the last part of the link.
  final String token;
  final String groupId;

  /// `['all']`, or a single section id.
  final List<String> sectionIds;

  /// Whether the snapshot carries "added by" names.
  final bool showNames;
  final bool active;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final ShareSnapshot snapshot;

  bool get isWholeBoard => sectionIds.contains(kShareAll);
  String? get singleSectionId => isWholeBoard ? null : sectionIds.first;

  String get viewLink => 'wisp.web.app/view/$token';
  String get viewUrl => 'https://wisp.web.app/view/$token';

  Share copyWith({
    String? token,
    List<String>? sectionIds,
    bool? showNames,
    bool? active,
    DateTime? updatedAt,
    ShareSnapshot? snapshot,
  }) => Share(
    token: token ?? this.token,
    groupId: groupId,
    sectionIds: sectionIds ?? this.sectionIds,
    showNames: showNames ?? this.showNames,
    active: active ?? this.active,
    createdBy: createdBy,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    snapshot: snapshot ?? this.snapshot,
  );

  Map<String, dynamic> toMap() => {
    'groupId': groupId,
    'sectionIds': sectionIds,
    'showNames': showNames,
    'active': active,
    'createdBy': createdBy,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'snapshot': snapshot.toMap(),
  };

  factory Share.fromMap(String token, Map<String, dynamic> map) => Share(
    token: token,
    groupId: map['groupId'] as String,
    sectionIds: List<String>.from(map['sectionIds'] as List),
    showNames: map['showNames'] as bool? ?? true,
    active: map['active'] as bool? ?? true,
    createdBy: map['createdBy'] as String,
    createdAt: DateTime.parse(map['createdAt'] as String).toLocal(),
    updatedAt: DateTime.parse(map['updatedAt'] as String).toLocal(),
    snapshot: ShareSnapshot.fromMap(
      map['snapshot'] as Map<String, dynamic>,
    ),
  );
}

@immutable
class ShareSnapshot {
  const ShareSnapshot({
    required this.groupName,
    required this.groupEmoji,
    required this.sections,
  });

  final String groupName;
  final String groupEmoji;
  final List<SnapshotSection> sections;

  int get pointCount =>
      sections.fold(0, (total, section) => total + section.points.length);

  Map<String, dynamic> toMap() => {
    'groupName': groupName,
    'groupEmoji': groupEmoji,
    'sections': [for (final s in sections) s.toMap()],
  };

  factory ShareSnapshot.fromMap(Map<String, dynamic> map) => ShareSnapshot(
    groupName: map['groupName'] as String,
    groupEmoji: map['groupEmoji'] as String,
    sections: [
      for (final s in map['sections'] as List)
        SnapshotSection.fromMap(s as Map<String, dynamic>),
    ],
  );
}

@immutable
class SnapshotSection {
  const SnapshotSection({
    required this.name,
    required this.emoji,
    required this.sortMode,
    required this.points,
  });

  final String name;
  final String emoji;

  /// Not in the original share spec, but the view page needs it to lay a
  /// time section out under day headers the way the board does.
  final SortMode sortMode;
  final List<SnapshotPoint> points;

  Map<String, dynamic> toMap() => {
    'name': name,
    'emoji': emoji,
    'sortMode': sortMode.name,
    'points': [for (final p in points) p.toMap()],
  };

  factory SnapshotSection.fromMap(Map<String, dynamic> map) => SnapshotSection(
    name: map['name'] as String,
    emoji: map['emoji'] as String,
    sortMode: SortMode.values.byName(map['sortMode'] as String? ?? 'manual'),
    points: [
      for (final p in map['points'] as List)
        SnapshotPoint.fromMap(p as Map<String, dynamic>),
    ],
  );
}

@immutable
class SnapshotPoint {
  const SnapshotPoint({
    required this.title,
    this.note,
    this.link,
    this.dateTimeUtc,
    this.allDay = false,
    required this.done,
    this.addedBy,
  });

  final String title;
  final String? note;
  final String? link;
  final DateTime? dateTimeUtc;

  /// Also beyond the original spec: without it a dated point cannot be
  /// told apart from an all-day one on the view page.
  final bool allDay;
  final bool done;

  /// The member's name, already resolved. Null when the owner chose not
  /// to show names.
  final String? addedBy;

  DateTime? get localDateTime => dateTimeUtc?.toLocal();

  Map<String, dynamic> toMap() => {
    'title': title,
    'note': note,
    'link': link,
    'dateTime': dateTimeUtc?.toIso8601String(),
    'allDay': allDay,
    'done': done,
    'addedBy': addedBy,
  };

  factory SnapshotPoint.fromMap(Map<String, dynamic> map) => SnapshotPoint(
    title: map['title'] as String,
    note: map['note'] as String?,
    link: map['link'] as String?,
    dateTimeUtc: map['dateTime'] == null
        ? null
        : DateTime.parse(map['dateTime'] as String).toUtc(),
    allDay: map['allDay'] as bool? ?? false,
    done: map['done'] as bool? ?? false,
    addedBy: map['addedBy'] as String?,
  );
}
