import '../models/models.dart';
import 'seed.dart';

/// A Goa road trip from Pune, for screenshots that go public.
///
/// Loaded only by a build made with `--dart-define=WISP_SHOWCASE=true`
/// (alongside `WISP_DEMO=true`). The ordinary demo data stays as it is,
/// because the tests are written against it. Everyone here is made up,
/// so a screenshot never puts a real friend's name on LinkedIn.
SeedData buildShowcaseData() {
  final now = DateTime.now();
  // The trip sits in the next Christmas week that hasn't happened yet.
  final year = (now.month == 12 && now.day > 24) ? now.year + 1 : now.year;
  DateTime dec(int day, int hour, [int minute = 0]) =>
      DateTime(year, 12, day, hour, minute).toUtc();
  DateTime ago(Duration d) => now.subtract(d);

  const users = <AppUser>[
    AppUser(uid: kMeUid, name: 'Karan'),
    AppUser(uid: 'neha', name: 'Neha'),
    AppUser(uid: 'sid', name: 'Sid'),
    AppUser(uid: 'tanvi', name: 'Tanvi'),
    AppUser(uid: 'rohan', name: 'Rohan'),
    AppUser(uid: 'ishaan', name: 'Ishaan'),
    AppUser(uid: 'meher', name: 'Meher'),
    AppUser(uid: 'anurag', name: 'Anurag'),
    AppUser(uid: 'priya', name: 'Priya'),
    AppUser(uid: 'dev', name: 'Dev'),
    AppUser(uid: 'ira', name: 'Ira'),
    AppUser(uid: 'myra', name: 'Myra'),
  ];

  final goa = Group(
    id: 'g_goa',
    name: 'Goa trip',
    emoji: '🏖️',
    ownerId: kMeUid,
    memberIds: const [
      kMeUid,
      'neha',
      'sid',
      'tanvi',
      'rohan',
      'ishaan',
      'meher',
    ],
    maxPeople: 7,
    code: 'GOA26P',
    template: GroupTemplate.trip,
    createdAt: ago(const Duration(days: 12)),
  );

  // A trek with friends, the two of you, and two lists that are just
  // yours — the range the app is for.
  final others = <Group>[
    Group(
      id: 'g_trek',
      name: 'ABC trek 27',
      emoji: '🏔️',
      ownerId: 'anurag',
      memberIds: const ['anurag', kMeUid, 'priya', 'dev', 'ira'],
      maxPeople: 6,
      code: 'ABC27T',
      template: GroupTemplate.trip,
      createdAt: ago(const Duration(days: 30)),
    ),
    Group(
      id: 'g_us',
      name: 'Us',
      emoji: '💑',
      ownerId: kMeUid,
      memberIds: const [kMeUid, 'myra'],
      maxPeople: 2,
      code: 'US22KM',
      template: GroupTemplate.couple,
      createdAt: ago(const Duration(days: 200)),
    ),
    Group(
      id: 'g_wish',
      name: 'Everytime I want',
      emoji: '',
      ownerId: kMeUid,
      memberIds: const [kMeUid],
      maxPeople: 1,
      code: 'EVR1ME',
      template: GroupTemplate.custom,
      createdAt: ago(const Duration(days: 60)),
    ),
    Group(
      id: 'g_rations',
      name: 'Daily rations',
      emoji: '',
      ownerId: kMeUid,
      memberIds: const [kMeUid],
      maxPeople: 1,
      code: 'RTN1ME',
      template: GroupTemplate.custom,
      createdAt: ago(const Duration(days: 90)),
    ),
  ];

  const sections = <Section>[
    Section(
      id: 's_itinerary',
      groupId: 'g_goa',
      name: 'Itinerary from Pune',
      emoji: '',
      sortMode: SortMode.time,
      order: 1,
    ),
    Section(
      id: 's_food',
      groupId: 'g_goa',
      name: 'Foods to try',
      emoji: '',
      sortMode: SortMode.manual,
      order: 2,
    ),
    Section(
      id: 's_places',
      groupId: 'g_goa',
      name: 'Places must visit',
      emoji: '',
      sortMode: SortMode.manual,
      order: 3,
    ),
    Section(
      id: 's_buy',
      groupId: 'g_goa',
      name: 'Items to buy',
      emoji: '',
      sortMode: SortMode.manual,
      order: 4,
    ),
    Section(
      id: 's_trek_must',
      groupId: 'g_trek',
      name: 'Must do',
      emoji: '',
      sortMode: SortMode.manual,
      order: 1,
    ),
    Section(
      id: 's_us_songs',
      groupId: 'g_us',
      name: 'Songs',
      emoji: '',
      sortMode: SortMode.manual,
      order: 1,
    ),
    Section(
      id: 's_wish_27',
      groupId: 'g_wish',
      name: '27 wishlist',
      emoji: '',
      sortMode: SortMode.manual,
      order: 1,
    ),
    Section(
      id: 's_rations_weekly',
      groupId: 'g_rations',
      name: 'Weekly',
      emoji: '',
      sortMode: SortMode.manual,
      order: 1,
    ),
  ];

  var order = 0.0;
  Point point(
    String id,
    String section,
    String title, {
    String group = 'g_goa',
    String? note,
    String? link,
    DateTime? at,
    required String by,
    int daysAgo = 5,
    String? assignedTo,
    Map<String, String> reactions = const {},
  }) => Point(
    id: id,
    groupId: group,
    sectionId: section,
    title: title,
    note: note,
    link: link,
    dateTimeUtc: at,
    assignedTo: assignedTo,
    reactions: reactions,
    order: ++order,
    createdBy: by,
    createdAt: ago(Duration(days: daysAgo)),
  );

  final points = <Point>[
    // ------------------------------------------- Itinerary from Pune
    point(
      'p_leave',
      's_itinerary',
      'Leave Pune',
      note: 'NH48 via Satara and Kolhapur, then down the Amboli ghat.',
      at: dec(25, 5, 30),
      by: 'sid',
      assignedTo: 'sid',
      daysAgo: 10,
    ),
    point(
      'p_misal',
      's_itinerary',
      'Breakfast in Kolhapur',
      note: 'Misal pav, obviously.',
      at: dec(25, 9, 30),
      by: 'tanvi',
      reactions: const {'neha': '🤤', 'sid': '🤤'},
    ),
    point(
      'p_amboli',
      's_itinerary',
      'Amboli ghat viewpoint',
      at: dec(25, 13),
      by: kMeUid,
    ),
    point(
      'p_checkin',
      's_itinerary',
      'Check in at Anjuna',
      link: 'https://maps.app.goo.gl/anjuna-stay',
      at: dec(25, 17),
      by: 'neha',
      assignedTo: 'neha',
    ),
    point(
      'p_vagator',
      's_itinerary',
      'Beach day at Vagator',
      at: dec(26, 11),
      by: 'tanvi',
    ),
    point(
      'p_chapora',
      's_itinerary',
      'Sunset at Chapora',
      link: 'https://maps.app.goo.gl/chapora-fort',
      at: dec(26, 17, 30),
      by: 'neha',
    ),
    point(
      'p_oldgoa',
      's_itinerary',
      'Old Goa churches',
      at: dec(27, 10),
      by: 'neha',
    ),
    point(
      'p_panaji',
      's_itinerary',
      'Fontainhas walk, dinner in Panaji',
      at: dec(27, 18),
      by: 'tanvi',
    ),
    point(
      'p_back',
      's_itinerary',
      'Drive back to Pune',
      note: 'Leave early to beat the ghat traffic.',
      at: dec(28, 7),
      by: 'sid',
      assignedTo: 'sid',
    ),

    // ------------------------------------------------- Foods to try
    point(
      'p_thali',
      's_food',
      'Fish thali at a beach shack',
      note: 'Ask for the catch of the day.',
      by: 'tanvi',
      reactions: const {'neha': '🤤', kMeUid: '🤤', 'sid': '👍'},
    ),
    point('p_balchao', 's_food', 'Prawn balchão', by: 'neha'),
    point(
      'p_xacuti',
      's_food',
      'Chicken xacuti with poi',
      by: kMeUid,
      reactions: const {'tanvi': '❤️'},
    ),
    point('p_ros', 's_food', 'Ros omelette from a street cart', by: 'sid'),
    point('p_cafreal', 's_food', 'Chicken cafreal', by: 'neha'),
    point(
      'p_bebinca',
      's_food',
      'Bebinca for dessert',
      note: 'The layered one. Get two slices.',
      by: 'tanvi',
    ),

    // -------------------------------------------- Places must visit
    point(
      'p_fort',
      's_places',
      'Chapora Fort',
      note: 'Get there before 5 for the sunset. Steep climb.',
      link: 'https://maps.app.goo.gl/chapora-fort',
      by: kMeUid,
    ),
    point(
      'p_fontainhas',
      's_places',
      'Fontainhas, Panaji',
      note: 'The old Latin quarter, all colourful houses.',
      by: 'tanvi',
      reactions: const {'neha': '😍'},
    ),
    point('p_bomjesus', 's_places', 'Basilica of Bom Jesus', by: 'neha'),
    point(
      'p_dudhsagar',
      's_places',
      'Dudhsagar Falls',
      note: 'Jeep safari from Kulem. Book a day ahead.',
      by: 'sid',
      assignedTo: 'sid',
    ),
    point(
      'p_palolem',
      's_places',
      'Palolem Beach',
      note: 'South Goa, quieter. Worth the drive down.',
      by: 'tanvi',
    ),

    // ------------------------------------------------- Items to buy
    point(
      'p_cashews',
      's_buy',
      'Cashews',
      note: 'Mapusa market, by weight.',
      by: 'neha',
      assignedTo: 'neha',
    ),
    point('p_kokum', 's_buy', 'Kokum syrup', by: 'tanvi'),
    point(
      'p_bebinca_box',
      's_buy',
      'Bebinca to take home',
      by: kMeUid,
      reactions: const {'sid': '👍', 'neha': '👍'},
    ),
    point('p_masala', 's_buy', 'Recheado masala', by: 'tanvi'),
    point(
      'p_tiles',
      's_buy',
      'A painted azulejo tile',
      note: 'For the new flat.',
      by: kMeUid,
    ),

    // ------------------------------------------------ the other groups
    point(
      'p_skating',
      's_trek_must',
      'Ice skating, a must',
      group: 'g_trek',
      by: 'anurag',
      daysAgo: 0,
    ),
    point(
      'p_tum_ho',
      's_us_songs',
      'Tum Ho',
      group: 'g_us',
      by: kMeUid,
      daysAgo: 0,
    ),
    point(
      'p_cpp',
      's_wish_27',
      'Learn Rust',
      group: 'g_wish',
      by: kMeUid,
      daysAgo: 0,
    ),
    point(
      'p_eggs',
      's_rations_weekly',
      'Eggs',
      group: 'g_rations',
      by: kMeUid,
      daysAgo: 0,
    ),
  ];

  final comments = <Comment>[
    Comment(
      id: 'c_1',
      pointId: 'p_leave',
      authorId: 'tanvi',
      text: 'Can we stop at Kolhapur? I need misal.',
      createdAt: ago(const Duration(days: 6)),
    ),
    Comment(
      id: 'c_2',
      pointId: 'p_leave',
      authorId: 'sid',
      text: 'Already on the list 😄',
      createdAt: ago(const Duration(days: 6)),
    ),
    Comment(
      id: 'c_3',
      pointId: 'p_chapora',
      authorId: 'neha',
      text: 'Wear shoes you can climb in.',
      createdAt: ago(const Duration(days: 2)),
    ),
  ];

  final activities = <Activity>[
    Activity(
      id: 'act_goa',
      groupId: 'g_goa',
      actorId: 'neha',
      verb: 'added',
      subject: 'Sunset at Chapora',
      at: ago(const Duration(minutes: 5)),
    ),
    Activity(
      id: 'act_trek',
      groupId: 'g_trek',
      actorId: 'anurag',
      verb: 'added',
      subject: 'Ice skating, a must',
      at: ago(const Duration(minutes: 40)),
    ),
    Activity(
      id: 'act_us',
      groupId: 'g_us',
      actorId: kMeUid,
      verb: 'added',
      subject: 'Tum Ho',
      place: 'Songs',
      at: ago(const Duration(hours: 2)),
    ),
    Activity(
      id: 'act_wish',
      groupId: 'g_wish',
      actorId: kMeUid,
      verb: 'added',
      subject: 'Learn Rust',
      place: '27 wishlist',
      at: ago(const Duration(hours: 5)),
    ),
    Activity(
      id: 'act_rations',
      groupId: 'g_rations',
      actorId: kMeUid,
      verb: 'added',
      subject: 'Eggs',
      place: 'Weekly',
      at: ago(const Duration(days: 1)),
    ),
  ];

  return SeedData(
    users: users,
    groups: [goa, ...others],
    sections: sections,
    points: points,
    comments: comments,
    activities: activities,
    shares: const [],
  );
}
