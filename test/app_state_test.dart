import 'package:flutter_test/flutter_test.dart';
import 'package:wisp/models/models.dart';
import 'package:wisp/state/app_state.dart';

/// Covers section 4 of the design spec — the behaviour table.
void main() {
  late AppState state;

  setUp(() async {
    state = AppState();
    await state.signIn();
  });

  Section section(String id) => state.sectionById(id)!;

  group('the name shown for a member', () {
    test('never falls back to "Someone" for a known member', () {
      // "Someone" renders as an S, which is how a lost display name
      // shows up in the UI.
      for (final uid in ['r', 'm', 'a', 'k']) {
        expect(state.user(uid).name, isNot('Someone'));
        expect(state.user(uid).initial, isNot('S'));
      }
    });

    test('an unknown uid is the only thing that yields "Someone"', () {
      expect(state.user('nobody_at_all').name, 'Someone');
    });

    test('the initial comes from the name', () {
      expect(state.user('r').initial, 'R');
      expect(state.user('m').initial, 'M');
    });
  });

  group('sign in and seed data', () {
    test('signs in as Roshan', () {
      expect(state.currentUser?.name, 'Roshan');
      expect(state.myUid, 'r');
    });

    test('lists only the groups I am in', () {
      // Most recent activity first.
      expect(state.myGroups.map((g) => g.name), [
        'Riya & me',
        'Goa, December',
        "Riya's 27th",
      ]);
      // Book club is the invite fixture — I am not a member yet.
      expect(state.myGroups.any((g) => g.name == 'Book club'), isFalse);
    });

    test('open counts match the screenshots', () {
      expect(state.groupOpenCount('g_goa'), 16);
      expect(state.groupOpenCount('g_riya'), 11);
      expect(state.groupOpenCount('g_party'), 6);
      expect(state.openCount('s_itinerary'), 6);
      expect(state.openCount('s_packing'), 5);
    });
  });

  group('points', () {
    test('ticking moves a point to Done and records who did it', () async {
      await state.setDone('p_sunscreen', true);

      final point = state.pointById('p_sunscreen')!;
      expect(point.done, isTrue);
      expect(point.doneBy, 'r');
      expect(point.doneAt, isNotNull);
      expect(state.donePoints('s_packing').first.id, 'p_sunscreen');
      expect(state.openCount('s_packing'), 4);
    });

    test('unticking puts it back in the list at its old order', () async {
      final before = state.pointById('p_sunscreen')!.order;
      await state.setDone('p_sunscreen', true);
      await state.setDone('p_sunscreen', false);

      final point = state.pointById('p_sunscreen')!;
      expect(point.done, isFalse);
      expect(point.doneBy, isNull);
      expect(point.order, before);
      expect(state.openPoints(section('s_packing')).first.id, 'p_sunscreen');
    });

    test('a quick add lands at the end with order max + 1', () async {
      final added = await state.addPoint(
        section: section('s_packing'),
        title: 'Hat',
      );

      expect(added.order, 7);
      expect(added.createdBy, 'r');
      expect(state.openPoints(section('s_packing')).last.id, added.id);
    });

    test('an added point shows up in the group activity line', () async {
      await state.addPoint(section: section('s_packing'), title: 'Hat');

      final activity = state.latestActivity('g_goa')!;
      // And says which list it went into.
      expect(activity.describe('You'), 'You added “Hat” to Packing list');
    });

    test('deleting a point takes its comments with it', () async {
      expect(state.commentCount('p_dudhsagar'), 3);
      await state.deletePoint('p_dudhsagar');

      expect(state.pointById('p_dudhsagar'), isNull);
      expect(state.commentsOf('p_dudhsagar'), isEmpty);
    });

    test('a comment is appended and counted', () async {
      await state.addComment('p_chapora', 'Bringing a jacket.');

      final comments = state.commentsOf('p_chapora');
      expect(comments.length, 3);
      expect(comments.last.text, 'Bringing a jacket.');
      expect(comments.last.authorId, 'r');
    });
  });

  group('ordering', () {
    test('time sections run earliest first, undated last', () {
      final open = state.openPoints(section('s_itinerary'));
      expect(open.first.id, 'p_flight');
      expect(open.last.id, 'p_palolem');
      expect(open.last.dateTimeUtc, isNull);
    });

    test('a drop between two points takes the midpoint order', () async {
      // Sunscreen (1) dropped between Power bank (2) and Bluetooth (3).
      await state.reorderPoint(section('s_packing'), 0, 1);

      expect(state.pointById('p_sunscreen')!.order, 2.5);
      expect(
        state.openPoints(section('s_packing')).map((p) => p.id),
        ['p_powerbank', 'p_sunscreen', 'p_speaker', 'p_aadhaar', 'p_swimwear'],
      );
    });

    test('a drop to the front orders before the old first point', () async {
      await state.reorderPoint(section('s_packing'), 4, 0);

      expect(state.openPoints(section('s_packing')).first.id, 'p_swimwear');
      expect(state.pointById('p_swimwear')!.order, lessThan(1));
    });

    test('the section renumbers once the gap gets too small', () async {
      List<double> orders() => state
          .openPoints(section('s_packing'))
          .map((p) => p.order)
          .toList();

      // Each drop into second place halves the gap below the first point.
      var sawFractions = false;
      var renumbered = false;

      for (var i = 0; i < 25 && !renumbered; i++) {
        await state.reorderPoint(section('s_packing'), 4, 1);
        final current = orders();
        if (current.any((o) => o != o.roundToDouble())) {
          sawFractions = true;
        } else if (sawFractions) {
          renumbered = true;
          expect(current, [1, 2, 3, 4, 5]);
        }
      }

      expect(renumbered, isTrue, reason: 'orders should be renumbered');
      expect(state.openPoints(section('s_packing')).length, 5);
    });
  });

  group('sections', () {
    test('a new section goes on the end', () async {
      final added = await state.addSection(
        groupId: 'g_goa',
        name: 'Souvenirs',
        emoji: '🛒',
        sortMode: SortMode.manual,
      );

      expect(state.sectionsOf('g_goa').last.id, added.id);
    });

    test('moving left swaps order with the neighbour', () async {
      await state.moveSection('s_packing', left: true);

      expect(state.sectionsOf('g_goa').map((s) => s.name), [
        'Packing list',
        'Itinerary',
        'Places to eat',
        'Budget notes',
      ]);
    });

    test('deleting a section takes its points and comments', () async {
      await state.deleteSection('s_itinerary');

      expect(state.sectionById('s_itinerary'), isNull);
      expect(state.pointById('p_flight'), isNull);
      expect(state.commentsOf('p_dudhsagar'), isEmpty);
      expect(state.groupOpenCount('g_goa'), 10);
    });
  });

  group('invites and joining', () {
    test('joining with a live code adds me to the group', () async {
      final result = await state.joinWithCode('KB7Q2M');

      expect(result.outcome, JoinOutcome.joined);
      expect(result.group!.memberIds, contains('r'));
      expect(state.myGroups.any((g) => g.name == 'Book club'), isTrue);
    });

    test('a lowercase code still matches', () async {
      expect((await state.joinWithCode('kb7q2m')).outcome, JoinOutcome.joined);
    });

    test('joining twice just reports that I am already in', () async {
      await state.joinWithCode('KB7Q2M');

      expect(
        (await state.joinWithCode('KB7Q2M')).outcome,
        JoinOutcome.alreadyMember,
      );
      expect(state.groupById('g_book')!.memberCount, 4);
    });

    test('an unknown code finds nothing', () async {
      expect((await state.joinWithCode('ZZZZZZ')).outcome,
          JoinOutcome.notFound);
    });

    test('a full group turns people away', () async {
      await state.setInviteActive('g_book', true);
      await state.setMaxPeople('g_book', 3);

      expect((await state.joinWithCode('KB7Q2M')).outcome, JoinOutcome.full);
      expect(state.groupById('g_book')!.memberCount, 3);
    });

    test('a switched-off link turns people away', () async {
      await state.setInviteActive('g_book', false);

      expect(
        (await state.joinWithCode('KB7Q2M')).outcome,
        JoinOutcome.inactive,
      );
    });

    test('a new link stops the old one working', () async {
      final oldCode = state.groupById('g_goa')!.code;
      final newCode = await state.rotateInviteCode('g_goa');

      expect(newCode, isNot(oldCode));
      expect(state.groupByCode(oldCode), isNull);
      expect(state.groupByCode(newCode)!.id, 'g_goa');
    });
  });

  group('group lifecycle', () {
    test('a new group starts with its template sections', () async {
      final group = await state.createGroup(
        name: 'Flat 4B weekends',
        emoji: '🏠',
        template: GroupTemplate.trip,
        maxPeople: 6,
      );

      expect(group.ownerId, 'r');
      expect(group.memberIds, ['r']);
      expect(state.sectionsOf(group.id).map((s) => s.name), [
        'Itinerary',
        'Packing list',
        'Places to eat',
        'Budget notes',
      ]);
      expect(state.sectionsOf(group.id).first.sortMode, SortMode.time);
    });

    test('a couple group is fixed at two people', () async {
      expect(GroupTemplate.couple.fixedMaxPeople, 2);
      expect(GroupTemplate.trip.fixedMaxPeople, isNull);
      expect(GroupTemplate.party.fixedMaxPeople, isNull);
      expect(GroupTemplate.custom.fixedMaxPeople, isNull);
    });

    test('a group can be renamed and re-emojied', () async {
      await state.renameGroup('g_goa', 'Goa in December');
      await state.setGroupEmoji('g_goa', '🎉');

      expect(state.groupById('g_goa')!.name, 'Goa in December');
      expect(state.groupById('g_goa')!.emoji, '🎉');
    });

    test('a custom group starts empty', () async {
      final group = await state.createGroup(
        name: 'Nothing yet',
        emoji: '📚',
        template: GroupTemplate.custom,
        maxPeople: 4,
      );

      expect(state.sectionsOf(group.id), isEmpty);
    });

    test('removing a member drops them from the group', () async {
      await state.removeMember('g_goa', 'k');

      expect(state.groupById('g_goa')!.memberIds, ['r', 'm', 'a']);
    });

    test('leaving takes the group off my list', () async {
      await state.leaveGroup('g_party');

      expect(state.myGroups.any((g) => g.id == 'g_party'), isFalse);
      expect(state.groupById('g_party'), isNotNull);
    });

    test('deleting a group clears everything under it', () async {
      await state.deleteGroup('g_goa');

      expect(state.groupById('g_goa'), isNull);
      expect(state.sectionsOf('g_goa'), isEmpty);
      expect(state.pointById('p_flight'), isNull);
      expect(state.commentsOf('p_dudhsagar'), isEmpty);
      expect(state.latestActivity('g_goa'), isNull);
    });
  });
}
