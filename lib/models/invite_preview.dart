import 'group.dart';

/// What the join screen can see before you are a member.
class InvitePreview {
  const InvitePreview({
    required this.code,
    required this.groupId,
    required this.active,
    required this.name,
    required this.emoji,
    required this.template,
    required this.joined,
    required this.maxPeople,
    required this.ownerName,
    required this.memberNames,
  });

  final String code;
  final String groupId;
  final bool active;
  final String name;
  final String emoji;
  final GroupTemplate template;
  final int joined;
  final int maxPeople;
  final String ownerName;
  final List<String> memberNames;

  bool get isFull => joined >= maxPeople;

  factory InvitePreview.fromMap(String code, Map<String, dynamic> data) {
    final preview =
        (data['preview'] as Map?)?.cast<String, dynamic>() ?? const {};
    return InvitePreview(
      code: code,
      groupId: data['groupId'] as String? ?? '',
      active: data['active'] as bool? ?? false,
      name: preview['name'] as String? ?? '',
      emoji: preview['emoji'] as String? ?? '📝',
      template: GroupTemplate.values.asNameMap()[preview['template']] ??
          GroupTemplate.custom,
      joined: (preview['joined'] as num?)?.toInt() ?? 0,
      maxPeople: (preview['maxPeople'] as num?)?.toInt() ?? 0,
      ownerName: preview['ownerName'] as String? ?? 'Someone',
      memberNames: List<String>.from(
        preview['memberNames'] as List? ?? const [],
      ),
    );
  }
}
