import '../core/format.dart';
import '../models/models.dart';

/// Everything that turns a live board into the frozen copy behind a view
/// link, and into the text people paste into a chat.
///
/// Comments are deliberately absent: a view link never carries them.
class ShareService {
  const ShareService._();

  /// The points of a section in the order the board shows them. Done
  /// points keep their place in the list and are marked, rather than
  /// being moved to the bottom, so the copy reads like the board.
  static List<Point> orderedPoints(Section section, List<Point> all) {
    final list = all.where((p) => p.sectionId == section.id).toList();
    if (section.sortMode == SortMode.time) {
      list.sort((a, b) {
        final aAt = a.dateTimeUtc;
        final bAt = b.dateTimeUtc;
        if (aAt == null && bAt == null) return a.order.compareTo(b.order);
        if (aAt == null) return 1;
        if (bAt == null) return -1;
        return aAt.compareTo(bAt);
      });
    } else {
      list.sort((a, b) => a.order.compareTo(b.order));
    }
    return list;
  }

  /// Builds the snapshot stored on the share document.
  static ShareSnapshot buildSnapshot({
    required Group group,
    required List<Section> sections,
    required List<Point> points,
    required bool showNames,
    required String Function(String uid) nameOf,
  }) {
    return ShareSnapshot(
      groupName: group.name,
      groupEmoji: group.emoji,
      sections: [
        for (final section in sections)
          SnapshotSection(
            name: section.name,
            emoji: section.emoji,
            sortMode: section.sortMode,
            points: [
              for (final point in orderedPoints(section, points))
                SnapshotPoint(
                  title: point.title,
                  note: point.note,
                  link: point.link,
                  dateTimeUtc: point.dateTimeUtc,
                  allDay: point.allDay,
                  done: point.done,
                  addedBy: showNames ? nameOf(point.createdBy) : null,
                ),
            ],
          ),
      ],
    );
  }

  /// The plain-text version, for "Share as text". Always signs off with
  /// the product, so a pasted list still says where it came from.
  static String asText(ShareSnapshot snapshot, {String? url}) {
    final buffer = StringBuffer()
      ..writeln('${snapshot.groupEmoji} ${snapshot.groupName}');

    for (final section in snapshot.sections) {
      buffer
        ..writeln()
        ..writeln('${section.emoji} ${section.name}');

      if (section.points.isEmpty) {
        buffer.writeln('  (nothing here yet)');
        continue;
      }

      for (final point in section.points) {
        final mark = point.done ? '✓' : '•';
        final local = point.localDateTime;
        final when = local == null
            ? ''
            : ' — ${dateTimeLabel(local, allDay: point.allDay)}';
        buffer.writeln('  $mark ${point.title}$when');
      }
    }

    if (url != null) {
      buffer
        ..writeln()
        ..writeln(url);
    }
    buffer
      ..writeln()
      ..write('— shared from Wisp · wisp.web.app');
    return buffer.toString();
  }
}
