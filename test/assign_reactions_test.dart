import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:wisp/app.dart';
import 'package:wisp/state/app_state.dart';
import 'package:wisp/data/showcase.dart';
import 'package:wisp/models/models.dart';
import 'package:wisp/services/reminder_service.dart';
import 'package:wisp/widgets/point_tile.dart';
import 'package:wisp/widgets/reactions.dart';

/// Assigning a point, reacting to one, and when a reminder would fire.
void main() {
  Point dated(DateTime? at, {bool allDay = false, bool done = false}) => Point(
    id: 'p1',
    groupId: 'g1',
    sectionId: 's1',
    title: 'Flight',
    dateTimeUtc: at?.toUtc(),
    allDay: allDay,
    order: 1,
    createdBy: 'r',
    createdAt: DateTime(2026, 1, 1),
    done: done,
  );

  group('when a reminder fires', () {
    final now = DateTime(2026, 6, 1, 9);

    test('an hour before a timed point', () {
      final at = DateTime(2026, 6, 1, 18, 30);
      expect(
        ReminderService.dueAt(dated(at), now: now),
        DateTime(2026, 6, 1, 17, 30),
      );
    });

    test('the evening before an all-day one', () {
      final at = DateTime(2026, 6, 3);
      expect(
        ReminderService.dueAt(dated(at, allDay: true), now: now),
        DateTime(2026, 6, 2, 19),
      );
    });

    test('never for a point with no date', () {
      expect(ReminderService.dueAt(dated(null), now: now), isNull);
    });

    test('never for one already done', () {
      final at = DateTime(2026, 6, 1, 18);
      expect(ReminderService.dueAt(dated(at, done: true), now: now), isNull);
    });

    test('never for a moment that has passed', () {
      // Nine in the morning: an hour before a 9:30 flight is 8:30, gone.
      expect(
        ReminderService.dueAt(dated(DateTime(2026, 6, 1, 9, 30)), now: now),
        isNull,
      );
    });

    test('never for an all-day point whose evening has passed', () {
      expect(
        ReminderService.dueAt(
          dated(DateTime(2026, 6, 1), allDay: true),
          now: now,
        ),
        isNull,
      );
    });

    test('the id is stable for a point and differs between points', () {
      expect(ReminderService.idFor('abc'), ReminderService.idFor('abc'));
      expect(ReminderService.idFor('abc'), isNot(ReminderService.idFor('abd')));
      // Android notification ids are 32-bit signed.
      expect(ReminderService.idFor('a' * 64), lessThan(1 << 31));
      expect(ReminderService.idFor('a' * 64), greaterThanOrEqualTo(0));
    });
  });

  group('the model', () {
    test('reactions group by emoji with everyone who left one', () {
      final point = dated(null).copyWith(
        reactions: {'a': '👍', 'b': '👍', 'c': '🎉'},
      );

      expect(point.reactionsByEmoji['👍'], ['a', 'b']);
      expect(point.reactionsByEmoji['🎉'], ['c']);
    });

    test('a point round-trips its assignee and reactions', () {
      final point = dated(DateTime(2026, 6, 1, 8)).copyWith(
        assignedTo: 'u_meera',
        reactions: {'a': '👍'},
      );
      final back = Point.fromMap('p1', {...point.toMap(), 'groupId': 'g1'});

      expect(back.assignedTo, 'u_meera');
      expect(back.reactions, {'a': '👍'});
      expect(back.isAssigned, isTrue);
    });

    test('unassigned is the default and reads as such', () {
      expect(dated(null).isAssigned, isFalse);
      expect(dated(null).reactions, isEmpty);
    });
  });

  group('in the app', () {
    Future<void> openPoint(WidgetTester tester) async {
      await tester.pumpWidget(const WispApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Goa, December'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Anjuna flea market'));
      await tester.pumpAndSettle();
    }

    /// A reaction chip in the bar, as opposed to the same emoji sitting
    /// in the picker sheet behind it.
    Finder chip(WidgetTester tester, String emoji) => find.descendant(
      of: find.byType(ReactionBar),
      matching: find.text(emoji),
    );

    testWidgets('a point starts with nobody on it', (tester) async {
      await openPoint(tester);
      expect(find.text('Nobody is doing this'), findsOneWidget);
    });

    testWidgets('it can be handed to somebody, and taken back', (
      tester,
    ) async {
      await openPoint(tester);

      await tester.tap(find.text('Nobody is doing this'));
      await tester.pumpAndSettle();
      expect(find.text('Who is doing this?'), findsOneWidget);

      await tester.tap(find.textContaining('(you)'));
      await tester.pumpAndSettle();
      expect(find.text('Yours to do'), findsOneWidget);

      await tester.tap(find.text('Yours to do'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nobody in particular'));
      await tester.pumpAndSettle();
      expect(find.text('Nobody is doing this'), findsOneWidget);
    });

    testWidgets('reacting adds a chip, and reacting again takes it off', (
      tester,
    ) async {
      await openPoint(tester);

      await tester.tap(find.byIcon(LucideIcons.smilePlus));
      await tester.pumpAndSettle();
      await tester.tap(find.text('🎉').first);
      await tester.pumpAndSettle();

      expect(chip(tester, '🎉'), findsOneWidget);
      expect(find.text('1'), findsWidgets);

      // The chip itself is the toggle.
      await tester.tap(chip(tester, '🎉'));
      await tester.pumpAndSettle();
      expect(chip(tester, '🎉'), findsNothing);
    });

    testWidgets('one reaction each: a second choice replaces the first', (
      tester,
    ) async {
      await openPoint(tester);

      for (final emoji in ['🎉', '👍']) {
        await tester.tap(find.byIcon(LucideIcons.smilePlus));
        await tester.pumpAndSettle();
        await tester.tap(find.text(emoji).first);
        await tester.pumpAndSettle();
      }

      expect(chip(tester, '👍'), findsOneWidget);
      expect(chip(tester, '🎉'), findsNothing,
          reason: 'both reactions stuck, so one person counted twice');
    });

    // The screenshot that caught it: "Leave Pune" was added by Sid and
    // given to Sid, and the board read "Sid Sid".
    testWidgets('someone who added a point and is doing it is named once', (
      tester,
    ) async {
      final state = AppState(seed: buildShowcaseData());
      await state.signIn();
      await tester.pumpWidget(WispApp(state: state));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Goa trip'));
      await tester.pumpAndSettle();

      final tile = find.ancestor(
        of: find.text('Leave Pune'),
        matching: find.byType(PointTile),
      );
      expect(
        find.descendant(of: tile, matching: find.text('Sid')),
        findsOneWidget,
        reason: 'named twice — the Sid Sid bug is back',
      );
      // Still marked as theirs to do.
      expect(
        find.descendant(of: tile, matching: find.byIcon(LucideIcons.userCheck)),
        findsOneWidget,
      );
    });

    testWidgets('someone else doing your point is named, and so are you', (
      tester,
    ) async {
      final state = AppState(seed: buildShowcaseData());
      await state.signIn();
      await tester.pumpWidget(WispApp(state: state));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Goa trip'));
      await tester.pumpAndSettle();

      // "Check in at Anjuna" was added by Neha and given to Neha; hand
      // it to Sid and both names belong on the row.
      await state.assignPoint('p_checkin', 'sid');
      await tester.pumpAndSettle();
      final tile = find.ancestor(
        of: find.text('Check in at Anjuna'),
        matching: find.byType(PointTile),
      );
      expect(find.descendant(of: tile, matching: find.text('Sid')),
          findsOneWidget);
      expect(find.descendant(of: tile, matching: find.text('Neha')),
          findsOneWidget);
    });

    testWidgets('your own point, assigned to you, says You once', (
      tester,
    ) async {
      await tester.pumpWidget(const WispApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Goa, December'));
      await tester.pumpAndSettle();
      // "Dudhsagar falls day trip" was added by you. It sits below the
      // fold, so scroll to it first.
      await tester.dragUntilVisible(
        find.text('Dudhsagar falls day trip'),
        find.byType(ListView).last,
        const Offset(0, -120),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dudhsagar falls day trip'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nobody is doing this'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('(you)'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      final tile = find.ancestor(
        of: find.text('Dudhsagar falls day trip'),
        matching: find.byType(PointTile),
      );
      // Named once, as "You" — not "Roshan You", and not "You You".
      expect(
        find.descendant(of: tile, matching: find.text('You')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tile, matching: find.text('Roshan')),
        findsNothing,
      );
      expect(
        find.descendant(of: tile, matching: find.byIcon(LucideIcons.userCheck)),
        findsOneWidget,
      );
    });

    testWidgets('an assignee shows on the board without opening the point', (
      tester,
    ) async {
      await openPoint(tester);
      await tester.tap(find.text('Nobody is doing this'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('(you)'));
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byIcon(LucideIcons.userCheck), findsWidgets);
    });
  });
}
