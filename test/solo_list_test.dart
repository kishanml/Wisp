import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:wisp/app.dart';
import 'package:wisp/models/models.dart';
import 'package:wisp/state/app_state.dart';
import 'package:wisp/widgets/controls.dart';

/// A list that is just yours: a group of one.
void main() {
  Future<void> openCreate(WidgetTester tester) async {
    await tester.pumpWidget(const WispApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New group'));
    await tester.pumpAndSettle();
    // Custom, so the size is a choice rather than fixed by the template.
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
  }

  Future<void> stepDownToOne(WidgetTester tester) async {
    // The limit sits below the fold on a small screen.
    await tester.ensureVisible(find.byType(KStepper));
    await tester.pumpAndSettle();
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.byIcon(LucideIcons.minus));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  testWidgets('the limit can go down to one', (tester) async {
    await openCreate(tester);
    await stepDownToOne(tester);

    final stepper = find.byType(KStepper);
    expect(find.descendant(of: stepper, matching: find.text('1')),
        findsOneWidget);
    expect(find.text('Just you. A list nobody else joins.'), findsOneWidget);
  });

  testWidgets('and stops there, not at zero', (tester) async {
    await openCreate(tester);
    await stepDownToOne(tester);
    await tester.tap(find.byIcon(LucideIcons.minus), warnIfMissed: false);
    await tester.pumpAndSettle();

    final stepper = find.byType(KStepper);
    expect(find.descendant(of: stepper, matching: find.text('1')),
        findsOneWidget);
    expect(find.descendant(of: stepper, matching: find.text('0')),
        findsNothing);
  });

  testWidgets('a list of one opens straight onto the list', (tester) async {
    await openCreate(tester);
    await tester.enterText(find.byType(TextField).first, 'Daily rations');
    await tester.pumpAndSettle();
    await stepDownToOne(tester);
    await tester.tap(find.text('Create group'));
    await tester.pumpAndSettle();

    // Nobody to invite, so no invite screen.
    expect(find.text('Invite people'), findsNothing);
    expect(find.text('Daily rations'), findsWidgets);
  });

  testWidgets('the group card reads 1/1', (tester) async {
    final state = AppState();
    await state.signIn();
    await state.createGroup(
      name: 'Daily rations',
      emoji: '',
      template: GroupTemplate.custom,
      maxPeople: 1,
    );
    await tester.pumpWidget(WispApp(state: state));
    await tester.pumpAndSettle();

    expect(find.text('1/1 joined'), findsOneWidget);
  });

  test('nobody else can join it', () async {
    final state = AppState();
    await state.signIn();
    final group = await state.createGroup(
      name: 'Just mine',
      emoji: '',
      template: GroupTemplate.custom,
      maxPeople: 1,
    );
    expect(group.isFull, isTrue);
  });

  testWidgets('the create screen says code, not link', (tester) async {
    await openCreate(tester);
    expect(find.textContaining('code stops working'), findsOneWidget);
    expect(find.textContaining('link'), findsNothing);
  });
}
