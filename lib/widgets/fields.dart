import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';

/// A labelled text field: label above, hint or error below, a burgundy
/// focus ring around the box.
class KField extends StatefulWidget {
  const KField({
    super.key,
    this.label,
    this.controller,
    this.placeholder,
    this.hint,
    this.error,
    this.maxLines = 1,
    this.minLines,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.sentences,
    this.inputFormatters,
    this.textStyle,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.autofocus = false,
    this.textInputAction,
    this.suffix,
  });

  final String? label;
  final TextEditingController? controller;
  final String? placeholder;
  final String? hint;
  final String? error;
  final int maxLines;
  final int? minLines;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final TextStyle? textStyle;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool autofocus;
  final TextInputAction? textInputAction;
  final Widget? suffix;

  @override
  State<KField> createState() => _KFieldState();
}

class _KFieldState extends State<KField> {
  late final FocusNode _focus = FocusNode()..addListener(_onFocusChange);
  bool _focused = false;

  void _onFocusChange() => setState(() => _focused = _focus.hasFocus);

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocusChange)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = (widget.error ?? '').isNotEmpty;
    final borderColor = hasError
        ? KColors.error
        : _focused
        ? KColors.charcoal55
        : KColors.lightCream;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label != null) ...[
          Text(widget.label!, style: KText.small),
          const SizedBox(height: KSpace.xs),
        ],
        AnimatedContainer(
          duration: KMotion.fast,
          curve: KMotion.curve,
          padding: const EdgeInsets.symmetric(
            horizontal: KSpace.sm,
            vertical: KSpace.xs,
          ),
          decoration: BoxDecoration(
            color: KColors.cream,
            border: Border.all(color: borderColor),
            borderRadius: BorderRadius.circular(KRadius.control),
            boxShadow: _focused && !hasError
                ? [
                    BoxShadow(color: KColors.burgundy60, spreadRadius: 2),
                  ]
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: TextField(
                  focusNode: _focus,
                  controller: widget.controller,
                  enabled: widget.enabled,
                  autofocus: widget.autofocus,
                  maxLines: widget.maxLines,
                  minLines: widget.minLines,
                  keyboardType: widget.keyboardType,
                  textCapitalization: widget.textCapitalization,
                  inputFormatters: widget.inputFormatters,
                  textInputAction: widget.textInputAction,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  cursorColor: KColors.burgundy,
                  style: (widget.textStyle ?? KText.body).copyWith(
                    color: widget.enabled
                        ? KColors.charcoal
                        : KColors.mutedGray,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    hintText: widget.placeholder,
                    hintStyle: (widget.textStyle ?? KText.body).copyWith(
                      color: KColors.mutedGray,
                    ),
                  ),
                ),
              ),
              if (widget.suffix != null) widget.suffix!,
            ],
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Text(
            widget.error!,
            style: KText.caption.copyWith(color: KColors.error),
          ),
        ] else if ((widget.hint ?? '').isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            widget.hint!,
            style: KText.caption.copyWith(color: KColors.mutedGray),
          ),
        ],
      ],
    );
  }
}

/// The pill-shaped field in the board and comment composers.
class ComposerField extends StatefulWidget {
  const ComposerField({
    super.key,
    required this.controller,
    required this.placeholder,
    this.focusNode,
    this.onSubmitted,
    this.onChanged,
  });

  final TextEditingController controller;
  final String placeholder;

  /// Supply one when the screen needs to move focus itself — swapping
  /// the system keyboard for an emoji panel, say. Owned by the caller.
  final FocusNode? focusNode;

  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;

  @override
  State<ComposerField> createState() => _ComposerFieldState();
}

class _ComposerFieldState extends State<ComposerField> {
  late final FocusNode _owned = FocusNode();
  late final FocusNode _focus = (widget.focusNode ?? _owned)
    ..addListener(_onFocusChange);
  bool _focused = false;

  void _onFocusChange() => setState(() => _focused = _focus.hasFocus);

  @override
  void dispose() {
    // Only the listener comes off a node somebody else owns; disposing
    // it here would pull it out from under them.
    _focus.removeListener(_onFocusChange);
    _owned.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: KMotion.fast,
      curve: KMotion.curve,
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(
        horizontal: KSpace.m,
        vertical: KSpace.xs,
      ),
      decoration: BoxDecoration(
        color: KColors.cream,
        border: Border.all(
          color: _focused ? KColors.charcoal55 : KColors.lightCream,
        ),
        borderRadius: BorderRadius.circular(KRadius.pill),
        boxShadow: _focused
            ? [BoxShadow(color: KColors.burgundy60, spreadRadius: 2)]
            : null,
      ),
      child: Center(
        heightFactor: 1,
        child: TextField(
          focusNode: _focus,
          controller: widget.controller,
          maxLines: 4,
          minLines: 1,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.send,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          cursorColor: KColors.burgundy,
          style: KText.body,
          decoration: InputDecoration(
            isDense: true,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: EdgeInsets.zero,
            hintText: widget.placeholder,
            hintStyle: KText.body.copyWith(color: KColors.mutedGray),
          ),
        ),
      ),
    );
  }
}
