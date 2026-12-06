import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/ids.dart';
import '../data/firestore_repository.dart';
import '../data/seed.dart';
import '../data/templates.dart';
import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/push_service.dart';
import '../services/reminder_service.dart';
import '../services/share_service.dart';

class JoinResult {
  const JoinResult(this.outcome, this.group);

  final JoinOutcome outcome;
  final Group? group;
}

/// The whole app's data and behaviour.
///
/// Everything lives in memory and is seeded from [buildSeedData]. The
/// method bodies are the Firestore writes described in section 4 of the
/// design spec; moving onto Firebase means replacing the list mutations
/// here with document writes and feeding the lists from snapshots, with
/// no change to the screens.
class AppState extends ChangeNotifier {
  // Private fields cannot be named initializing formals in Dart, so the
  // usual `this._auth` form is not available here.
  AppState({
    AuthService? auth,
    FirestoreRepository? repository,
    ReminderService? reminders,
    PushService? push,
    SeedData? seed,
  })
    // Private fields cannot be named initializing formals in Dart.
    // ignore_for_file: prefer_initializing_formals
    : _auth = auth,
      _repository = repository,
      _reminders = reminders,
      _push = push {
    if (repository == null) {
      // Sample data when there is no Firestore: the usual demo, unless a
      // caller hands over another set — the showcase trip, say.
      seed ??= buildSeedData();
      _users = {for (final u in seed.users) u.uid: u};
      _groups = [...seed.groups];
      _sections = [...seed.sections];
      _points = [...seed.points];
      _comments = [...seed.comments];
      _activities = [...seed.activities];
      _shares = [...seed.shares];
    } else {
      _users = {};
      _groups = [];
      _sections = [];
      _points = [];
      _comments = [];
      _activities = [];
      _shares = [];
      _followAuth();
    }
  }

  // Not `final`: the snapshot handler replaces this wholesale on every
  // change. It was `late final`, so the very first snapshot threw
  // LateInitializationError part-way through the handler — after the
  // groups had been swapped in but before notifyListeners() ran. The
  // list was correct and nothing was ever told to redraw, which is why
  // groups appeared only once some other navigation forced a rebuild.
  /// Null in tests and on the web, where there is nothing to schedule.
  final ReminderService? _reminders;

  /// Null until a Cloud Function exists to send anything.
  final PushService? _push;
  StreamSubscription<String>? _tokenSub;
  StreamSubscription<String>? _expiredSub;

  late Map<String, AppUser> _users;
  late List<Group> _groups;
  late List<Section> _sections;
  late List<Point> _points;
  late List<Comment> _comments;
  late List<Activity> _activities;
  late List<Share> _shares;

  /// Null in tests and in the demo, where [signIn] is used instead.
  final AuthService? _auth;

  /// Null means the store runs on the sample data in memory. When it is
  /// present every read is fed by a Firestore listener and every write
  /// goes through it.
  final FirestoreRepository? _repository;

  bool get isRemote => _repository != null;

  StreamSubscription<AppUser?>? _authSub;
  StreamSubscription<GroupsSnapshot>? _groupsSub;
  StreamSubscription<List<Section>>? _sectionsSub;
  StreamSubscription<List<Point>>? _pointsSub;
  StreamSubscription<List<Comment>>? _commentsSub;
  StreamSubscription<Share?>? _shareSub;

  String? _watchedGroupId;
  String? _watchedPointId;

  AppUser? _currentUser;

  // ---------------------------------------------------------------- session

  AppUser? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;

  String get myUid => _currentUser?.uid ?? '';

  /// Signs in as Roshan, the `Me` of the sample data. Used by the tests
  /// and whenever Firebase is not wired up.
  Future<void> signIn() async {
    _currentUser = _users[kMeUid];
    notifyListeners();
  }

  /// The real thing. On success the sample data is handed over to the
  /// account that just signed in, so the groups seeded as Roshan's become
  /// theirs rather than disappearing. That hand-over goes away once the
  /// data comes from Firestore.
  Future<void> signInWithGoogle() async {
    final auth = _auth;
    if (auth == null) return signIn();

    final user = await auth.signInWithGoogle();
    // Null means a redirect is in flight and will finish on the way
    // back, so there is nothing to do here yet.
    if (user == null) return;

    if (isRemote) {
      // The auth listener owns the session and starts the groups
      // listener. Assigning _currentUser here would make that listener
      // see no change and skip starting it, leaving the dashboard
      // permanently empty.
      return;
    }

    _adoptIdentity(user);
    _currentUser = user;
    notifyListeners();
  }

  Future<void> signOut() async {
    await _reminders?.cancelAll();
    await _push?.stop();
    _tokenSub?.cancel();
    _expiredSub?.cancel();
    _tokenSub = null;
    _expiredSub = null;
    await _auth?.signOut();
    _currentUser = null;
    notifyListeners();
  }

  // --------------------------------------------------- live data, remote

  /// Follows the Firebase session: signing in starts the groups
  /// listener, signing out tears everything down.
  void _followAuth() {
    final auth = _auth;
    if (auth == null) return;

    _currentUser = auth.currentUser;
    if (_currentUser != null) _watchGroups();
    // Picks up a sign-in that finished by redirecting back here.
    unawaited(auth.completeRedirect());

    _authSub = auth.changes.listen((user) {
      final previous = _currentUser?.uid;
      _currentUser = user;

      if (user == null) {
        _stopAll();
      } else if (user.uid != previous || _groupsSub == null) {
        // The `_groupsSub == null` half matters as much as the first:
        // whenever there is a session but nothing is listening, start
        // listening. Comparing uids alone misses the case where the
        // session was already recorded before this fired.
        //
        // The profile is written so a name change has somewhere to be
        // read from later; the screens use the copies on each group.
        unawaited(_repository!.saveProfile(user));
        unawaited(_startPush(user.uid));
        _watchGroups();
      }
      notifyListeners();
    });
  }

  /// Re-attaches the groups listener if there is a session but nothing
  /// is listening. Cheap to call, and does nothing when all is well —
  /// a backstop for any ordering of the auth events that leaves the
  /// dashboard with a dead subscription.
  void ensureSubscribed() {
    if (!isRemote || _currentUser == null || _groupsSub != null) return;
    _watchGroups();
  }

  void _watchGroups() {
    _groupsSub?.cancel();
    _groupsSub = _repository!.watchGroups(myUid).listen(onError: (Object e) {
      // A throw in here used to take the subscription down silently and
      // the screen simply stopped updating. Never again without a word.
      debugPrint('wisp: groups stream failed: $e');
    }, (snapshot) {
      _groups = snapshot.groups;
      _users = {...snapshot.users};
      final me = _currentUser;
      // Only when the session actually knows a name. It used to write
      // this unconditionally, so a launch that came up without a
      // display name replaced the good name stored on the group with
      // the "Someone" placeholder.
      if (me != null && me.hasRealName) _users[me.uid] = me;
      _activities = snapshot.activities;
      notifyListeners();
      if (me != null) unawaited(_repairMyName(snapshot, me));
    });
  }

  /// A board subscribes to its own group's sections and points when it
  /// opens, and drops them when it closes. Nothing listens to a group
  /// you are not looking at.
  void watchGroup(String groupId) {
    if (!isRemote || _watchedGroupId == groupId) return;
    _watchedGroupId = groupId;

    _sectionsSub?.cancel();
    _pointsSub?.cancel();

    _sectionsSub = _repository!.watchSections(groupId).listen((sections) {
      _sections = sections;
      notifyListeners();
    });
    _pointsSub = _repository.watchPoints(groupId).listen((points) {
      _points = points;
      notifyListeners();
      unawaited(_syncReminders(groupId));
    });
    _shareSub?.cancel();
    _shareSub = _repository.watchShare(groupId).listen((share) {
      _shares = share == null ? [] : [share];
      notifyListeners();
    });
  }

  void unwatchGroup(String groupId) {
    if (!isRemote || _watchedGroupId != groupId) return;
    _watchedGroupId = null;
    _sectionsSub?.cancel();
    _pointsSub?.cancel();
    _shareSub?.cancel();
    _sections = [];
    _points = [];
    _shares = [];
  }

  /// Comments are only ever read on a point's own screen.
  void watchPoint(String groupId, String pointId) {
    if (!isRemote || _watchedPointId == pointId) return;
    _watchedPointId = pointId;
    _commentsSub?.cancel();
    _commentsSub = _repository!.watchComments(groupId, pointId).listen((
      comments,
    ) {
      _comments = comments;
      notifyListeners();
    });
  }

  void unwatchPoint(String pointId) {
    if (!isRemote || _watchedPointId != pointId) return;
    _watchedPointId = null;
    _commentsSub?.cancel();
    _comments = [];
  }

  void _stopAll() {
    _groupsSub?.cancel();
    _sectionsSub?.cancel();
    _pointsSub?.cancel();
    _commentsSub?.cancel();
    _shareSub?.cancel();
    _watchedGroupId = null;
    _watchedPointId = null;
    _groups = [];
    _sections = [];
    _points = [];
    _comments = [];
    _activities = [];
    _shares = [];
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _tokenSub?.cancel();
    _expiredSub?.cancel();
    _stopAll();
    super.dispose();
  }

  /// Rewrites every reference to the seeded `me` so it points at [user].
  void _adoptIdentity(AppUser user) {
    if (user.uid == kMeUid || _users.containsKey(user.uid)) return;

    _users
      ..remove(kMeUid)
      ..[user.uid] = user;

    String swap(String uid) => uid == kMeUid ? user.uid : uid;

    _groups = [
      for (final g in _groups)
        Group(
          id: g.id,
          name: g.name,
          emoji: g.emoji,
          ownerId: swap(g.ownerId),
          memberIds: g.memberIds.map(swap).toList(),
          maxPeople: g.maxPeople,
          code: g.code,
          template: g.template,
          inviteActive: g.inviteActive,
          createdAt: g.createdAt,
        ),
    ];

    _points = [
      for (final p in _points)
        Point(
          id: p.id,
          groupId: p.groupId,
          sectionId: p.sectionId,
          title: p.title,
          note: p.note,
          link: p.link,
          dateTimeUtc: p.dateTimeUtc,
          allDay: p.allDay,
          order: p.order,
          createdBy: swap(p.createdBy),
          createdAt: p.createdAt,
          done: p.done,
          doneBy: p.doneBy == null ? null : swap(p.doneBy!),
          doneAt: p.doneAt,
        ),
    ];

    _comments = [
      for (final c in _comments)
        Comment(
          id: c.id,
          pointId: c.pointId,
          authorId: swap(c.authorId),
          text: c.text,
          createdAt: c.createdAt,
        ),
    ];

    _activities = [
      for (final a in _activities)
        Activity(
          id: a.id,
          groupId: a.groupId,
          actorId: swap(a.actorId),
          verb: a.verb,
          subject: a.subject,
          at: a.at,
        ),
    ];

    _shares = [
      for (final s in _shares)
        Share(
          token: s.token,
          groupId: s.groupId,
          sectionIds: s.sectionIds,
          showNames: s.showNames,
          active: s.active,
          createdBy: swap(s.createdBy),
          createdAt: s.createdAt,
          updatedAt: s.updatedAt,
          snapshot: s.snapshot,
        ),
    ];
  }

  // ------------------------------------------------------------------ reads

  AppUser user(String uid) {
    final stored = _users[uid];
    final me = _currentUser;
    if (me != null && uid == me.uid) {
      // Two copies of yourself can disagree: the live session and the
      // one denormalised onto the group when you joined. Whichever
      // knows a name wins, in that order.
      if (me.hasRealName) return me;
      if (stored != null && stored.hasRealName) return stored;
      return me;
    }
    return stored ?? AppUser(uid: uid, name: AppUser.unknownName);
  }

  /// Writes your real name back onto any group still holding the
  /// placeholder, so the people you share with stop seeing "Someone".
  /// Once per group per session, and only when there is something to
  /// fix — the snapshot handler runs on every change.
  Future<void> _repairMyName(GroupsSnapshot snapshot, AppUser me) async {
    final repository = _repository;
    if (!me.hasRealName || repository == null) return;
    for (final group in snapshot.groups) {
      if (!group.hasMember(me.uid)) continue;
      if (_nameRepaired.contains(group.id)) continue;
      final stored = snapshot.users[me.uid];
      if (stored != null && stored.name == me.name) continue;
      _nameRepaired.add(group.id);
      try {
        await repository.repairMembership(groupId: group.id, user: me);
      } catch (_) {
        // Cosmetic. Never let it break the stream.
        _nameRepaired.remove(group.id);
      }
    }
  }

  final Set<String> _nameRepaired = {};

  /// "You" for yourself, the first name for everyone else.
  String displayName(String uid) => uid == myUid ? 'You' : user(uid).name;

  List<Group> get myGroups {
    final mine = _groups.where((g) => g.hasMember(myUid)).toList();
    mine.sort((a, b) {
      final aAt = latestActivity(a.id)?.at ?? a.createdAt;
      final bAt = latestActivity(b.id)?.at ?? b.createdAt;
      return bAt.compareTo(aAt);
    });
    return mine;
  }

  Group? groupById(String id) {
    for (final g in _groups) {
      if (g.id == id) return g;
    }
    return null;
  }

  Group? groupByCode(String code) {
    final wanted = code.trim().toUpperCase();
    for (final g in _groups) {
      if (g.code == wanted) return g;
    }
    return null;
  }

  List<Section> sectionsOf(String groupId) {
    final list = _sections.where((s) => s.groupId == groupId).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    return list;
  }

  Section? sectionById(String id) {
    for (final s in _sections) {
      if (s.id == id) return s;
    }
    return null;
  }

  Point? pointById(String id) {
    for (final p in _points) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Open points in the order the section asks for: by time, or by the
  /// manual order members dragged them into.
  List<Point> openPoints(Section section) {
    final list =
        _points.where((p) => p.sectionId == section.id && !p.done).toList();
    if (section.sortMode == SortMode.time) {
      list.sort((a, b) {
        final aAt = a.dateTimeUtc;
        final bAt = b.dateTimeUtc;
        // Undated points sit at the bottom, in their own order.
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

  List<Point> donePoints(String sectionId) {
    final list =
        _points.where((p) => p.sectionId == sectionId && p.done).toList()
          ..sort((a, b) {
            final aAt = a.doneAt ?? a.createdAt;
            final bAt = b.doneAt ?? b.createdAt;
            return bAt.compareTo(aAt);
          });
    return list;
  }

  /// Every point in the group, open and done, in no particular order.
  List<Point> pointsOfGroup(String groupId) =>
      _points.where((p) => p.groupId == groupId).toList();

  int openCount(String sectionId) =>
      _points.where((p) => p.sectionId == sectionId && !p.done).length;

  int groupOpenCount(String groupId) =>
      _points.where((p) => p.groupId == groupId && !p.done).length;

  List<Comment> commentsOf(String pointId) {
    final list = _comments.where((c) => c.pointId == pointId).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  int commentCount(String pointId) =>
      _comments.where((c) => c.pointId == pointId).length;

  Activity? latestActivity(String groupId) {
    Activity? newest;
    for (final a in _activities) {
      if (a.groupId != groupId) continue;
      if (newest == null || a.at.isAfter(newest.at)) newest = a;
    }
    return newest;
  }

  // ----------------------------------------------------------------- groups

  Future<Group> createGroup({
    required String name,
    required String emoji,
    required GroupTemplate template,
    required int maxPeople,
  }) async {
    final repository = _repository;
    if (repository != null) {
      return repository.createGroup(
        owner: _currentUser!,
        name: name,
        emoji: emoji,
        template: template,
        maxPeople: maxPeople,
      );
    }

    final group = Group(
      id: newId('g'),
      name: name.trim(),
      emoji: emoji,
      ownerId: myUid,
      memberIds: [myUid],
      maxPeople: maxPeople,
      code: _uniqueCode(),
      template: template,
      createdAt: DateTime.now(),
    );
    _groups = [..._groups, group];

    var order = 1.0;
    for (final preset in sectionsForTemplate(template)) {
      _sections = [
        ..._sections,
        Section(
          id: newId('s'),
          groupId: group.id,
          name: preset.name,
          emoji: '',
          sortMode: preset.sortMode,
          order: order++,
        ),
      ];
    }

    _log(group.id, 'made the group');
    notifyListeners();
    return group;
  }

  Future<void> renameGroup(String groupId, String name) async {
    final group = groupById(groupId);
    if (_repository != null && group != null) {
      return _repository.renameGroup(group, name);
    }
    _replaceGroup(groupId, (g) => g.copyWith(name: name));
    notifyListeners();
  }

  Future<void> setGroupEmoji(String groupId, String emoji) async {
    final group = groupById(groupId);
    if (_repository != null && group != null) {
      return _repository.setGroupEmoji(group, emoji);
    }
    _replaceGroup(groupId, (g) => g.copyWith(emoji: emoji));
    notifyListeners();
  }

  Future<void> setMaxPeople(String groupId, int max) async {
    final group = groupById(groupId);
    if (_repository != null && group != null) {
      return _repository.setMaxPeople(group, max);
    }
    _replaceGroup(groupId, (g) => g.copyWith(maxPeople: max));
    notifyListeners();
  }

  Future<void> setInviteActive(String groupId, bool active) async {
    final group = groupById(groupId);
    if (_repository != null && group != null) {
      return _repository.setInviteActive(group, active);
    }
    _replaceGroup(groupId, (g) => g.copyWith(inviteActive: active));
    notifyListeners();
  }

  /// A fresh code. The old one stops working the moment this returns.
  Future<String> rotateInviteCode(String groupId) async {
    final group = groupById(groupId);
    if (_repository != null && group != null) {
      return _repository.rotateInviteCode(group, {
        for (final uid in group.memberIds) uid: user(uid).name,
      });
    }

    final code = _uniqueCode();
    _replaceGroup(groupId, (g) => g.copyWith(code: code, inviteActive: true));
    notifyListeners();
    return code;
  }

  Future<void> removeMember(String groupId, String uid) async {
    final group = groupById(groupId);
    if (_repository != null && group != null) {
      return _repository.removeMember(group, uid);
    }
    _replaceGroup(
      groupId,
      (g) => g.copyWith(memberIds: [...g.memberIds]..remove(uid)),
    );
    notifyListeners();
  }

  Future<void> leaveGroup(String groupId) async {
    await removeMember(groupId, myUid);
  }

  Future<void> deleteGroup(String groupId) async {
    final group = groupById(groupId);
    if (_repository != null && group != null) {
      return _repository.deleteGroup(group);
    }

    _groups = _groups.where((g) => g.id != groupId).toList();
    final sectionIds =
        _sections.where((s) => s.groupId == groupId).map((s) => s.id).toSet();
    final pointIds =
        _points.where((p) => p.groupId == groupId).map((p) => p.id).toSet();
    _sections = _sections.where((s) => !sectionIds.contains(s.id)).toList();
    _points = _points.where((p) => !pointIds.contains(p.id)).toList();
    _comments = _comments.where((c) => !pointIds.contains(c.pointId)).toList();
    _activities = _activities.where((a) => a.groupId != groupId).toList();
    _shares = _shares.where((s) => s.groupId != groupId).toList();
    notifyListeners();
  }

  /// The join checks run together, the way the Firestore transaction in the
  /// build plan does: the invite has to be live, there has to be room, and
  /// a member who is already in just gets taken to the board.
  /// What the join screen shows before you are a member. Remotely that
  /// is the public invite document — the group itself is unreadable to
  /// anyone outside it, which is the whole point of the rules.
  Future<InvitePreview?> loadInvite(String code) async {
    final repository = _repository;
    if (repository != null) return repository.fetchInvite(code);

    final group = groupByCode(code);
    if (group == null) return null;
    return InvitePreview(
      code: group.code,
      groupId: group.id,
      active: group.inviteActive,
      name: group.name,
      emoji: group.emoji,
      template: group.template,
      joined: group.memberCount,
      maxPeople: group.maxPeople,
      ownerName: user(group.ownerId).name,
      memberNames: group.memberIds.map((u) => user(u).name).toList(),
    );
  }

  /// Whether the signed-in user is already in the group behind a code.
  /// Remotely this is answered by the groups already streaming, since a
  /// member can read their own groups.
  bool amMemberOf(String groupId) =>
      groupById(groupId)?.hasMember(myUid) ?? false;

  Future<JoinResult> joinWithCode(String code) async {
    final repository = _repository;
    if (repository != null) {
      final invite = await repository.fetchInvite(code);
      if (invite == null) return const JoinResult(JoinOutcome.notFound, null);

      // The join write no longer reads the group — it cannot, as a
      // non-member — so being in already has to be noticed here. The
      // rules would refuse the write anyway, and refusing it is not an
      // error worth showing somebody who is already where they want
      // to be.
      if (amMemberOf(invite.groupId)) {
        return JoinResult(
          JoinOutcome.alreadyMember,
          groupById(invite.groupId),
        );
      }

      final outcome = await repository.joinGroup(
        code: code,
        user: _currentUser!,
      );
      return JoinResult(outcome, groupById(invite.groupId));
    }

    final group = groupByCode(code);
    if (group == null) return const JoinResult(JoinOutcome.notFound, null);
    if (group.hasMember(myUid)) {
      return JoinResult(JoinOutcome.alreadyMember, group);
    }
    if (!group.inviteActive) return JoinResult(JoinOutcome.inactive, group);
    if (group.isFull) return JoinResult(JoinOutcome.full, group);

    _replaceGroup(
      group.id,
      (g) => g.copyWith(memberIds: [...g.memberIds, myUid]),
    );
    _log(group.id, 'joined');
    notifyListeners();
    return JoinResult(JoinOutcome.joined, groupById(group.id));
  }

  // --------------------------------------------------------------- sections

  Future<Section> addSection({
    required String groupId,
    required String name,
    required String emoji,
    required SortMode sortMode,
  }) async {
    final existing = sectionsOf(groupId);
    final order = existing.isEmpty ? 1.0 : existing.last.order + 1;

    final repository = _repository;
    if (repository != null) {
      return repository.addSection(
        groupId: groupId,
        name: name,
        emoji: emoji,
        sortMode: sortMode,
        order: order,
      );
    }

    final section = Section(
      id: newId('s'),
      groupId: groupId,
      name: name.trim(),
      emoji: emoji,
      sortMode: sortMode,
      order: order,
    );
    _sections = [..._sections, section];
    notifyListeners();
    return section;
  }

  Future<void> updateSection(
    String sectionId, {
    required String name,
    required String emoji,
    required SortMode sortMode,
  }) async {
    final section = sectionById(sectionId);
    if (_repository != null && section != null) {
      return _repository.updateSection(
        section,
        name: name,
        emoji: emoji,
        sortMode: sortMode,
      );
    }

    _sections = _sections
        .map(
          (s) => s.id == sectionId
              ? s.copyWith(name: name.trim(), emoji: emoji, sortMode: sortMode)
              : s,
        )
        .toList();
    notifyListeners();
  }

  /// Swaps a section's order with its neighbour's.
  Future<void> moveSection(String sectionId, {required bool left}) async {
    final section = sectionById(sectionId);
    if (section == null) return;
    final siblings = sectionsOf(section.groupId);
    final index = siblings.indexWhere((s) => s.id == sectionId);
    final target = left ? index - 1 : index + 1;
    if (target < 0 || target >= siblings.length) return;

    final other = siblings[target];
    if (_repository != null) {
      return _repository.swapSectionOrder(section, other);
    }

    _sections = _sections.map((s) {
      if (s.id == section.id) return s.copyWith(order: other.order);
      if (s.id == other.id) return s.copyWith(order: section.order);
      return s;
    }).toList();
    notifyListeners();
  }

  Future<void> deleteSection(String sectionId) async {
    final section = sectionById(sectionId);
    if (_repository != null && section != null) {
      return _repository.deleteSection(
        section,
        _points.where((p) => p.sectionId == sectionId).toList(),
      );
    }

    final pointIds =
        _points.where((p) => p.sectionId == sectionId).map((p) => p.id).toSet();
    _sections = _sections.where((s) => s.id != sectionId).toList();
    _points = _points.where((p) => p.sectionId != sectionId).toList();
    _comments = _comments.where((c) => !pointIds.contains(c.pointId)).toList();
    notifyListeners();
  }

  // ----------------------------------------------------------------- points

  Future<Point> addPoint({
    required Section section,
    required String title,
    String? note,
    String? link,
    DateTime? localDateTime,
    bool allDay = false,
    String? assignedTo,
  }) async {
    final siblings = _points.where((p) => p.sectionId == section.id);
    final maxOrder = siblings.fold<double>(
      0,
      (value, p) => p.order > value ? p.order : value,
    );

    final repository = _repository;
    if (repository != null) {
      return repository.addPoint(
        section: section,
        author: _currentUser!,
        title: title,
        note: _clean(note),
        link: _clean(link),
        localDateTime: localDateTime,
        allDay: allDay,
        assignedTo: assignedTo,
        order: maxOrder + 1,
      );
    }

    final point = Point(
      id: newId('p'),
      groupId: section.groupId,
      sectionId: section.id,
      title: title.trim(),
      note: _clean(note),
      link: _clean(link),
      dateTimeUtc: localDateTime?.toUtc(),
      allDay: allDay,
      assignedTo: assignedTo,
      order: maxOrder + 1,
      createdBy: myUid,
      createdAt: DateTime.now(),
    );
    _points = [..._points, point];
    _log(section.groupId, 'added', point.title, section.name);
    notifyListeners();
    return point;
  }

  Future<void> updatePoint(
    String pointId, {
    required String title,
    String? note,
    String? link,
    DateTime? localDateTime,
    bool allDay = false,
  }) async {
    final point = pointById(pointId);
    if (_repository != null && point != null) {
      return _repository.updatePoint(
        point,
        title: title,
        note: _clean(note),
        link: _clean(link),
        localDateTime: localDateTime,
        allDay: allDay,
      );
    }

    _points = _points
        .map(
          (p) => p.id == pointId
              ? p.copyWith(
                  title: title.trim(),
                  note: _clean(note),
                  link: _clean(link),
                  dateTimeUtc: localDateTime?.toUtc(),
                  allDay: allDay,
                )
              : p,
        )
        .toList();
    notifyListeners();
  }

  Future<void> deletePoint(String pointId) async {
    final point = pointById(pointId);
    if (_repository != null && point != null) {
      return _repository.deletePoint(point);
    }

    _points = _points.where((p) => p.id != pointId).toList();
    _comments = _comments.where((c) => c.pointId != pointId).toList();
    notifyListeners();
  }

  /// Hands a point to somebody, or to nobody when [uid] is null.
  Future<void> assignPoint(String pointId, String? uid) async {
    final point = pointById(pointId);
    if (point == null) return;

    if (_repository != null) {
      return _repository.assignPoint(point, uid);
    }
    _points = _points
        .map((p) => p.id == pointId ? p.copyWith(assignedTo: uid) : p)
        .toList();
    notifyListeners();
  }

  /// Your reaction to a point. Tapping the one you already left takes
  /// it off again, which is the only way to have no reaction.
  Future<void> reactToPoint(String pointId, String emoji) async {
    final point = pointById(pointId);
    if (point == null) return;

    final mine = point.reactions[myUid];
    final next = mine == emoji ? null : emoji;

    if (_repository != null) {
      return _repository.reactToPoint(point, myUid, next);
    }
    final reactions = Map<String, String>.from(point.reactions);
    if (next == null) {
      reactions.remove(myUid);
    } else {
      reactions[myUid] = next;
    }
    _points = _points
        .map((p) => p.id == pointId ? p.copyWith(reactions: reactions) : p)
        .toList();
    notifyListeners();
  }

  /// Registers this phone for push and keeps the stored token current.
  ///
  /// The token is listened for rather than asked for: it arrives after
  /// registering, and again whenever it rotates, which happens on
  /// reinstall and sometimes on its own. Storing only the first one
  /// leaves a phone silently unreachable later.
  Future<void> _startPush(String uid) async {
    final push = _push;
    final repository = _repository;
    if (push == null || repository == null) return;

    _tokenSub?.cancel();
    _tokenSub = push.tokens.listen((token) {
      unawaited(repository.addPushToken(uid, token).catchError((_) {}));
    });
    _expiredSub?.cancel();
    _expiredSub = push.expired.listen((token) {
      unawaited(repository.removePushToken(uid, token).catchError((_) {}));
    });

    await push.start();
  }

  /// Brings the phone's scheduled reminders in line with the points as
  /// they now stand.
  ///
  /// Driven off the stream rather than off each write, so a date set on
  /// somebody else's phone schedules a reminder on yours too — and so
  /// an edit, a tick or a delete all land without each needing to
  /// remember to call this.
  Future<void> _syncReminders(String groupId) async {
    final reminders = _reminders;
    if (reminders == null) return;

    final group = groupById(groupId);
    if (group == null) return;

    for (final point in _points.where((p) => p.groupId == groupId)) {
      if (ReminderService.dueAt(point) == null) {
        await reminders.cancel(point.id);
      } else {
        await reminders.schedule(point, groupName: group.name);
      }
    }
  }

  /// Asks for notification permission the first time it could matter —
  /// when somebody actually puts a date on something.
  Future<void> ensureRemindersAllowed() => _reminders == null
      ? Future<void>.value()
      : _reminders.requestPermission().then((_) {});

  /// Points with a date still to come, soonest first, across every
  /// group. What the reminders are built from.
  List<Point> get upcoming {
    final now = DateTime.now();
    final soon = _points
        .where(
          (p) =>
              !p.done &&
              p.dateTimeUtc != null &&
              p.localDateTime!.isAfter(now) &&
              _groups.any((g) => g.id == p.groupId && g.hasMember(myUid)),
        )
        .toList();
    soon.sort((a, b) => a.dateTimeUtc!.compareTo(b.dateTimeUtc!));
    return soon;
  }

  /// Points assigned to you and not yet done, across every group.
  List<Point> get mine => _points
      .where((p) => !p.done && p.assignedTo == myUid)
      .toList();

  Future<void> setDone(String pointId, bool done) async {
    final point = pointById(pointId);
    if (point == null) return;

    if (_repository != null) {
      return _repository.setDone(point, done, _currentUser!);
    }

    _points = _points
        .map(
          (p) => p.id == pointId
              ? p.copyWith(
                  done: done,
                  doneBy: done ? myUid : null,
                  doneAt: done ? DateTime.now() : null,
                )
              : p,
        )
        .toList();
    if (done) _log(point.groupId, 'ticked', point.title);
    notifyListeners();
  }

  /// Drops the point between its new neighbours. Orders are midpoints, so
  /// only the moved point is written — until the gap gets too small to
  /// split, when the whole section is renumbered 1, 2, 3…
  ///
  /// [newIndex] is the index in the list with the dragged point already
  /// taken out, which is what `onReorderItem` reports.
  Future<void> reorderPoint(
    Section section,
    int oldIndex,
    int newIndex,
  ) async {
    final list = openPoints(section);
    if (oldIndex < 0 || oldIndex >= list.length) return;
    if (newIndex == oldIndex) return;
    newIndex = newIndex.clamp(0, list.length - 1);

    final moved = list.removeAt(oldIndex);
    list.insert(newIndex, moved);

    final before = newIndex == 0 ? null : list[newIndex - 1];
    final after = newIndex == list.length - 1 ? null : list[newIndex + 1];

    final double order;
    if (before == null && after == null) {
      order = 1;
    } else if (before == null) {
      order = after!.order - 1;
    } else if (after == null) {
      order = before.order + 1;
    } else {
      order = (before.order + after.order) / 2;
      if ((after.order - before.order).abs() < 0.0001) {
        final orders = <String, double>{
          for (var i = 0; i < list.length; i++)
            list[i].id: (i + 1).toDouble(),
        };
        if (_repository != null) {
          return _repository.renumberPoints(section.groupId, orders);
        }
        _renumber(section, list);
        notifyListeners();
        return;
      }
    }

    if (_repository != null) {
      return _repository.reorderPoint(moved, order);
    }

    _points =
        _points.map((p) => p.id == moved.id ? p.copyWith(order: order) : p)
            .toList();
    notifyListeners();
  }

  void _renumber(Section section, List<Point> ordered) {
    final orders = <String, double>{};
    for (var i = 0; i < ordered.length; i++) {
      orders[ordered[i].id] = (i + 1).toDouble();
    }
    _points = _points
        .map((p) => orders.containsKey(p.id)
            ? p.copyWith(order: orders[p.id])
            : p)
        .toList();
  }

  // --------------------------------------------------------------- comments

  Future<void> addComment(String pointId, String text) async {
    final point = pointById(pointId);
    if (point == null) return;

    if (_repository != null) {
      return _repository.addComment(point, _currentUser!, text);
    }

    _comments = [
      ..._comments,
      Comment(
        id: newId('c'),
        pointId: pointId,
        authorId: myUid,
        text: text.trim(),
        createdAt: DateTime.now(),
      ),
    ];
    _log(point.groupId, 'commented on', point.title);
    notifyListeners();
  }

  // ----------------------------------------------------------- view links

  /// A group has at most one view link at a time. Changing what it shows
  /// updates that link rather than minting another, so the owner only
  /// ever has one address to keep track of.
  Share? shareFor(String groupId) {
    for (final share in _shares) {
      if (share.groupId == groupId) return share;
    }
    return null;
  }

  /// The public page's only read. Returns null for an unknown token, and
  /// for a link that has been switched off.
  Share? shareByToken(String token) {
    for (final share in _shares) {
      if (share.token == token) return share.active ? share : null;
    }
    return null;
  }

  /// Used by the share screen, which still has to show an owner their own
  /// switched-off link.
  Share? ownedShareByToken(String token) {
    for (final share in _shares) {
      if (share.token == token) return share;
    }
    return null;
  }

  ShareSnapshot _snapshotFor(Group group, List<String> sectionIds,
      {required bool showNames}) {
    final all = sectionsOf(group.id);
    final chosen = sectionIds.contains(kShareAll)
        ? all
        : all.where((s) => sectionIds.contains(s.id)).toList();

    return ShareService.buildSnapshot(
      group: group,
      sections: chosen,
      points: pointsOfGroup(group.id),
      showNames: showNames,
      // Never "You": a stranger reading the page is not the author.
      nameOf: (uid) => user(uid).name,
    );
  }

  /// Replaces the group's link if it already has one, so a group never
  /// ends up with two addresses pointing at the same list.
  Future<Share?> createShare({
    required String groupId,
    required List<String> sectionIds,
    required bool showNames,
  }) async {
    final group = groupById(groupId);
    if (group == null) return null;

    _shares = _shares.where((s) => s.groupId != groupId).toList();
    final now = DateTime.now();
    final share = Share(
      token: _uniqueShareToken(),
      groupId: groupId,
      sectionIds: sectionIds,
      showNames: showNames,
      active: true,
      createdBy: myUid,
      createdAt: now,
      updatedAt: now,
      snapshot: _snapshotFor(group, sectionIds, showNames: showNames),
    );
    if (_repository != null) {
      return _repository.createShare(share);
    }

    _shares = [..._shares, share];
    notifyListeners();
    return share;
  }

  /// Re-reads the board into the stored copy. Until this runs, viewers
  /// keep seeing the list as it was.
  Future<void> refreshShare(String token) async {
    final share = ownedShareByToken(token);
    final group = share == null ? null : groupById(share.groupId);
    if (share == null || group == null) return;

    final refreshed = share.copyWith(
      updatedAt: DateTime.now(),
      snapshot: _snapshotFor(
        group,
        share.sectionIds,
        showNames: share.showNames,
      ),
    );
    if (_repository != null) {
      return _repository.updateShare(refreshed);
    }

    _replaceShare(token, (_) => refreshed);
    notifyListeners();
  }

  /// Changing the scope or the names toggle rebuilds the copy at once,
  /// so the link never disagrees with the settings shown beside it.
  Future<void> updateShare(
    String token, {
    List<String>? sectionIds,
    bool? showNames,
  }) async {
    final share = ownedShareByToken(token);
    final group = share == null ? null : groupById(share.groupId);
    if (share == null || group == null) return;

    final nextSections = sectionIds ?? share.sectionIds;
    final nextShowNames = showNames ?? share.showNames;

    final updated = share.copyWith(
      sectionIds: nextSections,
      showNames: nextShowNames,
      updatedAt: DateTime.now(),
      snapshot: _snapshotFor(group, nextSections, showNames: nextShowNames),
    );
    if (_repository != null) {
      return _repository.updateShare(updated);
    }

    _replaceShare(token, (_) => updated);
    notifyListeners();
  }

  Future<void> setShareActive(String token, bool active) async {
    if (_repository != null) {
      return _repository.setShareActive(token, active);
    }
    _replaceShare(token, (s) => s.copyWith(active: active));
    notifyListeners();
  }

  /// A new token. The old address stops resolving the moment this
  /// returns, which is the point of it.
  Future<Share?> rotateShareToken(String token) async {
    final share = ownedShareByToken(token);
    if (share == null) return null;

    final rotated = share.copyWith(
      token: _uniqueShareToken(),
      active: true,
      updatedAt: DateTime.now(),
    );
    if (_repository != null) {
      await _repository.replaceShareToken(token, rotated);
      return rotated;
    }

    _shares = [
      for (final s in _shares)
        if (s.token != token) s,
      rotated,
    ];
    notifyListeners();
    return rotated;
  }

  Future<void> deleteShare(String token) async {
    if (_repository != null) {
      return _repository.deleteShare(token);
    }
    _shares = _shares.where((s) => s.token != token).toList();
    notifyListeners();
  }

  /// The public view page's one read. Works signed out, and returns null
  /// for an unknown token and a switched-off link alike.
  Future<Share?> loadShare(String token) async {
    final repository = _repository;
    if (repository != null) return repository.fetchShare(token);
    return shareByToken(token);
  }

  void _replaceShare(String token, Share Function(Share) change) {
    _shares =
        _shares.map((s) => s.token == token ? change(s) : s).toList();
  }

  String _uniqueShareToken() {
    var token = newShareToken();
    while (_shares.any((s) => s.token == token)) {
      token = newShareToken();
    }
    return token;
  }

  // --------------------------------------------------------------- internal

  void _replaceGroup(String groupId, Group Function(Group) change) {
    _groups = _groups.map((g) => g.id == groupId ? change(g) : g).toList();
  }

  void _log(
    String groupId,
    String verb, [
    String? subject,
    String? place,
  ]) {
    _activities = [
      ..._activities,
      Activity(
        id: newId('act'),
        groupId: groupId,
        actorId: myUid,
        verb: verb,
        subject: subject,
        place: place,
        at: DateTime.now(),
      ),
    ];
  }

  String _uniqueCode() {
    var code = newInviteCode();
    while (_groups.any((g) => g.code == code)) {
      code = newInviteCode();
    }
    return code;
  }

  String? _clean(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
