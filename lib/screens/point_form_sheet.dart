import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../core/failures.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/buttons.dart';
import '../widgets/fields.dart';
import '../widgets/pressable.dart';
import '../widgets/sheet.dart';

/// The add / edit sheet. Returns a toast message when there is one.
Future<String?> showPointSheet(
  BuildContext context, {
  required Section section,
  Point? point,
  String initialTitle = '',
}) {
  return showKSheet<String>(
    context: context,
    builder: (_) => _PointSheet(
      section: section,
      point: point,
      initialTitle: initialTitle,
    ),
  );
}

class _PointSheet extends StatefulWidget {
  const _PointSheet({
    required this.section,
    this.point,
    this.initialTitle = '',
  });

  final Section section;
  final Point? point;
  final String initialTitle;

  @override
  State<_PointSheet> createState() => _PointSheetState();
}

class _PointSheetState extends State<_PointSheet> {
  late final TextEditingController _title = TextEditingController(
    text: widget.point?.title ?? widget.initialTitle,
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.point?.note ?? '',
  );
  late final TextEditingController _link = TextEditingController(
    text: widget.point?.link ?? '',
  );

  late DateTime? _date = widget.point?.localDateTime;
  late TimeOfDay? _time = (_date == null || widget.point!.allDay)
      ? null
      : TimeOfDay.fromDateTime(_date!);

  bool get _isEdit => widget.point != null;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    _link.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null) return;
    setState(() => _date = picked);
    // The first date anybody sets is the first moment a reminder could
    // matter, so that is when to ask. On launch there would be nothing
    // to say yes to.
    if (mounted) await context.read<AppState>().ensureRemindersAllowed();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked == null) return;
    setState(() {
      _time = picked;
      _date ??= DateTime.now();
    });
  }

  /// A date with no time is an all-day point; no date at all means the
  /// point sits under "No date".
  (DateTime?, bool) _resolveMoment() {
    if (_date == null) return (null, false);
    final time = _time;
    if (time == null) {
      return (DateTime(_date!.year, _date!.month, _date!.day), true);
    }
    return (
      DateTime(_date!.year, _date!.month, _date!.day, time.hour, time.minute),
      false,
    );
  }

  Future<void> _submit() async {
    final state = context.read<AppState>();
    final (moment, allDay) = _resolveMoment();

    if (_isEdit) {
      final ok = await guard(
        context,
        () => state.updatePoint(
          widget.point!.id,
          title: _title.text,
          note: _note.text,
          link: _link.text,
          localDateTime: moment,
          allDay: allDay,
        ),
      );
      if (!mounted || !ok) return;
      Navigator.of(context).pop('Point updated');
    } else {
      final ok = await guard(
        context,
        () => state.addPoint(
          section: widget.section,
          title: _title.text,
          note: _note.text,
          link: _link.text,
          localDateTime: moment,
          allDay: allDay,
        ),
      );
      if (!mounted || !ok) return;
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit = _title.text.trim().isNotEmpty;
    final isTimeSection = widget.section.sortMode == SortMode.time;

    return KSheet(
      title: _isEdit ? 'Edit point' : 'New point',
      footer: PrimaryButton(
        label: _isEdit ? 'Save changes' : 'Add point',
        onPressed: canSubmit ? _submit : null,
      ),
      children: [
        KField(
          label: 'Title',
          controller: _title,
          placeholder: 'What should go on the list?',
          autofocus: !_isEdit,
          // The keyboard's Enter key says "Next" and lands in the Note.
          // Without this it said "Done" and just shut the keyboard, so
          // moving on meant reaching up and tapping the next box.
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: KSpace.m),
        KField(
          label: 'Note',
          controller: _note,
          placeholder: 'Optional details',
          minLines: 2,
          maxLines: 4,
        ),
        const SizedBox(height: KSpace.m),
        KField(
          label: 'Link',
          controller: _link,
          placeholder: 'Maps, YouTube, Spotify or Instagram',
          hint: 'Optional',
          keyboardType: TextInputType.url,
          textCapitalization: TextCapitalization.none,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: KSpace.m),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 13,
              child: _PickerField(
                label: 'Date',
                icon: LucideIcons.calendar,
                value: _date == null ? null : dayHeader(_date!),
                placeholder: 'Pick a date',
                onTap: _pickDate,
                onClear: _date == null
                    ? null
                    : () => setState(() {
                        _date = null;
                        _time = null;
                      }),
              ),
            ),
            const SizedBox(width: KSpace.s),
            Expanded(
              flex: 10,
              child: _PickerField(
                label: 'Time',
                icon: LucideIcons.clock,
                value: _time == null
                    ? null
                    : timeLabel(
                        DateTime(2000, 1, 1, _time!.hour, _time!.minute),
                      ),
                placeholder: 'All day',
                onTap: _pickTime,
                onClear: _time == null
                    ? null
                    : () => setState(() => _time = null),
              ),
            ),
          ],
        ),
        const SizedBox(height: KSpace.s),
        Text(
          isTimeSection
              ? 'This section sorts by time. Points without a date go to '
                    'the bottom.'
              : "Dates show in each member's local time.",
          style: KText.caption.copyWith(color: KColors.mutedGray),
        ),
      ],
    );
  }
}

/// A field-shaped button that opens one of the platform pickers.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.icon,
    required this.value,
    required this.placeholder,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final IconData icon;
  final String? value;
  final String placeholder;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: KText.small),
        const SizedBox(height: KSpace.xs),
        Pressable(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(
              horizontal: KSpace.sm,
              vertical: KSpace.xs,
            ),
            decoration: BoxDecoration(
              color: KColors.cream,
              border: Border.all(color: KColors.lightCream),
              borderRadius: BorderRadius.circular(KRadius.control),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value ?? placeholder,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KText.body.copyWith(
                      color: hasValue ? KColors.charcoal : KColors.mutedGray,
                    ),
                  ),
                ),
                if (onClear != null)
                  Pressable(
                    onTap: onClear,
                    child: Padding(
                      padding: EdgeInsets.only(left: 4),
                      child: Icon(
                        LucideIcons.x,
                        size: 16,
                        color: KColors.mutedGray,
                      ),
                    ),
                  )
                else
                  Icon(icon, size: 18, color: KColors.mutedGray),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
