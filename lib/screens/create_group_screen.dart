import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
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
import '../widgets/pressable.dart';
import '../widgets/surfaces.dart';
import 'invite_screen.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _name = TextEditingController();
  String _emoji = kGroupEmoji.first;
  GroupTemplate _template = GroupTemplate.trip;
  int _maxPeople = 6;
  bool _busy = false;

  /// Once someone picks an emoji themselves, templates stop changing it.
  bool _emojiChosen = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _pickTemplate(GroupTemplate template) {
    setState(() {
      _template = template;
      if (!_emojiChosen) _emoji = template.emoji;
      final fixed = template.fixedMaxPeople;
      if (fixed != null) _maxPeople = fixed;
    });
  }

  Future<void> _create() async {
    setState(() => _busy = true);
    final state = context.read<AppState>();
    Group? group;
    final ok = await guard(context, () async {
      group = await state.createGroup(
        name: _name.text,
        emoji: _emoji,
        template: _template,
        maxPeople: _maxPeople,
      );
    }, fallback: "Couldn't create the group. Please try again.");

    if (!mounted) return;
    if (!ok || group == null) {
      setState(() => _busy = false);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => InviteScreen(groupId: group!.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canCreate = _name.text.trim().isNotEmpty;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            KAppBar(
              leading: AppBarIconButton(
                icon: LucideIcons.x,
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: 'New group',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  KSpace.gutter,
                  KSpace.xs,
                  KSpace.gutter,
                  KSpace.l,
                ),
                children: [
                  KField(
                    label: 'Group name',
                    controller: _name,
                    placeholder: 'e.g. Goa, December',
                    autofocus: true,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: KSpace.l + 4),
                  Text('Emoji', style: KText.small),
                  const SizedBox(height: KSpace.xs),
                  EmojiGrid(
                    options: kGroupEmoji,
                    selected: _emoji,
                    onSelected: (emoji) => setState(() {
                      _emoji = emoji;
                      _emojiChosen = true;
                    }),
                  ),
                  const SizedBox(height: KSpace.l + 4),
                  Text('Template', style: KText.small),
                  const SizedBox(height: KSpace.xs),
                  _TemplateGrid(selected: _template, onSelected: _pickTemplate),
                  const SizedBox(height: KSpace.l + 4),
                  KCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Max people', style: KText.body),
                              Text(
                                _template.fixedMaxPeople != null
                                    ? 'A couple is just the two of you.'
                                    : 'The link stops working once '
                                          '$_maxPeople people have joined.',
                                style: KText.caption.copyWith(
                                  color: KColors.mutedGray,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: KSpace.xs),
                        if (_template.fixedMaxPeople != null)
                          Padding(
                            padding: const EdgeInsets.only(right: KSpace.sm),
                            child: Text(
                              '$_maxPeople',
                              style: KText.tabular(KText.sectionTitle),
                            ),
                          )
                        else
                          KStepper(
                            value: _maxPeople,
                            min: 2,
                            max: 50,
                            onChanged: (value) =>
                                setState(() => _maxPeople = value),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: KBottomBar(
        child: PrimaryButton(
          label: _busy ? 'Creating…' : 'Create group',
          onPressed: (canCreate && !_busy) ? _create : null,
        ),
      ),
    );
  }
}

class _TemplateGrid extends StatelessWidget {
  const _TemplateGrid({required this.selected, required this.onSelected});

  final GroupTemplate selected;
  final ValueChanged<GroupTemplate> onSelected;

  @override
  Widget build(BuildContext context) {
    Widget card(GroupTemplate template) => Expanded(
      child: _TemplateCard(
        template: template,
        selected: template == selected,
        onTap: () => onSelected(template),
      ),
    );

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              card(GroupTemplate.couple),
              const SizedBox(width: KSpace.s),
              card(GroupTemplate.trip),
            ],
          ),
        ),
        const SizedBox(height: KSpace.s),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              card(GroupTemplate.party),
              const SizedBox(width: KSpace.s),
              card(GroupTemplate.custom),
            ],
          ),
        ),
      ],
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.template,
    required this.selected,
    required this.onTap,
  });

  final GroupTemplate template;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: KMotion.fast,
        curve: KMotion.curve,
        constraints: const BoxConstraints(minHeight: 104),
        padding: const EdgeInsets.all(KSpace.sm),
        decoration: BoxDecoration(
          color: selected ? KColors.burgundy08 : KColors.cream,
          borderRadius: BorderRadius.circular(KRadius.card),
          border: Border.all(
            color: selected ? KColors.burgundy : KColors.lightCream,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              template.emoji,
              style: const TextStyle(fontSize: 22, height: 1.2),
            ),
            const SizedBox(height: KSpace.xs),
            Text(
              template.label,
              style: KText.body.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Text(
              template.preview,
              style: KText.caption.copyWith(color: KColors.mutedGray),
            ),
          ],
        ),
      ),
    );
  }
}
