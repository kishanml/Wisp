import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:wisp/app.dart';
import 'package:wisp/models/models.dart';
import 'package:wisp/state/app_state.dart';
import 'package:wisp/widgets/controls.dart';
import 'package:wisp/widgets/share_image_card.dart';

/// The share screen, and the public page a view link opens.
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

  /// "Riya & me" has no seeded view link, so the screen starts empty.
  Future<void> openShareScreen(
    WidgetTester tester, {
    String group = 'Riya & me',
  }) async {
    await tester.pumpWidget(const WispApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(group));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(LucideIcons.share2));
    await tester.pumpAndSettle();
  }

  testWidgets('the share screen offers a scope before a link exists', (
    tester,
  ) async {
    await openShareScreen(tester);

    expect(find.text('Share a view link'), findsOneWidget);
    expect(find.text('Whole board'), findsOneWidget);
    expect(find.text('Movies to watch'), findsOneWidget);
    expect(find.text('Show who added each point'), findsOneWidget);
    expect(find.text('Create view link'), findsOneWidget);

    // Nothing to copy or switch off until a link has been made.
    expect(find.text('View link'), findsNothing);
    expect(find.text('Link is on'), findsNothing);
  });

  testWidgets('creating a link shows it with its controls', (tester) async {
    await openShareScreen(tester);

    await tester.tap(find.text('Create view link'));
    await tester.pumpAndSettle();

    expect(find.text('View link ready'), findsOneWidget);
    expect(find.text('View link'), findsOneWidget);
    expect(find.textContaining('wisp.web.app/view/'), findsOneWidget);
    expect(find.textContaining('Updated '), findsOneWidget);
    expect(find.text('Update copy'), findsOneWidget);
    expect(find.text('Share link'), findsOneWidget);
    expect(find.text('Share as image'), findsOneWidget);
    expect(find.text('Share as text'), findsOneWidget);

    // The on/off and rotate controls sit below the fold.
    await tester.drag(find.byType(ListView), const Offset(0, -320));
    await tester.pumpAndSettle();
    expect(find.text('Link is on'), findsOneWidget);
    expect(find.text('New link'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('turning the link off says so', (tester) async {
    await openShareScreen(tester);
    await tester.tap(find.text('Create view link'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));

    await tester.drag(find.byType(ListView), const Offset(0, -320));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(KSwitch).last);
    await tester.pumpAndSettle();

    expect(find.text('View link is off'), findsOneWidget);
    expect(find.text('Link is off'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
  });

  group('the public page', () {
    late AppState state;
    late Share share;

    Future<void> pumpView(WidgetTester tester, {String? token}) async {
      await tester.pumpWidget(
        WispApp(state: state, initialRoute: '/view/${token ?? share.token}'),
      );
      await tester.pumpAndSettle();
    }

    setUp(() async {
      state = AppState();
      await state.signIn();
      share = (await state.createShare(
        groupId: 'g_goa',
        sectionIds: const ['s_itinerary'],
        showNames: true,
      ))!;
      // Everything below runs as a stranger, with no session at all.
      await state.signOut();
    });

    testWidgets('opens without signing in', (tester) async {
      await pumpView(tester);

      expect(find.text('Continue with Google'), findsNothing);
      expect(find.text('Goa, December'), findsOneWidget);
    });

    testWidgets('is branded top and bottom', (tester) async {
      await pumpView(tester);

      expect(find.text('Wisp'), findsOneWidget);
      expect(find.text('VIEW ONLY'), findsOneWidget);
      expect(find.text('Made with Wisp'), findsOneWidget);
      expect(find.text('wisp.web.app'), findsOneWidget);
      expect(find.text('Get the app'), findsOneWidget);
    });

    testWidgets('shows the shared section and when it was copied', (
      tester,
    ) async {
      await pumpView(tester);

      expect(find.textContaining('Itinerary · Updated '), findsOneWidget);
      expect(find.text('Flight BOM → GOI'), findsOneWidget);
      expect(find.text('Sat 19 Dec'), findsOneWidget);
      expect(find.text('6:10 am'), findsOneWidget);
      expect(find.text('Added by Meera'), findsWidgets);
    });

    testWidgets('has nothing that can be changed', (tester) async {
      await pumpView(tester);

      // No working checkbox, no composer, no section chips.
      expect(find.byType(KCheckbox), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Add to Itinerary…'), findsNothing);
    });

    testWidgets('never shows comments', (tester) async {
      await pumpView(tester);

      expect(find.text('Comments'), findsNothing);
      expect(
        find.text('Is the jeep safari running in December?'),
        findsNothing,
      );
    });

    testWidgets('a switched-off link says nothing more', (tester) async {
      await state.setShareActive(share.token, false);
      await pumpView(tester);

      expect(
        find.text('This Wisp is private or the link was turned off.'),
        findsOneWidget,
      );
      expect(find.text('Flight BOM → GOI'), findsNothing);
      // Still branded, so the page is recognisable even when empty.
      expect(find.text('Made with Wisp'), findsOneWidget);
    });

    testWidgets('an unknown token says the same thing', (tester) async {
      await pumpView(tester, token: 'thisTokenDoesNotExist');

      expect(
        find.text('This Wisp is private or the link was turned off.'),
        findsOneWidget,
      );
    });

    testWidgets('a whole-board link names every section', (tester) async {
      await state.updateShare(share.token, sectionIds: [kShareAll]);
      await pumpView(tester);

      expect(find.textContaining('All sections · Updated '), findsOneWidget);
      expect(find.text('Itinerary'), findsOneWidget);

      await tester.dragUntilVisible(
        find.text('Packing list'),
        find.byType(ListView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      expect(find.text('Packing list'), findsOneWidget);
    });

    testWidgets('names disappear when the owner turns them off', (
      tester,
    ) async {
      await state.updateShare(share.token, showNames: false);
      await pumpView(tester);

      expect(find.text('Flight BOM → GOI'), findsOneWidget);
      expect(find.textContaining('Added by'), findsNothing);
    });
  });

  group('the shareable image', () {
    testWidgets('renders the card with branding top and bottom', (
      tester,
    ) async {
      final state = AppState();
      await state.signIn();
      final share = (await state.createShare(
        groupId: 'g_goa',
        sectionIds: const ['s_packing'],
        showNames: true,
      ))!;

      await tester.pumpWidget(
        MaterialApp(
          home: SingleChildScrollView(
            child: ShareImageCard(
              snapshot: share.snapshot,
              section: share.snapshot.sections.first,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Wisp'), findsOneWidget);
      expect(find.text('Goa, December'), findsOneWidget);
      expect(find.text('Packing list'), findsOneWidget);
      expect(find.text('Sunscreen SPF 50'), findsOneWidget);
      expect(find.text('Made with Wisp'), findsOneWidget);
      expect(find.text('wisp.web.app'), findsOneWidget);
      // The image is not a view link, so it carries no VIEW ONLY badge.
      expect(find.text('VIEW ONLY'), findsNothing);
    });
  });
}
