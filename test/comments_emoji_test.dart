import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:wisp/app.dart';
import 'package:wisp/data/emoji_catalog.dart';
import 'package:wisp/widgets/emoji_keyboard.dart';

/// Commenting with emoji, and finding out who is in a group.
void main() {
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

  Finder composer() => find.widgetWithText(TextField, 'Add a comment…');

  group('the emoji catalogue', () {
    test('covers the usual groups and has no duplicates', () {
      expect(kEmojiGroups.map((g) => g.name), contains('Smileys'));
      expect(kEmojiGroups, hasLength(8));

      final all = kEmojiGroups.expand((g) => g.emoji).toList();
      expect(all.toSet(), hasLength(all.length), reason: 'an emoji repeats');
      expect(all.length, kEmojiCount);
      expect(all.length, greaterThan(800));
    });

    test('every entry is an emoji, not a stray letter', () {
      for (final group in kEmojiGroups) {
        for (final emoji in group.emoji) {
          expect(emoji.runes.any((r) => r > 0x7F), isTrue,
              reason: '"$emoji" in ${group.name} is plain ASCII');
          expect(emoji.trim(), isNotEmpty);
        }
      }
    });
  });

  group('commenting', () {
    testWidgets('a comment can be posted', (tester) async {
      await openPoint(tester);

      await tester.enterText(composer(), 'Booked them');
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(LucideIcons.arrowUp));
      await tester.pumpAndSettle();

      expect(find.text('Booked them'), findsOneWidget);
    });

    testWidgets('the panel opens from the smiley and swaps to a keyboard', (
      tester,
    ) async {
      await openPoint(tester);
      expect(find.byType(EmojiKeyboard), findsNothing);

      await tester.tap(find.byIcon(LucideIcons.smile));
      await tester.pumpAndSettle();
      expect(find.byType(EmojiKeyboard), findsOneWidget);

      // The button now offers the way back.
      await tester.tap(find.byIcon(LucideIcons.keyboard));
      await tester.pumpAndSettle();
      expect(find.byType(EmojiKeyboard), findsNothing);
    });

    testWidgets('tapping an emoji puts it in the box, panel still open', (
      tester,
    ) async {
      await openPoint(tester);
      await tester.tap(find.byIcon(LucideIcons.smile));
      await tester.pumpAndSettle();

      await tester.tap(find.descendant(
        of: find.byType(EmojiKeyboard),
        matching: find.text('😀'),
      ).last);
      await tester.pumpAndSettle();

      expect(tester.widget<TextField>(composer()).controller!.text, '😀');
      expect(find.byType(EmojiKeyboard), findsOneWidget,
          reason: 'it closed after one pick, so picking two is a chore');
    });

    testWidgets('emoji land at the cursor, not always at the end', (
      tester,
    ) async {
      await openPoint(tester);
      await tester.enterText(composer(), 'ab');
      await tester.pumpAndSettle();

      final controller = tester.widget<TextField>(composer()).controller!;
      controller.selection = const TextSelection.collapsed(offset: 1);

      await tester.tap(find.byIcon(LucideIcons.smile));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(
        of: find.byType(EmojiKeyboard),
        matching: find.text('😀'),
      ).last);
      await tester.pumpAndSettle();

      expect(controller.text, 'a😀b');
      expect(controller.selection.baseOffset, 1 + '😀'.length);
    });

    testWidgets('an emoji-only comment posts', (tester) async {
      await openPoint(tester);
      await tester.tap(find.byIcon(LucideIcons.smile));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(
        of: find.byType(EmojiKeyboard),
        matching: find.text('😀'),
      ).last);
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(LucideIcons.arrowUp));
      await tester.pumpAndSettle();

      expect(find.text('😀'), findsWidgets);
    });

    testWidgets('switching group shows that group, from the top', (
      tester,
    ) async {
      await openPoint(tester);
      await tester.tap(find.byIcon(LucideIcons.smile));
      await tester.pumpAndSettle();

      final food = kEmojiGroups.firstWhere((g) => g.name == 'Food');
      final smileys = kEmojiGroups.first;

      // Before switching, the Food group's first emoji appears only on
      // its tab — which is what makes it a usable handle to tap.
      expect(find.text(food.emoji.first), findsOneWidget);
      await tester.tap(find.text(food.emoji.first));
      await tester.pumpAndSettle();

      // Something from deeper in Food is now on screen, and the
      // Smileys grid has gone.
      expect(find.text(food.emoji[8]), findsOneWidget);
      expect(find.text(smileys.emoji[8]), findsNothing);
    });
  });

  group('who is in the group', () {
    testWidgets('the header name opens the list', (tester) async {
      await tester.pumpWidget(const WispApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Goa, December'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Goa, December').last);
      await tester.pumpAndSettle();

      expect(find.text('In this group'), findsOneWidget);
    });

    testWidgets('it names everybody, marks the owner and marks you', (
      tester,
    ) async {
      await tester.pumpWidget(const WispApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Goa, December'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Goa, December').last);
      await tester.pumpAndSettle();

      expect(find.text('Owner'), findsOneWidget);
      expect(find.textContaining('(you)'), findsOneWidget);
      // Nobody is listed as the placeholder.
      expect(find.textContaining('Someone'), findsNothing);
    });

    testWidgets('it says how much room is left', (tester) async {
      await tester.pumpWidget(const WispApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Goa, December'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Goa, December').last);
      await tester.pumpAndSettle();

      // "4/6 joined" also sits on the dashboard card behind the sheet,
      // so check the line only the sheet has.
      expect(find.textContaining('Room for 2 more'), findsOneWidget);
      expect(find.textContaining('joined'), findsWidgets);
    });
  });
}
