import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wisp/data/firestore_repository.dart';
import 'package:wisp/models/models.dart';
import 'package:wisp/services/auth_service.dart';
import 'package:wisp/state/app_state.dart';

/// The half of [AppState] that only runs against Firestore.
///
/// Every bug that reached a real phone has lived here: the seeded mode
/// the other tests drive is a different code path entirely, and it is
/// always a member looking at data that already exists. These drive the
/// remote path instead, as the person who is *not* yet in the group and
/// as a session that has come back without a display name.
class _FakeAuth implements AuthService {
  _FakeAuth(this._user);

  AppUser? _user;
  final _controller = StreamController<AppUser?>.broadcast();

  @override
  Stream<AppUser?> get changes => _controller.stream;

  @override
  AppUser? get currentUser => _user;

  /// A later launch, where Google hands back less than it did before.
  void emit(AppUser? user) {
    _user = user;
    _controller.add(user);
  }

  @override
  Future<AppUser?> completeRedirect() async => null;

  @override
  Future<AppUser?> signInWithGoogle() async => _user;

  @override
  Future<void> signOut() async => emit(null);
}

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreRepository repository;

  const roshan = AppUser(uid: 'u_roshan', name: 'roshan mishra');
  const brother = AppUser(uid: 'u_brother', name: 'Arjun');

  setUp(() {
    db = FakeFirebaseFirestore();
    repository = FirestoreRepository(firestore: db);
  });

  /// Lets the auth listener and the groups stream both deliver.
  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

  Future<AppState> signedInAs(AppUser user) async {
    final auth = _FakeAuth(user);
    final state = AppState(auth: auth, repository: repository);
    addTearDown(state.dispose);
    await settle();
    return state;
  }

  Future<Group> ownedByRoshan() => repository.createGroup(
    owner: roshan,
    name: 'Goa trip',
    emoji: '✈️',
    template: GroupTemplate.trip,
    maxPeople: 6,
  );

  group('your own name', () {
    test('a session without one does not overwrite the stored name', () async {
      final group = await ownedByRoshan();
      // The account comes back nameless — no display name, no email.
      final state = await signedInAs(
        const AppUser(uid: 'u_roshan', name: AppUser.unknownName),
      );
      await settle();

      // The group still knows who this is, so the screen must use that
      // rather than the placeholder the session arrived with.
      expect(state.user(roshan.uid).name, 'roshan mishra');
      expect(state.user(roshan.uid).initial, 'R');
      expect(group.memberIds, [roshan.uid]);
    });

    test('a real name is written back onto a group still saying "Someone"',
        () async {
      // A group created before the account had a display name: every
      // other member sees "Someone" for the owner, for good.
      final group = await ownedByRoshan();
      await db.collection('groups').doc(group.id).update({
        'members.${roshan.uid}': {'name': AppUser.unknownName},
      });

      await signedInAs(roshan);
      await settle();

      final stored = (await db.collection('groups').doc(group.id).get())
          .data()!['members'] as Map;
      expect(stored[roshan.uid]['name'], 'roshan mishra',
          reason: 'the repair never reached Firestore');
    });

    test('a correct name is left alone rather than rewritten', () async {
      final group = await ownedByRoshan();
      await signedInAs(roshan);
      await settle();

      final stored = (await db.collection('groups').doc(group.id).get())
          .data()!['members'] as Map;
      expect(stored[roshan.uid]['name'], 'roshan mishra');
    });
  });

  group('joining by code, as somebody not in the group', () {
    test('the brother joins and the group arrives in his list', () async {
      final group = await ownedByRoshan();
      final state = await signedInAs(brother);
      await settle();
      expect(state.myGroups, isEmpty);

      final result = await state.joinWithCode(group.code);
      await settle();

      expect(result.outcome, JoinOutcome.joined);
      expect(state.myGroups.map((g) => g.id), [group.id]);
      expect(state.user(brother.uid).name, 'Arjun');
    });

    test('the lower-case code off a link works too', () async {
      final group = await ownedByRoshan();
      final state = await signedInAs(brother);

      final result = await state.joinWithCode(group.code.toLowerCase());
      expect(result.outcome, JoinOutcome.joined);
    });

    test('joining twice says so instead of failing', () async {
      final group = await ownedByRoshan();
      final state = await signedInAs(brother);
      await state.joinWithCode(group.code);
      await settle();

      final again = await state.joinWithCode(group.code);
      expect(again.outcome, JoinOutcome.alreadyMember);
      expect(again.group?.id, group.id);
      expect(state.myGroups, hasLength(1));
    });

    test('an unknown code is reported, not thrown', () async {
      final state = await signedInAs(brother);
      final result = await state.joinWithCode('ZZZZZZ');

      expect(result.outcome, JoinOutcome.notFound);
      expect(result.group, isNull);
    });

    test('a switched-off link says so', () async {
      final group = await ownedByRoshan();
      await repository.setInviteActive(group, false);
      final state = await signedInAs(brother);

      expect(
        (await state.joinWithCode(group.code)).outcome,
        JoinOutcome.inactive,
      );
    });

    test('a full group turns him away', () async {
      final group = await repository.createGroup(
        owner: roshan,
        name: 'Us two',
        emoji: '💑',
        template: GroupTemplate.couple,
        maxPeople: 2,
      );
      await repository.joinGroup(code: group.code, user: brother);

      final state = await signedInAs(
        const AppUser(uid: 'u_third', name: 'Third'),
      );
      expect(
        (await state.joinWithCode(group.code)).outcome,
        JoinOutcome.full,
      );
    });

    test('the next person to open the link sees a true count', () async {
      final group = await ownedByRoshan();
      final state = await signedInAs(brother);
      await state.joinWithCode(group.code);
      await settle();

      final preview = await state.loadInvite(group.code);
      expect(preview!.joined, 2, reason: 'the preview stayed at its old count');
      expect(preview.memberNames, containsAll(['roshan mishra', 'Arjun']));
    });
  });

  group('coming back to the app', () {
    test('the groups are still there after the session is re-delivered',
        () async {
      final group = await ownedByRoshan();
      final auth = _FakeAuth(roshan);
      final state = AppState(auth: auth, repository: repository);
      addTearDown(state.dispose);
      await settle();
      expect(state.myGroups.map((g) => g.id), [group.id]);

      // Firebase re-emits the same user on a cold start.
      auth.emit(roshan);
      await settle();

      expect(state.myGroups.map((g) => g.id), [group.id],
          reason: 'the groups vanished when auth re-fired');
    });

    test('signing out empties the list', () async {
      await ownedByRoshan();
      final auth = _FakeAuth(roshan);
      final state = AppState(auth: auth, repository: repository);
      addTearDown(state.dispose);
      await settle();
      expect(state.myGroups, hasLength(1));

      auth.emit(null);
      await settle();
      expect(state.myGroups, isEmpty);
    });
  });
}
