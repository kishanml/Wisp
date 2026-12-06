import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wisp/app.dart';

/// A box in a screen's bottom bar must stay above the keyboard.
///
/// Flutter lifts a screen's body for the keyboard but not its bottom
/// bar, so "Add to…" on the board and the comment box were hidden behind
/// the keyboard while you typed. The bar now lifts itself.
void main() {
  const keyboard = 300.0;
  const screen = Size(390, 844);

  Future<void> open(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = screen;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const WispApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goa, December'));
    await tester.pumpAndSettle();
  }

  Future<void> keyboardUp(WidgetTester tester) async {
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
    await tester.pumpAndSettle();
  }

  double gap(WidgetTester tester, Finder field) =>
      (screen.height - keyboard) - tester.getRect(field).bottom;

  testWidgets('the board\'s add box clears the keyboard', (tester) async {
    await open(tester);
    final box = find.widgetWithText(TextField, 'Add to Itinerary…');
    expect(gap(tester, box), lessThan(0), reason: 'starts at the bottom');

    await keyboardUp(tester);

    expect(gap(tester, box), greaterThanOrEqualTo(0),
        reason: 'the box is hidden behind the keyboard');
  });

  testWidgets('the comment box clears the keyboard', (tester) async {
    await open(tester);
    await tester.tap(find.text('Anjuna flea market'));
    await tester.pumpAndSettle();
    final box = find.widgetWithText(TextField, 'Add a comment…');

    await keyboardUp(tester);

    expect(gap(tester, box), greaterThanOrEqualTo(0),
        reason: 'the comment box is hidden behind the keyboard');
  });

  testWidgets('the list above it shrinks to fit, so nothing is covered', (
    tester,
  ) async {
    await open(tester);
    final list = find.byType(ListView).last;
    final before = tester.getRect(list).bottom;

    await keyboardUp(tester);

    expect(tester.getRect(list).bottom, lessThan(before));
    expect(tester.getRect(list).bottom,
        lessThanOrEqualTo(screen.height - keyboard));
  });

  testWidgets('with no keyboard the bar is back at the bottom', (
    tester,
  ) async {
    await open(tester);
    final box = find.widgetWithText(TextField, 'Add to Itinerary…');
    final resting = tester.getRect(box).bottom;

    await keyboardUp(tester);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();

    expect(tester.getRect(box).bottom, resting);
  });
}
