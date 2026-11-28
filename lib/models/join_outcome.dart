/// What happened when somebody tried to join with a code or a link.
///
/// Shared by the in-memory store and the Firestore repository so the
/// screens read the same result whichever one is behind them.
enum JoinOutcome { joined, alreadyMember, full, inactive, notFound }
