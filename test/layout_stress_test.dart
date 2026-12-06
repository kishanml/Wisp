import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:wisp/app.dart';

/// Pushes every screen through a small phone and a large text scale.
///
/// Layouts rarely break at the size they were drawn at; they break when
/// somebody turns their font up or opens the app on a narrow handset.
/// A `RenderFlex overflowed` is a real defect, not a cosmetic one — it
/// means content that nobody can see.
void main() {
  late List<FlutterErrorDetails> errors;

  setUp(() {
    errors = [];
    FlutterError.onError = errors.add;
  });

  tearDown(() {
    FlutterError.onError = FlutterError.presentError;
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  void expectNoOverflow() {
    final overflows = errors
        .map((e) => e.exception.toString())
        .where((text) => text.contains('overflowed'))
        .toList();
    expect(overflows, isEmpty, reason: overflows.join('\n'));
  }

  /// A narrow phone with the text turned well up.
  Future<void> pumpApp(
    WidgetTester tester, {
    required Size size,
    required double scale,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    await tester.pumpWidget(
      // From the view, then the text scale on top. A bare MediaQueryData()
      // has a screen size of 0×0, and it overrides the real one: every
      // sheet sized as a share of the screen collapsed to nothing, so
      // these tests were measuring an empty sheet and passing for it.
      MediaQuery(
        data: MediaQueryData.fromView(
          tester.view,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: const WispApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> signInAndOpenBoard(WidgetTester tester) async {
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goa, December'));
    await tester.pumpAndSettle();
  }

  // 320 x 640 is about the narrowest phone still in use.
  const narrow = Size(320, 640);
  const normal = Size(390, 844);

  group('a narrow phone', () {
    testWidgets('sign in, dashboard and board all fit', (tester) async {
      await pumpApp(tester, size: narrow, scale: 1.0);
      expectNoOverflow();

      await signInAndOpenBoard(tester);
      expectNoOverflow();
    });

    testWidgets('settings and its emoji grid fit', (tester) async {
      await pumpApp(tester, size: narrow, scale: 1.0);
      await signInAndOpenBoard(tester);

      await tester.tap(find.byIcon(LucideIcons.settings));
      await tester.pumpAndSettle();
      expectNoOverflow();
    });

    testWidgets('the create screen fits', (tester) async {
      await pumpApp(tester, size: narrow, scale: 1.0);
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('New group'));
      await tester.pumpAndSettle();
      expectNoOverflow();
    });

    testWidgets('the optional emoji field fits, set and unset', (
      tester,
    ) async {
      await pumpApp(tester, size: narrow, scale: 1.0);
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New group'));
      await tester.pumpAndSettle();
      expectNoOverflow();

      // Set, it grows a second action — the narrowest phone has to
      // hold both "Change" and "Remove" beside the tile.
      await tester.tap(find.byIcon(LucideIcons.smilePlus).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '🦊');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use this emoji'));
      await tester.pumpAndSettle();
      expect(find.text('Remove'), findsOneWidget);
      expectNoOverflow();
    });

    testWidgets('the emoji panel fits a narrow phone', (tester) async {
      await pumpApp(tester, size: narrow, scale: 1.0);
      await signInAndOpenBoard(tester);

      // On the narrowest phone this point sits below the fold.
      await tester.dragUntilVisible(
        find.text('Anjuna flea market'),
        find.byType(ListView).last,
        const Offset(0, -80),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Anjuna flea market'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(LucideIcons.smile));
      await tester.pumpAndSettle();
      expectNoOverflow();
    });

    testWidgets('the custom emoji sheet fits', (tester) async {
      await pumpApp(tester, size: narrow, scale: 1.0);
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New group'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(LucideIcons.smilePlus));
      await tester.pumpAndSettle();
      expectNoOverflow();
    });
  });

  group('larger text', () {
    testWidgets('the dashboard holds together at 1.3x', (tester) async {
      await pumpApp(tester, size: normal, scale: 1.3);
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      expectNoOverflow();
    });

    testWidgets('the board holds together at 1.3x', (tester) async {
      await pumpApp(tester, size: normal, scale: 1.3);
      await signInAndOpenBoard(tester);
      expectNoOverflow();
    });

    testWidgets('the edit-section sheet holds together at 1.3x', (
      tester,
    ) async {
      await pumpApp(tester, size: normal, scale: 1.3);
      await signInAndOpenBoard(tester);

      await tester.tap(find.byIcon(LucideIcons.ellipsis));
      await tester.pumpAndSettle();
      expectNoOverflow();
    });

    testWidgets('the share screen holds together at 1.3x', (tester) async {
      await pumpApp(tester, size: normal, scale: 1.3);
      await signInAndOpenBoard(tester);

      await tester.tap(find.byIcon(LucideIcons.share2));
      await tester.pumpAndSettle();
      expectNoOverflow();
    });

    testWidgets('the invite screen holds together at 1.3x', (tester) async {
      await pumpApp(tester, size: normal, scale: 1.3);
      await signInAndOpenBoard(tester);

      await tester.tap(find.byIcon(LucideIcons.userPlus));
      await tester.pumpAndSettle();
      expectNoOverflow();
    });

    testWidgets('the custom emoji sheet holds together at 1.3x', (
      tester,
    ) async {
      await pumpApp(tester, size: normal, scale: 1.3);
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New group'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(LucideIcons.smilePlus));
      await tester.pumpAndSettle();
      expectNoOverflow();
    });

    testWidgets('the comment composer with the emoji panel at 1.3x', (
      tester,
    ) async {
      await pumpApp(tester, size: normal, scale: 1.3);
      await signInAndOpenBoard(tester);
      await tester.tap(find.text('Anjuna flea market'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(LucideIcons.smile));
      await tester.pumpAndSettle();
      expectNoOverflow();
    });

    testWidgets('the members sheet holds together at 1.3x', (tester) async {
      await pumpApp(tester, size: normal, scale: 1.3);
      await signInAndOpenBoard(tester);

      await tester.tap(find.text('Goa, December').last);
      await tester.pumpAndSettle();
      expectNoOverflow();
    });

    testWidgets('the splash holds together at 1.3x', (tester) async {
      await pumpApp(tester, size: normal, scale: 1.3);
      expectNoOverflow();
    });
  });
}
