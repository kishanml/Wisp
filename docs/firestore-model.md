# Wisp — Firestore data model

The shape the app reads and writes, and why each decision was made. The
rules that enforce it are in [`../firestore.rules`](../firestore.rules).

> This model was designed for this app, not taken from the original build
> plan — that plan was never supplied. Everything here follows the shapes
> the models already serialise to in `lib/models/`, so swapping the data
> layer does not change the screens.

## The tree

```
users/{uid}
  name, photoUrl, updatedAt

groups/{groupId}
  name, emoji, ownerId, memberIds[], members{}, maxPeople,
  code, inviteActive, template, createdAt,
  openCount, lastActivity{}

  sections/{sectionId}
    name, emoji, sortMode, order

  points/{pointId}
    sectionId, title, note, link, dateTime, allDay, order,
    createdBy, createdAt, done, doneBy, doneAt, commentCount

    comments/{commentId}
      authorId, text, createdAt

invites/{code}
  groupId, active, preview{}

shares/{token}
  groupId, sectionIds[], showNames, active,
  createdBy, createdAt, updatedAt, snapshot{}
```

## Why subcollections

Sections, points and comments hang under their group rather than sitting
in flat top-level collections.

- **The path carries the group id.** A member cannot write a point into
  another group by putting a different `groupId` in the body, because
  there is no `groupId` in the body to forge.
- **Rules cost the same either way.** Membership lives on the group
  document, so every rule needs one `get()` on it regardless. Each rule
  below uses exactly one, well inside the limit of ten per request.
- **The app never queries across groups.** Every screen works inside one
  group, so the usual argument for flat collections — querying the lot —
  does not apply here.

Comments nest one level further, under their point. They are only ever
read on the point detail screen, so they stay out of the board's traffic
entirely.

## What is denormalised, and why

Firestore charges per document read, so four things are copied rather
than counted.

| Field | Lives on | Instead of |
|---|---|---|
| `members{uid: {name, photoUrl}}` | group | reading a `users/` doc per member, on every screen |
| `openCount` | group | reading every point of every group to render the home list |
| `commentCount` | point | a count query per point on the board |
| `lastActivity{actorId, verb, subject, at}` | group | an activity subcollection queried once per group |

`openCount` and `commentCount` move with `FieldValue.increment(±1)` in
the same batch as the write that changes them. `lastActivity` is
overwritten; the app only ever shows the newest line, so no history is
kept. A full activity feed would be a subcollection under the group.

The `members` map is the reason `users/{uid}` is readable only by its
owner: with names and photos already on the group, nothing needs a user
directory, and so there is no directory to enumerate.

A member who changes their display name leaves stale copies in the
groups they belong to. That is the trade: a name is wrong until the next
write touches that group, in exchange for removing a read per member per
screen. Refreshing them on sign-in is a reasonable follow-up.

## Ordering and indexes

A board streams **all** of its group's points in one listener and sorts
them in memory — by `order` for a manual section, by `dateTime` for a
time section, undated last. Switching sections is then free, and the
app needs no composite index at all.

This holds because a group is capped at 50 people and realistically a
few hundred points. If a group ever outgrew that, the fix is a query per
section (`where('sectionId', ...)` plus `orderBy`) and two composite
indexes.

`order` stays a double so a drag writes only the moved point — the
midpoint rule already in `AppState.reorderPoint`.

## The two public documents

Everything else requires membership. These two are readable by anyone
holding an unguessable string, and both can be switched off.

**`invites/{code}`** exists because the join screen has to show a group
to somebody who is not in it yet, and therefore cannot read the group
document. It holds a preview — name, emoji, template, joined/max counts,
member first names — and never the list itself. Readable only while
`active` is true.

**`shares/{token}`** is the view link, exactly as specified: one document
holding a snapshot copy, read once per visitor.

Neither can be listed. `allow list: if false` matters as much as the
read rule — without it, anyone could enumerate every invite in the
database and walk in.

## The join, as a transaction

Joining touches two documents and three conditions that must hold
together, so it runs in a `runTransaction`:

1. read `invites/{code}` → must exist and be `active`
2. read `groups/{groupId}` → `memberIds.size() < maxPeople`, and the
   caller must not already be a member
3. write the group's `memberIds` and `members`, and the invite's preview
   counts

The rules enforce the same three conditions independently, so a client
that skips the transaction still cannot get in. That is deliberate: the
transaction is for correctness under a race, the rules are for safety.

## Reads per screen

| Screen | Listeners |
|---|---|
| Home | 1 query — `groups where memberIds array-contains uid` |
| Board | 2 — the group's `sections`, the group's `points` |
| Point detail | 1 — that point's `comments` |
| Join | 1 get — `invites/{code}` |
| View link | 1 get — `shares/{token}` |

The home query is why `allow read` on a group is written against
`resource.data.memberIds`: Firestore evaluates a list rule per candidate
document and rejects the whole query if any could fail, so the client
**must** constrain it with `array-contains`. A broader query is refused
rather than quietly filtered.

## Deleting a group

Firestore does not cascade. Deleting a group means walking its
subcollections and batching the deletes, which is fine at this size but
is a client-side loop that can fail halfway.

The robust version is a Cloud Function on group delete, or the
`firebase firestore:delete --recursive` CLI for operational cleanup.
Worth doing before this ships; not needed to build against.

## Testing the rules

`test/rules/rules_test.py` exercises the rules against the local
emulator — 41 cases covering who can read a group, who can write which
fields, joining, leaving, ticking in someone else's name, and the two
public documents.

The usual tool for this is `@firebase/rules-unit-testing`, which needs a
Node toolchain. This drives the emulator's REST API instead, so Python
is the only dependency. The emulator accepts an unsigned JWT as a bearer
token and evaluates rules against its claims, which is how each case
becomes a different user; `Bearer owner` bypasses rules and is used only
to seed fixtures.

```bash
firebase emulators:start --only firestore --project wishp-app
```

```bash
python3 -I test/rules/rules_test.py
```

Every denial asserts a real `403 PERMISSION_DENIED` from the rules
engine rather than a `400` from a malformed request — a distinction
worth keeping, since a suite that passes because its requests are
broken is worse than no suite at all.
