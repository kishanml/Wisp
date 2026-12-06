import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/emoji_catalog.dart';
import '../services/emoji_support.dart';
import 'pressable.dart';

/// The emoji panel, the way a messaging app does it: a row of groups
/// along the top and a grid you scroll.
///
/// It sits inside the screen rather than over it, so the thing being
/// typed into stays visible — picking three emoji in a row should not
/// mean opening and closing anything.
class EmojiKeyboard extends StatefulWidget {
  const EmojiKeyboard({super.key, required this.onPick, this.height = 268});

  /// Called for every tap. The panel stays open: people pick more than
  /// one, and closing after each would make that tedious.
  final ValueChanged<String> onPick;

  final double height;

  @override
  State<EmojiKeyboard> createState() => _EmojiKeyboardState();
}

class _EmojiKeyboardState extends State<EmojiKeyboard> {
  int _group = 0;

  /// What this phone can draw. The phone is asked when the app starts,
  /// so by the time anyone opens the panel the answer is already here
  /// and it draws correctly the first time. If it is somehow not yet,
  /// the full catalogue shows and the unusable ones drop out when the
  /// answer arrives.
  late List<EmojiGroup> _groups = EmojiSupport.cached ?? kEmojiGroups;

  @override
  void initState() {
    super.initState();
    if (EmojiSupport.cached != null) return;
    EmojiSupport.groups().then((drawable) {
      if (!mounted) return;
      setState(() {
        _groups = drawable;
        if (_group >= _groups.length) _group = 0;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final group = _groups[_group];

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: KColors.cream,
        border: Border(top: BorderSide(color: KColors.lightCream)),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: KSpace.s),
              itemCount: _groups.length,
              itemBuilder: (context, i) => _GroupTab(
                // The group's first emoji is its own best label, and it
                // needs no translating.
                emoji: _groups[i].emoji.first,
                label: _groups[i].name,
                selected: i == _group,
                onTap: () => setState(() => _group = i),
              ),
            ),
          ),
          Expanded(
            child: GridView.builder(
              // Keyed by group so switching groups starts at the top
              // rather than keeping the previous group's scroll.
              key: ValueKey(_group),
              padding: const EdgeInsets.fromLTRB(
                KSpace.s,
                0,
                KSpace.s,
                KSpace.s,
              ),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 46,
                mainAxisSpacing: 2,
                crossAxisSpacing: 2,
              ),
              itemCount: group.emoji.length,
              itemBuilder: (context, i) {
                final emoji = group.emoji[i];
                return Pressable(
                  onTap: () => widget.onPick(emoji),
                  child: Center(
                    child: Text(
                      emoji,
                      style: const TextStyle(fontSize: 26, height: 1),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupTab extends StatelessWidget {
  const _GroupTab({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: KMotion.fast,
          curve: KMotion.curve,
          width: 44,
          margin: const EdgeInsets.symmetric(vertical: KSpace.xs),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? KColors.burgundy08 : Colors.transparent,
            borderRadius: BorderRadius.circular(KRadius.tile),
          ),
          child: Text(emoji, style: const TextStyle(fontSize: 20, height: 1)),
        ),
      ),
    );
  }
}
