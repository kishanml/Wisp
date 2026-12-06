import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/ids.dart';
import '../models/models.dart';
import 'templates.dart';

/// Everything that talks to Firestore. Nothing else in the app imports
/// `cloud_firestore`, so the shape of the database stays in one file.
///
/// The model it reads and writes is documented in
/// `docs/firestore-model.md`, and enforced by `firestore.rules`.
/// Tells an optional argument apart from one explicitly set to null,
/// which for `assignedTo` is the difference between "leave it alone"
/// and "unassign it".
const _keep = Object();

class FirestoreRepository {
  FirestoreRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _groups =>
      _db.collection('groups');
  CollectionReference<Map<String, dynamic>> get _invites =>
      _db.collection('invites');
  CollectionReference<Map<String, dynamic>> get _shares =>
      _db.collection('shares');

  DocumentReference<Map<String, dynamic>> _group(String id) => _groups.doc(id);
  CollectionReference<Map<String, dynamic>> _sections(String groupId) =>
      _group(groupId).collection('sections');
  CollectionReference<Map<String, dynamic>> _points(String groupId) =>
      _group(groupId).collection('points');
  CollectionReference<Map<String, dynamic>> _comments(
    String groupId,
    String pointId,
  ) => _points(groupId).doc(pointId).collection('comments');

  // ------------------------------------------------------------- reading

  /// The home screen's only listener. The `array-contains` filter is not
  /// optional — the rules reject a broader query rather than filtering
  /// it, so asking for more returns nothing at all.
  Stream<GroupsSnapshot> watchGroups(String uid) {
    return _groups
        .where('memberIds', arrayContains: uid)
        .snapshots()
        .map(_readGroups);
  }

  GroupsSnapshot _readGroups(QuerySnapshot<Map<String, dynamic>> query) {
    final groups = <Group>[];
    final users = <String, AppUser>{};
    final activities = <Activity>[];

    for (final doc in query.docs) {
      final data = doc.data();
      groups.add(_groupFrom(doc.id, data));

      // Member names travel on the group, so no user document is ever
      // read to draw an avatar or a byline.
      final members = (data['members'] as Map<String, dynamic>?) ?? const {};
      members.forEach((uid, value) {
        final member = (value as Map).cast<String, dynamic>();
        users[uid] = AppUser(
          uid: uid,
          name: (member['name'] as String?) ?? 'Someone',
          photoUrl: member['photoUrl'] as String?,
        );
      });

      final last = data['lastActivity'] as Map<String, dynamic>?;
      if (last != null && last['actorId'] != null) {
        activities.add(
          Activity(
            id: 'last_${doc.id}',
            groupId: doc.id,
            actorId: last['actorId'] as String,
            verb: (last['verb'] as String?) ?? 'updated',
            subject: last['subject'] as String?,
            place: last['place'] as String?,
            at: _date(last['at']) ?? DateTime.now(),
          ),
        );
      }
    }

    return GroupsSnapshot(
      groups: groups,
      users: users,
      activities: activities,
    );
  }

  Stream<List<Section>> watchSections(String groupId) {
    return _sections(groupId).snapshots().map(
      (query) => [
        for (final doc in query.docs) _sectionFrom(groupId, doc.id, doc.data()),
      ],
    );
  }

  /// Every point of the group in one listener. The board sorts and
  /// groups them in memory, which keeps section switching free and the
  /// database free of composite indexes.
  Stream<List<Point>> watchPoints(String groupId) {
    return _points(groupId).snapshots().map(
      (query) => [
        for (final doc in query.docs) _pointFrom(groupId, doc.id, doc.data()),
      ],
    );
  }

  Stream<List<Comment>> watchComments(String groupId, String pointId) {
    return _comments(groupId, pointId).snapshots().map(
      (query) => [
        for (final doc in query.docs) _commentFrom(pointId, doc.id, doc.data()),
      ],
    );
  }

  Stream<Share?> watchShare(String groupId) {
    return _shares
        .where('groupId', isEqualTo: groupId)
        .limit(1)
        .snapshots()
        .map(
          (query) => query.docs.isEmpty
              ? null
              : _shareFrom(query.docs.first.id, query.docs.first.data()),
        );
  }

  /// Read once, by anyone, with or without an account.
  Future<Share?> fetchShare(String token) async {
    try {
      final doc = await _shares.doc(token).get();
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return _shareFrom(doc.id, data);
    } on FirebaseException {
      // A switched-off link is denied rather than missing. A viewer is
      // told the same thing either way.
      return null;
    }
  }

  /// The preview a join screen shows to somebody who is not a member and
  /// therefore cannot read the group itself.
  Future<InvitePreview?> fetchInvite(String code) async {
    try {
      final doc = await _invites.doc(code.toUpperCase()).get();
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return InvitePreview.fromMap(doc.id, data);
    } on FirebaseException {
      return null;
    }
  }

  // ------------------------------------------------------------- writing

  /// Remembers a phone this person can be reached on.
  ///
  /// A map rather than a list, so adding one is a single-field write
  /// that cannot clobber another device's entry, and so dropping a
  /// dead token is a delete rather than a read-modify-write.
  Future<void> addPushToken(String uid, String token) {
    return _db.collection('users').doc(uid).set({
      'pushTokens': {token: true},
    }, SetOptions(merge: true));
  }

  Future<void> removePushToken(String uid, String token) {
    return _db.collection('users').doc(uid).update({
      'pushTokens.$token': FieldValue.delete(),
    });
  }

  Future<void> saveProfile(AppUser user) {
    return _db.collection('users').doc(user.uid).set({
      'name': user.name,
      'photoUrl': user.photoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<Group> createGroup({
    required AppUser owner,
    required String name,
    required String emoji,
    required GroupTemplate template,
    required int maxPeople,
  }) async {
    final doc = _groups.doc();
    final code = _unusedCode();
    final createdAt = DateTime.now();

    // The group document goes first, on its own. The rules for sections
    // and for the invite both read it to check membership, and a batched
    // write is evaluated against the state *before* the batch — so
    // bundling them together has every dependent write denied and takes
    // the whole batch down with it.
    await doc.set({
      'name': name.trim(),
      'emoji': emoji,
      'ownerId': owner.uid,
      'memberIds': [owner.uid],
      'members': {
        owner.uid: {'name': owner.name, 'photoUrl': owner.photoUrl},
      },
      'maxPeople': maxPeople,
      'code': code,
      'inviteActive': true,
      'template': template.name,
      'openCount': 0,
      'createdAt': Timestamp.fromDate(createdAt),
    });

    // Now that it exists, everything that depends on it can go together.
    final batch = _db.batch();
    var order = 1.0;
    for (final preset in sectionsForTemplate(template)) {
      batch.set(_sections(doc.id).doc(), {
        'name': preset.name,
        'emoji': '',
        'sortMode': preset.sortMode.name,
        'order': order++,
      });
    }
    batch.set(_invites.doc(code), _invitePayload(doc.id, name, emoji,
        template, 1, maxPeople, owner.name, [owner.name]));
    await batch.commit();

    return Group(
      id: doc.id,
      name: name.trim(),
      emoji: emoji,
      ownerId: owner.uid,
      memberIds: [owner.uid],
      maxPeople: maxPeople,
      code: code,
      template: template,
      createdAt: createdAt,
      openCount: 0,
    );
  }

  Future<void> renameGroup(Group group, String name) {
    return _group(group.id).update({'name': name.trim()});
  }

  Future<void> setGroupEmoji(Group group, String emoji) {
    return _group(group.id).update({'emoji': emoji});
  }

  Future<void> setMaxPeople(Group group, int max) async {
    await _group(group.id).update({'maxPeople': max});
    await _refreshInvite(group.copyWith(maxPeople: max));
  }

  Future<void> setInviteActive(Group group, bool active) async {
    await _group(group.id).update({'inviteActive': active});
    await _invites.doc(group.code).update({'active': active});
  }

  Future<String> rotateInviteCode(Group group, Map<String, String> names) async {
    final code = _unusedCode();
    final batch = _db.batch()
      ..update(_group(group.id), {'code': code, 'inviteActive': true})
      ..delete(_invites.doc(group.code))
      ..set(
        _invites.doc(code),
        _invitePayload(
          group.id,
          group.name,
          group.emoji,
          group.template,
          group.memberCount,
          group.maxPeople,
          names[group.ownerId] ?? 'Someone',
          group.memberIds.map((u) => names[u] ?? 'Someone').toList(),
        ),
      );
    await batch.commit();
    return code;
  }

  /// Drops the member from both the id list the rules read and the name
  /// map the screens read.
  Future<void> removeMember(Group group, String uid) {
    return _group(group.id).update({
      'memberIds': FieldValue.arrayRemove([uid]),
      'members.$uid': FieldValue.delete(),
    });
  }

  /// Firestore does not cascade, so a delete walks what it owns. This is
  /// a client-side loop that can stop halfway; a Cloud Function on group
  /// delete is the robust version, and `firestore:delete --recursive`
  /// the operational one.
  Future<void> deleteGroup(Group group) async {
    final points = await _points(group.id).get();
    for (final point in points.docs) {
      final comments = await _comments(group.id, point.id).get();
      final batch = _db.batch();
      for (final comment in comments.docs) {
        batch.delete(comment.reference);
      }
      batch.delete(point.reference);
      await batch.commit();
    }

    final sections = await _sections(group.id).get();
    final shares = await _shares.where('groupId', isEqualTo: group.id).get();
    final batch = _db.batch();
    for (final section in sections.docs) {
      batch.delete(section.reference);
    }
    for (final share in shares.docs) {
      batch.delete(share.reference);
    }
    batch
      ..delete(_invites.doc(group.code))
      ..delete(_group(group.id));
    await batch.commit();
  }

  /// Joining is the one write in the app made by somebody who is not a
  /// member yet — and a non-member cannot read the group. So this must
  /// not read it. It used to run in a transaction, which begins by
  /// reading the very document the reader has no access to: the join
  /// was refused before it reached the write, and the person saw
  /// "That wasn't allowed. Check you are still signed in."
  ///
  /// Everything needed to decide is on the invite, which is public
  /// while the link is live. `arrayUnion` names only the element being
  /// added, so the write never has to state the array it cannot see.
  /// The rules do the real checking — they are evaluated against the
  /// resulting array and refuse anything other than exactly yourself,
  /// while there is room, while the link is on.
  Future<JoinOutcome> joinGroup({
    required String code,
    required AppUser user,
  }) async {
    final invite = await fetchInvite(code);
    if (invite == null) return JoinOutcome.notFound;
    if (!invite.active) return JoinOutcome.inactive;
    if (invite.isFull) return JoinOutcome.full;

    try {
      await _group(invite.groupId).update({
        'memberIds': FieldValue.arrayUnion([user.uid]),
        'members.${user.uid}': {
          'name': user.name,
          'photoUrl': user.photoUrl,
        },
      });
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') rethrow;
      // Refused, so the group moved between the preview and the write.
      // Read the invite again to say which, rather than blaming the
      // person's sign-in for somebody else taking the last place.
      final now = await fetchInvite(code);
      if (now == null) return JoinOutcome.notFound;
      if (!now.active) return JoinOutcome.inactive;
      if (now.isFull) return JoinOutcome.full;
      // Nothing on the invite explains the refusal, so the likeliest
      // cause is that this person is in the group already — opening
      // their own link on a cold start, before their groups have
      // arrived. Only a member can read a group, so a read that works
      // is itself the proof. One read, and only on the failing path.
      if (await _canRead(invite.groupId)) return JoinOutcome.alreadyMember;
      rethrow;
    }

    await _noteJoined(invite, user);
    return JoinOutcome.joined;
  }

  /// Whether this user can read a group — which, by the rules, is the
  /// same question as whether they are in it.
  Future<bool> _canRead(String groupId) async {
    try {
      return (await _group(groupId).get()).exists;
    } on FirebaseException {
      return false;
    }
  }

  /// Keeps the public preview honest after a join, so the next person
  /// to open the link sees a true count instead of the one frozen at
  /// the moment the link was made. Best effort by design: the join has
  /// already landed, and a stale count is not worth undoing it for.
  Future<void> _noteJoined(InvitePreview invite, AppUser user) async {
    try {
      await _invites.doc(invite.code).update({
        'preview.joined': invite.joined + 1,
        'preview.memberNames': [...invite.memberNames, user.name],
      });
    } on FirebaseException {
      // The count is cosmetic; the group itself is the truth.
    }
  }

  /// Rewrites your own entry in a group's `members` map.
  ///
  /// Names are denormalised onto each group so a board can be drawn
  /// without reading anybody's profile. The copy is written once, when
  /// you join or create, and a group made before the account had a
  /// display name keeps saying "Someone" to everyone else for good.
  Future<void> repairMembership({
    required String groupId,
    required AppUser user,
  }) async {
    await _group(groupId).update({
      'members.${user.uid}': {'name': user.name, 'photoUrl': user.photoUrl},
    });
  }

  // ---------------------------------------------------------- sections

  Future<Section> addSection({
    required String groupId,
    required String name,
    required String emoji,
    required SortMode sortMode,
    required double order,
  }) async {
    final doc = _sections(groupId).doc();
    await doc.set({
      'name': name.trim(),
      'emoji': emoji,
      'sortMode': sortMode.name,
      'order': order,
    });
    return Section(
      id: doc.id,
      groupId: groupId,
      name: name.trim(),
      emoji: emoji,
      sortMode: sortMode,
      order: order,
    );
  }

  Future<void> updateSection(
    Section section, {
    required String name,
    required String emoji,
    required SortMode sortMode,
  }) {
    return _sections(section.groupId).doc(section.id).update({
      'name': name.trim(),
      'emoji': emoji,
      'sortMode': sortMode.name,
    });
  }

  Future<void> swapSectionOrder(Section a, Section b) {
    final batch = _db.batch()
      ..update(_sections(a.groupId).doc(a.id), {'order': b.order})
      ..update(_sections(b.groupId).doc(b.id), {'order': a.order});
    return batch.commit();
  }

  Future<void> deleteSection(Section section, List<Point> points) async {
    final open = points.where((p) => !p.done).length;

    for (final point in points) {
      final comments = await _comments(section.groupId, point.id).get();
      final batch = _db.batch();
      for (final comment in comments.docs) {
        batch.delete(comment.reference);
      }
      batch.delete(_points(section.groupId).doc(point.id));
      await batch.commit();
    }

    final batch = _db.batch()
      ..delete(_sections(section.groupId).doc(section.id));
    if (open > 0) {
      batch.update(_group(section.groupId), {
        'openCount': FieldValue.increment(-open),
      });
    }
    await batch.commit();
  }

  // ------------------------------------------------------------- points

  Future<Point> addPoint({
    required Section section,
    required AppUser author,
    required String title,
    String? note,
    String? link,
    DateTime? localDateTime,
    bool allDay = false,
    String? assignedTo,
    required double order,
  }) async {
    final doc = _points(section.groupId).doc();
    final createdAt = DateTime.now();
    final trimmed = title.trim();

    final batch = _db.batch()
      ..set(doc, {
        'sectionId': section.id,
        'title': trimmed,
        'note': note,
        'link': link,
        'dateTime': localDateTime == null
            ? null
            : Timestamp.fromDate(localDateTime.toUtc()),
        'allDay': allDay,
        'assignedTo': assignedTo,
        'reactions': <String, String>{},
        'order': order,
        'createdBy': author.uid,
        'createdAt': Timestamp.fromDate(createdAt),
        'done': false,
        'doneBy': null,
        'doneAt': null,
        'commentCount': 0,
      })
      ..update(_group(section.groupId), {
        'openCount': FieldValue.increment(1),
        'lastActivity': _activity(
          author.uid,
          'added',
          trimmed,
          place: section.name,
        ),
      });
    await batch.commit();

    return Point(
      id: doc.id,
      groupId: section.groupId,
      sectionId: section.id,
      title: trimmed,
      note: note,
      link: link,
      dateTimeUtc: localDateTime?.toUtc(),
      allDay: allDay,
      order: order,
      createdBy: author.uid,
      createdAt: createdAt,
    );
  }

  Future<void> updatePoint(
    Point point, {
    required String title,
    String? note,
    String? link,
    DateTime? localDateTime,
    bool allDay = false,
    Object? assignedTo = _keep,
  }) {
    return _points(point.groupId).doc(point.id).update({
      'title': title.trim(),
      'note': note,
      'link': link,
      'dateTime': localDateTime == null
          ? null
          : Timestamp.fromDate(localDateTime.toUtc()),
      'allDay': allDay,
      if (assignedTo != _keep) 'assignedTo': assignedTo,
    });
  }

  /// Hands a point to somebody, or to nobody when [uid] is null.
  Future<void> assignPoint(Point point, String? uid) {
    return _points(point.groupId).doc(point.id).update({'assignedTo': uid});
  }

  /// Sets, changes or clears your own reaction. One per person: tapping
  /// the one you already left takes it off.
  Future<void> reactToPoint(Point point, String uid, String? emoji) {
    return _points(point.groupId).doc(point.id).update({
      'reactions.$uid': emoji ?? FieldValue.delete(),
    });
  }

  Future<void> setDone(Point point, bool done, AppUser actor) async {
    final batch = _db.batch()
      ..update(_points(point.groupId).doc(point.id), {
        'done': done,
        'doneBy': done ? actor.uid : null,
        'doneAt': done ? Timestamp.now() : null,
      })
      ..update(_group(point.groupId), {
        'openCount': FieldValue.increment(done ? -1 : 1),
        if (done) 'lastActivity': _activity(actor.uid, 'ticked', point.title),
      });
    await batch.commit();
  }

  Future<void> reorderPoint(Point point, double order) {
    return _points(point.groupId).doc(point.id).update({'order': order});
  }

  Future<void> renumberPoints(String groupId, Map<String, double> orders) {
    final batch = _db.batch();
    orders.forEach((id, order) {
      batch.update(_points(groupId).doc(id), {'order': order});
    });
    return batch.commit();
  }

  Future<void> deletePoint(Point point) async {
    final comments = await _comments(point.groupId, point.id).get();
    final batch = _db.batch();
    for (final comment in comments.docs) {
      batch.delete(comment.reference);
    }
    batch.delete(_points(point.groupId).doc(point.id));
    if (!point.done) {
      batch.update(_group(point.groupId), {
        'openCount': FieldValue.increment(-1),
      });
    }
    await batch.commit();
  }

  // ----------------------------------------------------------- comments

  Future<void> addComment(Point point, AppUser author, String text) async {
    final batch = _db.batch()
      ..set(_comments(point.groupId, point.id).doc(), {
        'authorId': author.uid,
        'text': text.trim(),
        'createdAt': Timestamp.now(),
      })
      ..update(_points(point.groupId).doc(point.id), {
        'commentCount': FieldValue.increment(1),
      })
      ..update(_group(point.groupId), {
        'lastActivity': _activity(author.uid, 'commented on', point.title),
      });
    await batch.commit();
  }

  // ------------------------------------------------------------- shares

  Future<Share> createShare(Share share) async {
    await _shares.doc(share.token).set(_shareToMap(share));
    return share;
  }

  Future<void> updateShare(Share share) {
    return _shares.doc(share.token).set(_shareToMap(share));
  }

  Future<void> setShareActive(String token, bool active) {
    return _shares.doc(token).update({'active': active});
  }

  Future<void> replaceShareToken(String oldToken, Share share) async {
    final batch = _db.batch()
      ..delete(_shares.doc(oldToken))
      ..set(_shares.doc(share.token), _shareToMap(share));
    await batch.commit();
  }

  Future<void> deleteShare(String token) => _shares.doc(token).delete();

  // ------------------------------------------------------------ helpers

  Map<String, dynamic> _activity(
    String actorId,
    String verb,
    String? subject, {
    String? place,
  }) {
    return {
      'actorId': actorId,
      'verb': verb,
      'subject': subject,
      'place': ?place,
      'at': Timestamp.now(),
    };
  }

  Map<String, dynamic> _invitePayload(
    String groupId,
    String name,
    String emoji,
    GroupTemplate template,
    int joined,
    int maxPeople,
    String ownerName,
    List<String> memberNames,
  ) {
    return {
      'groupId': groupId,
      'active': true,
      'preview': {
        'name': name.trim(),
        'emoji': emoji,
        'template': template.name,
        'joined': joined,
        'maxPeople': maxPeople,
        'ownerName': ownerName,
        'memberNames': memberNames,
      },
    };
  }

  Future<void> _refreshInvite(Group group) async {
    try {
      await _invites.doc(group.code).update({
        'preview.maxPeople': group.maxPeople,
        'preview.joined': group.memberCount,
      });
    } on FirebaseException {
      // The invite may have been rotated away underneath us; the next
      // rotation writes a fresh preview.
    }
  }

  /// A fresh invite code.
  ///
  /// This deliberately does not check whether the code is already taken.
  /// Reading `invites/{code}` to find out is denied for a code that does
  /// not exist — the rule tests `resource.data.active`, and `resource`
  /// is null — so probing first fails the whole create.
  ///
  /// Not checking is safe. The alphabet avoids ambiguous characters and
  /// gives 32^6 ≈ 1.07 billion codes, and a collision cannot clobber an
  /// existing invite: writing to a code that is taken is an *update*,
  /// which the rules only allow the owning group's owner to make. It
  /// fails loudly instead of quietly stealing someone's link.
  String _unusedCode() => newInviteCode();

  Map<String, dynamic> _shareToMap(Share share) => {
    'groupId': share.groupId,
    'sectionIds': share.sectionIds,
    'showNames': share.showNames,
    'active': share.active,
    'createdBy': share.createdBy,
    'createdAt': Timestamp.fromDate(share.createdAt),
    'updatedAt': Timestamp.fromDate(share.updatedAt),
    'snapshot': share.snapshot.toMap(),
  };

  // ---------------------------------------------------------- converters

  static DateTime? _date(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  Group _groupFrom(String id, Map<String, dynamic> data) => Group(
    id: id,
    name: data['name'] as String? ?? '',
    emoji: data['emoji'] as String? ?? '',
    ownerId: data['ownerId'] as String? ?? '',
    memberIds: List<String>.from(data['memberIds'] as List? ?? const []),
    maxPeople: (data['maxPeople'] as num?)?.toInt() ?? 2,
    code: data['code'] as String? ?? '',
    template: GroupTemplate.values.asNameMap()[data['template']] ??
        GroupTemplate.custom,
    inviteActive: data['inviteActive'] as bool? ?? true,
    createdAt: _date(data['createdAt']) ?? DateTime.now(),
    openCount: (data['openCount'] as num?)?.toInt(),
  );

  Section _sectionFrom(String groupId, String id, Map<String, dynamic> data) =>
      Section(
        id: id,
        groupId: groupId,
        name: data['name'] as String? ?? '',
        emoji: data['emoji'] as String? ?? '',
        sortMode: SortMode.values.asNameMap()[data['sortMode']] ??
            SortMode.manual,
        order: (data['order'] as num?)?.toDouble() ?? 0,
      );

  Point _pointFrom(String groupId, String id, Map<String, dynamic> data) =>
      Point(
        id: id,
        groupId: groupId,
        sectionId: data['sectionId'] as String? ?? '',
        title: data['title'] as String? ?? '',
        note: data['note'] as String?,
        link: data['link'] as String?,
        dateTimeUtc: _date(data['dateTime'])?.toUtc(),
        allDay: data['allDay'] as bool? ?? false,
        assignedTo: data['assignedTo'] as String?,
        reactions: ((data['reactions'] as Map?) ?? const {}).map(
          (key, value) => MapEntry(key as String, value as String),
        ),
        order: (data['order'] as num?)?.toDouble() ?? 0,
        createdBy: data['createdBy'] as String? ?? '',
        createdAt: _date(data['createdAt']) ?? DateTime.now(),
        done: data['done'] as bool? ?? false,
        doneBy: data['doneBy'] as String?,
        doneAt: _date(data['doneAt']),
      );

  Comment _commentFrom(String pointId, String id, Map<String, dynamic> data) =>
      Comment(
        id: id,
        pointId: pointId,
        authorId: data['authorId'] as String? ?? '',
        text: data['text'] as String? ?? '',
        createdAt: _date(data['createdAt']) ?? DateTime.now(),
      );

  Share _shareFrom(String token, Map<String, dynamic> data) => Share(
    token: token,
    groupId: data['groupId'] as String? ?? '',
    sectionIds: List<String>.from(data['sectionIds'] as List? ?? const []),
    showNames: data['showNames'] as bool? ?? true,
    active: data['active'] as bool? ?? true,
    createdBy: data['createdBy'] as String? ?? '',
    createdAt: _date(data['createdAt']) ?? DateTime.now(),
    updatedAt: _date(data['updatedAt']) ?? DateTime.now(),
    snapshot: ShareSnapshot.fromMap(
      (data['snapshot'] as Map).cast<String, dynamic>(),
    ),
  );
}

/// Groups, plus the member names and the latest line of activity that
/// ride along on each group document.
class GroupsSnapshot {
  const GroupsSnapshot({
    required this.groups,
    required this.users,
    required this.activities,
  });

  final List<Group> groups;
  final Map<String, AppUser> users;
  final List<Activity> activities;
}

