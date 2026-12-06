import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:screenshot/screenshot.dart';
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

  group('the share screen', () {
    testWidgets('offers a picture and text, and no web link', (tester) async {
      await openShareScreen(tester);

      expect(find.text('Share this list'), findsOneWidget);
      expect(find.text('Whole board'), findsOneWidget);
      expect(find.text('Show who added each point'), findsOneWidget);
      expect(find.text('Share as image'), findsOneWidget);
      expect(find.text('Share as text'), findsOneWidget);
      expect(find.text('Copy text'), findsOneWidget);

      // The view link is gone, every trace of it.
      for (final gone in [
        'Create view link',
        'Share link',
        'View link',
        'Link is on',
        'New link',
        'Update copy',
      ]) {
        expect(find.text(gone), findsNothing, reason: gone);
      }
      expect(find.textContaining('wisp.web.app'), findsNothing);
      expect(find.textContaining('Wisp app'), findsOneWidget);
    });

    testWidgets('the preview carries every list and every point', (
      tester,
    ) async {
      await openShareScreen(tester, group: 'Goa, December');

      final state = tester.element(find.byType(Scaffold).first)
          .read<AppState>();
      final sections = state.sectionsOf('g_goa');
      final preview = find.byType(ShareImageCard);
      expect(preview, findsOneWidget);

      for (final section in sections) {
        expect(
          find.descendant(of: preview, matching: find.text(section.name)),
          findsOneWidget,
          reason: 'the list "${section.name}" is missing from the picture',
        );
        for (final point in state.pointsOfGroup('g_goa')
            .where((p) => p.sectionId == section.id)) {
          expect(
            find.descendant(of: preview, matching: find.text(point.title)),
            findsWidgets,
            reason: '"${point.title}" is missing from the picture',
          );
        }
      }
    });

    testWidgets('it counts what is going', (tester) async {
      await openShareScreen(tester, group: 'Goa, December');
      final state = tester.element(find.byType(Scaffold).first)
          .read<AppState>();
      final lists = state.sectionsOf('g_goa').length;
      final points = state.pointsOfGroup('g_goa').length;

      expect(find.text('$lists lists · $points points'), findsOneWidget);
    });

    testWidgets('one section can be shared on its own', (tester) async {
      await openShareScreen(tester, group: 'Goa, December');
      await tester.tap(find.text('Packing list').first);
      await tester.pumpAndSettle();

      final preview = find.byType(ShareImageCard);
      expect(
        find.descendant(of: preview, matching: find.text('Sunscreen SPF 50')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: preview, matching: find.text('Book the villa')),
        findsNothing,
        reason: 'another section leaked into a one-section share',
      );
    });

    testWidgets('Copy text puts the whole board on the clipboard', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await openShareScreen(tester, group: 'Goa, December');
      await tester.tap(find.text('Copy text'));
      await tester.pumpAndSettle();

      expect(copied, isNotNull, reason: 'nothing was copied');
      final state = tester.element(find.byType(Scaffold).first)
          .read<AppState>();
      for (final section in state.sectionsOf('g_goa')) {
        expect(copied, contains(section.name));
      }
      for (final point in state.pointsOfGroup('g_goa')) {
        expect(copied, contains(point.title), reason: point.title);
        if (point.hasLink) expect(copied, contains(point.link));
      }
      expect(find.text('Copied. Paste it anywhere.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('a board too long for one picture says how many it makes', (
      tester,
    ) async {
      final state = AppState();
      await state.signIn();
      final packing = state.sectionById('s_packing')!;
      for (var i = 0; i < 80; i++) {
        await state.addPoint(section: packing, title: 'Extra thing $i');
      }

      await tester.pumpWidget(WispApp(state: state));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Goa, December'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(LucideIcons.share2));
      await tester.pumpAndSettle();

      expect(find.textContaining(RegExp(r'Share as \d+ images')),
          findsOneWidget);
      expect(find.textContaining('pictures'), findsOneWidget);
    });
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
      expect(find.text('wisp.web.app'), findsNothing);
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
    // The bug this guards: the picture was laid out within the height of
    // the screen, so on a long board everything below one screenful was
    // simply not in it.
    testWidgets('a long board is captured whole, not cut at the screen', (
      tester,
    ) async {
      final snapshot = ShareSnapshot(
        groupName: 'Goa, December',
        groupEmoji: '',
        sections: [
          for (var s = 0; s < 3; s++)
            SnapshotSection(
              name: 'List $s',
              emoji: '',
              sortMode: SortMode.manual,
              points: [
                for (var i = 0; i < 12; i++)
                  SnapshotPoint(title: 'Point $s.$i', done: false),
              ],
            ),
        ],
      );
      final card = ShareImageCard.framed(ShareImageCard(snapshot: snapshot));
      const screenHeight = 844;

      // What the app used to do: lay the card out within the screen.
      // It overflows — the card is far taller than 844 — and whatever
      // does not fit is cut from the picture.
      final oldErrors = <FlutterErrorDetails>[];
      final previous = FlutterError.onError;
      FlutterError.onError = oldErrors.add;
      late ui.Image old;
      try {
        await tester.runAsync(() async {
          old = await ScreenshotController.widgetToUiImage(
            card,
            pixelRatio: 1,
            delay: Duration.zero,
          );
        });
      } finally {
        FlutterError.onError = previous;
      }
      expect(old.height, screenHeight);
      expect(
        oldErrors.map((e) => e.exceptionAsString()).join(),
        contains('overflowed'),
        reason: 'the old capture should be the one that cuts the card off',
      );
      old.dispose();

      // What it does now: measure the card, then capture all of it.
      late ui.Image whole;
      await tester.runAsync(() async {
        whole = await ScreenshotController().longWidgetToUiImage(
          card,
          pixelRatio: 1,
          constraints: const BoxConstraints(maxWidth: 360),
          delay: Duration.zero,
        );
      });
      expect(tester.takeException(), isNull, reason: 'it still overflowed');
      expect(whole.height, greaterThan(screenHeight),
          reason: 'the picture stopped at the bottom of the screen');
      expect(whole.width, 360);
      whole.dispose();
    });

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
              sections: [share.snapshot.sections.first],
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
      expect(find.text('wisp.web.app'), findsNothing);
      expect(find.text('Get the app to join in'), findsOneWidget);
      // The image is not a view link, so it carries no VIEW ONLY badge.
      expect(find.text('VIEW ONLY'), findsNothing);
    });
  });
}
