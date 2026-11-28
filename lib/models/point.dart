import 'package:flutter/foundation.dart';

@immutable
class Point {
  const Point({
    required this.id,
    required this.groupId,
    required this.sectionId,
    required this.title,
    this.note,
    this.link,
    this.dateTimeUtc,
    this.allDay = false,
    required this.order,
    required this.createdBy,
    required this.createdAt,
    this.done = false,
    this.doneBy,
    this.doneAt,
  });

  final String id;
  final String groupId;
  final String sectionId;
  final String title;
  final String? note;
  final String? link;

  /// Always stored in UTC. A date with no time is an all-day point.
  final DateTime? dateTimeUtc;
  final bool allDay;

  /// Manual position. Drops land on the midpoint between neighbours.
  final double order;
  final String createdBy;
  final DateTime createdAt;
  final bool done;
  final String? doneBy;
  final DateTime? doneAt;

  /// The point's moment in the reader's own time zone.
  DateTime? get localDateTime => dateTimeUtc?.toLocal();

  bool get hasNote => (note ?? '').trim().isNotEmpty;
  bool get hasLink => (link ?? '').trim().isNotEmpty;

  Point copyWith({
    String? sectionId,
    String? title,
    Object? note = _unset,
    Object? link = _unset,
    Object? dateTimeUtc = _unset,
    bool? allDay,
    double? order,
    bool? done,
    Object? doneBy = _unset,
    Object? doneAt = _unset,
  }) => Point(
    id: id,
    groupId: groupId,
    sectionId: sectionId ?? this.sectionId,
    title: title ?? this.title,
    note: note == _unset ? this.note : note as String?,
    link: link == _unset ? this.link : link as String?,
    dateTimeUtc:
        dateTimeUtc == _unset ? this.dateTimeUtc : dateTimeUtc as DateTime?,
    allDay: allDay ?? this.allDay,
    order: order ?? this.order,
    createdBy: createdBy,
    createdAt: createdAt,
    done: done ?? this.done,
    doneBy: doneBy == _unset ? this.doneBy : doneBy as String?,
    doneAt: doneAt == _unset ? this.doneAt : doneAt as DateTime?,
  );

  Map<String, dynamic> toMap() => {
    'groupId': groupId,
    'sectionId': sectionId,
    'title': title,
    'note': note,
    'link': link,
    'dateTime': dateTimeUtc?.toIso8601String(),
    'allDay': allDay,
    'order': order,
    'createdBy': createdBy,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'done': done,
    'doneBy': doneBy,
    'doneAt': doneAt?.toUtc().toIso8601String(),
  };

  factory Point.fromMap(String id, Map<String, dynamic> map) => Point(
    id: id,
    groupId: map['groupId'] as String,
    sectionId: map['sectionId'] as String,
    title: map['title'] as String,
    note: map['note'] as String?,
    link: map['link'] as String?,
    dateTimeUtc: map['dateTime'] == null
        ? null
        : DateTime.parse(map['dateTime'] as String).toUtc(),
    allDay: map['allDay'] as bool? ?? false,
    order: (map['order'] as num).toDouble(),
    createdBy: map['createdBy'] as String,
    createdAt: DateTime.parse(map['createdAt'] as String).toLocal(),
    done: map['done'] as bool? ?? false,
    doneBy: map['doneBy'] as String?,
    doneAt: map['doneAt'] == null
        ? null
        : DateTime.parse(map['doneAt'] as String).toLocal(),
  );
}

const _unset = Object();
