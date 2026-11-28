import 'package:flutter/foundation.dart';

enum SortMode {
  manual('Manual order', 'Drag points into any order. Good for lists and picks.'),
  time('Date and time', 'Points line up by date. Good for itineraries.');

  const SortMode(this.label, this.hint);

  final String label;
  final String hint;

  /// The line under the section header.
  String get modeLine =>
      this == SortMode.time ? 'Sorted by date and time' : 'Drag to reorder';
}

@immutable
class Section {
  const Section({
    required this.id,
    required this.groupId,
    required this.name,
    required this.emoji,
    required this.sortMode,
    required this.order,
  });

  final String id;
  final String groupId;
  final String name;
  final String emoji;
  final SortMode sortMode;
  final double order;

  Section copyWith({
    String? name,
    String? emoji,
    SortMode? sortMode,
    double? order,
  }) => Section(
    id: id,
    groupId: groupId,
    name: name ?? this.name,
    emoji: emoji ?? this.emoji,
    sortMode: sortMode ?? this.sortMode,
    order: order ?? this.order,
  );

  Map<String, dynamic> toMap() => {
    'groupId': groupId,
    'name': name,
    'emoji': emoji,
    'sortMode': sortMode.name,
    'order': order,
  };

  factory Section.fromMap(String id, Map<String, dynamic> map) => Section(
    id: id,
    groupId: map['groupId'] as String,
    name: map['name'] as String,
    emoji: map['emoji'] as String,
    sortMode: SortMode.values.byName(map['sortMode'] as String),
    order: (map['order'] as num).toDouble(),
  );
}
