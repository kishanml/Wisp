import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/theme.dart';
import 'pressable.dart';

/// 18 × 18, always centred in a 44 × 44 tap area.
class KCheckbox extends StatelessWidget {
  const KCheckbox({
    super.key,
    required this.value,
    this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: value,
      label: semanticLabel,
      child: Pressable(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: AnimatedContainer(
              duration: KMotion.fast,
              curve: KMotion.curve,
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: value ? KColors.burgundy : KColors.cream,
                borderRadius: BorderRadius.circular(KRadius.checkbox),
                border: Border.all(
                  color: value ? KColors.burgundy : KColors.charcoal55,
                ),
              ),
              child: value
                  ? const Icon(
                      LucideIcons.check,
                      size: 12,
                      color: KColors.offWhite,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// 36 × 20 track with a 16px thumb.
class KSwitch extends StatelessWidget {
  const KSwitch({super.key, required this.value, this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      child: Pressable(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: AnimatedContainer(
              duration: KMotion.normal,
              curve: KMotion.curve,
              width: 36,
              height: 20,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: value ? KColors.burgundy : KColors.charcoal55,
                borderRadius: BorderRadius.circular(KRadius.pill),
              ),
              child: AnimatedAlign(
                duration: KMotion.normal,
                curve: KMotion.curve,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: const BoxDecoration(
                    color: KColors.offWhite,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round ghost minus / value / plus. Used for "Max people".
class KStepper extends StatelessWidget {
  const KStepper({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepperButton(
          icon: LucideIcons.minus,
          onPressed: value > min ? () => onChanged(value - 1) : null,
          semanticLabel: 'Fewer people',
        ),
        SizedBox(
          width: 48,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: KText.tabular(KText.sectionTitle),
          ),
        ),
        _StepperButton(
          icon: LucideIcons.plus,
          onPressed: value < max ? () => onChanged(value + 1) : null,
          semanticLabel: 'More people',
        ),
      ],
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.4 : 1,
      child: Semantics(
        button: true,
        label: semanticLabel,
        child: Pressable(
          onTap: onPressed,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: KColors.charcoal55),
            ),
            child: Icon(icon, size: 18, color: KColors.charcoal),
          ),
        ),
      ),
    );
  }
}

/// Two or more options on a tinted track. Sort mode, Open / Done.
class KSegmented<T> extends StatelessWidget {
  const KSegmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: KColors.charcoal04,
        border: Border.all(color: KColors.lightCream),
        borderRadius: BorderRadius.circular(KRadius.tile),
      ),
      child: Row(
        children: [
          for (final (optionValue, label) in options)
            Expanded(
              child: Pressable(
                onTap: () => onChanged(optionValue),
                child: AnimatedContainer(
                  duration: KMotion.fast,
                  curve: KMotion.curve,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: optionValue == value
                        ? KColors.cream
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(KRadius.control),
                    border: Border.all(
                      color: optionValue == value
                          ? KColors.lightCream
                          : Colors.transparent,
                    ),
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KText.small.copyWith(
                      color: optionValue == value
                          ? KColors.charcoal
                          : KColors.mutedGray,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
