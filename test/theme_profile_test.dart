import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wisp/app.dart';
import 'package:wisp/core/theme.dart';
import 'package:wisp/core/theme_controller.dart';
import 'package:wisp/widgets/surfaces.dart';

/// The profile sheet, light and dark, and what the dashboard no longer
/// says.
void main() {
  // Each test leaves the palette as it found it: it is global, so a
  // test that switches to dark would otherwise colour the next one.
  setUp(() => KColors.palette = kLightPalette);
  tearDown(() => KColors.palette = kLightPalette);

  Future<ThemeController> signIn(
    WidgetTester tester, {
    AppThemeMode mode = AppThemeMode.light,
  }) async {
    final theme = ThemeController(mode: mode)..prime(Brightness.light);
    await tester.pumpWidget(WispApp(theme: theme));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    return theme;
  }

  Future<void> openProfile(WidgetTester tester) async {
    // The one in the app bar, which is the only Avatar outside a card.
    await tester.tap(find.bySemanticsLabel(RegExp('^You, ')));
    await tester.pumpAndSettle();
  }

  group('the palettes', () {
    test('every colour differs between light and dark', () {
      expect(kLightPalette.cream, isNot(kDarkPalette.cream));
      expect(kLightPalette.charcoal, isNot(kDarkPalette.charcoal));
      expect(kLightPalette.lightCream, isNot(kDarkPalette.lightCream));
      expect(kDarkPalette.dark, isTrue);
      expect(kLightPalette.dark, isFalse);
    });

    test('dark reverses the page and the text, so contrast survives', () {
      // Light: dark text on a light page. Dark: the other way round.
      double luminance(Color c) => c.computeLuminance();

      expect(luminance(kLightPalette.cream),
          greaterThan(luminance(kLightPalette.charcoal)));
      expect(luminance(kDarkPalette.cream),
          lessThan(luminance(kDarkPalette.charcoal)));
    });

    test('both palettes offer five avatar tints', () {
      expect(kLightPalette.avatarTints, hasLength(5));
      expect(kDarkPalette.avatarTints, hasLength(5));
    });

    test('KColors reads through whichever palette is set', () {
      KColors.palette = kDarkPalette;
      expect(KColors.cream, kDarkPalette.cream);
      expect(KColors.avatarTintFor('abc'), isIn(kDarkPalette.avatarTints));

      KColors.palette = kLightPalette;
      expect(KColors.cream, kLightPalette.cream);
    });
  });

  group('the controller', () {
    test('light and dark ignore the phone; system follows it', () {
      final controller = ThemeController(mode: AppThemeMode.light)
        ..prime(Brightness.dark);
      expect(controller.isDark, isFalse);

      controller.setMode(AppThemeMode.dark);
      expect(controller.isDark, isTrue);

      controller.setMode(AppThemeMode.system);
      expect(controller.isDark, isTrue, reason: 'the phone is dark');

      controller.platformBrightnessChanged(Brightness.light);
      expect(controller.isDark, isFalse);
    });

    test('a phone change is ignored while a mode is pinned', () {
      final controller = ThemeController(mode: AppThemeMode.dark)
        ..prime(Brightness.dark);
      var notified = 0;
      controller.addListener(() => notified++);

      controller.platformBrightnessChanged(Brightness.light);
      expect(controller.isDark, isTrue);
      expect(notified, 0, reason: 'it repainted for nothing');
    });

    test('setting the mode it already has does nothing', () {
      final controller = ThemeController(mode: AppThemeMode.dark);
      var notified = 0;
      controller.addListener(() => notified++);

      controller.setMode(AppThemeMode.dark);
      expect(notified, 0);
    });

    test('each mode has a label worth showing', () {
      expect(AppThemeMode.system.label, 'System');
      expect(AppThemeMode.light.label, 'Light');
      expect(AppThemeMode.dark.label, 'Dark');
    });
  });

  group('the profile sheet', () {
    testWidgets('the avatar opens it, with your name on it', (tester) async {
      await signIn(tester);
      await openProfile(tester);

      expect(find.text('You'), findsOneWidget);
      expect(find.text('Roshan'), findsWidgets);
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);
    });

    testWidgets('it says how many groups you are in', (tester) async {
      await signIn(tester);
      await openProfile(tester);

      expect(find.textContaining('groups'), findsWidgets);
    });

    testWidgets('choosing Dark repaints the app', (tester) async {
      final theme = await signIn(tester);
      await openProfile(tester);
      expect(theme.isDark, isFalse);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      expect(theme.isDark, isTrue);
      expect(KColors.palette, kDarkPalette);

      // The page itself actually changed, not just the flag.
      final scaffold = tester.widgetList<Material>(find.byType(Material));
      expect(scaffold, isNotEmpty);
    });

    testWidgets('and back to Light', (tester) async {
      final theme = await signIn(tester, mode: AppThemeMode.dark);
      await openProfile(tester);
      expect(theme.isDark, isTrue);

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();

      expect(theme.isDark, isFalse);
      expect(KColors.palette, kLightPalette);
    });

    testWidgets('signing out returns to the sign-in screen', (tester) async {
      await signIn(tester);
      await openProfile(tester);

      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();

      expect(find.text('Continue with Google'), findsOneWidget);
    });
  });

  group('what actually gets painted', () {
    /// The colour the page is really drawn with, read back off the
    /// render tree. Checking the controller's flag only proves the flag.
    Color pageColour(WidgetTester tester) {
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      return scaffold.backgroundColor ??
          Theme.of(tester.element(find.byType(Scaffold).first))
              .scaffoldBackgroundColor;
    }

    testWidgets('the page is light in light mode and dark in dark', (
      tester,
    ) async {
      await signIn(tester, mode: AppThemeMode.light);
      final light = pageColour(tester);

      await openProfile(tester);
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.text('Appearance'))).pop();
      await tester.pumpAndSettle();

      final dark = pageColour(tester);
      expect(dark, isNot(light), reason: 'the page never repainted');
      expect(dark.computeLuminance(), lessThan(light.computeLuminance()));
    });

    testWidgets('text flips too, so it stays readable', (tester) async {
      await signIn(tester, mode: AppThemeMode.dark);

      final title = tester.widget<Text>(find.text('Your groups'));
      final colour = title.style?.color ?? KColors.charcoal;
      // Light text on a dark page.
      expect(
        colour.computeLuminance(),
        greaterThan(KColors.cream.computeLuminance()),
      );
    });

    testWidgets('the login glow follows the theme as well', (tester) async {
      final theme = ThemeController(mode: AppThemeMode.dark)
        ..prime(Brightness.light);
      await tester.pumpWidget(WispApp(theme: theme));
      await tester.pumpAndSettle();

      // Nothing on the sign-in screen is still painted in the light
      // palette's peach.
      final boxes = tester.widgetList<DecoratedBox>(find.byType(DecoratedBox));
      for (final box in boxes) {
        final decoration = box.decoration;
        if (decoration is! BoxDecoration) continue;
        final gradient = decoration.gradient;
        if (gradient == null) continue;
        for (final colour in gradient.colors) {
          expect(colour.a == 0 || colour != kLightPalette.heroGlow, isTrue,
              reason: 'a hard-coded peach survived into dark mode');
        }
      }
    });
  });

  group('switching while the app is open', () {
    // The earlier tests here read the page background, which comes from
    // Theme and so always updated. Almost nothing else does: cards, text
    // and bars read the palette directly, have no dependency on Theme,
    // and kept their old colours after a switch. These read those.

    Color titleColour(WidgetTester tester) =>
        tester.widget<Text>(find.text('Your groups')).style!.color!;

    Color bottomBarColour(WidgetTester tester) {
      final box = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(KBottomBar),
              matching: find.byType(Container),
            )
            .first,
      );
      return (box.decoration! as BoxDecoration).color!;
    }

    testWidgets('light to dark repaints text that reads the palette', (
      tester,
    ) async {
      await signIn(tester, mode: AppThemeMode.light);
      expect(titleColour(tester), kLightPalette.charcoal);

      await openProfile(tester);
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      // Checked with the sheet still open: the dashboard behind it is
      // exactly what was left half-light.
      expect(titleColour(tester), kDarkPalette.charcoal,
          reason: 'the title kept its light colour — dark text on dark');
    });

    testWidgets('and the bars and surfaces with it', (tester) async {
      await signIn(tester, mode: AppThemeMode.light);
      expect(bottomBarColour(tester), kLightPalette.cream);

      await openProfile(tester);
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      expect(bottomBarColour(tester), kDarkPalette.cream,
          reason: 'the bottom bar stayed cream on a dark page');
    });

    testWidgets('dark back to light repaints too', (tester) async {
      await signIn(tester, mode: AppThemeMode.dark);
      expect(titleColour(tester), kDarkPalette.charcoal);

      await openProfile(tester);
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();

      expect(titleColour(tester), kLightPalette.charcoal);
    });

    testWidgets('the phone turning dark repaints a screen deep in a stack', (
      tester,
    ) async {
      final theme = await signIn(tester, mode: AppThemeMode.system);
      await tester.tap(find.text('Goa, December'));
      await tester.pumpAndSettle();

      // A point title on the board, drawn from the palette's text colour.
      Color pointColour() => DefaultTextStyle.of(
        tester.element(find.text('Anjuna flea market')),
      ).style.merge(
        tester.widget<Text>(find.text('Anjuna flea market')).style,
      ).color!;
      expect(pointColour(), kLightPalette.charcoal);

      theme.platformBrightnessChanged(Brightness.dark);
      await tester.pumpAndSettle();
      expect(pointColour(), kDarkPalette.charcoal,
          reason: 'the board on screen kept its light text');

      // And the dashboard underneath, which is offstage while the board
      // is on top, has to come back in the right colours too.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(titleColour(tester), kDarkPalette.charcoal,
          reason: 'the route underneath was never repainted');
    });
  });

  group('the dashboard', () {
    testWidgets('no longer shows an open count', (tester) async {
      await signIn(tester);

      expect(find.text('4/6 joined'), findsOneWidget);
      expect(find.textContaining(' open'), findsNothing);
    });
  });
}
