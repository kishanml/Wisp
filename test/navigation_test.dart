import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:wisp/app.dart';
import 'package:wisp/widgets/controls.dart';
import 'package:wisp/widgets/sheet.dart';

/// Walks every route the app can take and checks you end up where you
/// expect — and, just as importantly, that going back lands you on the
/// screen you came from rather than somewhere else.
/// The dashboard is the one screen with this heading.
Finder get dashboard => find.text('Your groups');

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

  Future<void> openBoard(WidgetTester tester) async {
    await signIn(tester);
    await tester.tap(find.text('Goa, December'));
    await tester.pumpAndSettle();
  }

  group('dashboard and board', () {
    testWidgets('a group opens and back returns to the dashboard', (
      tester,
    ) async {
      await openBoard(tester);
      expect(find.text('Itinerary'), findsWidgets);
      expect(dashboard, findsNothing);

      await tester.tap(find.byIcon(LucideIcons.arrowLeft));
      await tester.pumpAndSettle();

      expect(dashboard, findsOneWidget);
      expect(find.text('Goa, December'), findsOneWidget);
    });
  });

  group('points', () {
    testWidgets('the composer adds a point and stays on the board', (
      tester,
    ) async {
      await openBoard(tester);

      await tester.enterText(find.byType(TextField).first, 'Rent a scooter');
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(LucideIcons.arrowUp));
      await tester.pumpAndSettle();

      // Still on the board — adding a point must not navigate anywhere.
      expect(find.text('Itinerary'), findsWidgets);
      expect(dashboard, findsNothing);
      expect(find.text('Add to Itinerary…'), findsOneWidget);
    });

    testWidgets('the details sheet closes back onto the board', (
      tester,
    ) async {
      await openBoard(tester);

      await tester.tap(find.byIcon(LucideIcons.slidersHorizontal));
      await tester.pumpAndSettle();
      expect(find.text('New point'), findsOneWidget);

      // The board's own composer is also a TextField and comes first in
      // the tree, so the title field has to be found inside the sheet.
      await tester.enterText(
        find
            .descendant(of: find.byType(KSheet), matching: find.byType(TextField))
            .first,
        'Scooter',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add point'));
      await tester.pumpAndSettle();

      expect(find.text('New point'), findsNothing);
      expect(find.text('Itinerary'), findsWidgets);
      expect(dashboard, findsNothing);
    });

    testWidgets('a point opens its detail and back returns to the board', (
      tester,
    ) async {
      await openBoard(tester);

      await tester.tap(find.text('Flight BOM → GOI'));
      await tester.pumpAndSettle();
      expect(find.text('Mark as done'), findsOneWidget);

      await tester.tap(find.byIcon(LucideIcons.arrowLeft));
      await tester.pumpAndSettle();

      expect(find.text('Mark as done'), findsNothing);
      expect(find.text('Add to Itinerary…'), findsOneWidget);
      expect(dashboard, findsNothing);
    });

    testWidgets('deleting a point returns to the board, not the dashboard', (
      tester,
    ) async {
      await openBoard(tester);
      await tester.tap(find.text('Flight BOM → GOI'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(LucideIcons.trash2));
      await tester.pumpAndSettle();

      expect(find.text('Add to Itinerary…'), findsOneWidget);
      expect(dashboard, findsNothing);
      expect(find.text('Flight BOM → GOI'), findsNothing);

      await tester.pump(const Duration(seconds: 4));
    });
  });

  group('board side trips', () {
    testWidgets('invite closes back onto the board', (tester) async {
      await openBoard(tester);

      await tester.tap(find.byIcon(LucideIcons.userPlus));
      await tester.pumpAndSettle();
      expect(find.text('Invite people'), findsOneWidget);

      await tester.tap(find.byIcon(LucideIcons.x));
      await tester.pumpAndSettle();

      expect(find.text('Invite people'), findsNothing);
      expect(find.text('Add to Itinerary…'), findsOneWidget);
      expect(dashboard, findsNothing);
    });

    testWidgets('share closes back onto the board', (tester) async {
      await openBoard(tester);

      await tester.tap(find.byIcon(LucideIcons.share2));
      await tester.pumpAndSettle();
      expect(find.text('Share a view link'), findsOneWidget);

      await tester.tap(find.byIcon(LucideIcons.x));
      await tester.pumpAndSettle();

      expect(find.text('Share a view link'), findsNothing);
      expect(find.text('Add to Itinerary…'), findsOneWidget);
    });

    testWidgets('settings goes back to the board', (tester) async {
      await openBoard(tester);

      await tester.tap(find.byIcon(LucideIcons.settings));
      await tester.pumpAndSettle();
      expect(find.text('Group settings'), findsOneWidget);

      await tester.tap(find.byIcon(LucideIcons.arrowLeft));
      await tester.pumpAndSettle();

      expect(find.text('Group settings'), findsNothing);
      expect(find.text('Add to Itinerary…'), findsOneWidget);
      expect(dashboard, findsNothing);
    });

    testWidgets('ticking a point keeps you on the board', (tester) async {
      await openBoard(tester);

      await tester.tap(find.byType(KCheckbox).first);
      await tester.pumpAndSettle();

      expect(find.text('Moved to Done'), findsOneWidget);
      expect(find.text('Add to Itinerary…'), findsOneWidget);
      expect(dashboard, findsNothing);

      await tester.pump(const Duration(seconds: 4));
    });
  });

  group('creating a group', () {
    testWidgets('runs create → invite → board, then back to the dashboard', (
      tester,
    ) async {
      await signIn(tester);

      await tester.tap(find.text('New group'));
      await tester.pumpAndSettle();
      expect(find.text('Template'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'Flat 4B');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create group'));
      await tester.pumpAndSettle();
      expect(find.text('Invite people'), findsOneWidget);

      await tester.tap(find.text('Open board'));
      await tester.pumpAndSettle();
      expect(find.text('Add to Itinerary…'), findsOneWidget);

      // Back from the board must reach the dashboard, not the invite or
      // create screens it replaced.
      await tester.tap(find.byIcon(LucideIcons.arrowLeft));
      await tester.pumpAndSettle();

      expect(dashboard, findsOneWidget);
      expect(find.text('Invite people'), findsNothing);
      expect(find.text('Template'), findsNothing);
      expect(find.text('Flat 4B'), findsOneWidget);
    });

    testWidgets('closing the create screen returns to the dashboard', (
      tester,
    ) async {
      await signIn(tester);

      await tester.tap(find.text('New group'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(LucideIcons.x));
      await tester.pumpAndSettle();

      expect(dashboard, findsOneWidget);
      expect(find.text('3 groups'), findsOneWidget);
    });
  });

  group('leaving a group entirely', () {
    testWidgets('deleting from settings lands on the dashboard', (
      tester,
    ) async {
      await openBoard(tester);
      await tester.tap(find.byIcon(LucideIcons.settings));
      await tester.pumpAndSettle();

      await tester.dragUntilVisible(
        find.text('Delete group'),
        find.byType(ListView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete group'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete group').last);
      await tester.pumpAndSettle();

      // All the way out: no settings, no board, no half-dead screens.
      expect(dashboard, findsOneWidget);
      expect(find.text('Group settings'), findsNothing);
      expect(find.text('Add to Itinerary…'), findsNothing);
      expect(find.text('2 groups'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
    });
  });

  group('the join sheet', () {
    testWidgets('join → board, and back reaches the dashboard', (
      tester,
    ) async {
      await signIn(tester);

      await tester.tap(find.text('Join with code'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'KB7Q2M');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Find group'));
      await tester.pumpAndSettle();
      expect(find.text('Book club'), findsOneWidget);

      await tester.tap(find.text('Join group'));
      await tester.pumpAndSettle();
      expect(find.text('Add your first section'), findsOneWidget);

      await tester.tap(find.byIcon(LucideIcons.arrowLeft));
      await tester.pumpAndSettle();

      // The join screen was replaced, so back is the dashboard.
      expect(dashboard, findsOneWidget);
      expect(find.text('Join group'), findsNothing);
      expect(find.text('4 groups'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
    });
  });
}
