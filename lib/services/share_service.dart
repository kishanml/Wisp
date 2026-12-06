import '../core/app_links.dart';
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

  /// The plain-text version, for "Share as text" and "Copy text".
  ///
  /// Everything the picture has, so it can stand in for it: every
  /// section, every point, and each point's date, note and link. The
  /// note and link were left out before, and they are usually the
  /// reason an itinerary gets shared — the time to be there, the map.
  static String asText(ShareSnapshot snapshot) {
    final buffer = StringBuffer()..writeln(_titled(snapshot.groupEmoji, snapshot.groupName));

    for (final section in snapshot.sections) {
      buffer
        ..writeln()
        ..writeln(_titled(section.emoji, section.name));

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
        final who = point.addedBy == null ? '' : ' (${point.addedBy})';
        buffer.writeln('  $mark ${point.title}$when$who');

        final note = (point.note ?? '').trim();
        if (note.isNotEmpty) {
          for (final line in note.split('\n')) {
            if (line.trim().isNotEmpty) buffer.writeln('      ${line.trim()}');
          }
        }
        final link = (point.link ?? '').trim();
        if (link.isNotEmpty) buffer.writeln('      $link');
      }
    }

    buffer
      ..writeln()
      ..writeln('— shared from Wisp')
      ..write(getTheAppLine);
    return buffer.toString();
  }

  /// "🗓️ Itinerary", or just "Itinerary" when there is no emoji — no
  /// stray leading space.
  static String _titled(String emoji, String name) =>
      emoji.trim().isEmpty ? name : '${emoji.trim()} $name';

  // ------------------------------------------------------------- pictures

  /// How much list one picture holds, in logical pixels.
  ///
  /// A board longer than this becomes several pictures rather than one
  /// very long one. A single giant image is no use: chat apps shrink it
  /// to fit, until the text is too small to read, and past a few
  /// thousand pixels some phones cannot draw it at all.
  static const pageBudget = 1700.0;

  /// The rough height of one point in the picture. An estimate — the
  /// real height is measured before capture — so it only decides where
  /// the page breaks fall.
  static double estimateHeight(SnapshotPoint point) {
    var height = 50.0; // card, padding, one line of title, gap
    height += (point.title.length ~/ 34) * 20.0; // wrapped title lines
    final note = (point.note ?? '').trim();
    if (note.isNotEmpty) {
      final lines = note
          .split('\n')
          .fold<int>(0, (n, line) => n + 1 + line.length ~/ 44);
      height += 4 + lines * 17.0;
    }
    if (point.addedBy != null || (point.link ?? '').trim().isNotEmpty) {
      height += 19;
    }
    return height;
  }

  static double _sectionChrome(SnapshotSection section) {
    var height = 44.0; // the section's name
    if (section.sortMode == SortMode.time) {
      // Dated sections draw a heading per day.
      final days = section.points
          .map((p) => p.localDateTime)
          .map((d) => d == null ? null : DateTime(d.year, d.month, d.day))
          .toSet();
      height += days.length * 30.0;
    }
    if (section.points.isEmpty) height += 40;
    return height;
  }

  /// Splits the sections into pictures, in order, without dropping a
  /// single point.
  ///
  /// Whole sections stay together where they fit. A section too long
  /// for one picture is split between points, and carries its name onto
  /// the next picture so it still reads as one list.
  static List<List<SnapshotSection>> paginate(
    List<SnapshotSection> sections, {
    double budget = pageBudget,
  }) {
    final pages = <List<SnapshotSection>>[];
    var page = <SnapshotSection>[];
    var used = 0.0;

    void turn() {
      if (page.isNotEmpty) pages.add(page);
      page = [];
      used = 0;
    }

    for (final section in sections) {
      final whole = _sectionChrome(section) +
          section.points.fold(0.0, (h, p) => h + estimateHeight(p));

      if (used + whole <= budget) {
        page.add(section);
        used += whole;
        continue;
      }
      if (whole <= budget) {
        turn();
        page.add(section);
        used = whole;
        continue;
      }

      // Too long for any one picture: break it between points.
      if (used > budget * 0.6) turn();
      var chunk = <SnapshotPoint>[];
      var chunkHeight = _sectionChrome(section);
      for (final point in section.points) {
        final h = estimateHeight(point);
        if (chunk.isNotEmpty && used + chunkHeight + h > budget) {
          page.add(_part(section, chunk));
          turn();
          chunk = [];
          chunkHeight = _sectionChrome(section);
        }
        chunk.add(point);
        chunkHeight += h;
      }
      if (chunk.isNotEmpty) {
        page.add(_part(section, chunk));
        used += chunkHeight;
      }
    }
    turn();
    return pages.isEmpty ? [<SnapshotSection>[]] : pages;
  }

  static SnapshotSection _part(SnapshotSection of, List<SnapshotPoint> points) =>
      SnapshotSection(
        name: of.name,
        emoji: of.emoji,
        sortMode: of.sortMode,
        points: points,
      );
}
