import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../core/failures.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/chips.dart';
import '../widgets/fields.dart';
import '../widgets/point_tile.dart';
import '../widgets/pressable.dart';
import '../widgets/surfaces.dart';
import '../widgets/toast.dart';
import 'group_settings_screen.dart';
import 'invite_screen.dart';
import 'point_detail_screen.dart';
import 'point_form_sheet.dart';
import 'section_sheet.dart';
import 'members_sheet.dart';
import 'share_screen.dart';

class BoardScreen extends StatefulWidget {
  const BoardScreen({super.key, required this.groupId});

  final String groupId;

  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  final _composer = TextEditingController();
  String? _sectionId;
  final _doneExpanded = <String>{};

  /// The point currently fading out of the open list on its way to Done.
  String? _fading;

  /// Held so `dispose` can reach the store: looking an ancestor up once
  /// the element is deactivated is not safe.
  late final AppState _state;

  @override
  void initState() {
    super.initState();
    _state = context.read<AppState>();
    // Remotely this opens the sections, points and share listeners for
    // this group; locally it does nothing.
    _state.watchGroup(widget.groupId);
  }

  @override
  void dispose() {
    _state.unwatchGroup(widget.groupId);
    _composer.dispose();
    super.dispose();
  }

  Section? _selected(List<Section> sections) {
    if (sections.isEmpty) return null;
    for (final section in sections) {
      if (section.id == _sectionId) return section;
    }
    return sections.first;
  }

  // ------------------------------------------------------------- behaviour

  Future<void> _tick(Point point, Section section) async {
    final state = context.read<AppState>();
    setState(() => _fading = point.id);
    await Future<void>.delayed(KMotion.fast);
    if (!mounted) return;

    setState(() => _fading = null);
    final ok = await guard(context, () => state.setDone(point.id, true));
    if (!mounted || !ok) return;

    showToast(
      context,
      'Moved to Done',
      onUndo: () => guard(context, () => state.setDone(point.id, false)),
    );
  }

  Future<void> _untick(Point point, Section section) async {
    final state = context.read<AppState>();
    final ok = await guard(context, () => state.setDone(point.id, false));
    if (!mounted || !ok) return;
    showToast(context, 'Moved back to ${section.name}');
  }

  Future<void> _quickAdd(Section section) async {
    final title = _composer.text.trim();
    if (title.isEmpty) return;
    _composer.clear();
    setState(() {});
    final state = context.read<AppState>();
    final ok = await guard(
      context,
      () => state.addPoint(section: section, title: title),
    );
    // Put the text back so a failed add is not also a lost one.
    if (!ok && mounted) {
      _composer.text = title;
      setState(() {});
    }
  }

  Future<void> _addWithDetails(Section section) async {
    final typed = _composer.text;
    _composer.clear();
    setState(() {});
    final toast = await showPointSheet(
      context,
      section: section,
      initialTitle: typed,
    );
    if (toast != null && mounted) showToast(context, toast);
  }

  Future<void> _editSection(Section section) async {
    final result = await showSectionSheet(
      context,
      groupId: widget.groupId,
      section: section,
    );
    if (result == null || !mounted) return;
    setState(() => _sectionId = result.deleted ? null : result.sectionId);
    if (result.toast != null) showToast(context, result.toast!);
  }

  Future<void> _addSection() async {
    final result = await showSectionSheet(context, groupId: widget.groupId);
    if (result == null || !mounted) return;
    setState(() => _sectionId = result.sectionId);
  }

  void _openPoint(Point point) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PointDetailScreen(pointId: point.id),
      ),
    );
  }

  // ----------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final group = state.groupById(widget.groupId);
    if (group == null) return const Scaffold();

    final sections = state.sectionsOf(group.id);
    final section = _selected(sections);
    final members = group.memberIds.map(state.user).toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            KAppBar(
              leading: AppBarIconButton(
                icon: LucideIcons.arrowLeft,
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              // The title is the way in to who else is here. It is the
              // question people ask mid-conversation, and the name is
              // where they already look for the answer.
              titleWidget: Pressable(
                onTap: () => showMembersSheet(context, group.id),
                child: Semantics(
                  button: true,
                  label: '${group.name}, see who is in this group',
                  child: Row(
                    children: [
                      EmojiTile(
                        emoji: group.emoji,
                        fallback: group.name,
                        size: 32,
                        radius: KRadius.tile,
                      ),
                      const SizedBox(width: KSpace.s),
                      Flexible(
                        child: Text(
                          group.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KText.appBarTitle,
                        ),
                      ),
                      const SizedBox(width: KSpace.xs),
                      Icon(
                        LucideIcons.chevronDown,
                        size: 16,
                        color: KColors.mutedGray,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                AppBarIconButton(
                  icon: LucideIcons.share2,
                  tooltip: 'Share this list',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ShareScreen(groupId: group.id),
                    ),
                  ),
                ),
                AppBarIconButton(
                  icon: LucideIcons.userPlus,
                  tooltip: 'Invite people',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => InviteScreen(
                        groupId: group.id,
                        openBoardOnClose: false,
                      ),
                    ),
                  ),
                ),
                AppBarIconButton(
                  icon: LucideIcons.settings,
                  tooltip: 'Group settings',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => GroupSettingsScreen(groupId: group.id),
                    ),
                  ),
                ),
              ],
            ),
            _MemberPool(
              members: members,
              label: joinedLabel(group.memberCount, group.maxPeople),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      InviteScreen(groupId: group.id, openBoardOnClose: false),
                ),
              ),
            ),
            if (sections.isNotEmpty) ...[
              _SectionChips(
                sections: sections,
                selectedId: section?.id,
                countFor: state.openCount,
                onSelect: (id) => setState(() => _sectionId = id),
                onAdd: _addSection,
              ),
              const KDivider(),
            ],
            Expanded(
              child: section == null
                  ? _NoSections(onAdd: _addSection)
                  : _SectionBody(
                      state: state,
                      section: section,
                      fadingId: _fading,
                      doneExpanded: _doneExpanded.contains(section.id),
                      onToggleDone: () => setState(() {
                        _doneExpanded.contains(section.id)
                            ? _doneExpanded.remove(section.id)
                            : _doneExpanded.add(section.id);
                      }),
                      onTick: (point) => _tick(point, section),
                      onUntick: (point) => _untick(point, section),
                      onOpen: _openPoint,
                      onEditSection: () => _editSection(section),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: section == null
          ? null
          : KBottomBar(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  OutlineIconButton(
                    icon: LucideIcons.slidersHorizontal,
                    tooltip: 'Add with details',
                    onPressed: () => _addWithDetails(section),
                  ),
                  const SizedBox(width: KSpace.xs),
                  Expanded(
                    child: ComposerField(
                      controller: _composer,
                      placeholder: 'Add to ${section.name}…',
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _quickAdd(section),
                    ),
                  ),
                  const SizedBox(width: KSpace.xs),
                  BrandIconButton(
                    icon: LucideIcons.arrowUp,
                    tooltip: 'Add point',
                    onPressed: _composer.text.trim().isEmpty
                        ? null
                        : () => _quickAdd(section),
                  ),
                ],
              ),
            ),
    );
  }
}

class _MemberPool extends StatelessWidget {
  const _MemberPool({
    required this.members,
    required this.label,
    required this.onTap,
  });

  final List<AppUser> members;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          KSpace.gutter,
          KSpace.xs,
          KSpace.gutter,
          KSpace.sm,
        ),
        child: Row(
          children: [
            AvatarStack(users: members, size: 30, max: 6),
            const SizedBox(width: KSpace.sm),
            Text(
              label,
              style: KText.tabular(
                KText.small,
              ).copyWith(color: KColors.mutedGray),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionChips extends StatelessWidget {
  const _SectionChips({
    required this.sections,
    required this.selectedId,
    required this.countFor,
    required this.onSelect,
    required this.onAdd,
  });

  final List<Section> sections;
  final String? selectedId;
  final int Function(String sectionId) countFor;
  final ValueChanged<String> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: KSpace.gutter),
        children: [
          for (final section in sections) ...[
            SectionChip(
              label: section.name,
              count: countFor(section.id),
              selected: section.id == selectedId,
              onTap: () => onSelect(section.id),
            ),
            const SizedBox(width: 6),
          ],
          AddSectionChip(onTap: onAdd),
        ],
      ),
    );
  }
}

class _NoSections extends StatelessWidget {
  const _NoSections({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(KSpace.gutter),
      child: EmptyState(
        title: 'Add your first section',
        message:
            'Sections hold points, like Movies to watch or Itinerary.',
        actionLabel: 'Add section',
        onAction: onAdd,
      ),
    ),
  );
}

/// The header, the open list and the Done block for one section.
class _SectionBody extends StatelessWidget {
  const _SectionBody({
    required this.state,
    required this.section,
    required this.fadingId,
    required this.doneExpanded,
    required this.onToggleDone,
    required this.onTick,
    required this.onUntick,
    required this.onOpen,
    required this.onEditSection,
  });

  final AppState state;
  final Section section;
  final String? fadingId;
  final bool doneExpanded;
  final VoidCallback onToggleDone;
  final ValueChanged<Point> onTick;
  final ValueChanged<Point> onUntick;
  final ValueChanged<Point> onOpen;
  final VoidCallback onEditSection;

  Widget _tile(Point point, {Widget? trailing}) {
    return AnimatedOpacity(
      key: ValueKey(point.id),
      opacity: point.id == fadingId ? 0 : 1,
      duration: KMotion.fast,
      curve: KMotion.curve,
      child: PointTile(
        point: point,
        author: state.user(point.createdBy),
        authorLabel: state.displayName(point.createdBy),
        commentCount: state.commentCount(point.id),
        assignee: point.isAssigned ? state.user(point.assignedTo!) : null,
        assigneeLabel: point.isAssigned
            ? state.displayName(point.assignedTo!)
            : null,
        onToggle: () => onTick(point),
        onOpen: () => onOpen(point),
        trailing: trailing,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final open = state.openPoints(section);
    final done = state.donePoints(section.id);

    final doneBlock = _DoneBlock(
      state: state,
      points: done,
      expanded: doneExpanded,
      onToggle: onToggleDone,
      onUntick: onUntick,
      onOpen: onOpen,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(section: section, onEdit: onEditSection),
        Expanded(
          child: open.isEmpty
              ? ListView(
                  padding: const EdgeInsets.fromLTRB(
                    KSpace.gutter,
                    0,
                    KSpace.gutter,
                    KSpace.l,
                  ),
                  children: [
                    EmptyState(
                      message: section.sortMode == SortMode.time
                          ? 'Nothing planned yet. Add a point with a date '
                                'and it slots into place.'
                          : 'Nothing here yet. Add the first point below.',
                    ),
                    doneBlock,
                  ],
                )
              : section.sortMode == SortMode.time
              ? _TimeList(points: open, tileBuilder: _tile, footer: doneBlock)
              : _ManualList(
                  section: section,
                  points: open,
                  tileBuilder: _tile,
                  footer: doneBlock,
                ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.section, required this.onEdit});

  final Section section;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        KSpace.gutter,
        KSpace.gutter,
        KSpace.xs,
        KSpace.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  section.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KText.sectionTitle,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(
                      section.sortMode == SortMode.time
                          ? LucideIcons.clock
                          : LucideIcons.gripVertical,
                      size: 14,
                      color: KColors.mutedGray,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        section.sortMode.modeLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KText.caption.copyWith(
                          color: KColors.mutedGray,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          AppBarIconButton(
            icon: LucideIcons.ellipsis,
            tooltip: 'Edit section',
            onPressed: onEdit,
          ),
        ],
      ),
    );
  }
}

/// Points grouped under day headers, undated ones last.
class _TimeList extends StatelessWidget {
  const _TimeList({
    required this.points,
    required this.tileBuilder,
    required this.footer,
  });

  final List<Point> points;
  final Widget Function(Point point, {Widget? trailing}) tileBuilder;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    String? currentHeader;

    for (final point in points) {
      final local = point.localDateTime;
      final header = local == null ? 'No date' : dayHeader(local);
      if (header != currentHeader) {
        currentHeader = header;
        children.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(2, KSpace.sm, 0, KSpace.xs),
            child: Text(
              header,
              style: KText.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: KColors.mutedGray,
              ),
            ),
          ),
        );
      }
      children
        ..add(
          tileBuilder(
            point,
            trailing: local == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(right: KSpace.s),
                    child: Text(
                      tileTimeLabel(local, allDay: point.allDay),
                      style: KText.tabular(KText.caption),
                    ),
                  ),
          ),
        )
        ..add(const SizedBox(height: KSpace.xs));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        KSpace.gutter,
        0,
        KSpace.gutter,
        KSpace.l,
      ),
      children: [...children, footer],
    );
  }
}

/// Points in the order members dragged them into.
class _ManualList extends StatelessWidget {
  const _ManualList({
    required this.section,
    required this.points,
    required this.tileBuilder,
    required this.footer,
  });

  final Section section;
  final List<Point> points;
  final Widget Function(Point point, {Widget? trailing}) tileBuilder;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(
        KSpace.gutter,
        KSpace.xs,
        KSpace.gutter,
        KSpace.l,
      ),
      itemCount: points.length,
      footer: footer,
      buildDefaultDragHandles: false,
      proxyDecorator: (child, index, animation) =>
          Opacity(opacity: 0.4, child: child),
      onReorderItem: (oldIndex, newIndex) => context
          .read<AppState>()
          .reorderPoint(section, oldIndex, newIndex),
      itemBuilder: (context, index) {
        final point = points[index];
        return Padding(
          key: ValueKey('row_${point.id}'),
          padding: const EdgeInsets.only(bottom: KSpace.xs),
          child: tileBuilder(
            point,
            trailing: ReorderableDragStartListener(
              index: index,
              child: const DragGrip(),
            ),
          ),
        );
      },
    );
  }
}

class _DoneBlock extends StatelessWidget {
  const _DoneBlock({
    required this.state,
    required this.points,
    required this.expanded,
    required this.onToggle,
    required this.onUntick,
    required this.onOpen,
  });

  final AppState state;
  final List<Point> points;
  final bool expanded;
  final VoidCallback onToggle;
  final ValueChanged<Point> onUntick;
  final ValueChanged<Point> onOpen;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: KSpace.xs),
        const KDivider(),
        Pressable(
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: KSpace.sm),
            child: Row(
              children: [
                Icon(
                  expanded
                      ? LucideIcons.chevronDown
                      : LucideIcons.chevronRight,
                  size: 18,
                  color: KColors.charcoal,
                ),
                const SizedBox(width: KSpace.xs),
                Expanded(child: Text('Done', style: KText.body)),
                Text(
                  '${points.length}',
                  style: KText.tabular(
                    KText.small,
                  ).copyWith(color: KColors.mutedGray),
                ),
              ],
            ),
          ),
        ),
        if (expanded)
          for (final point in points)
            DonePointTile(
              point: point,
              doneByLabel: state.displayName(point.doneBy ?? point.createdBy),
              onToggle: () => onUntick(point),
              onOpen: () => onOpen(point),
            ),
      ],
    );
  }
}
