import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wisp/core/theme.dart';
import 'package:wisp/screens/splash_screen.dart';

/// The loading screen: the name in the middle, the trademark bottom
/// right, and nothing else.
void main() {
  Future<void> pumpSplash(WidgetTester tester) async {
    final view = tester.view;
    view.devicePixelRatio = 1.0;
    view.physicalSize = const Size(390, 844);
    addTearDown(() {
      view.resetPhysicalSize();
      view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the name and the maker', (tester) async {
    await pumpSplash(tester);

    expect(find.text('Wisp'), findsOneWidget);
    // Plain "vayne", with no trademark sign.
    expect(find.text('vayne'), findsOneWidget);
    expect(find.textContaining('™'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the name is centred and the maker sits bottom right', (
    tester,
  ) async {
    await pumpSplash(tester);

    final screen = tester.getSize(find.byType(SplashScreen));
    final name = tester.getCenter(find.text('Wisp'));
    final mark = tester.getCenter(find.text('vayne'));

    // Vertically centred, and close enough to the middle horizontally
    // that the mark beside it still reads as one lockup.
    expect((name.dy - screen.height / 2).abs(), lessThan(2));
    expect((name.dx - screen.width / 2).abs(), lessThan(40));

    // Trademark in the lower right quadrant.
    expect(mark.dx, greaterThan(screen.width * 0.6));
    expect(mark.dy, greaterThan(screen.height * 0.85));
  });

  testWidgets('is cream, with nothing to tap', (tester) async {
    await pumpSplash(tester);

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, KColors.cream);

    expect(find.byType(TextField), findsNothing);
    expect(find.byType(ElevatedButton), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
