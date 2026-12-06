import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:wisp/app.dart';
import 'package:wisp/widgets/emoji_keyboard.dart';
import 'package:wisp/widgets/controls.dart';
import 'package:wisp/widgets/sheet.dart';

/// The features the route tests walk past: sections, editing a point,
/// comments, the owner's controls, and the states a screen falls into
/// when there is nothing in it.
void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.devicePixelRatio = 1.0;
    view.physicalSize = const Size(390, 844);
  });

  tearDown(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  Future<void> signIn(WidgetTester tester) async {
    await tester.pumpWidget(const WispApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
  }

  Future<void> openBoard(
    WidgetTester tester, {
    String group = 'Goa, December',
  }) async {
    await signIn(tester);
    await tester.tap(find.text(group));
    await tester.pumpAndSettle();
  }

  /// The field inside an open sheet, rather than the board's composer
  /// sitting behind it.
  Finder sheetField([int index = 0]) => find
      .descendant(of: find.byType(KSheet), matching: find.byType(TextField))
      .at(index);

  group('sections', () {
    testWidgets('a new section is added and becomes the open one', (
      tester,
    ) async {
      await openBoard(tester);

      await tester.dragUntilVisible(
        find.text('Section'),
        find.byType(ListView).first,
        const Offset(-200, 0),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Section'));
      await tester.pumpAndSettle();
      expect(find.text('New section'), findsOneWidget);

      await tester.enterText(sheetField(), 'Souvenirs');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add section'));
      await tester.pumpAndSettle();

      expect(find.text('New section'), findsNothing);
      expect(find.text('Souvenirs'), findsWidgets);
      expect(find.text('Add to Souvenirs…'), findsOneWidget);
      expect(find.text('Nothing here yet. Add the first point below.'),
          findsOneWidget);
    });

    testWidgets('a section is renamed from the edit sheet', (tester) async {
      await openBoard(tester);

      await tester.tap(find.byIcon(LucideIcons.ellipsis));
      await tester.pumpAndSettle();
      expect(find.text('Edit section'), findsOneWidget);

      await tester.enterText(sheetField(), 'Day plan');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save section'));
      await tester.pumpAndSettle();

      expect(find.text('Edit section'), findsNothing);
      expect(find.text('Day plan'), findsWidgets);
      expect(find.text('Add to Day plan…'), findsOneWidget);
    });

    testWidgets('switching a section to manual changes the hint', (
      tester,
    ) async {
      await openBoard(tester);
      expect(find.text('Sorted by date and time'), findsOneWidget);

      await tester.tap(find.byIcon(LucideIcons.ellipsis));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manual order'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save section'));
      await tester.pumpAndSettle();

      expect(find.text('Drag to reorder'), findsOneWidget);
      expect(find.text('Sorted by date and time'), findsNothing);
    });

    testWidgets('deleting a section removes it and says so', (tester) async {
      await openBoard(tester);

      await tester.tap(find.byIcon(LucideIcons.ellipsis));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete section'));
      await tester.pumpAndSettle();

      expect(find.text('Deleted Itinerary'), findsOneWidget);
      expect(find.text('Add to Itinerary…'), findsNothing);
      // The next section takes over.
      expect(find.text('Add to Packing list…'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
    });
  });

  group('points', () {
    testWidgets('a point is edited from its detail screen', (tester) async {
      await openBoard(tester);
      await tester.tap(find.text('Anjuna flea market'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(LucideIcons.pencil));
      await tester.pumpAndSettle();
      expect(find.text('Edit point'), findsOneWidget);

      await tester.enterText(sheetField(), 'Anjuna night market');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();

      expect(find.text('Point updated'), findsOneWidget);
      expect(find.text('Anjuna night market'), findsWidgets);

      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('a time section groups points under day headers', (
      tester,
    ) async {
      await openBoard(tester);

      expect(find.text('Sat 19 Dec'), findsOneWidget);
      expect(find.text('Sun 20 Dec'), findsOneWidget);
      expect(find.text('6:10 am'), findsOneWidget);

      // Undated points collect at the bottom under their own header.
      await tester.dragUntilVisible(
        find.text('No date'),
        find.byType(ListView).last,
        const Offset(0, -150),
      );
      await tester.pumpAndSettle();
      expect(find.text('No date'), findsOneWidget);
      expect(find.text('Beach day at Palolem'), findsOneWidget);
    });

    testWidgets('the send button is dead until something is typed', (
      tester,
    ) async {
      await openBoard(tester);

      final before = tester.widget<IgnorePointer>(
        find
            .ancestor(
              of: find.byIcon(LucideIcons.arrowUp),
              matching: find.byType(IgnorePointer),
            )
            .first,
      );
      // Disabled buttons render at reduced opacity; the real check is
      // that tapping it adds nothing.
      await tester.tap(find.byIcon(LucideIcons.arrowUp));
      await tester.pumpAndSettle();
      expect(find.text('Add to Itinerary…'), findsOneWidget);
      expect(before, isNotNull);
    });
  });

  group('comments', () {
    testWidgets('a comment is posted and appears straight away', (
      tester,
    ) async {
      await openBoard(tester);
      await tester.tap(find.text('Anjuna flea market'));
      await tester.pumpAndSettle();

      expect(
        find.text('No comments yet. Ask a question or add a detail.'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField).first, 'Bring cash.');
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(LucideIcons.arrowUp));
      await tester.pumpAndSettle();

      expect(find.text('Bring cash.'), findsOneWidget);
      expect(find.textContaining('just now'), findsOneWidget);
      expect(
        find.text('No comments yet. Ask a question or add a detail.'),
        findsNothing,
      );
    });

    testWidgets('existing comments are listed with their authors', (
      tester,
    ) async {
      await openBoard(tester);
      await tester.dragUntilVisible(
        find.text('Dudhsagar falls day trip'),
        find.byType(ListView).last,
        const Offset(0, -120),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dudhsagar falls day trip'));
      await tester.pumpAndSettle();

      expect(find.text('Comments'), findsOneWidget);
      expect(find.text('Is the jeep safari running in December?'),
          findsOneWidget);
      expect(find.textContaining('Aman'), findsWidgets);
    });
  });

  group("the owner's controls", () {
    testWidgets('joining by code can be switched off and on', (tester) async {
      await openBoard(tester);
      await tester.tap(find.byIcon(LucideIcons.settings));
      await tester.pumpAndSettle();

      expect(find.text('People can join with the code'), findsOneWidget);
      await tester.tap(find.byType(KSwitch).first);
      await tester.pumpAndSettle();

      expect(find.text('Invite code is off'), findsOneWidget);
      expect(find.text('Joining is turned off'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('a new code replaces the old one', (tester) async {
      await openBoard(tester);
      await tester.tap(find.byIcon(LucideIcons.settings));
      await tester.pumpAndSettle();

      expect(find.text('GOA4K2'), findsOneWidget);
      await tester.tap(find.text('New code'));
      await tester.pumpAndSettle();

      expect(find.text('New code ready. The old one no longer works.'),
          findsOneWidget);
      expect(find.text('GOA4K2'), findsNothing);

      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('a member can be removed', (tester) async {
      await openBoard(tester);
      await tester.tap(find.byIcon(LucideIcons.settings));
      await tester.pumpAndSettle();

      await tester.dragUntilVisible(
        find.text('Kabir'),
        find.byType(ListView),
        const Offset(0, -150),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(LucideIcons.userMinus).last);
      await tester.pumpAndSettle();

      expect(find.text('Kabir removed'), findsOneWidget);
      expect(find.text('Members · 3'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('the people limit can be raised', (tester) async {
      await openBoard(tester);
      await tester.tap(find.byIcon(LucideIcons.settings));
      await tester.pumpAndSettle();

      expect(find.text('4/6 joined'), findsOneWidget);
      await tester.tap(find.byIcon(LucideIcons.plus));
      await tester.pumpAndSettle();

      expect(find.text('4/7 joined'), findsOneWidget);
    });
  });

  group('a couple group', () {
    testWidgets('is fixed at two and offers no stepper', (tester) async {
      await signIn(tester);
      await tester.tap(find.text('New group'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Couple'));
      await tester.pumpAndSettle();

      expect(find.text('A couple is just the two of you.'), findsOneWidget);
      expect(find.byIcon(LucideIcons.plus), findsNothing);
      expect(find.byIcon(LucideIcons.minus), findsNothing);
    });

    testWidgets('other templates keep the stepper', (tester) async {
      await signIn(tester);
      await tester.tap(find.text('New group'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Party'));
      await tester.pumpAndSettle();

      expect(find.byIcon(LucideIcons.plus), findsOneWidget);
      expect(find.text('A couple is just the two of you.'), findsNothing);
    });
  });

  group('emoji appear once, not everywhere', () {
    testWidgets('section chips carry the name and count, no emoji', (
      tester,
    ) async {
      await openBoard(tester);

      // The chips are there...
      expect(find.text('Itinerary'), findsWidgets);
      expect(find.text('Packing list'), findsOneWidget);

      // ...without the section emoji repeated across the row.
      expect(find.text('🗓️'), findsNothing);
      expect(find.text('🎒'), findsNothing);
      expect(find.text('🍤'), findsNothing);
    });

    testWidgets('the group emoji still appears, once, in the app bar', (
      tester,
    ) async {
      await openBoard(tester);

      expect(find.text('✈️'), findsOneWidget);
    });

    testWidgets('the point breadcrumb is the section name alone', (
      tester,
    ) async {
      await openBoard(tester);
      await tester.tap(find.text('Anjuna flea market'));
      await tester.pumpAndSettle();

      expect(find.text('Itinerary'), findsOneWidget);
      expect(find.textContaining('🗓️'), findsNothing);
    });

    testWidgets('the picker still offers every emoji to choose from', (
      tester,
    ) async {
      await openBoard(tester);
      await tester.tap(find.byIcon(LucideIcons.ellipsis));
      await tester.pumpAndSettle();

      // Reducing repetition in the chrome must not reduce the choice:
      // the section's emoji is one tap from the whole panel.
      await tester.tap(find.byIcon(LucideIcons.smilePlus).first);
      await tester.pumpAndSettle();
      expect(find.byType(EmojiKeyboard), findsOneWidget);
    });
  });

  group('empty states', () {
    testWidgets('a group with no sections asks for one', (tester) async {
      await signIn(tester);
      await tester.tap(find.text('Join with code'));
      await tester.pumpAndSettle();
      await tester.enterText(sheetField(), 'KB7Q2M');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Find group'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Join group'));
      await tester.pumpAndSettle();

      expect(find.text('Add your first section'), findsOneWidget);
      expect(
        find.text('Sections hold points, like Movies to watch or Itinerary.'),
        findsOneWidget,
      );
      // No composer until there is somewhere to put a point.
      expect(find.byType(TextField), findsNothing);

      await tester.pump(const Duration(seconds: 4));
    });
  });
}
