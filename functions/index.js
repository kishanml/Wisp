/**
 * Push for Wisp.
 *
 * A phone cannot send notifications to other people — it has no way to
 * reach them and could not be trusted with the keys if it did. So the
 * client's whole job is to keep a token on its own profile, and this
 * decides who to tell.
 *
 * Deploy:  firebase deploy --only functions
 * Needs the Blaze plan. The free allowance (2M invocations a month)
 * covers a family-sized app many times over.
 */
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");

initializeApp();
const db = getFirestore();

/** Everyone in the group except whoever caused the notification. */
async function audience(groupId, actorId) {
  const group = await db.doc(`groups/${groupId}`).get();
  if (!group.exists) return { names: {}, tokens: [], group: null };

  const data = group.data();
  const others = (data.memberIds || []).filter((uid) => uid !== actorId);
  if (others.length === 0) return { names: {}, tokens: [], group: data };

  // Up to 10 per `in` query, which is also a sane cap on group size.
  const profiles = await db
    .collection("users")
    .where("__name__", "in", others.slice(0, 10).map((uid) => `users/${uid}`))
    .get();

  const tokens = [];
  for (const doc of profiles.docs) {
    for (const token of Object.keys(doc.data().pushTokens || {})) {
      tokens.push({ token, uid: doc.id });
    }
  }
  return { names: data.members || {}, tokens, group: data };
}

/** Sends, and clears out tokens the service says are dead. */
async function send(tokens, notification, data) {
  if (tokens.length === 0) return;

  const response = await getMessaging().sendEachForMulticast({
    tokens: tokens.map((t) => t.token),
    notification,
    data,
    android: { priority: "normal" },
  });

  // A token that has been uninstalled stays in Firestore forever
  // otherwise, and every send after that is wasted.
  const dead = [];
  response.responses.forEach((result, i) => {
    const code = result.error && result.error.code;
    if (
      code === "messaging/registration-token-not-registered" ||
      code === "messaging/invalid-registration-token"
    ) {
      dead.push(tokens[i]);
    }
  });

  await Promise.all(
    dead.map(({ uid, token }) =>
      db.doc(`users/${uid}`).update({
        [`pushTokens.${token}`]: FieldValue.delete(),
      })
    )
  );
}

exports.onPointAdded = onDocumentCreated(
  "groups/{groupId}/points/{pointId}",
  async (event) => {
    const point = event.data && event.data.data();
    if (!point) return;

    const { groupId } = event.params;
    const { names, tokens, group } = await audience(groupId, point.createdBy);
    if (!group || tokens.length === 0) return;

    const who = (names[point.createdBy] || {}).name || "Somebody";
    await send(
      tokens,
      {
        title: group.name || "Wisp",
        body: `${who} added "${point.title}"`,
      },
      { groupId, pointId: event.params.pointId, kind: "point" }
    );
  }
);

exports.onCommentAdded = onDocumentCreated(
  "groups/{groupId}/points/{pointId}/comments/{commentId}",
  async (event) => {
    const comment = event.data && event.data.data();
    if (!comment) return;

    const { groupId, pointId } = event.params;
    const { names, tokens, group } = await audience(groupId, comment.authorId);
    if (!group || tokens.length === 0) return;

    const who = (names[comment.authorId] || {}).name || "Somebody";
    const point = await db.doc(`groups/${groupId}/points/${pointId}`).get();
    const title = point.exists ? point.data().title : group.name;

    await send(
      tokens,
      { title, body: `${who}: ${comment.text}` },
      { groupId, pointId, kind: "comment" }
    );
  }
);
