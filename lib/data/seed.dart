import '../models/models.dart';
import '../services/share_service.dart';

/// Everything the app starts with. Mirrors section 5 of the design spec,
/// so the running app matches the screenshots.
///
/// This is the one place that knows about fixture data. Swapping the app
/// onto Firestore means dropping this and reading the same shapes from
/// `groups`, `sections`, `points` and `comments` collections instead.
class SeedData {
  SeedData({
    required this.users,
    required this.groups,
    required this.sections,
    required this.points,
    required this.comments,
    required this.activities,
    required this.shares,
  });

  final List<AppUser> users;
  final List<Group> groups;
  final List<Section> sections;
  final List<Point> points;
  final List<Comment> comments;
  final List<Activity> activities;
  final List<Share> shares;
}

/// A view link that exists from the start, so `/view/<token>` can be
/// opened straight away. A real build has no seeded shares.
const kDemoShareToken = 'DemoWispViewLink2026';

/// The signed-in user in the sample data.
const kMeUid = 'r';

SeedData buildSeedData() {
  final now = DateTime.now();

  // The trip sits in the next December that hasn't happened yet.
  final tripYear = (now.month == 12 && now.day > 21) ? now.year + 1 : now.year;
  DateTime dec(int day, [int hour = 0, int minute = 0]) =>
      DateTime(tripYear, 12, day, hour, minute).toUtc();
  DateTime ago(Duration d) => now.subtract(d);

  const users = <AppUser>[
    AppUser(uid: kMeUid, name: 'Roshan'),
    AppUser(uid: 'm', name: 'Meera'),
    AppUser(uid: 'a', name: 'Aman'),
    AppUser(uid: 'k', name: 'Kabir'),
    AppUser(uid: 'riya', name: 'Riya'),
    AppUser(uid: 'sana', name: 'Sana'),
    AppUser(uid: 'ananya', name: 'Ananya'),
    AppUser(uid: 'dev', name: 'Dev'),
    AppUser(uid: 'isha', name: 'Isha'),
  ];

  final groups = <Group>[
    Group(
      id: 'g_goa',
      name: 'Goa, December',
      emoji: '✈️',
      ownerId: kMeUid,
      memberIds: const [kMeUid, 'm', 'a', 'k'],
      maxPeople: 6,
      code: 'GOA4K2',
      template: GroupTemplate.trip,
      createdAt: ago(const Duration(days: 9)),
    ),
    Group(
      id: 'g_riya',
      name: 'Riya & me',
      emoji: '💑',
      ownerId: 'riya',
      memberIds: const ['riya', kMeUid],
      maxPeople: 2,
      code: 'RY88LM',
      template: GroupTemplate.couple,
      createdAt: ago(const Duration(days: 120)),
    ),
    Group(
      id: 'g_party',
      name: "Riya's 27th",
      emoji: '🎉',
      ownerId: 'm',
      memberIds: const ['m', kMeUid, 'sana'],
      maxPeople: 10,
      code: 'PRT9QX',
      template: GroupTemplate.party,
      createdAt: ago(const Duration(days: 4)),
    ),
    // Not a member — this is the group the join flow is tested with.
    Group(
      id: 'g_book',
      name: 'Book club',
      emoji: '📚',
      ownerId: 'ananya',
      memberIds: const ['ananya', 'dev', 'isha'],
      maxPeople: 5,
      code: 'KB7Q2M',
      template: GroupTemplate.custom,
      createdAt: ago(const Duration(days: 30)),
    ),
  ];

  final sections = <Section>[
    // Goa, December
    const Section(
      id: 's_itinerary',
      groupId: 'g_goa',
      name: 'Itinerary',
      emoji: '🗓️',
      sortMode: SortMode.time,
      order: 1,
    ),
    const Section(
      id: 's_packing',
      groupId: 'g_goa',
      name: 'Packing list',
      emoji: '🎒',
      sortMode: SortMode.manual,
      order: 2,
    ),
    const Section(
      id: 's_eat',
      groupId: 'g_goa',
      name: 'Places to eat',
      emoji: '🍤',
      sortMode: SortMode.manual,
      order: 3,
    ),
    const Section(
      id: 's_budget',
      groupId: 'g_goa',
      name: 'Budget notes',
      emoji: '💡',
      sortMode: SortMode.manual,
      order: 4,
    ),
    // Riya & me
    const Section(
      id: 's_together',
      groupId: 'g_riya',
      name: 'Things to do together',
      emoji: '💑',
      sortMode: SortMode.manual,
      order: 1,
    ),
    const Section(
      id: 's_movies',
      groupId: 'g_riya',
      name: 'Movies to watch',
      emoji: '🎬',
      sortMode: SortMode.manual,
      order: 2,
    ),
    const Section(
      id: 's_songs',
      groupId: 'g_riya',
      name: 'Songs to listen',
      emoji: '🎵',
      sortMode: SortMode.manual,
      order: 3,
    ),
    const Section(
      id: 's_travel',
      groupId: 'g_riya',
      name: 'Travel places',
      emoji: '📍',
      sortMode: SortMode.manual,
      order: 4,
    ),
    const Section(
      id: 's_dream',
      groupId: 'g_riya',
      name: 'Dream places',
      emoji: '🌙',
      sortMode: SortMode.manual,
      order: 5,
    ),
    // Riya's 27th
    const Section(
      id: 's_buy',
      groupId: 'g_party',
      name: 'Things to buy',
      emoji: '🛒',
      sortMode: SortMode.manual,
      order: 1,
    ),
    const Section(
      id: 's_bringing',
      groupId: 'g_party',
      name: "Who's bringing what",
      emoji: '📝',
      sortMode: SortMode.manual,
      order: 2,
    ),
    const Section(
      id: 's_playlist',
      groupId: 'g_party',
      name: 'Music playlist',
      emoji: '🎵',
      sortMode: SortMode.manual,
      order: 3,
    ),
  ];

  Point point(
    String id,
    String groupId,
    String sectionId,
    String title, {
    String? note,
    String? link,
    DateTime? at,
    bool allDay = false,
    required double order,
    required String by,
    required Duration added,
    bool done = false,
    String? doneBy,
    Duration? doneAgo,
  }) => Point(
    id: id,
    groupId: groupId,
    sectionId: sectionId,
    title: title,
    note: note,
    link: link,
    dateTimeUtc: at,
    allDay: allDay,
    order: order,
    createdBy: by,
    createdAt: ago(added),
    done: done,
    doneBy: doneBy,
    doneAt: doneAgo == null ? null : ago(doneAgo),
  );

  final points = <Point>[
    // Itinerary — sorted by date and time
    point(
      'p_flight',
      'g_goa',
      's_itinerary',
      'Flight BOM → GOI',
      at: dec(19, 6, 10),
      order: 1,
      by: 'm',
      added: const Duration(days: 8),
    ),
    point(
      'p_checkin',
      'g_goa',
      's_itinerary',
      'Check in at Casa Anjuna',
      link: 'https://maps.app.goo.gl/casa-anjuna',
      at: dec(19, 14, 0),
      order: 2,
      by: 'm',
      added: const Duration(days: 8),
    ),
    point(
      'p_flea',
      'g_goa',
      's_itinerary',
      'Anjuna flea market',
      at: dec(20, 10, 0),
      order: 3,
      by: 'k',
      added: const Duration(days: 6),
    ),
    point(
      'p_chapora',
      'g_goa',
      's_itinerary',
      'Sunset at Chapora Fort',
      note: 'Climb up by 5. The light goes fast after six.',
      link: 'https://maps.app.goo.gl/chapora-fort',
      at: dec(20, 17, 30),
      order: 4,
      by: 'a',
      added: const Duration(days: 5),
    ),
    point(
      'p_dudhsagar',
      'g_goa',
      's_itinerary',
      'Dudhsagar falls day trip',
      note: 'Jeep safari from Kulem. Book a day ahead and carry cash.',
      at: dec(21, 7, 0),
      order: 5,
      by: kMeUid,
      added: const Duration(days: 2),
    ),
    point(
      'p_palolem',
      'g_goa',
      's_itinerary',
      'Beach day at Palolem',
      order: 6,
      by: 'a',
      added: const Duration(days: 1),
    ),
    point(
      'p_villa',
      'g_goa',
      's_itinerary',
      'Book the villa',
      order: 0.5,
      by: kMeUid,
      added: const Duration(days: 9),
      done: true,
      doneBy: 'm',
      doneAgo: const Duration(hours: 5),
    ),
    // Packing list — manual
    point(
      'p_sunscreen',
      'g_goa',
      's_packing',
      'Sunscreen SPF 50',
      order: 1,
      by: kMeUid,
      added: const Duration(days: 7),
    ),
    point(
      'p_powerbank',
      'g_goa',
      's_packing',
      'Power bank',
      order: 2,
      by: 'k',
      added: const Duration(days: 7),
    ),
    point(
      'p_speaker',
      'g_goa',
      's_packing',
      'Bluetooth speaker',
      order: 3,
      by: 'a',
      added: const Duration(days: 6),
    ),
    point(
      'p_aadhaar',
      'g_goa',
      's_packing',
      'Aadhaar copies for everyone',
      order: 4,
      by: 'm',
      added: const Duration(days: 5),
    ),
    point(
      'p_swimwear',
      'g_goa',
      's_packing',
      'Swimwear',
      order: 5,
      by: 'm',
      added: const Duration(days: 3),
    ),
    point(
      'p_flipflops',
      'g_goa',
      's_packing',
      'Flip-flops',
      order: 6,
      by: 'k',
      added: const Duration(days: 5),
      done: true,
      doneBy: 'k',
      doneAgo: const Duration(days: 1),
    ),
    // Places to eat
    point(
      'p_thalassa',
      'g_goa',
      's_eat',
      'Thalassa, Siolim',
      link: 'https://maps.app.goo.gl/thalassa',
      order: 1,
      by: 'm',
      added: const Duration(days: 6),
    ),
    point(
      'p_gunpowder',
      'g_goa',
      's_eat',
      'Gunpowder, Assagao',
      order: 2,
      by: 'a',
      added: const Duration(days: 6),
    ),
    point(
      'p_vinayak',
      'g_goa',
      's_eat',
      'Vinayak Family Restaurant',
      order: 3,
      by: 'k',
      added: const Duration(days: 4),
    ),
    // Budget notes
    point(
      'p_villa_cost',
      'g_goa',
      's_budget',
      'Villa ₹18,000 total, split four ways',
      order: 1,
      by: kMeUid,
      added: const Duration(days: 8),
    ),
    point(
      'p_scooter',
      'g_goa',
      's_budget',
      'Scooter rental ₹400 a day each',
      order: 2,
      by: 'k',
      added: const Duration(days: 3),
    ),
    // Riya & me
    point(
      'p_pottery',
      'g_riya',
      's_together',
      'Pottery class on a Sunday',
      order: 1,
      by: 'riya',
      added: const Duration(days: 20),
    ),
    point(
      'p_cycle',
      'g_riya',
      's_together',
      'Cycle around the lake at six',
      order: 2,
      by: kMeUid,
      added: const Duration(days: 14),
    ),
    point(
      'p_sunrise',
      'g_riya',
      's_movies',
      'Before Sunrise',
      order: 1,
      by: kMeUid,
      added: const Duration(days: 30),
    ),
    point(
      'p_lunchbox',
      'g_riya',
      's_movies',
      'The Lunchbox',
      order: 2,
      by: 'riya',
      added: const Duration(days: 12),
    ),
    point(
      'p_pastlives',
      'g_riya',
      's_movies',
      'Past Lives',
      order: 3,
      by: 'riya',
      added: const Duration(hours: 3),
    ),
    point(
      'p_song1',
      'g_riya',
      's_songs',
      'Khoya Khoya Chand',
      link: 'https://open.spotify.com/track/khoya-khoya-chand',
      order: 1,
      by: 'riya',
      added: const Duration(days: 40),
    ),
    point(
      'p_song2',
      'g_riya',
      's_songs',
      'Ilahi',
      order: 2,
      by: kMeUid,
      added: const Duration(days: 22),
    ),
    point(
      'p_travel1',
      'g_riya',
      's_travel',
      'Ziro valley in September',
      order: 1,
      by: kMeUid,
      added: const Duration(days: 60),
    ),
    point(
      'p_travel2',
      'g_riya',
      's_travel',
      'Pondicherry, a long weekend',
      order: 2,
      by: 'riya',
      added: const Duration(days: 35),
    ),
    point(
      'p_dream1',
      'g_riya',
      's_dream',
      'Kyoto in the spring',
      order: 1,
      by: 'riya',
      added: const Duration(days: 90),
    ),
    point(
      'p_dream2',
      'g_riya',
      's_dream',
      'A winter in Ladakh',
      order: 2,
      by: kMeUid,
      added: const Duration(days: 70),
    ),
    // Riya's 27th
    point(
      'p_cake',
      'g_party',
      's_buy',
      'Cake from Theobroma',
      order: 1,
      by: 'm',
      added: const Duration(days: 4),
    ),
    point(
      'p_lights',
      'g_party',
      's_buy',
      'Fairy lights',
      order: 2,
      by: 'sana',
      added: const Duration(days: 3),
    ),
    point(
      'p_cups',
      'g_party',
      's_buy',
      'Paper cups and plates',
      order: 3,
      by: kMeUid,
      added: const Duration(days: 2),
    ),
    point(
      'p_speakers',
      'g_party',
      's_bringing',
      'Sana — speakers',
      order: 1,
      by: 'sana',
      added: const Duration(days: 3),
    ),
    point(
      'p_ice',
      'g_party',
      's_bringing',
      'Roshan — ice and mixers',
      order: 2,
      by: kMeUid,
      added: const Duration(days: 2),
    ),
    point(
      'p_mix',
      'g_party',
      's_playlist',
      'Birthday mix, no sad songs',
      link: 'https://open.spotify.com/playlist/birthday-mix',
      order: 1,
      by: 'm',
      added: const Duration(days: 2),
    ),
  ];

  final comments = <Comment>[
    Comment(
      id: 'c_1',
      pointId: 'p_checkin',
      authorId: 'a',
      text: 'Check-in is from 2, so we have a few hours to kill after landing.',
      createdAt: ago(const Duration(days: 3)),
    ),
    Comment(
      id: 'c_2',
      pointId: 'p_chapora',
      authorId: 'm',
      text: 'Parking is a walk away. Wear something you can climb in.',
      createdAt: ago(const Duration(days: 3)),
    ),
    Comment(
      id: 'c_3',
      pointId: 'p_chapora',
      authorId: kMeUid,
      text: 'Noted. Let us leave the villa by half four.',
      createdAt: ago(const Duration(days: 2)),
    ),
    Comment(
      id: 'c_4',
      pointId: 'p_dudhsagar',
      authorId: 'a',
      text: 'Is the jeep safari running in December?',
      createdAt: ago(const Duration(days: 2)),
    ),
    Comment(
      id: 'c_5',
      pointId: 'p_dudhsagar',
      authorId: kMeUid,
      text: 'Yes, it reopens in October. I will call them on Monday.',
      createdAt: ago(const Duration(days: 2, hours: 1)),
    ),
    Comment(
      id: 'c_6',
      pointId: 'p_dudhsagar',
      authorId: 'm',
      text: 'Count me in. I will skip the market that morning.',
      createdAt: ago(const Duration(days: 1)),
    ),
    Comment(
      id: 'c_7',
      pointId: 'p_cake',
      authorId: 'sana',
      text: 'Order it two days ahead, they run out on weekends.',
      createdAt: ago(const Duration(hours: 6)),
    ),
  ];

  final activities = <Activity>[
    Activity(
      id: 'act_1',
      groupId: 'g_goa',
      actorId: 'm',
      verb: 'ticked',
      subject: 'Book the villa',
      at: ago(const Duration(hours: 5)),
    ),
    Activity(
      id: 'act_2',
      groupId: 'g_riya',
      actorId: 'riya',
      verb: 'added',
      subject: 'Past Lives',
      at: ago(const Duration(hours: 3)),
    ),
    Activity(
      id: 'act_3',
      groupId: 'g_party',
      actorId: 'sana',
      verb: 'commented on',
      subject: 'Cake from Theobroma',
      at: ago(const Duration(hours: 6)),
    ),
  ];

  final goa = groups.first;
  final itinerary = sections.firstWhere((s) => s.id == 's_itinerary');
  final shares = <Share>[
    Share(
      token: kDemoShareToken,
      groupId: goa.id,
      sectionIds: [itinerary.id],
      showNames: true,
      active: true,
      createdBy: kMeUid,
      createdAt: ago(const Duration(hours: 4)),
      updatedAt: ago(const Duration(hours: 2)),
      snapshot: ShareService.buildSnapshot(
        group: goa,
        sections: [itinerary],
        points: points,
        showNames: true,
        nameOf: (uid) =>
            users.firstWhere((u) => u.uid == uid).name,
      ),
    ),
  ];

  return SeedData(
    users: users,
    groups: groups,
    sections: sections,
    points: points,
    comments: comments,
    activities: activities,
    shares: shares,
  );
}
