import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wisp/core/theme.dart';

/// Every pairing the app actually draws, checked against WCAG in both
/// palettes.
///
/// This exists because the first dark palette passed a casual look and
/// failed in use: the toast and the dark button came out at 1.2:1, off-
/// white on near-white, because two jobs shared one token. A role that
/// is unreadable in one theme fails here before it reaches a phone.
void main() {
  /// [top] as it actually appears over [under], alpha included.
  Color flatten(Color top, Color under) => Color.alphaBlend(top, under);

  double contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final hi = la > lb ? la : lb;
    final lo = la > lb ? lb : la;
    return (hi + 0.05) / (lo + 0.05);
  }

  // (what, foreground, background, minimum). 4.5 is WCAG AA for text;
  // 3.0 for the edges of controls and for large type.
  List<(String, Color, Color, double)> pairs(KPalette p) => [
    // Text on the two grounds it sits on.
    ('body text on a card', p.charcoal, p.cream, 4.5),
    ('body text on the page', p.charcoal, p.page, 4.5),
    ('secondary text on a card', p.mutedGray, p.cream, 4.5),
    ('secondary text on the page', p.mutedGray, p.page, 4.5),
    ('note text on a card', p.charcoal82, p.cream, 4.5),
    ('accent text on a card', p.burgundy, p.cream, 4.5),
    ('accent text on the page', p.burgundy, p.page, 4.5),
    ('error text', p.error, p.cream, 4.5),
    ('warning text', p.warning, p.cream, 4.5),
    ('success text', p.success, p.cream, 4.5),

    // The roles that broke.
    ('primary button label', p.onAccent, p.accentFill, 4.5),
    ('pressed primary label', p.onAccent, p.accentPressed, 4.5),
    ('toast and dark-button text', p.onInverse, p.inverseSurface, 4.5),
    ('toast Undo', p.inverseAccent, p.inverseSurface, 4.5),

    // Controls have to be findable at all.
    ('input border on a card', p.charcoal55, p.cream, 3.0),
    ('selected outline on a card', p.burgundy, p.cream, 3.0),
    ('primary button against the card', p.accentFill, p.cream, 3.0),
    ('toast against the page', p.inverseSurface, p.page, 3.0),

    // An initial in an avatar.
    for (final (i, tint) in p.avatarTints.indexed)
      ('avatar initial on tint $i', p.charcoal, tint, 4.5),
  ];

  for (final (name, palette) in [
    ('light', kLightPalette),
    ('dark', kDarkPalette),
  ]) {
    group('$name palette', () {
      for (final (what, fg, bg, need) in pairs(palette)) {
        test(what, () {
          final under = flatten(bg, palette.page);
          final over = flatten(fg, under);
          final ratio = contrast(over, under);
          expect(
            ratio,
            greaterThanOrEqualTo(need),
            reason: '$what is ${ratio.toStringAsFixed(2)}:1, needs $need',
          );
        });
      }

      test('cards stand off the page, so there is some depth', () {
        // Not a WCAG rule — but a card the exact colour of the page is
        // separated only by a hairline, which is what made the first
        // dark theme look flat.
        if (palette.dark) {
          expect(
            palette.cream.computeLuminance(),
            greaterThan(palette.page.computeLuminance()),
          );
        }
      });

      test('the inverse surface is the opposite of the page', () {
        final page = palette.page.computeLuminance();
        final inverse = palette.inverseSurface.computeLuminance();
        expect(palette.dark ? inverse > page : inverse < page, isTrue);
      });
    });
  }
}
