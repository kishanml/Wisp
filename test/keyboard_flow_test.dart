import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:wisp/app.dart';

/// Moving through a form with the keyboard's Enter key.
void main() {
  Future<void> openPointForm(WidgetTester tester) async {
    await tester.pumpWidget(const WispApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goa, December'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(LucideIcons.slidersHorizontal));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.descendant(
    of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
    matching: find.byType(TextField),
  );

  bool hasFocus(WidgetTester tester, String label) =>
      tester.widget<TextField>(field(label)).focusNode!.hasFocus;

  testWidgets('Enter on the title moves to the note', (tester) async {
    await openPointForm(tester);
    expect(hasFocus(tester, 'Title'), isTrue, reason: 'it opens on the title');

    await tester.enterText(field('Title'), 'Anjuna flea market');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();

    expect(hasFocus(tester, 'Note'), isTrue,
        reason: 'Enter did not move on — the keyboard just closed');
    expect(hasFocus(tester, 'Title'), isFalse);
  });

  testWidgets('the title offers Next, and the link offers Done', (
    tester,
  ) async {
    await openPointForm(tester);

    expect(
      tester.widget<TextField>(field('Title')).textInputAction,
      TextInputAction.next,
    );
    expect(
      tester.widget<TextField>(field('Link')).textInputAction,
      TextInputAction.done,
    );
  });

  testWidgets('the note keeps Enter for a new line', (tester) async {
    await openPointForm(tester);
    // A note runs to several lines, so Enter has to stay a line break:
    // making it "Next" would stop anyone writing a second line.
    final note = tester.widget<TextField>(field('Note'));
    expect(note.maxLines, greaterThan(1));
    expect(note.textInputAction, isNot(TextInputAction.next));
  });
}
