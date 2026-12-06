import 'package:flutter_test/flutter_test.dart';
import 'package:wisp/models/models.dart';

/// The one line on each group card that says what just happened.
void main() {
  Activity act({String? subject, String? place, String verb = 'added'}) =>
      Activity(
        id: 'a',
        groupId: 'g',
        actorId: 'u',
        verb: verb,
        subject: subject,
        place: place,
        at: DateTime(2026),
      );

  test('says which list something went into', () {
    expect(
      act(subject: 'Eggs', place: 'Weekly').describe('You'),
      'You added “Eggs” to Weekly',
    );
  });

  test('reads naturally without a list', () {
    expect(act(subject: 'Eggs').describe('You'), 'You added “Eggs”');
    expect(act(subject: 'Eggs', place: '  ').describe('You'),
        'You added “Eggs”');
  });

  test('ticks and comments are unchanged', () {
    expect(act(verb: 'ticked', subject: 'Book the villa').describe('Meera'),
        'Meera ticked “Book the villa”');
  });

  test('an action with no subject is just the action', () {
    expect(act(verb: 'joined').describe('Riya'), 'Riya joined');
  });
}
