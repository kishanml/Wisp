import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/emoji_catalog.dart';

/// Which emoji this phone can actually draw.
///
/// An emoji font is part of the operating system and is frozen at the
/// version that shipped it. A phone on an older Android has no glyph for
/// anything added later, and shows an empty box. The panel used to offer
/// all 1031 regardless; now it asks the phone and leaves out the ones
/// that would come up blank.
///
/// Where the phone cannot be asked — the web, iPhone, tests — every emoji
/// is offered, which is what happened before.
class EmojiSupport {
  const EmojiSupport._();

  static const _channel = MethodChannel('app.wisp/emoji');
  static List<EmojiGroup>? _cached;

  /// The answer, once it is known. Null before then.
  static List<EmojiGroup>? get cached => _cached;

  /// The panel's groups, without anything this phone cannot draw.
  static Future<List<EmojiGroup>> groups() async {
    final cached = _cached;
    if (cached != null) return cached;

    final all = [for (final group in kEmojiGroups) ...group.emoji];
    List<bool>? drawable;
    try {
      drawable = (await _channel.invokeListMethod<bool>('canDraw', all));
    } on MissingPluginException {
      drawable = null; // nothing on the other end to ask
    } on PlatformException {
      drawable = null;
    }
    return _cached = filter(kEmojiGroups, drawable);
  }

  /// Applies [drawable], one answer per emoji in catalogue order. A
  /// missing or wrong-sized answer means "unknown", and nothing is
  /// hidden: better a blank box now and then than an empty panel.
  @visibleForTesting
  static List<EmojiGroup> filter(List<EmojiGroup> groups, List<bool>? drawable) {
    final total = groups.fold<int>(0, (n, g) => n + g.emoji.length);
    if (drawable == null || drawable.length != total) return groups;

    // If the phone says it can draw nothing, it is the question that is
    // wrong, not the phone. Show everything.
    if (!drawable.contains(true)) return groups;

    var i = 0;
    final kept = <EmojiGroup>[];
    for (final group in groups) {
      final shown = <String>[
        for (final emoji in group.emoji)
          if (drawable[i++]) emoji,
      ];
      // A group with nothing left would be an empty tab.
      if (shown.isNotEmpty) kept.add(EmojiGroup(group.name, shown));
    }
    return kept;
  }

  @visibleForTesting
  static void forget() => _cached = null;
}
