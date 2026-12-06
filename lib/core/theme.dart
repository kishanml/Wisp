import 'package:flutter/material.dart';

/// Design tokens for Wisp. See `design/design.md` section 1.
///
/// Nothing here falls back to a Material default: colour, radius and
/// elevation are all specified.
/// One complete set of colours.
///
/// The app is drawn entirely from these: nothing reaches for a raw
/// Color anywhere else, which is what makes a second theme a matter of
/// a second instance rather than a hunt through every screen.
@immutable
class KPalette {
  const KPalette({
    required this.cream,
    required this.offWhite,
    required this.charcoal,
    required this.charcoal82,
    required this.charcoal55,
    required this.charcoal40,
    required this.charcoal04,
    required this.mutedGray,
    required this.lightCream,
    required this.burgundy,
    required this.burgundy08,
    required this.burgundy60,
    required this.maroon,
    required this.crimson,
    required this.peach,
    required this.success,
    required this.warning,
    required this.error,
    required this.scrim,
    required this.avatarTints,
    required this.heroGlow,
    required this.page,
    required this.accentFill,
    required this.accentPressed,
    required this.onAccent,
    required this.inverseSurface,
    required this.onInverse,
    required this.inverseAccent,
    required this.tileWashFrom,
    required this.tileWashTo,
    required this.dark,
  });

  /// Page, cards, sheets, inputs. Never pure white.
  final Color cream;

  /// Text on burgundy / charcoal.
  final Color offWhite;

  /// Primary text, dark buttons, toast.
  final Color charcoal;

  /// Body text in notes.
  final Color charcoal82;

  /// Interactive borders (ghost button, stepper, unchecked checkbox).
  final Color charcoal55;

  /// Hover border on cards, dashed empty states, drag grip.
  final Color charcoal40;

  /// Hover / pressed tint, subtle button, segmented track.
  final Color charcoal04;

  /// Secondary text, meta lines.
  final Color mutedGray;

  /// Hairline borders and dividers.
  final Color lightCream;

  /// Primary button, selected chip, checked checkbox, switch on, links.
  final Color burgundy;

  /// Selected tile background (emoji, template).
  final Color burgundy08;

  /// Focus ring on inputs.
  final Color burgundy60;

  /// Primary button pressed.
  final Color maroon;

  /// Hearts / reactions only. Never for errors.
  final Color crimson;

  /// Avatar tint, Undo text on the dark toast.
  final Color peach;

  final Color success;

  /// "Invite link is off" note.
  final Color warning;

  /// Field errors, "group is full".
  final Color error;

  /// Behind bottom sheets.
  final Color scrim;

  /// Avatar tints, picked by a stable hash of the uid.
  final List<Color> avatarTints;

  /// The soft blobs behind the login and join screens. Its own entry
  /// because peach on cream and peach on near-black are not the same
  /// idea: at night it wants to be a dim plum, not a glow.
  final Color heroGlow;

  // ---------------------------------------------------------- roles
  //
  // The tokens above are named for what they look like in the light
  // theme, and several of them do two jobs there: charcoal is both the
  // body text *and* the fill behind a toast; off-white is the label on
  // a burgundy button *and* the label on a charcoal one. That holds
  // while the page is light. Turn it dark and the two jobs pull in
  // opposite directions — a toast became near-white with near-white
  // text on it. The roles below are what those jobs actually are, so
  // each theme can answer them separately.

  /// Behind everything: the screen itself, under the cards.
  final Color page;

  /// A filled accent surface: the primary button, a selected chip, a
  /// ticked checkbox, a switch that is on.
  final Color accentFill;
  final Color accentPressed;

  /// Text and icons on [accentFill].
  final Color onAccent;

  /// The high-contrast neutral: toasts and the dark button. Dark on a
  /// light page, light on a dark one — always the opposite of [page].
  final Color inverseSurface;
  final Color onInverse;

  /// An action on [inverseSurface], like a toast's Undo.
  final Color inverseAccent;

  /// The soft wash behind a group's or section's emoji.
  final Color tileWashFrom;
  final Color tileWashTo;

  /// Which way round this palette runs, for the status bar icons and
  /// anything else the system draws for us.
  final bool dark;
}

/// The palette the app was designed in.
const kLightPalette = KPalette(
  cream: Color(0xFFFBF3E5),
  offWhite: Color(0xFFFFFAF2),
  charcoal: Color(0xFF2E1520),
  charcoal82: Color(0xD12E1520),
  charcoal55: Color(0x8C2E1520),
  charcoal40: Color(0x662E1520),
  charcoal04: Color(0x0A2E1520),
  mutedGray: Color(0xFF6E5560),
  lightCream: Color(0xFFEADBCF),
  burgundy: Color(0xFF7A1035),
  burgundy08: Color(0x147A1035),
  burgundy60: Color(0x997A1035),
  maroon: Color(0xFF3A0F22),
  crimson: Color(0xFFB01A38),
  peach: Color(0xFFF4CDC6),
  success: Color(0xFF2F6B4F),
  warning: Color(0xFF8A5A12),
  error: Color(0xFFA33A2A),
  scrim: Color(0x4D2E1520),
  avatarTints: <Color>[
    Color(0xFFF4CDC6),
    Color(0xFFEBD3DB),
    Color(0xFFF0D2D2),
    Color(0xFFEADBCF),
    Color(0xFFF7DED3),
  ],
  heroGlow: Color(0xFFF4CDC6),
  page: Color(0xFFFBF3E5),
  accentFill: Color(0xFF7A1035),
  accentPressed: Color(0xFF3A0F22),
  onAccent: Color(0xFFFFFAF2),
  inverseSurface: Color(0xFF2E1520),
  onInverse: Color(0xFFFFFAF2),
  inverseAccent: Color(0xFFF4CDC6),
  tileWashFrom: Color(0xFFF4CDC6),
  tileWashTo: Color(0xFFFBF3E5),
  dark: false,
);

/// The same app at night.
///
/// Three layers, darkest at the back: the page, the cards and sheets a
/// step lighter, hairlines a step lighter again. Depth in a dark theme
/// comes from lightness, not shadow — with cards the same colour as the
/// page, as the first attempt had them, nothing separates from
/// anything.
///
/// The accent is split. Text and outlines use a soft rose that reads
/// cleanly on the dark ground; *filled* surfaces use a deeper rose, so
/// the cream label on a primary button keeps the contrast it has in
/// light. One bright pink doing both jobs was too weak under a label
/// and too loud as a fill.
///
/// The toast and the dark button invert, as they do in light: there
/// they are dark on a light page, so here they are light on a dark one.
const kDarkPalette = KPalette(
  cream: Color(0xFF1C1519),
  offWhite: Color(0xFFFFF7F0),
  charcoal: Color(0xFFF2E8DF),
  charcoal82: Color(0xD1F2E8DF),
  charcoal55: Color(0x8CF2E8DF),
  charcoal40: Color(0x66F2E8DF),
  charcoal04: Color(0x0FF2E8DF),
  mutedGray: Color(0xFFA6949C),
  lightCream: Color(0xFF2E2429),
  burgundy: Color(0xFFE58AA4),
  burgundy08: Color(0x24E58AA4),
  burgundy60: Color(0x99E58AA4),
  maroon: Color(0xFF922E51),
  crimson: Color(0xFFF0839B),
  peach: Color(0xFFF4CDC6),
  success: Color(0xFF6BC295),
  warning: Color(0xFFE0A854),
  error: Color(0xFFF08977),
  scrim: Color(0xB3000000),
  avatarTints: <Color>[
    Color(0xFF6B3A4C),
    Color(0xFF5A3E5E),
    Color(0xFF6E4538),
    Color(0xFF4A4560),
    Color(0xFF5E3340),
  ],
  heroGlow: Color(0xFF3A1E2A),
  page: Color(0xFF120D10),
  accentFill: Color(0xFFB03A63),
  accentPressed: Color(0xFF922E51),
  onAccent: Color(0xFFFFF7F0),
  inverseSurface: Color(0xFFEFE4DA),
  onInverse: Color(0xFF1C1519),
  inverseAccent: Color(0xFF9A2A52),
  tileWashFrom: Color(0xFF3B2630),
  tileWashTo: Color(0xFF231A1F),
  dark: true,
);

/// The colours, as the whole app reads them.
///
/// These are getters rather than constants so that one assignment
/// repaints everything. The alternative — threading a palette through
/// 200-odd call sites — buys nothing here: there is one theme at a
/// time, for one person, on one screen.
class KColors {
  const KColors._();

  static KPalette _palette = kLightPalette;

  // ignore: unnecessary_getters_setters
  static KPalette get palette => _palette;

  /// Swapped by [ThemeController]; nothing else should set it. The
  /// pair is deliberate: it is the single seam a theme change goes
  /// through, and a bare field would not say that.
  // ignore: unnecessary_getters_setters
  static set palette(KPalette value) => _palette = value;

  static Color get cream => _palette.cream;
  static Color get offWhite => _palette.offWhite;
  static Color get charcoal => _palette.charcoal;
  static Color get charcoal82 => _palette.charcoal82;
  static Color get charcoal55 => _palette.charcoal55;
  static Color get charcoal40 => _palette.charcoal40;
  static Color get charcoal04 => _palette.charcoal04;
  static Color get mutedGray => _palette.mutedGray;
  static Color get lightCream => _palette.lightCream;
  static Color get burgundy => _palette.burgundy;
  static Color get burgundy08 => _palette.burgundy08;
  static Color get burgundy60 => _palette.burgundy60;
  static Color get maroon => _palette.maroon;
  static Color get crimson => _palette.crimson;
  static Color get peach => _palette.peach;
  static Color get success => _palette.success;
  static Color get warning => _palette.warning;
  static Color get error => _palette.error;
  static Color get scrim => _palette.scrim;
  static List<Color> get avatarTints => _palette.avatarTints;
  static Color get heroGlow => _palette.heroGlow;

  static Color get page => _palette.page;
  static Color get accentFill => _palette.accentFill;
  static Color get accentPressed => _palette.accentPressed;
  static Color get onAccent => _palette.onAccent;
  static Color get inverseSurface => _palette.inverseSurface;
  static Color get onInverse => _palette.onInverse;
  static Color get inverseAccent => _palette.inverseAccent;
  static Color get tileWashFrom => _palette.tileWashFrom;
  static Color get tileWashTo => _palette.tileWashTo;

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

  static TextStyle get hero => TextStyle(
    fontSize: 40,
    height: 1.1,
    letterSpacing: -1.0,
    fontWeight: FontWeight.w600,
    color: KColors.charcoal,
  );

  static TextStyle get screenTitleL => TextStyle(
    fontSize: 32,
    height: 1.1,
    letterSpacing: -0.8,
    fontWeight: FontWeight.w600,
    color: KColors.charcoal,
  );

  static TextStyle get screenTitle => TextStyle(
    fontSize: 28,
    height: 1.1,
    letterSpacing: -0.6,
    fontWeight: FontWeight.w600,
    color: KColors.charcoal,
  );

  static TextStyle get pointTitle => TextStyle(
    fontSize: 26,
    height: 1.15,
    letterSpacing: -0.5,
    fontWeight: FontWeight.w600,
    color: KColors.charcoal,
  );

  static TextStyle get inviteTitle => TextStyle(
    fontSize: 24,
    height: 1.2,
    letterSpacing: -0.5,
    fontWeight: FontWeight.w600,
    color: KColors.charcoal,
  );

  static TextStyle get sectionTitle => TextStyle(
    fontSize: 20,
    height: 1.25,
    letterSpacing: -0.3,
    fontWeight: FontWeight.w600,
    color: KColors.charcoal,
  );

  static TextStyle get appBarTitle => TextStyle(
    fontSize: 17,
    letterSpacing: -0.2,
    fontWeight: FontWeight.w600,
    color: KColors.charcoal,
  );

  static TextStyle get bodyL => TextStyle(
    fontSize: 18,
    height: 1.38,
    fontWeight: FontWeight.w400,
    color: KColors.charcoal,
  );

  static TextStyle get body => TextStyle(
    fontSize: 16,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: KColors.charcoal,
  );

  static TextStyle get bodyS => TextStyle(
    fontSize: 15,
    height: 1.45,
    fontWeight: FontWeight.w400,
    color: KColors.charcoal,
  );

  static TextStyle get small => TextStyle(
    fontSize: 14,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: KColors.charcoal,
  );

  static TextStyle get caption => TextStyle(
    fontSize: 13,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: KColors.charcoal,
  );

  static TextStyle get micro => TextStyle(
    fontSize: 12,
    height: 1.4,
    fontWeight: FontWeight.w400,
    color: KColors.charcoal,
  );

  /// Invite code.
  static TextStyle get code => TextStyle(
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
  final scheme = ColorScheme.light(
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
    scaffoldBackgroundColor: KColors.page,
    canvasColor: KColors.cream,
    dividerColor: KColors.lightCream,
    // No ripples: the pressed state is an opacity dip, nothing else.
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    hoverColor: KColors.charcoal04,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: KColors.burgundy,
      selectionColor: KColors.burgundy08,
      selectionHandleColor: KColors.burgundy,
    ),
    textTheme: TextTheme(
      bodyLarge: KText.body,
      bodyMedium: KText.body,
      bodySmall: KText.caption,
      titleMedium: KText.appBarTitle,
      titleLarge: KText.sectionTitle,
    ),
    iconTheme: IconThemeData(color: KColors.charcoal, size: 20),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
      },
    ),
  );
}
