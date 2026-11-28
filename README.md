# Wisp

One private group for your trip, your partner or your party. Everyone adds,
ticks off and comments.

A Flutter app built from the prototype in `../_prototype/design` — the
design spec (`design.md`) and the seventeen 2× screen captures in
`design/screens` — plus the view-link add-on.

> The prototype calls the product **Kinlist**. It was renamed to **Wisp**
> throughout: package, bundle identifiers, copy, the logo tile and the
> `wisp.web.app` domain.

```bash
flutter run
```

```bash
flutter test
```

## What is here

All seventeen screens from the design spec, the behaviour table in its
section 4, and the read-only view-link feature.

```
lib/
  main.dart            app entry, system chrome, web URL strategy
  app.dart             MaterialApp, routes, the signed-in/out gate
  core/
    theme.dart         every colour, type style, radius and duration
    gradients.dart     brand, wash and the hero background
    format.dart        day headers, 12-hour times, relative times, link icons
    ids.dart           document ids, invite codes, view-link tokens
    url_strategy*.dart clean paths on the web, nothing elsewhere
  models/              AppUser, Group, Section, Point, Comment, Activity, Share
  services/
    share_service.dart snapshot building, and the plain-text version
  data/
    seed.dart          the sample data from section 5, plus a demo view link
    templates.dart     Couple / Trip / Party / Custom, and the emoji sets
  state/
    app_state.dart     the store and every action
  widgets/             the shared widgets, plus the view-link branding
  screens/             one file per screen
  data/
    firestore_repository.dart  every Firestore read and write
  services/
    auth_service.dart          Google sign-in, bridged into Firebase
test/
  app_state_test.dart          the behaviour table
  share_test.dart              snapshots, scope, names, on/off, rotate
  firestore_repository_test.dart  the data layer, on an in-memory Firestore
  widget_test.dart             the main paths through the UI
  share_widget_test.dart       the share screen and the public page
  rules/rules_test.py          the security rules, on the emulator
docs/firestore-model.md  the data model and why it is shaped that way
firestore.rules          the security rules
firebase.json            Hosting rewrite, and emulator ports
```

## Tests

```bash
flutter test
```

101 Dart tests: the behaviour table, the share and snapshot logic, the
data layer against `fake_cloud_firestore`, and the main paths through
the UI.

The security rules are tested separately, against the emulator:

```bash
firebase emulators:start --only firestore,auth --project wishp-app
```

```bash
python3 -I test/rules/rules_test.py
```

To run the app itself against the emulator rather than the live project:

```bash
flutter run -d chrome --dart-define=USE_EMULATOR=true
```

### Theme first

`lib/core/theme.dart` holds the tokens. Nothing falls back to a Material
default: `splashFactory` is `NoSplash`, cards carry a 1px `#EADBCF` border
and no shadow, and the only press feedback anywhere is a dip to 80%
opacity over 150ms on `Cubic(0.2, 0, 0, 1)` (`widgets/pressable.dart`).
Font weights are 400 and 600 only.

### Where the data lives

`AppState` is a `ChangeNotifier` the screens read through `provider`. It
runs in one of two modes, decided by whether it is given a repository:

| | sample data | Firestore |
|---|---|---|
| built as | `AppState()` | `AppState(auth: …, repository: …)` |
| data from | `data/seed.dart` | snapshot listeners |
| writes go to | the lists in memory | `FirestoreRepository` |
| used by | every widget test, offline UI work | the real app |

The screens are the same either way: `AppState` keeps synchronous
getters, and in remote mode the listeners fill the lists behind them.
A board opens its own `sections`, `points` and share listeners when it
appears and drops them when it leaves, so nothing streams for a group
you are not looking at.

`lib/data/firestore_repository.dart` is the only file that imports
`cloud_firestore`. The model it reads and writes is documented in
[docs/firestore-model.md](docs/firestore-model.md) and enforced by
[firestore.rules](firestore.rules).

### Signing in

`services/auth_service.dart` bridges Google sign-in into Firebase Auth.
Android and iOS run the native flow and exchange the ID token; the web
cannot draw that button from application code, so it uses Firebase's own
popup, falling back to a redirect where popups are blocked.

`AppState.signIn()` is the sample-data shortcut — it signs you in as
Roshan, the `Me` of the fixtures, and is what the tests use.

## View links

**Share → View link** on a board opens `screens/share_screen.dart`.

- Share the whole board or exactly one section.
- Choose whether the copy carries "added by" names.
- **Comments are never in the copy**, whatever the settings say.
- `shares/{token}` holds a snapshot, so the public page is one read.
  Editing the board does not change what viewers see until **Update
  copy** — the share screen says when the copy was last refreshed, and so
  does the page.
- The link can be switched off, or replaced with **New link**, which
  stops the old address resolving.
- Tokens are 20 characters from `Random.secure()`, the shape and length
  of a Firestore auto-ID.
- A group has at most one link; making another replaces it.

`/view/{token}` opens `screens/public_view_screen.dart` with no account
and no sign-in — it is the one route that skips the auth gate. An unknown
token and a switched-off link say exactly the same thing, so a stranger
learns nothing from the difference.

**Made for screenshots.** The header (logo, "Wisp", a VIEW ONLY badge)
and the footer ("Made with Wisp · wisp.web.app" and a Get the app button)
sit outside the scroll view, so they are in every screenshot however far
down the page someone has scrolled. A ~6% wordmark watermark sits behind
the list, so even a cropped screenshot carries the brand.

**Share as image** renders `widgets/share_image_card.dart` off-screen
with the `screenshot` package and hands the PNG to the system share
sheet — same branding, no storage needed. **Share as text** always signs
off `— shared from Wisp · wisp.web.app`.

To see it without a backend, the seed ships one demo link:

```
/view/DemoWispViewLink2026
```

## Deep links and hosting

`wisp.web.app/join/{CODE}` and `wisp.web.app/view/{token}` are wired
through `onGenerateRoute`. `main.dart` turns on the path URL strategy, so
the web build uses clean paths rather than `#` fragments, and
`firebase.json` rewrites every path to `index.html` so a view link
opened cold reaches the app.

Still needed before links work outside a debug build:

- an `assetlinks.json` served from the host, for Android's `autoVerify`
- an associated-domains entitlement and an `apple-app-site-association`
  file, for iOS

Until then, the **Join with code** sheet on the home screen reaches the
join screen. Try `KB7Q2M` — the Book club fixture.

To preview the web build locally, any static server works as long as it
falls back to `index.html` for unknown paths — otherwise `/view/…`
404s before the app ever loads.

## Deviations from the specs

- **Icons.** The design spec names the `lucide_icons` package, which is
  pinned to Dart 2 and will not resolve on the current SDK. This uses the
  maintained `lucide_icons_flutter`. Lucide has since dropped its brand
  glyphs, so a YouTube link shows `circle-play` and an Instagram link
  shows `camera`; Maps, Spotify and plain links are as specified.
- **The VIEW ONLY badge** uses the Lucide eye rather than the 👁 emoji in
  the share spec's sketch: the design spec is explicit that app chrome
  never uses emoji, and only user content does.
- **Day headers on the view page** read "Sat 19 Dec", the design spec's
  format, rather than the share spec sketch's "Day 1 / Day 2".
- **Two snapshot fields beyond the share spec.** `SnapshotSection.sortMode`
  and `SnapshotPoint.allDay` — without them the page cannot tell a timed
  point from an all-day one, or lay a time section out under day headers.
- **Routing** stays on `onGenerateRoute` rather than `go_router`. It
  already does path routing, including the two link routes, so adding a
  router package would be churn without a gain.
- **Per-link previews.** The Open Graph tags in `web/index.html` are
  static; WhatsApp and the rest read the HTML without running the app, so
  a per-link title and image would need a Hosting rewrite that renders
  `/view/*` server side.
- **The drop indicator.** While dragging in a manual section the source
  tile drops to 40% opacity as specified, but the 2px burgundy drop line
  is not drawn — `ReorderableListView` opens a gap at the drop position
  instead and does not expose that index.
- **Open/Done segmented control.** The design spec offers this as an
  optional variant of the collapsible Done row. Only the collapsible row
  is built.

## Platforms

Android and iOS are the targets. Web is also enabled, and is where view
links live — `flutter build web`, then deploy `build/web` with
`firebase.json`.
