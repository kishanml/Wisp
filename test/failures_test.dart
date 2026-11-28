import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wisp/core/failures.dart';

/// A write that fails silently is the worst kind — the screen sits
/// there and nobody knows whether it worked. These check that the
/// message a person sees names the actual problem.
void main() {
  group('reading an error', () {
    test('a refused write says to check you are signed in', () {
      expect(
        readableFailure(Exception('[cloud_firestore/permission-denied] ...')),
        contains('signed in'),
      );
      expect(
        readableFailure(Exception('PERMISSION_DENIED: Missing permissions')),
        contains('signed in'),
      );
    });

    test('being offline says so, rather than blaming permissions', () {
      for (final text in ['unavailable', 'network error', 'failed-precondition']) {
        expect(readableFailure(Exception(text)), contains('connection'));
      }
    });

    test('a missing document says it is gone', () {
      expect(
        readableFailure(Exception('[cloud_firestore/not-found]')),
        contains("isn't there"),
      );
    });

    test('a lost session says to sign in again', () {
      expect(
        readableFailure(Exception('unauthenticated')),
        contains('signed out'),
      );
    });

    test('anything else gets a plain fallback, never a stack trace', () {
      final message = readableFailure(Exception('RangeError: index 7'));

      expect(message, "That didn't work. Please try again.");
      expect(message, isNot(contains('Exception')));
      expect(message, isNot(contains('RangeError')));
    });

    test('a caller can supply its own wording', () {
      expect(
        readableFailure(Exception('boom'), fallback: 'No group for you.'),
        'No group for you.',
      );
      // A recognised failure still wins: it is more specific.
      expect(
        readableFailure(Exception('unavailable'), fallback: 'No group'),
        contains('connection'),
      );
    });
  });

  group('guard', () {
    testWidgets('returns true and shows nothing when the write works', (
      tester,
    ) async {
      late bool result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () async {
                  result = await guard(context, () async {});
                },
                child: const Text('go'),
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();

      expect(result, isTrue);
      expect(find.textContaining("didn't work"), findsNothing);
    });

    testWidgets('returns false and says why when the write throws', (
      tester,
    ) async {
      late bool result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () async {
                  result = await guard(
                    context,
                    () async => throw Exception('permission-denied'),
                  );
                },
                child: const Text('go'),
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();

      expect(result, isFalse);
      expect(find.textContaining('signed in'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('an exception never escapes to crash the screen', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () => guard(
                  context,
                  () async => throw StateError('unexpected'),
                ),
                child: const Text('go'),
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('go'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
    });
  });
}
