import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wisp/data/firestore_repository.dart';
import 'package:wisp/models/models.dart';

/// Exercises the Firestore data layer against an in-memory Firestore.
///
/// This checks the half the rules cannot: that documents are written in
/// the shape `docs/firestore-model.md` describes, that the denormalised
/// counters move with the writes that change them, and that what comes
/// back out maps onto the same models the screens already read.
void main() {
  late FakeFirebaseFirestore db;
  late FirestoreRepository repository;

  const roshan = AppUser(uid: 'u_roshan', name: 'Roshan');
  const meera = AppUser(uid: 'u_meera', name: 'Meera');

  setUp(() {
    db = FakeFirebaseFirestore();
    repository = FirestoreRepository(firestore: db);
  });

  Future<Map<String, dynamic>> groupDoc(String id) async =>
      (await db.collection('groups').doc(id).get()).data()!;

  Future<Group> newGroup({
    GroupTemplate template = GroupTemplate.trip,
    int maxPeople = 6,
  }) => repository.createGroup(
    owner: roshan,
    name: 'Goa, December',
    emoji: '✈️',
    template: template,
    maxPeople: maxPeople,
  );

  group('creating a group', () {
    test('a template\'s sections are written without emoji', () async {
      for (final template in GroupTemplate.values) {
        final group = await repository.createGroup(
          owner: roshan,
          name: template.label,
          emoji: '',
          template: template,
          maxPeople: 6,
        );
        final sections = await db
            .collection('groups')
            .doc(group.id)
            .collection('sections')
            .get();
        for (final doc in sections.docs) {
          expect(doc.data()['emoji'], '',
              reason: '${template.label}: ${doc.data()['name']}');
        }
      }
    });

    test('writes the group, its sections and its invite', () async {
      final group = await newGroup();
      final data = await groupDoc(group.id);

      expect(data['name'], 'Goa, December');
      expect(data['ownerId'], roshan.uid);
      expect(data['memberIds'], [roshan.uid]);
      expect(data['openCount'], 0);
      expect(data['inviteActive'], true);

      // The name rides along on the group, so nothing reads a user doc
      // to draw an avatar.
      final members = data['members'] as Map<String, dynamic>;
      expect(members[roshan.uid]['name'], 'Roshan');

      final sections = await db
          .collection('groups')
          .doc(group.id)
          .collection('sections')
          .get();
      expect(sections.docs.map((d) => d.data()['name']), [
        'Itinerary',
        'Packing list',
        'Places to eat',
        'Budget notes',
      ]);

      final invite = await db.collection('invites').doc(group.code).get();
      expect(invite.exists, isTrue);
      expect(invite.data()!['groupId'], group.id);
      expect(invite.data()!['active'], true);
    });

    test('a custom group starts with no sections', () async {
      final group = await newGroup(template: GroupTemplate.custom);
      final sections = await db
          .collection('groups')
          .doc(group.id)
          .collection('sections')
          .get();

      expect(sections.docs, isEmpty);
    });

    test('the invite preview carries what the join screen needs', () async {
      final group = await newGroup();
      final invite = await repository.fetchInvite(group.code);

      expect(invite, isNotNull);
      expect(invite!.name, 'Goa, December');
      expect(invite.emoji, '✈️');
      expect(invite.template, GroupTemplate.trip);
      expect(invite.joined, 1);
      expect(invite.maxPeople, 6);
      expect(invite.ownerName, 'Roshan');
      expect(invite.memberNames, ['Roshan']);
      expect(invite.isFull, isFalse);
    });

    test('somebody who is NOT a member can find the group by code',
        () async {
      // The whole point of the invite document. Searching the groups on
      // the device cannot work here: a stranger's device holds only
      // their own groups, so the code would never match anything.
      final group = await newGroup();

      final invite = await repository.fetchInvite(group.code);

      expect(invite, isNotNull);
      expect(invite!.groupId, group.id);
      expect(invite.name, 'Goa, December');
      // Meera is not in this group, and the group query proves it.
      final hers = await repository.watchGroups(meera.uid).first;
      expect(hers.groups, isEmpty);
    });

    test('a lowercase code still finds the invite', () async {
      final group = await newGroup();

      expect(
        (await repository.fetchInvite(group.code.toLowerCase()))?.groupId,
        group.id,
      );
    });
  });

  group('the open counter', () {
    test('rises when a point is added', () async {
      final group = await newGroup();
      final section = await repository.addSection(
        groupId: group.id,
        name: 'Packing list',
        emoji: '🎒',
        sortMode: SortMode.manual,
        order: 1,
      );

      await repository.addPoint(
        section: section,
        author: roshan,
        title: 'Sunscreen',
        order: 1,
      );

      expect((await groupDoc(group.id))['openCount'], 1);
    });

    test('falls on a tick and rises again on an untick', () async {
      final group = await newGroup();
      final section = await repository.addSection(
        groupId: group.id,
        name: 'Packing list',
        emoji: '🎒',
        sortMode: SortMode.manual,
        order: 1,
      );
      final point = await repository.addPoint(
        section: section,
        author: roshan,
        title: 'Sunscreen',
        order: 1,
      );

      await repository.setDone(point, true, meera);
      expect((await groupDoc(group.id))['openCount'], 0);

      await repository.setDone(point, false, meera);
      expect((await groupDoc(group.id))['openCount'], 1);
    });

    test('a tick records who did it and shows up as the latest activity',
        () async {
      final group = await newGroup();
      final section = await repository.addSection(
        groupId: group.id,
        name: 'Packing list',
        emoji: '🎒',
        sortMode: SortMode.manual,
        order: 1,
      );
      final point = await repository.addPoint(
        section: section,
        author: roshan,
        title: 'Sunscreen',
        order: 1,
      );

      await repository.setDone(point, true, meera);

      final stored = await db
          .collection('groups')
          .doc(group.id)
          .collection('points')
          .doc(point.id)
          .get();
      expect(stored.data()!['done'], true);
      expect(stored.data()!['doneBy'], meera.uid);

      final activity = (await groupDoc(group.id))['lastActivity'];
      expect(activity['actorId'], meera.uid);
      expect(activity['verb'], 'ticked');
      expect(activity['subject'], 'Sunscreen');
    });

    test('adding a point records which list it went into', () async {
      final group = await newGroup();
      final sections = await repository.watchSections(group.id).first;
      final packing = sections.firstWhere((s) => s.name == 'Packing list');

      await repository.addPoint(
        section: packing,
        author: meera,
        title: 'Hat',
        order: 1,
      );

      final activity = (await groupDoc(group.id))['lastActivity'];
      expect(activity['subject'], 'Hat');
      expect(activity['place'], 'Packing list');

      // And it comes back out on the group card.
      final snapshot = await repository.watchGroups(roshan.uid).first;
      final line = snapshot.activities.single.describe('Meera');
      expect(line, 'Meera added “Hat” to Packing list');
    });

    test('deleting an open point takes the counter down with it', () async {
      final group = await newGroup();
      final section = await repository.addSection(
        groupId: group.id,
        name: 'Packing list',
        emoji: '🎒',
        sortMode: SortMode.manual,
        order: 1,
      );
      final point = await repository.addPoint(
        section: section,
        author: roshan,
        title: 'Sunscreen',
        order: 1,
      );

      await repository.deletePoint(point);

      expect((await groupDoc(group.id))['openCount'], 0);
      final points = await db
          .collection('groups')
          .doc(group.id)
          .collection('points')
          .get();
      expect(points.docs, isEmpty);
    });

    test('deleting a done point leaves the counter alone', () async {
      final group = await newGroup();
      final section = await repository.addSection(
        groupId: group.id,
        name: 'Packing list',
        emoji: '🎒',
        sortMode: SortMode.manual,
        order: 1,
      );
      final open = await repository.addPoint(
        section: section,
        author: roshan,
        title: 'Sunscreen',
        order: 1,
      );
      final done = await repository.addPoint(
        section: section,
        author: roshan,
        title: 'Flip-flops',
        order: 2,
      );
      await repository.setDone(done, true, roshan);

      await repository.deletePoint(
        done.copyWith(done: true, doneBy: roshan.uid),
      );

      // Only the still-open one is counted.
      expect((await groupDoc(group.id))['openCount'], 1);
      expect(open.done, isFalse);
    });
  });

  group('comments', () {
    test('are counted on the point they belong to', () async {
      final group = await newGroup();
      final section = await repository.addSection(
        groupId: group.id,
        name: 'Itinerary',
        emoji: '🗓️',
        sortMode: SortMode.time,
        order: 1,
      );
      final point = await repository.addPoint(
        section: section,
        author: roshan,
        title: 'Dudhsagar falls',
        order: 1,
      );

      await repository.addComment(point, meera, 'Count me in.');

      final stored = await db
          .collection('groups')
          .doc(group.id)
          .collection('points')
          .doc(point.id)
          .get();
      expect(stored.data()!['commentCount'], 1);

      final comments = await repository.watchComments(group.id, point.id).first;
      expect(comments.single.text, 'Count me in.');
      expect(comments.single.authorId, meera.uid);
    });

    test('go with the point when it is deleted', () async {
      final group = await newGroup();
      final section = await repository.addSection(
        groupId: group.id,
        name: 'Itinerary',
        emoji: '🗓️',
        sortMode: SortMode.time,
        order: 1,
      );
      final point = await repository.addPoint(
        section: section,
        author: roshan,
        title: 'Dudhsagar falls',
        order: 1,
      );
      await repository.addComment(point, meera, 'Count me in.');

      await repository.deletePoint(point);

      expect(await repository.watchComments(group.id, point.id).first, isEmpty);
    });
  });

  group('joining', () {
    test('adds the member to both the id list and the name map', () async {
      final group = await newGroup();

      final outcome = await repository.joinGroup(
        code: group.code,
        user: meera,
      );

      expect(outcome, JoinOutcome.joined);
      final data = await groupDoc(group.id);
      expect(data['memberIds'], [roshan.uid, meera.uid]);
      expect((data['members'] as Map)[meera.uid]['name'], 'Meera');
    });

    // Being in already is noticed by AppState, which has the group
    // list; the repository cannot read the group to find out, because
    // the person joining is not a member yet. What it must guarantee
    // is that a second attempt cannot double anybody up.
    test('a second attempt never duplicates the member', () async {
      final group = await newGroup();
      await repository.joinGroup(code: group.code, user: meera);
      await repository.joinGroup(code: group.code, user: meera);

      final data = await groupDoc(group.id);
      expect(data['memberIds'], [roshan.uid, meera.uid]);
      expect((data['members'] as Map).keys, hasLength(2));
    });

    // The bug this replaced: joining ran in a transaction, and a
    // transaction opens by reading the document it is about to write.
    // A non-member cannot read a group, so the join was refused before
    // it ever reached the write. Here the group is simply made
    // unreadable — which is exactly what the rules do to a stranger —
    // and the join still has to go through.
    test('the join never reads the group it is joining', () async {
      // No `rules_version` line: the fake's parser rejects it and
      // prints a warning, though it applies the rest either way.
      final sealed = FakeFirebaseFirestore(securityRules: '''
service cloud.firestore {
  match /databases/{database}/documents {
    match /groups/{groupId} {
      allow read: if false;
      allow write: if true;
      match /{sub=**} { allow read, write: if true; }
    }
    match /invites/{code} { allow read, write: if true; }
    match /users/{userId} { allow read, write: if true; }
    match /shares/{token} { allow read, write: if true; }
  }
}
''');
      final guarded = FirestoreRepository(firestore: sealed);
      final group = await guarded.createGroup(
        owner: roshan,
        name: 'Goa, December',
        emoji: '✈️',
        template: GroupTemplate.trip,
        maxPeople: 6,
      );

      expect(
        await guarded.joinGroup(code: group.code, user: meera),
        JoinOutcome.joined,
      );
    });

    test('joining bumps the count the next person will see', () async {
      final group = await newGroup();
      await repository.joinGroup(code: group.code, user: meera);

      final invite = await repository.fetchInvite(group.code);
      expect(invite!.joined, 2);
      expect(invite.memberNames, contains('Meera'));
    });

    test('a full group turns people away', () async {
      final group = await newGroup(maxPeople: 2);
      await repository.joinGroup(code: group.code, user: meera);

      expect(
        await repository.joinGroup(
          code: group.code,
          user: const AppUser(uid: 'u_aman', name: 'Aman'),
        ),
        JoinOutcome.full,
      );
      expect((await groupDoc(group.id))['memberIds'], hasLength(2));
    });

    test('a switched-off invite turns people away', () async {
      final group = await newGroup();
      await repository.setInviteActive(group, false);

      // Not `notFound`: the group plainly exists, and saying so lets
      // the screen offer "ask the owner for a new link".
      expect(
        await repository.joinGroup(code: group.code, user: meera),
        JoinOutcome.inactive,
      );
    });

    test('an unknown code finds nothing', () async {
      expect(
        await repository.joinGroup(code: 'ZZZZZZ', user: meera),
        JoinOutcome.notFound,
      );
    });
  });

  group('invites', () {
    test('a new link replaces the old document', () async {
      final group = await newGroup();
      final oldCode = group.code;

      final newCode = await repository.rotateInviteCode(group, {
        roshan.uid: 'Roshan',
      });

      expect(newCode, isNot(oldCode));
      expect((await db.collection('invites').doc(oldCode).get()).exists,
          isFalse);
      expect((await db.collection('invites').doc(newCode).get()).exists,
          isTrue);
      expect((await groupDoc(group.id))['code'], newCode);
    });

    test('raising the limit shows on the preview', () async {
      final group = await newGroup();
      await repository.setMaxPeople(group, 12);

      expect((await repository.fetchInvite(group.code))!.maxPeople, 12);
    });
  });

  group('members', () {
    test('removing one drops them from the list and the map', () async {
      final group = await newGroup();
      await repository.joinGroup(code: group.code, user: meera);

      await repository.removeMember(group, meera.uid);

      final data = await groupDoc(group.id);
      expect(data['memberIds'], [roshan.uid]);
      expect((data['members'] as Map).containsKey(meera.uid), isFalse);
    });
  });

  group('reading back', () {
    test('a group round-trips with its members and activity', () async {
      final created = await newGroup();
      await repository.joinGroup(code: created.code, user: meera);

      final snapshot = await repository.watchGroups(meera.uid).first;

      expect(snapshot.groups.single.name, 'Goa, December');
      expect(snapshot.groups.single.emoji, '✈️');
      expect(snapshot.groups.single.template, GroupTemplate.trip);
      expect(snapshot.groups.single.openCount, 0);
      expect(snapshot.users[roshan.uid]?.name, 'Roshan');
      expect(snapshot.users[meera.uid]?.name, 'Meera');
    });

    test('the groups query only returns groups you are in', () async {
      await newGroup();

      expect(await repository.watchGroups(meera.uid).first,
          isA<GroupsSnapshot>().having((s) => s.groups, 'groups', isEmpty));
    });

    test('a point round-trips its date, its author and its order', () async {
      final group = await newGroup();
      final section = await repository.addSection(
        groupId: group.id,
        name: 'Itinerary',
        emoji: '🗓️',
        sortMode: SortMode.time,
        order: 1,
      );
      final when = DateTime(2026, 12, 19, 6, 10);
      await repository.addPoint(
        section: section,
        author: roshan,
        title: 'Flight BOM → GOI',
        link: 'https://maps.app.goo.gl/x',
        localDateTime: when,
        order: 3,
      );

      final points = await repository.watchPoints(group.id).first;
      final point = points.single;

      expect(point.title, 'Flight BOM → GOI');
      expect(point.createdBy, roshan.uid);
      expect(point.order, 3);
      expect(point.link, 'https://maps.app.goo.gl/x');
      expect(point.localDateTime, when);
      expect(point.done, isFalse);
    });

    test('an all-day point keeps its flag', () async {
      final group = await newGroup();
      final section = await repository.addSection(
        groupId: group.id,
        name: 'Itinerary',
        emoji: '🗓️',
        sortMode: SortMode.time,
        order: 1,
      );
      await repository.addPoint(
        section: section,
        author: roshan,
        title: 'Beach day',
        localDateTime: DateTime(2026, 12, 22),
        allDay: true,
        order: 1,
      );

      expect((await repository.watchPoints(group.id).first).single.allDay,
          isTrue);
    });

    test('a section round-trips its sort mode', () async {
      final group = await newGroup();

      final sections = await repository.watchSections(group.id).first;
      final itinerary = sections.firstWhere((s) => s.name == 'Itinerary');

      expect(itinerary.sortMode, SortMode.time);
      expect(itinerary.groupId, group.id);
    });
  });

  group('reordering', () {
    test('a drop writes only the moved point', () async {
      final group = await newGroup();
      final section = await repository.addSection(
        groupId: group.id,
        name: 'Packing list',
        emoji: '🎒',
        sortMode: SortMode.manual,
        order: 1,
      );
      final first = await repository.addPoint(
        section: section, author: roshan, title: 'A', order: 1);
      await repository.addPoint(
        section: section, author: roshan, title: 'B', order: 2);

      await repository.reorderPoint(first, 2.5);

      final points = await repository.watchPoints(group.id).first;
      expect(points.firstWhere((p) => p.title == 'A').order, 2.5);
      expect(points.firstWhere((p) => p.title == 'B').order, 2);
    });

    test('a renumber rewrites the whole section', () async {
      final group = await newGroup();
      final section = await repository.addSection(
        groupId: group.id,
        name: 'Packing list',
        emoji: '🎒',
        sortMode: SortMode.manual,
        order: 1,
      );
      final a = await repository.addPoint(
        section: section, author: roshan, title: 'A', order: 1.00001);
      final b = await repository.addPoint(
        section: section, author: roshan, title: 'B', order: 1.00002);

      await repository.renumberPoints(group.id, {a.id: 1, b.id: 2});

      final points = await repository.watchPoints(group.id).first;
      expect(points.firstWhere((p) => p.title == 'A').order, 1);
      expect(points.firstWhere((p) => p.title == 'B').order, 2);
    });
  });

  group('sections', () {
    test('deleting one takes its points and fixes the counter', () async {
      final group = await newGroup();
      final section = await repository.addSection(
        groupId: group.id,
        name: 'Packing list',
        emoji: '🎒',
        sortMode: SortMode.manual,
        order: 1,
      );
      final kept = await repository.addSection(
        groupId: group.id,
        name: 'Places to eat',
        emoji: '🍤',
        sortMode: SortMode.manual,
        order: 2,
      );
      await repository.addPoint(
        section: section, author: roshan, title: 'A', order: 1);
      await repository.addPoint(
        section: section, author: roshan, title: 'B', order: 2);
      await repository.addPoint(
        section: kept, author: roshan, title: 'C', order: 1);
      expect((await groupDoc(group.id))['openCount'], 3);

      final points = await repository.watchPoints(group.id).first;
      await repository.deleteSection(
        section,
        points.where((p) => p.sectionId == section.id).toList(),
      );

      expect((await groupDoc(group.id))['openCount'], 1);
      expect(
        (await repository.watchPoints(group.id).first).map((p) => p.title),
        ['C'],
      );
    });

    test('moving swaps the two orders', () async {
      final group = await newGroup();
      final sections = await repository.watchSections(group.id).first;
      final itinerary = sections.firstWhere((s) => s.name == 'Itinerary');
      final packing = sections.firstWhere((s) => s.name == 'Packing list');

      await repository.swapSectionOrder(packing, itinerary);

      final after = await repository.watchSections(group.id).first;
      expect(after.firstWhere((s) => s.name == 'Packing list').order,
          itinerary.order);
      expect(after.firstWhere((s) => s.name == 'Itinerary').order,
          packing.order);
    });
  });

  group('view links', () {
    Share shareFor(Group group) => Share(
      token: 'tok_test_000000000000',
      groupId: group.id,
      sectionIds: const [kShareAll],
      showNames: true,
      active: true,
      createdBy: roshan.uid,
      createdAt: DateTime(2026, 11, 1),
      updatedAt: DateTime(2026, 11, 2),
      snapshot: const ShareSnapshot(
        groupName: 'Goa, December',
        groupEmoji: '✈️',
        sections: [
          SnapshotSection(
            name: 'Itinerary',
            emoji: '🗓️',
            sortMode: SortMode.time,
            points: [
              SnapshotPoint(title: 'Flight', done: false, addedBy: 'Roshan'),
            ],
          ),
        ],
      ),
    );

    test('a share round-trips its snapshot', () async {
      final group = await newGroup();
      await repository.createShare(shareFor(group));

      final loaded = await repository.fetchShare('tok_test_000000000000');

      expect(loaded, isNotNull);
      expect(loaded!.groupId, group.id);
      expect(loaded.showNames, isTrue);
      expect(loaded.isWholeBoard, isTrue);
      expect(loaded.snapshot.groupName, 'Goa, December');
      expect(loaded.snapshot.sections.single.sortMode, SortMode.time);
      expect(loaded.snapshot.sections.single.points.single.addedBy, 'Roshan');
    });

    test('a new token moves the document', () async {
      final group = await newGroup();
      final share = shareFor(group);
      await repository.createShare(share);

      final rotated = share.copyWith(token: 'tok_test_111111111111');
      await repository.replaceShareToken(share.token, rotated);

      expect(await repository.fetchShare(share.token), isNull);
      expect(await repository.fetchShare(rotated.token), isNotNull);
    });

    test('an unknown token finds nothing', () async {
      expect(await repository.fetchShare('nope'), isNull);
    });
  });

  group('deleting a group', () {
    test('takes its sections, points, comments, invite and share',
        () async {
      final group = await newGroup();
      final section = await repository.addSection(
        groupId: group.id,
        name: 'Packing list',
        emoji: '🎒',
        sortMode: SortMode.manual,
        order: 1,
      );
      final point = await repository.addPoint(
        section: section, author: roshan, title: 'A', order: 1);
      await repository.addComment(point, roshan, 'hello');
      await repository.createShare(
        Share(
          token: 'tok_delete_00000000',
          groupId: group.id,
          sectionIds: const [kShareAll],
          showNames: true,
          active: true,
          createdBy: roshan.uid,
          createdAt: DateTime(2026, 11, 1),
          updatedAt: DateTime(2026, 11, 1),
          snapshot: const ShareSnapshot(
            groupName: 'Goa, December',
            groupEmoji: '✈️',
            sections: [],
          ),
        ),
      );

      await repository.deleteGroup(group);

      expect((await db.collection('groups').doc(group.id).get()).exists,
          isFalse);
      expect(await repository.watchSections(group.id).first, isEmpty);
      expect(await repository.watchPoints(group.id).first, isEmpty);
      expect(await repository.watchComments(group.id, point.id).first,
          isEmpty);
      expect((await db.collection('invites').doc(group.code).get()).exists,
          isFalse);
      expect(await repository.fetchShare('tok_delete_00000000'), isNull);
    });
  });
}
