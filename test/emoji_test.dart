import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:wisp/app.dart';
import 'package:wisp/models/models.dart';
import 'package:wisp/state/app_state.dart';
import 'package:wisp/widgets/buttons.dart';
import 'package:wisp/widgets/emoji_field.dart';
import 'package:wisp/widgets/emoji_keyboard.dart';
import 'package:wisp/widgets/surfaces.dart';

/// An emoji is optional: nothing until somebody wants one, and
/// removable once they have it.
void main() {
  Future<void> signIn(WidgetTester tester) async {
    await tester.pumpWidget(const WispApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
  }

  Future<void> openCreate(WidgetTester tester) async {
    await signIn(tester);
    await tester.tap(find.text('New group'));
    await tester.pumpAndSettle();
  }

  /// What the form currently holds, read off the field itself.
  String emojiIn(WidgetTester tester) =>
      tester.widget<EmojiField>(find.byType(EmojiField).first).emoji;

  /// Text shown inside the form's tile — the emoji, or the initial.
  Finder inTile(String text) => find.descendant(
    of: find.byType(EmojiField),
    matching: find.text(text),
  );

  Future<void> openPicker(WidgetTester tester) async {
    await tester.tap(find.byIcon(LucideIcons.smilePlus).first);
    await tester.pumpAndSettle();
  }

  Future<void> pick(WidgetTester tester, String emoji) async {
    await openPicker(tester);
    await tester.enterText(find.byType(TextField).last, emoji);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use this emoji'));
    await tester.pumpAndSettle();
  }

  group('no emoji unless somebody chooses one', () {
    testWidgets('a new group starts without one', (tester) async {
      await openCreate(tester);
      expect(emojiIn(tester), '');
      expect(find.text('Add emoji'), findsOneWidget);
      // And there is no row of picks with one already selected.
      expect(find.byType(EmojiKeyboard), findsNothing);
    });

    testWidgets('the tile shows the name\'s initial meanwhile', (
      tester,
    ) async {
      await openCreate(tester);
      await tester.enterText(find.byType(TextField).first, 'book club');
      await tester.pumpAndSettle();

      expect(inTile('B'), findsOneWidget);
    });

    testWidgets('a group made without one is saved without one', (
      tester,
    ) async {
      await openCreate(tester);
      await tester.enterText(find.byType(TextField).first, 'Book club');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create group'));
      await tester.pumpAndSettle();

      // Creating lands on the invite screen, which shows the group's
      // tile — carrying its initial, not a stand-in emoji.
      final tile = tester.widget<EmojiTile>(find.byType(EmojiTile).first);
      expect(tile.emoji, '');
      expect(tile.fallback, 'Book club');
      expect(
        find.descendant(
          of: find.byType(EmojiTile).first,
          matching: find.text('B'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a new section starts without one too', (tester) async {
      await signIn(tester);
      await tester.tap(find.text('Goa, December'));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('Section'),
        find.byType(ListView).first,
        const Offset(-200, 0),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Section'));
      await tester.pumpAndSettle();

      expect(emojiIn(tester), '');
    });
  });

  group('templates choose nothing either', () {
    testWidgets('the template cards carry no emoji', (tester) async {
      await openCreate(tester);
      for (final emoji in ['💑', '✈️', '🎉', '👥']) {
        expect(find.text(emoji), findsNothing, reason: emoji);
      }
      // The cards are still there, named and described.
      for (final template in GroupTemplate.values) {
        expect(find.text(template.label), findsOneWidget);
        expect(find.text(template.preview), findsOneWidget);
      }
    });

    testWidgets('a group made from one has sections without emoji', (
      tester,
    ) async {
      await openCreate(tester);
      await tester.enterText(find.byType(TextField).first, 'Weekend');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Trip'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create group'));
      await tester.pumpAndSettle();

      final state = tester
          .element(find.byType(Scaffold).first)
          .read<AppState>();
      final group = state.myGroups.firstWhere((g) => g.name == 'Weekend');
      final sections = state.sectionsOf(group.id);

      expect(sections.map((s) => s.name),
          ['Itinerary', 'Packing list', 'Places to eat', 'Budget notes']);
      for (final section in sections) {
        expect(section.emoji, '', reason: section.name);
      }
    });
  });

  group('choosing one', () {
    testWidgets('from the panel', (tester) async {
      await openCreate(tester);
      await openPicker(tester);

      await tester.tap(
        find
            .descendant(
              of: find.byType(EmojiKeyboard),
              matching: find.text('😀'),
            )
            .last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use this emoji'));
      await tester.pumpAndSettle();

      expect(emojiIn(tester), '😀');
      expect(find.text('Change'), findsOneWidget);
    });

    testWidgets('by typing one', (tester) async {
      await openCreate(tester);
      await pick(tester, '🦊');
      expect(emojiIn(tester), '🦊');
      expect(inTile('🦊'), findsOneWidget);
    });

    testWidgets('and removing it again', (tester) async {
      await openCreate(tester);
      await tester.enterText(find.byType(TextField).first, 'Book club');
      await tester.pumpAndSettle();
      await pick(tester, '🦊');

      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();

      expect(emojiIn(tester), '');
      expect(inTile('B'), findsOneWidget);
      expect(find.text('Remove'), findsNothing);
    });

    testWidgets('a chosen one reaches the group that gets created', (
      tester,
    ) async {
      await openCreate(tester);
      await tester.enterText(find.byType(TextField).first, 'Book club');
      await tester.pumpAndSettle();
      await pick(tester, '🦊');

      await tester.tap(find.text('Create group'));
      await tester.pumpAndSettle();

      expect(find.text('🦊'), findsWidgets);
    });

    testWidgets('backing out of the picker changes nothing', (tester) async {
      await openCreate(tester);
      await openPicker(tester);
      await tester.tapAt(const Offset(200, 40)); // the scrim
      await tester.pumpAndSettle();

      expect(emojiIn(tester), '');
    });
  });

  group('what the picker accepts', () {
    testWidgets('a letter is refused rather than saved', (tester) async {
      await openCreate(tester);
      await openPicker(tester);
      await tester.enterText(find.byType(TextField).last, 'x');
      await tester.pumpAndSettle();

      expect(find.textContaining('not an emoji'), findsOneWidget);
      final button = tester.widget<PrimaryButton>(
        find.widgetWithText(PrimaryButton, 'Use this emoji'),
      );
      expect(button.onPressed, isNull, reason: 'a letter was accepted');
    });

    testWidgets('only the last character is kept', (tester) async {
      await openCreate(tester);
      await pick(tester, '🦊🐙');
      expect(emojiIn(tester), '🐙');
    });

    testWidgets('a skin tone survives in one piece', (tester) async {
      await openCreate(tester);
      await pick(tester, '👍🏽');
      expect(emojiIn(tester), '👍🏽',
          reason: 'the modifier was split off and the tone lost');
    });
  });

  group('in group settings', () {
    Future<void> openSettings(WidgetTester tester) async {
      await signIn(tester);
      await tester.tap(find.text('Goa, December'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(LucideIcons.settings));
      await tester.pumpAndSettle();
    }

    testWidgets('an existing emoji can be changed', (tester) async {
      await openSettings(tester);
      expect(emojiIn(tester), '✈️');

      await pick(tester, '🌴');
      expect(emojiIn(tester), '🌴');
    });

    testWidgets('and taken off, leaving the initial', (tester) async {
      await openSettings(tester);
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();

      expect(emojiIn(tester), '');
      expect(inTile('G'), findsOneWidget);
    });
  });

  group('the tile on its own', () {
    testWidgets('shows the emoji when there is one', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: EmojiTile(emoji: '🦊', fallback: 'Zoo')),
      );
      expect(find.text('🦊'), findsOneWidget);
      expect(find.text('Z'), findsNothing);
    });

    testWidgets('and the initial when there is not', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: EmojiTile(emoji: '', fallback: 'zoo')),
      );
      expect(find.text('Z'), findsOneWidget);
    });

    testWidgets('and stays empty, rather than crashing, with neither', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: EmojiTile(emoji: '')),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
