import 'package:characters/characters.dart';
import 'package:flutter/foundation.dart';

@immutable
class AppUser {
  const AppUser({required this.uid, required this.name, this.photoUrl});

  final String uid;
  final String name;
  final String? photoUrl;

  /// True when we actually know who this is.
  ///
  /// [unknownName] is what the app falls back to when neither Google
  /// nor the account has a name to give. It is worth telling apart,
  /// because a placeholder must never overwrite a real name that some
  /// other copy of the same person still has.
  bool get hasRealName => name.trim().isNotEmpty && name != unknownName;

  static const String unknownName = 'Someone';

  /// The letter shown in the avatar circle.
  String get initial {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed.characters.first.toUpperCase();
  }

  AppUser copyWith({String? name, String? photoUrl}) => AppUser(
    uid: uid,
    name: name ?? this.name,
    photoUrl: photoUrl ?? this.photoUrl,
  );

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'name': name,
    if (photoUrl != null) 'photoUrl': photoUrl,
  };

  factory AppUser.fromMap(Map<String, dynamic> map) => AppUser(
    uid: map['uid'] as String,
    name: map['name'] as String,
    photoUrl: map['photoUrl'] as String?,
  );

  @override
  bool operator ==(Object other) => other is AppUser && other.uid == uid;

  @override
  int get hashCode => uid.hashCode;
}
