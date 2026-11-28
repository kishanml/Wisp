import 'package:flutter/material.dart';

/// Design tokens for Wisp. See `design/design.md` section 1.
///
/// Nothing here falls back to a Material default: colour, radius and
/// elevation are all specified.
class KColors {
  const KColors._();

  /// Page, cards, sheets, inputs. Never pure white.
  static const cream = Color(0xFFFBF3E5);

  /// Text on burgundy / charcoal.
  static const offWhite = Color(0xFFFFFAF2);

  /// Primary text, dark buttons, toast.
  static const charcoal = Color(0xFF2E1520);

  /// Body text in notes.
  static const charcoal82 = Color(0xD12E1520);

  /// Interactive borders (ghost button, stepper, unchecked checkbox).
  static const charcoal55 = Color(0x8C2E1520);

  /// Hover border on cards, dashed empty states, drag grip.
  static const charcoal40 = Color(0x662E1520);

  /// Hover / pressed tint, subtle button, segmented track.
  static const charcoal04 = Color(0x0A2E1520);

  /// Secondary text, meta lines.
  static const mutedGray = Color(0xFF6E5560);

  /// Hairline borders and dividers.
  static const lightCream = Color(0xFFEADBCF);

  /// Primary button, selected chip, checked checkbox, switch on, links.
  static const burgundy = Color(0xFF7A1035);

  /// Selected tile background (emoji, template).
  static const burgundy08 = Color(0x147A1035);

  /// Focus ring on inputs.
  static const burgundy60 = Color(0x997A1035);

  /// Primary button pressed.
  static const maroon = Color(0xFF3A0F22);

  /// Hearts / reactions only. Never for errors.
  static const crimson = Color(0xFFB01A38);

  /// Avatar tint, Undo text on the dark toast.
  static const peach = Color(0xFFF4CDC6);

  static const success = Color(0xFF2F6B4F);

  /// "Invite link is off" note.
  static const warning = Color(0xFF8A5A12);

  /// Field errors, "group is full".
  static const error = Color(0xFFA33A2A);

  /// Behind bottom sheets.
  static const scrim = Color(0x4D2E1520);

  /// Avatar tints, picked by a stable hash of the uid.
  static const avatarTints = <Color>[
    Color(0xFFF4CDC6),
    Color(0xFFEBD3DB),
    Color(0xFFF0D2D2),
    Color(0xFFEADBCF),
    Color(0xFFF7DED3),
  ];

  static Color avatarTintFor(String uid) {
    var hash = 0;
    for (final unit in uid.codeUnits) {
      hash = (hash * 31 + unit) & 0x7FFFFFFF;
    }
    return avatarTints[hash % avatarTints.length];
  }
}

/// Type scale. Weights are 400 and 600 only — never bold.
class KText {
  const KText._();

  static const _tabular = <FontFeature>[FontFeature.tabularFigures()];

  static const hero = TextStyle(
    fontSize: 40,
    height: 1.1,
    letterSpacing: -1.0,
    fontWeight: FontWeight.w600,
    color: KColors.charcoal,
  );

  static const screenTitleL = TextStyle(
    fontSize: 32,
    height: 1.1,
    letterSpacing: -0.8,
    fontWeight: FontWeight.w600,
    color: KColors.charcoal,
  );

  static const screenTitle = TextStyle(
    fontSize: 28,
    height: 1.1,
    letterSpacing: -0.6,
    fontWeight: FontWeight.w600,
    color: KColors.charcoal,
  );

  static const pointTitle = TextStyle(
    fontSize: 26,
    height: 1.15,
    letterSpacing: -0.5,
    fontWeight: FontWeight.w600,
    color: KColors.charcoal,
  );

  static const inviteTitle = TextStyle(
    fontSize: 24,
    height: 1.2,
    letterSpacing: -0.5,
    fontWeight: FontWeight.w600,
    color: KColors.charcoal,
  );

  static const sectionTitle = TextStyle(
    fontSize: 20,
    height: 1.25,
    letterSpacing: -0.3,
    fontWeight: FontWeight.w600,
    color: KColors.charcoal,
  );

  static const appBarTitle = TextStyle(
    fontSize: 17,
    letterSpacing: -0.2,
    fontWeight: FontWeight.w600,
    color: KColors.charcoal,
  );

  static const bodyL = TextStyle(
    fontSize: 18,
    height: 1.38,
    fontWeight: FontWeight.w400,
    color: KColors.charcoal,
  );

  static const body = TextStyle(
    fontSize: 16,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: KColors.charcoal,
  );

  static const bodyS = TextStyle(
    fontSize: 15,
    height: 1.45,
    fontWeight: FontWeight.w400,
    color: KColors.charcoal,
  );

  static const small = TextStyle(
    fontSize: 14,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: KColors.charcoal,
  );

  static const caption = TextStyle(
    fontSize: 13,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: KColors.charcoal,
  );

  static const micro = TextStyle(
    fontSize: 12,
    height: 1.4,
    fontWeight: FontWeight.w400,
    color: KColors.charcoal,
  );

  /// Invite code.
  static const code = TextStyle(
    fontSize: 32,
    letterSpacing: 6,
    fontWeight: FontWeight.w600,
    color: KColors.burgundy,
    fontFeatures: _tabular,
  );

  /// Counts and times line up when they use tabular figures.
  static TextStyle tabular(TextStyle style) =>
      style.copyWith(fontFeatures: _tabular);
}

/// Spacing scale and screen gutter.
class KSpace {
  const KSpace._();

  static const xs = 8.0;
  static const s = 10.0;
  static const sm = 12.0;
  static const m = 16.0;
  static const l = 24.0;
  static const xl = 32.0;
  static const xxl = 40.0;
  static const xxxl = 56.0;

  /// Screen gutter.
  static const gutter = 16.0;
}

class KRadius {
  const KRadius._();

  static const checkbox = 4.0;
  static const control = 6.0;
  static const tile = 8.0;
  static const card = 12.0;
  static const sheet = 16.0;
  static const pill = 9999.0;
}

class KMotion {
  const KMotion._();

  static const curve = Cubic(0.2, 0, 0, 1);
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 200);

  /// Pressed state everywhere: no scale, no bounce, just a dip in opacity.
  static const pressedOpacity = 0.8;
}

class KShadows {
  const KShadows._();

  /// The soft drop shadow under dark / burgundy buttons.
  static const button = <BoxShadow>[
    BoxShadow(color: Color(0x0D000000), offset: Offset(0, 1), blurRadius: 2),
  ];

  /// Focused buttons and the toast.
  static const focus = <BoxShadow>[
    BoxShadow(color: Color(0x1A000000), offset: Offset(0, 4), blurRadius: 12),
  ];

  /// The 0.5px dark ring around dark / burgundy buttons.
  static const ring = Color(0x33000000);

  /// The 0.5px white highlight along their top edge.
  static const highlight = Color(0x33FFFFFF);
}

ThemeData buildWispTheme() {
  const scheme = ColorScheme.light(
    primary: KColors.burgundy,
    onPrimary: KColors.offWhite,
    secondary: KColors.burgundy,
    onSecondary: KColors.offWhite,
    surface: KColors.cream,
    onSurface: KColors.charcoal,
    error: KColors.error,
    onError: KColors.offWhite,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: KColors.cream,
    canvasColor: KColors.cream,
    dividerColor: KColors.lightCream,
    // No ripples: the pressed state is an opacity dip, nothing else.
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    hoverColor: KColors.charcoal04,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: KColors.burgundy,
      selectionColor: KColors.burgundy08,
      selectionHandleColor: KColors.burgundy,
    ),
    textTheme: const TextTheme(
      bodyLarge: KText.body,
      bodyMedium: KText.body,
      bodySmall: KText.caption,
      titleMedium: KText.appBarTitle,
      titleLarge: KText.sectionTitle,
    ),
    iconTheme: const IconThemeData(color: KColors.charcoal, size: 20),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
      },
    ),
  );
}
