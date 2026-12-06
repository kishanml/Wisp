import 'package:flutter_test/flutter_test.dart';
import 'package:wisp/data/showcase.dart';
import 'package:wisp/state/app_state.dart';

/// The sample data behind the public screenshots.
void main() {
  test('the Goa trip has the four lists, in order', () {
    final data = buildShowcaseData();
    expect(
      data.sections.where((s) => s.groupId == 'g_goa').map((s) => s.name),
      [
        'Itinerary from Pune',
        'Foods to try',
        'Places must visit',
        'Items to buy',
      ],
    );
  });

  test('every list has something in it', () {
    final data = buildShowcaseData();
    for (final section in data.sections) {
      expect(
        data.points.where((p) => p.sectionId == section.id),
        isNotEmpty,
        reason: section.name,
      );
    }
  });

  test('the itinerary is dated, in order, from Pune and back', () {
    final data = buildShowcaseData();
    final trip = data.points
        .where((p) => p.sectionId == 's_itinerary')
        .toList();
    expect(trip.every((p) => p.dateTimeUtc != null), isTrue);
    expect(trip.first.title, 'Leave Pune');
    expect(trip.last.title, 'Drive back to Pune');
  });

  test('the groups list reads exactly as asked', () async {
    final state = AppState(seed: buildShowcaseData());
    await state.signIn();

    final lines = {
      for (final group in state.myGroups)
        group.name: (
          '${group.memberCount}/${group.maxPeople}',
          state
              .latestActivity(group.id)!
              .describe(
                state.displayName(state.latestActivity(group.id)!.actorId),
              ),
        ),
    };

    expect(state.myGroups.map((g) => g.name), [
      'Goa trip',
      'ABC trek 27',
      'Us',
      'Everytime I want',
      'Daily rations',
    ]);
    expect(lines['Goa trip'], ('7/7', 'Neha added “Sunset at Chapora”'));
    expect(lines['ABC trek 27'], ('5/6', 'Anurag added “Ice skating, a must”'));
    expect(lines['Us'], ('2/2', 'You added “Tum Ho” to Songs'));
    expect(lines['Everytime I want'], (
      '1/1',
      'You added “Learn Rust” to 27 wishlist',
    ));
    expect(lines['Daily rations'], ('1/1', 'You added “Eggs” to Weekly'));
  });

  test('nobody else in it starts with K', () {
    final data = buildShowcaseData();
    final others = data.users.where((u) => u.uid != 'r');
    expect(others.map((u) => u.initial), isNot(contains('K')));
  });

  test('signed in as one of its people', () async {
    final state = AppState(seed: buildShowcaseData());
    await state.signIn();
    // Only the initial shows in the pictures: K, and nobody else's.
    expect(state.user(state.myUid).initial, 'K');
  });
}
