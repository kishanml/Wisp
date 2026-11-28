import 'package:flutter/foundation.dart';

@immutable
class Comment {
  const Comment({
    required this.id,
    required this.pointId,
    required this.authorId,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String pointId;
  final String authorId;
  final String text;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
    'pointId': pointId,
    'authorId': authorId,
    'text': text,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };

  factory Comment.fromMap(String id, Map<String, dynamic> map) => Comment(
    id: id,
    pointId: map['pointId'] as String,
    authorId: map['authorId'] as String,
    text: map['text'] as String,
    createdAt: DateTime.parse(map['createdAt'] as String).toLocal(),
  );
}
