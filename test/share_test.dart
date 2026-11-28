import 'package:flutter_test/flutter_test.dart';
import 'package:wisp/data/seed.dart';
import 'package:wisp/models/models.dart';
import 'package:wisp/services/share_service.dart';
import 'package:wisp/state/app_state.dart';

/// The view-link feature: snapshot copies, scope, names, and the
/// on/off and rotate controls.
void main() {
  late AppState state;

  setUp(() async {
    state = AppState();
    await state.signIn();
  });

  Future<Share> createWholeBoard() async =>
      (await state.createShare(
        groupId: 'g_goa',
        sectionIds: const [kShareAll],
        showNames: true,
      ))!;

  group('tokens', () {
    test('are 20 characters and not repeated', () async {
      final first = await createWholeBoard();
      final second = (await state.createShare(
        groupId: 'g_riya',
        sectionIds: const [kShareAll],
        showNames: true,
      ))!;

      expect(first.token.length, 20);
      expect(RegExp(r'^[A-Za-z0-9]{20}$').hasMatch(first.token), isTrue);
      expect(first.token, isNot(second.token));
    });

    test('build the view link', () async {
      final share = await createWholeBoard();

      expect(share.viewLink, 'wisp.web.app/view/${share.token}');
      expect(share.viewUrl, 'https://wisp.web.app/view/${share.token}');
    });
  });

  group('the snapshot', () {
    test('copies the whole board, open and done points alike', () async {
      final snapshot = (await createWholeBoard()).snapshot;

      expect(snapshot.groupName, 'Goa, December');
      expect(snapshot.groupEmoji, '✈️');
      expect(snapshot.sections.map((s) => s.name), [
        'Itinerary',
        'Packing list',
        'Places to eat',
        'Budget notes',
      ]);
      // 16 open plus the two already ticked.
      expect(snapshot.pointCount, 18);
    });

    test('keeps one section when that is all that was shared', () async {
      final share = (await state.createShare(
        groupId: 'g_goa',
        sectionIds: const ['s_itinerary'],
        showNames: true,
      ))!;

      expect(share.isWholeBoard, isFalse);
      expect(share.singleSectionId, 's_itinerary');
      expect(share.snapshot.sections.length, 1);
      expect(share.snapshot.sections.first.name, 'Itinerary');
    });

    test('orders a time section by date, undated last', () async {
      final share = (await state.createShare(
        groupId: 'g_goa',
        sectionIds: const ['s_itinerary'],
        showNames: true,
      ))!;
      final points = share.snapshot.sections.first.points;

      expect(points.first.title, 'Flight BOM → GOI');
      // The two without a date sit at the bottom, in their own order —
      // including the ticked one.
      expect(points.map((p) => p.title).toList().sublist(points.length - 2), [
        'Book the villa',
        'Beach day at Palolem',
      ]);
      expect(points.last.dateTimeUtc, isNull);
    });

    test('carries names, and real ones rather than "You"', () async {
      final share = await createWholeBoard();
      final packing = share.snapshot.sections[1].points;

      expect(packing.first.title, 'Sunscreen SPF 50');
      expect(packing.first.addedBy, 'Roshan');
    });

    test('leaves names out when the owner turns them off', () async {
      final share = (await state.createShare(
        groupId: 'g_goa',
        sectionIds: const [kShareAll],
        showNames: false,
      ))!;

      expect(
        share.snapshot.sections.expand((s) => s.points).every(
          (p) => p.addedBy == null,
        ),
        isTrue,
      );
    });

    test('marks ticked points as done', () async {
      final share = await createWholeBoard();
      final villa = share.snapshot.sections.first.points.firstWhere(
        (p) => p.title == 'Book the villa',
      );

      expect(villa.done, isTrue);
    });

    test('never carries comments', () async {
      final share = await createWholeBoard();
      final map = share.toMap();
      final snapshot = map['snapshot']! as Map<String, dynamic>;
      final sections = snapshot['sections']! as List;
      final points = (sections.first as Map<String, dynamic>)['points']! as List;

      expect(points.first, isNot(contains('comments')));
      expect(map.toString(), isNot(contains('jeep safari')));
    });
  });

  group('staying out of date on purpose', () {
    test('edits do not reach viewers until the copy is updated', () async {
      final share = await createWholeBoard();
      await state.addPoint(
        section: state.sectionById('s_packing')!,
        title: 'Snorkel',
      );

      final stale = state.shareByToken(share.token)!;
      expect(
        stale.snapshot.sections[1].points.map((p) => p.title),
        isNot(contains('Snorkel')),
      );

      await state.refreshShare(share.token);
      final fresh = state.shareByToken(share.token)!;
      expect(
        fresh.snapshot.sections[1].points.map((p) => p.title),
        contains('Snorkel'),
      );
      expect(fresh.updatedAt.isAfter(stale.updatedAt), isTrue);
    });

    test('changing the scope rebuilds the copy straight away', () async {
      final share = await createWholeBoard();
      await state.updateShare(share.token, sectionIds: ['s_packing']);

      final updated = state.shareByToken(share.token)!;
      expect(updated.snapshot.sections.length, 1);
      expect(updated.snapshot.sections.first.name, 'Packing list');
    });

    test('turning names off rebuilds the copy straight away', () async {
      final share = await createWholeBoard();
      await state.updateShare(share.token, showNames: false);

      final updated = state.shareByToken(share.token)!;
      expect(updated.showNames, isFalse);
      expect(updated.snapshot.sections.first.points.first.addedBy, isNull);
    });
  });

  group('the owner controls', () {
    test('a switched-off link stops resolving', () async {
      final share = await createWholeBoard();
      await state.setShareActive(share.token, false);

      expect(state.shareByToken(share.token), isNull);
      // The owner can still see it on the share screen.
      expect(state.ownedShareByToken(share.token), isNotNull);

      await state.setShareActive(share.token, true);
      expect(state.shareByToken(share.token), isNotNull);
    });

    test('a new link stops the old one working', () async {
      final share = await createWholeBoard();
      final rotated = (await state.rotateShareToken(share.token))!;

      expect(rotated.token, isNot(share.token));
      expect(state.shareByToken(share.token), isNull);
      expect(state.shareByToken(rotated.token), isNotNull);
      // Still the same link, with the same copy on it.
      expect(state.shareFor('g_goa')!.token, rotated.token);
      expect(rotated.snapshot.groupName, 'Goa, December');
    });

    test('making a link again replaces the old one', () async {
      final first = await createWholeBoard();
      final second = (await state.createShare(
        groupId: 'g_goa',
        sectionIds: const ['s_packing'],
        showNames: true,
      ))!;

      expect(second.token, isNot(first.token));
      expect(state.shareByToken(first.token), isNull);
      expect(state.shareFor('g_goa')!.token, second.token);
    });

    test('a group starts with the seeded demo link', () {
      final seeded = state.shareFor('g_goa');

      expect(seeded, isNotNull);
      expect(seeded!.token, kDemoShareToken);
      expect(seeded.snapshot.sections.single.name, 'Itinerary');
    });

    test('deleting the group takes the link with it', () async {
      final share = await createWholeBoard();
      await state.deleteGroup('g_goa');

      expect(state.shareByToken(share.token), isNull);
      expect(state.shareFor('g_goa'), isNull);
    });

    test('an unknown token resolves to nothing', () {
      expect(state.shareByToken('nope'), isNull);
    });
  });

  group('share as text', () {
    test('lists the points and signs off with the product', () async {
      final share = await createWholeBoard();
      final text = ShareService.asText(share.snapshot, url: share.viewUrl);

      expect(text, startsWith('✈️ Goa, December'));
      expect(text, contains('🎒 Packing list'));
      expect(text, contains('• Sunscreen SPF 50'));
      expect(text, contains('✓ Book the villa'));
      expect(text, contains(share.viewUrl));
      expect(text, endsWith('— shared from Wisp · wisp.web.app'));
    });

    test('says so when a section is empty', () async {
      await state.addSection(
        groupId: 'g_goa',
        name: 'Souvenirs',
        emoji: '🛒',
        sortMode: SortMode.manual,
      );
      final share = await createWholeBoard();

      expect(
        ShareService.asText(share.snapshot),
        contains('(nothing here yet)'),
      );
    });
  });

  group('round trip', () {
    test('a share survives toMap and fromMap', () async {
      final share = await createWholeBoard();
      final restored = Share.fromMap(share.token, share.toMap());

      expect(restored.token, share.token);
      expect(restored.groupId, share.groupId);
      expect(restored.sectionIds, share.sectionIds);
      expect(restored.showNames, share.showNames);
      expect(restored.active, share.active);
      expect(restored.snapshot.groupName, share.snapshot.groupName);
      expect(restored.snapshot.pointCount, share.snapshot.pointCount);
      expect(
        restored.snapshot.sections.first.sortMode,
        SortMode.time,
      );
      expect(
        restored.snapshot.sections.first.points.first.title,
        share.snapshot.sections.first.points.first.title,
      );
    });
  });
}
