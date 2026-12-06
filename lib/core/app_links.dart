/// Where people get the app.
///
/// Null for now: there is no store listing yet, and the web build is not
/// deployed. Every invite and every shared list says "get the Wisp app"
/// either way; set this once there is somewhere to send people — a Play
/// listing or a tester link — and it is added to all of them at once.
const String? kAppDownloadUrl = null;

/// The line that sends a reader to the app, with the link when there is
/// one.
String get getTheAppLine => kAppDownloadUrl == null
    ? 'Get the Wisp app to see it and add to it.'
    : 'Get the Wisp app: $kAppDownloadUrl';

/// What gets sent when somebody shares an invite.
///
/// A code and how to use it, not a link: there is no site for a link to
/// open, and joining happens in the app. The steps match the app's own
/// words, so the person reading it can find the button.
String inviteMessage({required String groupName, required String code}) {
  final lines = [
    'Join “$groupName” on Wisp.',
    'Open the Wisp app, tap Join with code, and enter $code',
    if (kAppDownloadUrl != null) "Don't have it yet? $kAppDownloadUrl",
  ];
  return lines.join('\n');
}
