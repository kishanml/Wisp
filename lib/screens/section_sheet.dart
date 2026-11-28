import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/failures.dart';
import '../core/theme.dart';
import '../data/templates.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/buttons.dart';
import '../widgets/controls.dart';
import '../widgets/emoji_grid.dart';
import '../widgets/fields.dart';
import '../widgets/sheet.dart';

/// What the sheet did, so the board can show the right toast and pick a
/// new section when one disappears.
typedef SectionSheetResult = ({String? toast, bool deleted, String? sectionId});

Future<SectionSheetResult?> showSectionSheet(
  BuildContext context, {
  required String groupId,
  Section? section,
}) {
  return showKSheet<SectionSheetResult>(
    context: context,
    builder: (_) => _SectionSheet(groupId: groupId, section: section),
  );
}

class _SectionSheet extends StatefulWidget {
  const _SectionSheet({required this.groupId, this.section});

  final String groupId;
  final Section? section;

  @override
  State<_SectionSheet> createState() => _SectionSheetState();
}

class _SectionSheetState extends State<_SectionSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.section?.name ?? '',
  );
  late String _emoji = widget.section?.emoji ?? kSectionEmoji.first;
  late SortMode _sortMode = widget.section?.sortMode ?? SortMode.manual;

  bool get _isEdit => widget.section != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final state = context.read<AppState>();
    if (_isEdit) {
      final ok = await guard(
        context,
        () => state.updateSection(
          widget.section!.id,
          name: _name.text,
          emoji: _emoji,
          sortMode: _sortMode,
        ),
      );
      if (!mounted || !ok) return;
      Navigator.of(context).pop((
        toast: null,
        deleted: false,
        sectionId: widget.section!.id,
      ));
    } else {
      Section? section;
      final ok = await guard(context, () async {
        section = await state.addSection(
          groupId: widget.groupId,
          name: _name.text,
          emoji: _emoji,
          sortMode: _sortMode,
        );
      });
      if (!mounted || !ok || section == null) return;
      Navigator.of(
        context,
      ).pop((toast: null, deleted: false, sectionId: section!.id));
    }
  }

  Future<void> _move({required bool left}) async {
    final state = context.read<AppState>();
    await guard(context, () => state.moveSection(widget.section!.id, left: left));
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _delete() async {
    final name = widget.section!.name;
    final state = context.read<AppState>();
    final ok = await guard(
      context,
      () => state.deleteSection(widget.section!.id),
    );
    if (!mounted || !ok) return;
    Navigator.of(
      context,
    ).pop((toast: 'Deleted $name', deleted: true, sectionId: null));
  }

  @override
  Widget build(BuildContext context) {
    final canSave = _name.text.trim().isNotEmpty;

    return KSheet(
      title: _isEdit ? 'Edit section' : 'New section',
      footer: PrimaryButton(
        label: _isEdit ? 'Save section' : 'Add section',
        onPressed: canSave ? _save : null,
      ),
      children: [
        KField(
          label: 'Section name',
          controller: _name,
          placeholder: 'e.g. Movies to watch',
          autofocus: !_isEdit,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: KSpace.l),
        Text('Emoji', style: KText.small),
        const SizedBox(height: KSpace.xs),
        EmojiGrid(
          options: kSectionEmoji,
          selected: _emoji,
          onSelected: (emoji) => setState(() => _emoji = emoji),
          radius: KRadius.tile,
          maxTileSize: 44,
        ),
        const SizedBox(height: KSpace.l),
        Text('Order points by', style: KText.small),
        const SizedBox(height: KSpace.xs),
        KSegmented<SortMode>(
          options: const [
            (SortMode.manual, 'Manual order'),
            (SortMode.time, 'Date and time'),
          ],
          value: _sortMode,
          onChanged: (mode) => setState(() => _sortMode = mode),
        ),
        const SizedBox(height: 6),
        Text(
          _sortMode.hint,
          style: KText.caption.copyWith(color: KColors.mutedGray),
        ),
        if (_isEdit) ...[
          const SizedBox(height: KSpace.m),
          // A Row here overflows once the labels grow — a larger text
          // scale, a narrower phone, a longer translation. Wrapping
          // lets Delete drop to its own line instead of being clipped.
          Wrap(
            spacing: KSpace.xs,
            runSpacing: KSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SubtleButton(
                label: 'Move left',
                onPressed: () => _move(left: true),
              ),
              SubtleButton(
                label: 'Move right',
                onPressed: () => _move(left: false),
              ),
              GhostButton(
                label: 'Delete section',
                small: true,
                onPressed: _delete,
              ),
            ],
          ),
        ],
      ],
    );
  }
}
