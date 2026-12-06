import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wisp/data/emoji_catalog.dart';
import 'package:wisp/services/emoji_support.dart';
import 'package:wisp/widgets/emoji_keyboard.dart';

/// Leaving out the emoji a phone would draw as empty boxes.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const small = [
    EmojiGroup('Faces', ['😀', '🥲', '😮‍💨']),
    EmojiGroup('Objects', ['🪥', '🫖']),
    EmojiGroup('Old', ['📝']),
  ];

  List<String> names(List<EmojiGroup> g) => [for (final x in g) x.name];
  List<String> all(List<EmojiGroup> g) => [for (final x in g) ...x.emoji];

  group('filtering', () {
    test('keeps only what the phone says it can draw', () {
      //            😀    🥲     😮‍💨   🪥     🫖    📝
      final shown = EmojiSupport.filter(small, [
        true,
        false,
        false,
        false,
        true,
        true,
      ]);

      expect(all(shown), ['😀', '🫖', '📝']);
    });

    test('drops a group that is left with nothing', () {
      final shown = EmojiSupport.filter(small, [
        true,
        true,
        true,
        false,
        false,
        true,
      ]);

      expect(names(shown), ['Faces', 'Old']);
    });

    test('hides nothing when it cannot be asked', () {
      expect(EmojiSupport.filter(small, null), small);
    });

    test('hides nothing when the answer is the wrong size', () {
      expect(EmojiSupport.filter(small, [true, false]), small);
    });

    test('"can draw nothing" means the question failed, not the phone', () {
      expect(EmojiSupport.filter(small, List.filled(6, false)), small);
    });

    test('keeps every group\'s emoji in order', () {
      final shown = EmojiSupport.filter(small, List.filled(6, true));
      expect(all(shown), all(small));
    });
  });

  group('asking the phone', () {
    tearDown(() {
      EmojiSupport.forget();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('app.wisp/emoji'),
            null,
          );
    });

    test('with no phone to ask, the whole catalogue is offered', () async {
      EmojiSupport.forget();
      final groups = await EmojiSupport.groups();
      expect(all(groups), all(kEmojiGroups));
    });

    test('sends every emoji, once, and filters by the reply', () async {
      EmojiSupport.forget();
      List<dynamic>? asked;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('app.wisp/emoji'), (
            call,
          ) async {
            asked = call.arguments as List<dynamic>;
            // A phone that cannot draw anything from the Objects group on.
            final objects = kEmojiGroups.firstWhere((g) => g.name == 'Objects');
            return [for (final e in asked!) !objects.emoji.contains(e)];
          });

      final groups = await EmojiSupport.groups();

      expect(asked, all(kEmojiGroups));
      expect(names(groups), isNot(contains('Objects')));
      expect(names(groups), contains('Smileys'));
    });

    test('a failure from the phone leaves everything on offer', () async {
      EmojiSupport.forget();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('app.wisp/emoji'),
            (call) async => throw PlatformException(code: 'boom'),
          );

      expect(all(await EmojiSupport.groups()), all(kEmojiGroups));
    });

    test('is asked only once', () async {
      EmojiSupport.forget();
      var calls = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('app.wisp/emoji'), (
            call,
          ) async {
            calls++;
            return List.filled((call.arguments as List).length, true);
          });

      await EmojiSupport.groups();
      await EmojiSupport.groups();
      expect(calls, 1);
    });
  });

  group('in the panel', () {
    testWidgets('an emoji the phone cannot draw is not on offer', (
      tester,
    ) async {
      EmojiSupport.forget();
      // This phone can draw everything but the face-with-tear.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('app.wisp/emoji'),
            (call) async => [for (final e in call.arguments as List) e != '🥲'],
          );
      addTearDown(() {
        EmojiSupport.forget();
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('app.wisp/emoji'),
              null,
            );
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: EmojiKeyboard(onPick: (_) {})),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('😀'), findsWidgets);
      expect(
        find.text('🥲'),
        findsNothing,
        reason: 'it would have drawn as an empty box',
      );
    });

    testWidgets('with no way to ask, the panel shows the lot', (tester) async {
      EmojiSupport.forget();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: EmojiKeyboard(onPick: (_) {})),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('😀'), findsWidgets);
    });
  });
}
