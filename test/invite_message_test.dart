import 'package:flutter_test/flutter_test.dart';
import 'package:wisp/core/app_links.dart';

/// What gets sent when somebody shares an invite.
void main() {
  final message = inviteMessage(groupName: 'Goa, December', code: 'GOA4K2');

  test('names the group and carries the code', () {
    expect(message, contains('Goa, December'));
    expect(message, contains('GOA4K2'));
  });

  test('says how to use it, in the app\'s own words', () {
    // The dashboard's button is called exactly this.
    expect(message, contains('Join with code'));
    expect(message, contains('Wisp app'));
  });

  test('sends nobody to a web page', () {
    expect(message, isNot(contains('wisp.web.app')));
    expect(message, isNot(contains('/join/')));
    // No download link yet, so no link of any kind.
    if (kAppDownloadUrl == null) expect(message, isNot(contains('http')));
  });
}
