import 'package:flutter/foundation.dart';

/// The four starting points offered on the create screen.
enum GroupTemplate {
  couple('Couple', '💑', 'Things to do together, Movies to watch, +3'),
  trip('Trip', '✈️', 'Itinerary, Packing list, +2'),
  party('Party', '🎉', 'Things to buy, Who\'s bringing what, +1'),
  custom('Custom', '👥', 'Start empty');

  const GroupTemplate(this.label, this.emoji, this.preview);

  final String label;
  final String emoji;
  final String preview;

  /// A couple is two people by definition, so the limit is not a choice
  /// there. Null means the group picks its own.
  int? get fixedMaxPeople => this == GroupTemplate.couple ? 2 : null;

  /// How a group made from this template describes itself on the join screen.
  String get listLabel => switch (this) {
    GroupTemplate.couple => 'Couple list',
    GroupTemplate.trip => 'Trip list',
    GroupTemplate.party => 'Party list',
    GroupTemplate.custom => 'Custom list',
  };
}

@immutable
class Group {
  const Group({
    required this.id,
    required this.name,
    required this.emoji,
    required this.ownerId,
    required this.memberIds,
    required this.maxPeople,
    required this.code,
    required this.template,
    this.inviteActive = true,
    required this.createdAt,
    this.openCount,
  });

  final String id;
  final String name;
  final String emoji;
  final String ownerId;
  final List<String> memberIds;
  final int maxPeople;

  /// The invite code, e.g. `GOA4K2`.
  final String code;
  final GroupTemplate template;
  final bool inviteActive;
  final DateTime createdAt;

  /// How many points are still open, kept on the group document so the
  /// home list does not have to read every point of every group. Null
  /// when running on sample data, where it is counted instead.
  final int? openCount;

  int get memberCount => memberIds.length;
  bool get isFull => memberCount >= maxPeople;
  bool isOwner(String uid) => ownerId == uid;
  bool hasMember(String uid) => memberIds.contains(uid);

  String get inviteLink => 'wisp.web.app/join/$code';
  String get inviteUrl => 'https://wisp.web.app/join/$code';

  Group copyWith({
    String? name,
    String? emoji,
    List<String>? memberIds,
    int? maxPeople,
    String? code,
    bool? inviteActive,
    int? openCount,
  }) => Group(
    id: id,
    name: name ?? this.name,
    emoji: emoji ?? this.emoji,
    ownerId: ownerId,
    memberIds: memberIds ?? this.memberIds,
    maxPeople: maxPeople ?? this.maxPeople,
    code: code ?? this.code,
    template: template,
    inviteActive: inviteActive ?? this.inviteActive,
    createdAt: createdAt,
    openCount: openCount ?? this.openCount,
  );

  Map<String, dynamic> toMap() => {
    'name': name,
    'emoji': emoji,
    'ownerId': ownerId,
    'memberIds': memberIds,
    'maxPeople': maxPeople,
    'code': code,
    'template': template.name,
    'inviteActive': inviteActive,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };

  factory Group.fromMap(String id, Map<String, dynamic> map) => Group(
    id: id,
    name: map['name'] as String,
    emoji: map['emoji'] as String,
    ownerId: map['ownerId'] as String,
    memberIds: List<String>.from(map['memberIds'] as List),
    maxPeople: map['maxPeople'] as int,
    code: map['code'] as String,
    template: GroupTemplate.values.byName(map['template'] as String),
    inviteActive: map['inviteActive'] as bool? ?? true,
    createdAt: DateTime.parse(map['createdAt'] as String).toLocal(),
  );
}
