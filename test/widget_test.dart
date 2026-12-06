import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wisp/app.dart';
import 'package:wisp/widgets/controls.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Walks the main path: sign in, open a board, tick a point, switch
/// sections, open a point.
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

  testWidgets('sign in, open a board, tick a point', (tester) async {
    await tester.pumpWidget(const WispApp());
    await tester.pumpAndSettle();

    // 01 Sign in
    expect(find.text('Lists you\nmake together'), findsOneWidget);
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    // 02 My groups
    expect(find.text('Your groups'), findsOneWidget);
    expect(find.text('3 groups'), findsOneWidget);
    // The open count was dropped from the dashboard: the card says who
      // is in, and the board itself says what is left to do.
      expect(find.text('4/6 joined'), findsOneWidget);
      expect(find.textContaining('open'), findsNothing);

    await tester.tap(find.text('Goa, December'));
    await tester.pumpAndSettle();

    // 08 Board, time-sorted section
    expect(find.text('Itinerary'), findsWidgets);
    expect(find.text('Sorted by date and time'), findsOneWidget);
    expect(find.text('Sat 19 Dec'), findsOneWidget);
    expect(find.text('Flight BOM → GOI'), findsOneWidget);
    expect(find.text('6:10 am'), findsOneWidget);

    // Ticking fades the point out and offers an undo.
    await tester.tap(find.byType(KCheckbox).first);
    await tester.pumpAndSettle();
    expect(find.text('Moved to Done'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    expect(find.text('Flight BOM → GOI'), findsNothing);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Flight BOM → GOI'), findsOneWidget);
  });

  testWidgets('switching to a manual section shows the drag hint', (
    tester,
  ) async {
    await tester.pumpWidget(const WispApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goa, December'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Packing list'));
    await tester.pumpAndSettle();

    expect(find.text('Drag to reorder'), findsOneWidget);
    expect(find.text('Sunscreen SPF 50'), findsOneWidget);
    expect(find.text('Add to Packing list…'), findsOneWidget);

    // The Done block sits under the open list, collapsed, with its count.
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Flip-flops'), findsNothing);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Flip-flops'), findsOneWidget);
    expect(find.text('Done by Kabir'), findsOneWidget);

    // Unticking puts it back and says where it went.
    await tester.drag(find.text('Power bank'), const Offset(0, -260));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(KCheckbox).last);
    await tester.pumpAndSettle();
    expect(find.text('Moved back to Packing list'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('a point opens its detail screen with comments', (tester) async {
    await tester.pumpWidget(const WispApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goa, December'));
    await tester.pumpAndSettle();

    await tester.dragUntilVisible(
      find.text('Dudhsagar falls day trip'),
      find.byType(ListView).last,
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dudhsagar falls day trip'));
    await tester.pumpAndSettle();

    expect(find.text('Mark as done'), findsOneWidget);
    expect(
      find.text('Jeep safari from Kulem. Book a day ahead and carry cash.'),
      findsOneWidget,
    );
    expect(find.text('Comments'), findsOneWidget);
    expect(find.text('Is the jeep safari running in December?'), findsOneWidget);
  });

  testWidgets('the join sheet finds a group by its code', (tester) async {
    await tester.pumpWidget(const WispApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Join with code'));
    await tester.pumpAndSettle();

    expect(find.text('Join with a code'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'kb7q2m');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find group'));
    await tester.pumpAndSettle();

    // 07 Join
    expect(find.text('Book club'), findsOneWidget);
    expect(find.text('Ananya invited you to'), findsOneWidget);
    expect(find.text('Custom list · 3/5 joined'), findsOneWidget);

    await tester.tap(find.text('Join group'));
    await tester.pumpAndSettle();

    expect(find.text('You joined Book club'), findsOneWidget);
    expect(find.text('Add your first section'), findsOneWidget);

    // Let the toast time out so no timer outlives the test.
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('the invite screen shows the code, not a link', (tester) async {
    await tester.pumpWidget(const WispApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goa, December'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(LucideIcons.userPlus));
    await tester.pumpAndSettle();

    expect(find.text('Invite people'), findsOneWidget);
    // The code is the invite; there is no web link to send.
    expect(find.text('Invite code'), findsOneWidget);
    expect(find.text('GOA4K2'), findsOneWidget);
    expect(find.text('Share invite'), findsOneWidget);
    expect(find.textContaining('wisp.web.app'), findsNothing);
    expect(find.text('Share link'), findsNothing);
    expect(find.text('Open board'), findsOneWidget);
  });

  testWidgets('a new group is created and lands on its invite', (
    tester,
  ) async {
    await tester.pumpWidget(const WispApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('New group'));
    await tester.pumpAndSettle();
    expect(find.text('Template'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Flat 4B weekends');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create group'));
    await tester.pumpAndSettle();

    expect(find.text('Invite people'), findsOneWidget);
    expect(find.text('Flat 4B weekends'), findsOneWidget);
    expect(find.text('1/6 joined'), findsOneWidget);

    await tester.tap(find.text('Open board'));
    await tester.pumpAndSettle();

    // The trip template brings its four sections with it.
    expect(find.text('Itinerary'), findsWidgets);
    expect(find.text('Add to Itinerary…'), findsOneWidget);
  });

  testWidgets('group settings lists the members', (tester) async {
    await tester.pumpWidget(const WispApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goa, December'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(LucideIcons.settings));
    await tester.pumpAndSettle();

    expect(find.text('Group settings'), findsOneWidget);
    expect(find.text('Emoji · optional'), findsOneWidget);
    expect(find.text('People can join with the code'), findsOneWidget);

    await tester.dragUntilVisible(
      find.text('Delete group'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();

    expect(find.text('Members · 4'), findsOneWidget);
    expect(find.text('Roshan (you)'), findsOneWidget);
    expect(find.text('Owner'), findsOneWidget);
    expect(find.text('Delete group'), findsOneWidget);
  });

  testWidgets('a group can be renamed, re-emojied and deleted', (
    tester,
  ) async {
    await tester.pumpWidget(const WispApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goa, December'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(LucideIcons.settings));
    await tester.pumpAndSettle();

    // Rename saves as you type.
    await tester.enterText(find.byType(TextField).first, 'Goa in December');
    await tester.pumpAndSettle();
    expect(find.text('Goa in December'), findsWidgets);

    // The emoji can be changed after the group exists, through the
    // picker now that there is no grid of picks.
    await tester.tap(find.byIcon(LucideIcons.smilePlus).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '🎉');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use this emoji'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('🎉'), findsWidgets);
    expect(find.text('✈️'), findsNothing, reason: 'the old emoji survived');

    // Delete asks first, and says what it will take with it.
    await tester.dragUntilVisible(
      find.text('Delete group'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete group'));
    await tester.pumpAndSettle();

    expect(find.text('Delete Goa in December?'), findsOneWidget);
    expect(
      find.textContaining('its sections, points and comments'),
      findsOneWidget,
    );

    await tester.tap(find.text('Delete group').last);
    await tester.pumpAndSettle();

    // Back at the groups list, one group lighter.
    expect(find.text('Your groups'), findsOneWidget);
    expect(find.text('Goa in December'), findsNothing);
    expect(find.text('2 groups'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
  });
}
