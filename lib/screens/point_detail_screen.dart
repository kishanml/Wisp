import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/failures.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/emoji_keyboard.dart';
import 'assignee_sheet.dart';
import '../widgets/reactions.dart';
import '../widgets/controls.dart';
import '../widgets/fields.dart';
import '../widgets/pressable.dart';
import '../widgets/surfaces.dart';
import '../widgets/toast.dart';
import 'point_form_sheet.dart';

class PointDetailScreen extends StatefulWidget {
  const PointDetailScreen({super.key, required this.pointId});

  final String pointId;

  @override
  State<PointDetailScreen> createState() => _PointDetailScreenState();
}

class _PointDetailScreenState extends State<PointDetailScreen> {
  final _composer = TextEditingController();
  final _composerFocus = FocusNode();
  bool _emojiOpen = false;

  /// Held so `dispose` can reach the store: looking an ancestor up once
  /// the element is deactivated is not safe.
  late final AppState _state;

  @override
  void initState() {
    super.initState();
    _state = context.read<AppState>();
    final point = _state.pointById(widget.pointId);
    if (point != null) _state.watchPoint(point.groupId, point.id);
  }

  @override
  void dispose() {
    _state.unwatchPoint(widget.pointId);
    _composer.dispose();
    _composerFocus.dispose();
    super.dispose();
  }

  /// Swaps the system keyboard for the emoji panel and back.
  ///
  /// Both cannot share the bottom of the screen, so opening one closes
  /// the other — the same trade every messaging app makes.
  void _toggleEmoji() {
    setState(() => _emojiOpen = !_emojiOpen);
    if (_emojiOpen) {
      _composerFocus.unfocus();
    } else {
      _composerFocus.requestFocus();
    }
  }

  /// Puts an emoji where the cursor is, rather than always at the end:
  /// people go back and add one mid-sentence.
  void _insertEmoji(String emoji) {
    final value = _composer.value;
    final selection = value.selection;
    final start = selection.isValid ? selection.start : value.text.length;
    final end = selection.isValid ? selection.end : value.text.length;

    setState(() {
      _composer.value = TextEditingValue(
        text: value.text.replaceRange(start, end, emoji),
        selection: TextSelection.collapsed(offset: start + emoji.length),
      );
    });
  }

  Future<void> _assign(Point point) async {
    final state = context.read<AppState>();
    final picked = await showAssigneeSheet(
      context,
      groupId: point.groupId,
      current: point.assignedTo,
    );
    if (picked == null || !mounted) return;
    // The sheet answers with an empty string for "nobody", which is a
    // real choice; null only ever means it was dismissed.
    await guard(
      context,
      () => state.assignPoint(point.id, picked.isEmpty ? null : picked),
    );
  }

  Future<void> _comment() async {
    final text = _composer.text.trim();
    if (text.isEmpty) return;
    _composer.clear();
    setState(() {});
    final state = context.read<AppState>();
    final ok = await guard(
      context,
      () => state.addComment(widget.pointId, text),
    );
    if (!ok && mounted) {
      _composer.text = text;
      setState(() {});
    }
  }

  Future<void> _edit(Section section) async {
    final point = context.read<AppState>().pointById(widget.pointId);
    if (point == null) return;
    final toast = await showPointSheet(
      context,
      section: section,
      point: point,
    );
    if (toast != null && mounted) showToast(context, toast);
  }

  Future<void> _delete(Point point) async {
    final navigator = Navigator.of(context);
    final state = context.read<AppState>();
    final ok = await guard(context, () => state.deletePoint(point.id));
    if (!mounted || !ok) return;
    navigator.pop();
    showToast(navigator.context, 'Deleted “${point.title}”');
  }

  Future<void> _openLink(String link) async {
    final uri = linkUri(link);
    if (uri == null) return;
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      showToast(context, "That link wouldn't open");
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final point = state.pointById(widget.pointId);
    if (point == null) return const Scaffold();

    final section = state.sectionById(point.sectionId);
    final comments = state.commentsOf(point.id);
    final author = state.user(point.createdBy);
    final local = point.localDateTime;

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
              titleWidget: section == null
                  ? null
                  : Text(
                      section.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KText.bodyS.copyWith(color: KColors.mutedGray),
                    ),
              actions: [
                AppBarIconButton(
                  icon: LucideIcons.pencil,
                  tooltip: 'Edit point',
                  onPressed: section == null ? null : () => _edit(section),
                ),
                AppBarIconButton(
                  icon: LucideIcons.trash2,
                  tooltip: 'Delete point',
                  onPressed: () => _delete(point),
                ),
              ],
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
                  Text(point.title, style: KText.pointTitle),
                  const SizedBox(height: KSpace.xs),
                  _DoneRow(
                    point: point,
                    doneByLabel: point.doneBy == null
                        ? ''
                        : point.doneBy == state.myUid
                        ? 'you'
                        : state.user(point.doneBy!).name,
                    onToggle: () => state.setDone(point.id, !point.done),
                  ),
                  const SizedBox(height: KSpace.sm),
                  ReactionBar(
                    reactions: point.reactionsByEmoji,
                    myUid: state.myUid,
                    onReact: (emoji) => guard(
                      context,
                      () => state.reactToPoint(point.id, emoji),
                    ),
                  ),
                  if (point.hasNote) ...[
                    const SizedBox(height: KSpace.m),
                    Text(
                      point.note!,
                      style: KText.body.copyWith(color: KColors.charcoal82),
                    ),
                  ],
                  const SizedBox(height: KSpace.l),
                  _InfoCard(
                    rows: [
                      _InfoRow(
                        icon: point.isAssigned
                            ? LucideIcons.userCheck
                            : LucideIcons.userPlus,
                        onTap: () => _assign(point),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                point.isAssigned
                                    ? (point.assignedTo == state.myUid
                                          ? 'Yours to do'
                                          : '${state.user(point.assignedTo!).name} '
                                                'is doing this')
                                    : 'Nobody is doing this',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: KText.bodyS.copyWith(
                                  color: point.isAssigned
                                      ? KColors.charcoal
                                      : KColors.mutedGray,
                                ),
                              ),
                            ),
                            if (point.isAssigned)
                              Avatar(
                                user: state.user(point.assignedTo!),
                                size: 22,
                              ),
                          ],
                        ),
                      ),
                      if (local != null)
                        _InfoRow(
                          icon: LucideIcons.calendar,
                          child: Text(
                            dateTimeLabel(local, allDay: point.allDay),
                            style: KText.tabular(KText.bodyS),
                          ),
                        ),
                      if (point.hasLink)
                        _InfoRow(
                          icon: linkIcon(point.link!),
                          onTap: () => _openLink(point.link!),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  linkDomain(point.link!),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: KText.bodyS.copyWith(
                                    color: KColors.burgundy,
                                  ),
                                ),
                              ),
                              Icon(
                                LucideIcons.externalLink,
                                size: 16,
                                color: KColors.mutedGray,
                              ),
                            ],
                          ),
                        ),
                      _InfoRow(
                        leading: Avatar(user: author, size: 22),
                        child: Text(
                          'Added by ${point.createdBy == state.myUid
                              ? 'you'
                              : author.name} · '
                          '${relativeTime(point.createdAt)}',
                          style: KText.bodyS,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: KSpace.l),
                  Row(
                    children: [
                      Text('Comments', style: KText.appBarTitle),
                      const SizedBox(width: KSpace.xs),
                      Text(
                        '${comments.length}',
                        style: KText.tabular(
                          KText.small,
                        ).copyWith(color: KColors.mutedGray),
                      ),
                    ],
                  ),
                  const SizedBox(height: KSpace.sm),
                  if (comments.isEmpty)
                    Text(
                      'No comments yet. Ask a question or add a detail.',
                      style: KText.small.copyWith(color: KColors.mutedGray),
                    )
                  else
                    for (final comment in comments) ...[
                      _CommentRow(
                        comment: comment,
                        author: state.user(comment.authorId),
                        authorLabel: state.displayName(comment.authorId),
                      ),
                      const SizedBox(height: KSpace.m),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          KBottomBar(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                AppBarIconButton(
                  icon: _emojiOpen ? LucideIcons.keyboard : LucideIcons.smile,
                  tooltip: _emojiOpen ? 'Keyboard' : 'Emoji',
                  onPressed: _toggleEmoji,
                ),
                Expanded(
                  child: ComposerField(
                    controller: _composer,
                    focusNode: _composerFocus,
                    placeholder: 'Add a comment…',
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _comment(),
                  ),
                ),
                const SizedBox(width: KSpace.xs),
                BrandIconButton(
                  icon: LucideIcons.arrowUp,
                  tooltip: 'Post comment',
                  onPressed: _composer.text.trim().isEmpty ? null : _comment,
                ),
              ],
            ),
          ),
          if (_emojiOpen) EmojiKeyboard(onPick: _insertEmoji),
        ],
      ),
    );
  }
}

class _DoneRow extends StatelessWidget {
  const _DoneRow({
    required this.point,
    required this.doneByLabel,
    required this.onToggle,
  });

  final Point point;
  final String doneByLabel;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final label = point.done
        ? 'Done · ticked by $doneByLabel'
        : 'Mark as done';

    return Row(
      children: [
        KCheckbox(value: point.done, onChanged: (_) => onToggle()),
        Expanded(
          child: Pressable(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: KSpace.sm),
              child: Text(
                label,
                style: KText.body.copyWith(
                  color: point.done ? KColors.mutedGray : KColors.charcoal,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return KCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const KDivider(),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.child,
    this.icon,
    this.leading,
    this.onTap,
  });

  final Widget child;
  final IconData? icon;
  final Widget? leading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: KSpace.sm),
      child: Row(
        children: [
          leading ??
              Icon(icon ?? LucideIcons.info, size: 18, color: KColors.charcoal),
          const SizedBox(width: KSpace.sm),
          Expanded(child: child),
        ],
      ),
    );
    return onTap == null ? row : Pressable(onTap: onTap, child: row);
  }
}

class _CommentRow extends StatelessWidget {
  const _CommentRow({
    required this.comment,
    required this.author,
    required this.authorLabel,
  });

  final Comment comment;
  final AppUser author;
  final String authorLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Avatar(user: author, size: 32),
        const SizedBox(width: KSpace.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: authorLabel,
                      style: KText.caption.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextSpan(
                      text: ' · ${relativeTime(comment.createdAt)}',
                      style: KText.caption.copyWith(
                        color: KColors.mutedGray,
                      ),
                    ),
                  ],
                ),
              ),
              Text(comment.text, style: KText.bodyS),
            ],
          ),
        ),
      ],
    );
  }
}
