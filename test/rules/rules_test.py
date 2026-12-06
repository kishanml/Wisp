#!/usr/bin/env python3
"""Behavioural tests for firestore.rules, run against the local emulator.

The usual tool for this is @firebase/rules-unit-testing, which needs a
Node toolchain. This does the same job over the emulator's REST API, so
the only dependency is Python.

    firebase emulators:start --only firestore --project wishp-app
    python3 -I test/rules/rules_test.py

The emulator accepts an unsigned JWT as a bearer token and evaluates
rules against its claims, which is how each test "becomes" a user.
`Bearer owner` bypasses rules entirely and is used only to seed.
"""

import base64
import json
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

PROJECT = "wishp-app"
HOST = "http://localhost:8080"
BASE = f"{HOST}/v1/projects/{PROJECT}/databases/(default)/documents"

ADMIN = "owner"

ALICE = "alice"  # owner of g1
BOB = "bob"  # member of g1
CAROL = "carol"  # member of nothing


# --------------------------------------------------------------- plumbing


def _b64(raw: bytes) -> str:
    return base64.urlsafe_b64encode(raw).decode().rstrip("=")


def token_for(uid: str) -> str:
    """An unsigned JWT the emulator will accept for `uid`."""
    now = int(time.time())
    header = {"alg": "none", "typ": "JWT"}
    payload = {
        "iss": f"https://securetoken.google.com/{PROJECT}",
        "aud": PROJECT,
        "sub": uid,
        "user_id": uid,
        "auth_time": now,
        "iat": now,
        "exp": now + 3600,
        "firebase": {"sign_in_provider": "google.com", "identities": {}},
    }
    return f"{_b64(json.dumps(header).encode())}.{_b64(json.dumps(payload).encode())}."


def encode(value):
    """Python value -> Firestore REST typed value."""
    if value is None:
        return {"nullValue": None}
    if isinstance(value, bool):
        return {"booleanValue": value}
    if isinstance(value, int):
        return {"integerValue": str(value)}
    if isinstance(value, str):
        return {"stringValue": value}
    if isinstance(value, list):
        return {"arrayValue": {"values": [encode(v) for v in value]}}
    if isinstance(value, dict):
        return {"mapValue": {"fields": {k: encode(v) for k, v in value.items()}}}
    raise TypeError(f"cannot encode {type(value)}")


def request(method, path, *, uid, body=None, query=""):
    """Returns the HTTP status code. 200 means the rules allowed it."""
    token = uid if uid == ADMIN else token_for(uid)
    url = f"{BASE}/{path}{query}"
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("Authorization", f"Bearer {token}")
    req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req) as response:
            return response.status
    except urllib.error.HTTPError as error:
        return error.code
    except urllib.error.URLError as error:
        print(f"\ncannot reach the emulator at {HOST}: {error}")
        sys.exit(2)


def put(path, fields, *, uid=ADMIN):
    collection, _, doc_id = path.rpartition("/")
    return request(
        "POST",
        collection,
        uid=uid,
        body={"fields": {k: encode(v) for k, v in fields.items()}},
        query=f"?documentId={doc_id}",
    )


def patch(path, fields, *, uid):
    mask = "".join(f"&updateMask.fieldPaths={k}" for k in fields)
    return request(
        "PATCH",
        path,
        uid=uid,
        body={"fields": {k: encode(v) for k, v in fields.items()}},
        query=f"?{mask[1:]}",
    )


def patch_field(path, field_path, value, *, uid):
    """PATCH one nested field, the way the client writes `members.<uid>`.

    Sending the whole `members` map instead would rewrite every member's
    entry — dropping keys the sender never meant to touch — and the rules
    would rightly refuse it. Narrow writes need a narrow request.
    """
    parent, _, leaf = field_path.partition(".")
    if leaf:
        body = {"fields": {parent: {"mapValue": {"fields": {leaf: encode(value)}}}}}
        mask = urllib.parse.quote(f"{parent}.`{leaf}`", safe="")
    else:
        body = {"fields": {parent: encode(value)}}
        mask = parent
    return request("PATCH", path, uid=uid, body=body,
                   query=f"?updateMask.fieldPaths={mask}")


def commit(writes, *, uid):
    """A batched write, as the client sends it.

    Worth testing as a batch and not three separate writes: rules see
    the state BEFORE the batch, so writes that each pass alone can still
    fail together. That is exactly how createGroup broke.
    """
    url = f"{HOST}/v1/projects/{PROJECT}/databases/(default)/documents:commit"
    payload = json.dumps({"writes": writes}).encode()
    request_obj = urllib.request.Request(
        url,
        method="POST",
        data=payload,
        headers={
            "Authorization": f"Bearer {token_for(uid)}",
            "Content-Type": "application/json",
        },
    )
    try:
        urllib.request.urlopen(request_obj).read()
        return 200
    except urllib.error.HTTPError as error:
        return error.code


def doc_path(path):
    return f"projects/{PROJECT}/databases/(default)/documents/{path}"


def comment_writes(uid, text, *, author=None):
    """The three writes addComment() actually sends."""
    return [
        {"update": {"name": doc_path(f"groups/g1/points/p1/comments/c_{uid}"),
                    "fields": {
                        "authorId": encode(author or uid),
                        "text": encode(text),
                        "createdAt": encode("2026-01-02T00:00:00Z")}}},
        {"update": {"name": doc_path("groups/g1/points/p1"),
                    "fields": {"commentCount": encode(1)}},
         "updateMask": {"fieldPaths": ["commentCount"]}},
        {"update": {"name": doc_path("groups/g1"),
                    "fields": {"lastActivity": encode(
                        {"actorId": uid, "verb": "commented on",
                         "subject": "Flight"})}},
         "updateMask": {"fieldPaths": ["lastActivity"]}},
    ]


def get(path, *, uid):
    return request("GET", path, uid=uid)


def wipe():
    url = f"{HOST}/emulator/v1/projects/{PROJECT}/databases/(default)/documents"
    req = urllib.request.Request(url, method="DELETE")
    try:
        urllib.request.urlopen(req).read()
    except urllib.error.URLError as error:
        print(f"cannot reach the emulator at {HOST}: {error}")
        sys.exit(2)


# ------------------------------------------------------------------ cases

PASSED = 0
FAILED = []


def check(name, actual_status, should_allow):
    global PASSED
    allowed = 200 <= actual_status < 300
    if allowed == should_allow:
        PASSED += 1
        print(f"  ok   {name}")
    else:
        FAILED.append(name)
        wanted = "allowed" if should_allow else "denied"
        got = "allowed" if allowed else f"denied ({actual_status})"
        print(f"  FAIL {name} — expected {wanted}, got {got}")


def seed():
    wipe()
    members = {
        ALICE: {"name": "Alice", "photoUrl": None},
        BOB: {"name": "Bob", "photoUrl": None},
    }
    put(
        "groups/g1",
        {
            "name": "Goa, December",
            "emoji": "✈️",
            "ownerId": ALICE,
            "memberIds": [ALICE, BOB],
            "members": members,
            "maxPeople": 4,
            "code": "GOA4K2",
            "inviteActive": True,
            "template": "trip",
            "openCount": 2,
            "lastActivity": {"actorId": BOB, "verb": "ticked", "subject": "Villa"},
        },
    )
    put("groups/g1/sections/s1", {"name": "Itinerary", "emoji": "🗓️",
                                  "sortMode": "time", "order": 1})
    put(
        "groups/g1/points/p1",
        {
            "sectionId": "s1",
            "title": "Flight",
            "order": 1,
            "createdBy": ALICE,
            "createdAt": "2026-01-01T00:00:00Z",
            "assignedTo": None,
            "reactions": {ALICE: "👍"},
            "done": False,
            "commentCount": 0,
        },
    )
    put("groups/g1/points/p1/comments/c1",
        {"authorId": BOB, "text": "Nice", "createdAt": "2026-01-01T00:00:00Z"})

    # A group with no room left.
    put("groups/full", {"name": "Full", "emoji": "🎉", "ownerId": ALICE,
                        "memberIds": [ALICE, BOB], "members": members,
                        "maxPeople": 2, "code": "FULL01", "inviteActive": True,
                        "template": "party", "openCount": 0})

    # A group whose invite is switched off.
    put("groups/closed", {"name": "Closed", "emoji": "🏠", "ownerId": ALICE,
                          "memberIds": [ALICE], "members": {ALICE: members[ALICE]},
                          "maxPeople": 4, "code": "SHUT01", "inviteActive": False,
                          "template": "custom", "openCount": 0})

    # Profiles, so a push-token write is a change rather than a create.
    put(f"users/{ALICE}", {"name": "Alice", "photoUrl": None})
    put(f"users/{BOB}", {"name": "Bob", "photoUrl": None})

    # The full preview the app actually writes. A thinner one would make
    # the invite tests below pass for the wrong reason: adding a key is
    # not the same as changing one, and `hasOnly` sees both.
    put("invites/GOA4K2", {"groupId": "g1", "active": True,
                           "preview": {"name": "Goa, December",
                                       "joined": 2,
                                       "maxPeople": 4,
                                       "memberNames": ["Alice", "Bob"]}})
    put("shares/tok_on", {"groupId": "g1", "active": True, "showNames": True,
                          "sectionIds": ["all"], "createdBy": ALICE,
                          "snapshot": {"groupName": "Goa, December"}})
    put("shares/tok_off", {"groupId": "g1", "active": False, "showNames": True,
                           "sectionIds": ["all"], "createdBy": ALICE,
                           "snapshot": {"groupName": "Goa, December"}})
    put("users/alice", {"name": "Alice", "photoUrl": None})


def run():
    seed()

    print("\ngroups — creating")
    # createGroup writes the group first and only then its sections and
    # invite, because a batched write is evaluated against the state
    # before the batch: bundled together, every dependent write is
    # denied and the whole batch fails.
    t_new = "g_fresh"
    check(
        "owner creates the group document",
        put(f"groups/{t_new}", {
            "name": "Flat 4B", "emoji": "H", "ownerId": ALICE,
            "memberIds": [ALICE], "members": {ALICE: {"name": "Alice"}},
            "maxPeople": 6, "code": "NEW001", "inviteActive": True,
            "template": "trip", "openCount": 0,
        }, uid=ALICE),
        True,
    )
    # A list that is just yours: a group of one.
    check(
        "a group of one can be made",
        put("groups/g_solo", {
            "name": "Daily rations", "emoji": "", "ownerId": ALICE,
            "memberIds": [ALICE], "members": {ALICE: {"name": "Alice"}},
            "maxPeople": 1, "code": "SOLO01", "inviteActive": True,
            "template": "custom", "openCount": 0,
        }, uid=ALICE),
        True,
    )
    check(
        "but not a group of none",
        put("groups/g_none", {
            "name": "Nobody", "emoji": "", "ownerId": ALICE,
            "memberIds": [ALICE], "members": {ALICE: {"name": "Alice"}},
            "maxPeople": 0, "code": "NONE01", "inviteActive": True,
            "template": "custom", "openCount": 0,
        }, uid=ALICE),
        False,
    )
    check(
        "nobody else can join a group of one",
        patch("groups/g_solo", {"memberIds": [ALICE, CAROL],
                                "members": {ALICE: {"name": "Alice"},
                                            CAROL: {"name": "Carol"}}},
              uid=CAROL),
        False,
    )
    check(
        "then its sections",
        put(f"groups/{t_new}/sections/s_new", {
            "name": "Itinerary", "emoji": "C", "sortMode": "time", "order": 1,
        }, uid=ALICE),
        True,
    )
    check(
        "then its invite",
        put("invites/NEW001", {
            "groupId": t_new, "active": True, "preview": {"name": "Flat 4B"},
        }, uid=ALICE),
        True,
    )
    check(
        "a section cannot be written before its group exists",
        put("groups/g_absent/sections/s_x", {
            "name": "Ghost", "emoji": "C", "sortMode": "time", "order": 1,
        }, uid=ALICE),
        False,
    )
    check(
        "an invite cannot be written before its group exists",
        put("invites/GHOST1", {
            "groupId": "g_absent", "active": True, "preview": {"name": "?"},
        }, uid=ALICE),
        False,
    )
    # createGroup must never read an invite to test a code for
    # uniqueness: a code that does not exist cannot be read, because the
    # rule tests resource.data.active and resource is null. Probing first
    # fails the whole create.
    check(
        "an invite code that does not exist cannot be read",
        get("invites/ZZZZZZ", uid=ALICE),
        False,
    )
    check(
        "writing to a code somebody else owns is refused",
        put("invites/GOA4K2", {
            "groupId": "g_fresh", "active": True, "preview": {"name": "Stolen"},
        }, uid=BOB),
        False,
    )
    check(
        "you cannot create a group owned by somebody else",
        put("groups/g_forged", {
            "name": "Forged", "emoji": "H", "ownerId": BOB,
            "memberIds": [BOB], "members": {BOB: {"name": "Bob"}},
            "maxPeople": 6, "code": "FRG001", "inviteActive": True,
            "template": "trip", "openCount": 0,
        }, uid=ALICE),
        False,
    )
    seed()

    # A new link and a group delete both batch a delete of the previous
    # invite. A group whose invite was never written has nothing there,
    # and refusing that no-op would fail the repair itself.
    check("deleting an invite that does not exist is a no-op",
          request("DELETE", "invites/NEVEREXISTED", uid=ALICE), True)
    check("a stranger still cannot delete a real invite",
          request("DELETE", "invites/GOA4K2", uid=CAROL), False)
    seed()

    print("\ngroups — reading")
    check("member reads the group", get("groups/g1", uid=BOB), True)
    check("non-member cannot read the group", get("groups/g1", uid=CAROL), False)
    check("signed-out cannot read the group",
          request("GET", "groups/g1", uid="nobody"), False)

    print("\ngroups — writing")
    check("owner renames the group",
          patch("groups/g1", {"name": "Goa in December"}, uid=ALICE), True)
    check("member cannot rename the group",
          patch("groups/g1", {"name": "Hijacked"}, uid=BOB), False)
    check("member cannot raise the limit",
          patch("groups/g1", {"maxPeople": 50}, uid=BOB), False)
    check("member updates openCount",
          patch("groups/g1", {"openCount": 3}, uid=BOB), True)
    check("member updates lastActivity",
          patch("groups/g1", {"lastActivity": {"actorId": BOB, "verb": "added",
                                               "subject": "Beach"}}, uid=BOB), True)
    check("non-member cannot touch openCount",
          patch("groups/g1", {"openCount": 99}, uid=CAROL), False)
    check("owner cannot hand off ownership",
          patch("groups/g1", {"ownerId": BOB}, uid=ALICE), False)

    print("\ngroups — editing and deleting")
    check("owner changes the emoji",
          patch("groups/g1", {"emoji": "party"}, uid=ALICE), True)
    # Must differ from the value just written: an identical write has an
    # empty diff, so hasOnly() passes trivially and the no-op is allowed.
    check("member cannot change the emoji",
          patch("groups/g1", {"emoji": "house"}, uid=BOB), False)
    check("owner deletes the group",
          request("DELETE", "groups/g1", uid=ALICE), True)
    seed()
    check("member cannot delete the group",
          request("DELETE", "groups/g1", uid=BOB), False)
    check("non-member cannot delete the group",
          request("DELETE", "groups/g1", uid=CAROL), False)

    print("\ngroups — joining")
    check("stranger joins an open group with room",
          patch("groups/g1", {"memberIds": [ALICE, BOB, CAROL],
                              "members": {ALICE: {"name": "Alice"},
                                          BOB: {"name": "Bob"},
                                          CAROL: {"name": "Carol"}}},
                uid=CAROL), True)
    seed()
    check("stranger cannot join a full group",
          patch("groups/full", {"memberIds": [ALICE, BOB, CAROL],
                                "members": {CAROL: {"name": "Carol"}}},
                uid=CAROL), False)
    check("stranger cannot join when the invite is off",
          patch("groups/closed", {"memberIds": [ALICE, CAROL],
                                  "members": {CAROL: {"name": "Carol"}}},
                uid=CAROL), False)
    check("stranger cannot add somebody else",
          patch("groups/g1", {"memberIds": [ALICE, BOB, "mallory"],
                              "members": {"mallory": {"name": "Mallory"}}},
                uid=CAROL), False)
    check("stranger cannot join and rename at once",
          patch("groups/g1", {"memberIds": [ALICE, BOB, CAROL],
                              "members": {CAROL: {"name": "Carol"}},
                              "name": "Mine now"}, uid=CAROL), False)

    # The client cannot READ the group it is joining — that is the whole
    # point of the rule above — so it must never have to. This is the
    # check the app's own bug hid behind for weeks: the write was always
    # allowed, and the transaction that wrapped it opened with a read.
    seed()
    check("stranger cannot read the group they are joining",
          get("groups/g1", uid=CAROL), False)

    print("\ngroups — repairing your own name")
    seed()
    check("member rewrites their own entry",
          patch_field("groups/g1", f"members.{BOB}",
                      {"name": "Bob Sharma", "photoUrl": None}, uid=BOB), True)
    seed()
    check("member cannot rewrite somebody else's",
          patch_field("groups/g1", f"members.{ALICE}",
                      {"name": "hacked", "photoUrl": None}, uid=BOB), False)
    seed()
    check("a stranger cannot write their own entry in",
          patch_field("groups/g1", f"members.{CAROL}",
                      {"name": "Carol", "photoUrl": None}, uid=CAROL), False)
    seed()
    check("member cannot drop another from the map",
          patch("groups/g1", {"members": {BOB: {"name": "Bob"}}},
                uid=BOB), False)
    seed()
    check("a stranger cannot add themselves to the map alone",
          patch("groups/g1", {"members": {ALICE: {"name": "Alice"},
                                          BOB: {"name": "Bob"},
                                          CAROL: {"name": "Carol"}}},
                uid=CAROL), False)

    print("\ngroups — leaving")
    seed()
    check("member removes themselves",
          patch("groups/g1", {"memberIds": [ALICE],
                              "members": {ALICE: {"name": "Alice"}}}, uid=BOB), True)
    seed()
    check("member cannot remove somebody else",
          patch("groups/g1", {"memberIds": [BOB],
                              "members": {BOB: {"name": "Bob"}}}, uid=BOB), False)

    print("\nsections and points")
    check("member reads a section", get("groups/g1/sections/s1", uid=BOB), True)
    check("non-member cannot read a section",
          get("groups/g1/sections/s1", uid=CAROL), False)
    check("member reads a point", get("groups/g1/points/p1", uid=BOB), True)
    check("non-member cannot read a point",
          get("groups/g1/points/p1", uid=CAROL), False)
    check("member adds a point as themselves",
          put("groups/g1/points/p2",
              {"sectionId": "s1", "title": "Market", "order": 2,
               "createdBy": BOB, "createdAt": "2026-01-02T00:00:00Z",
               "done": False, "commentCount": 0}, uid=BOB), True)
    check("member cannot add a point as somebody else",
          put("groups/g1/points/p3",
              {"sectionId": "s1", "title": "Forged", "order": 3,
               "createdBy": ALICE, "createdAt": "2026-01-02T00:00:00Z",
               "done": False, "commentCount": 0}, uid=BOB), False)
    check("member ticks a point as themselves",
          patch("groups/g1/points/p1", {"done": True, "doneBy": BOB}, uid=BOB), True)
    seed()
    check("member cannot tick a point in somebody else's name",
          patch("groups/g1/points/p1", {"done": True, "doneBy": ALICE},
                uid=BOB), False)
    check("member cannot rewrite who added a point",
          patch("groups/g1/points/p1", {"createdBy": BOB}, uid=BOB), False)
    check("non-member cannot add a point",
          put("groups/g1/points/p9",
              {"sectionId": "s1", "title": "Nope", "order": 9,
               "createdBy": CAROL, "createdAt": "2026-01-02T00:00:00Z",
               "done": False, "commentCount": 0}, uid=CAROL), False)

    print("\ncomments")
    check("member reads a comment",
          get("groups/g1/points/p1/comments/c1", uid=BOB), True)
    check("non-member cannot read a comment",
          get("groups/g1/points/p1/comments/c1", uid=CAROL), False)
    check("member edits their own comment",
          patch("groups/g1/points/p1/comments/c1", {"text": "Edited"},
                uid=BOB), True)
    seed()
    check("member cannot edit another member's comment",
          patch("groups/g1/points/p1/comments/c1", {"text": "Not mine"},
                uid=ALICE), False)

    print("\npoints — assigning and reacting")
    seed()
    check("a member assigns a point to somebody",
          patch_field("groups/g1/points/p1", "assignedTo", BOB, uid=BOB), True)
    seed()
    check("a non-member cannot assign",
          patch_field("groups/g1/points/p1", "assignedTo", CAROL, uid=CAROL), False)
    seed()
    check("a member reacts as themselves",
          patch_field("groups/g1/points/p1", f"reactions.{BOB}", "🎉", uid=BOB), True)
    seed()
    check("a member changes their own reaction",
          patch_field("groups/g1/points/p1", f"reactions.{BOB}", "😀", uid=BOB), True)
    seed()
    check("a member cannot react under another name",
          patch_field("groups/g1/points/p1", f"reactions.{ALICE}", "💀", uid=BOB), False)
    seed()
    check("a non-member cannot react",
          patch_field("groups/g1/points/p1", f"reactions.{CAROL}", "😀", uid=CAROL), False)
    seed()
    check("a member cannot rewrite who added the point",
          patch_field("groups/g1/points/p1", "createdBy", BOB, uid=BOB), False)

    print("\ncomments — the whole batch a comment really sends")
    seed()
    check("a member comments", commit(comment_writes(BOB, "Bring cash"), uid=BOB), True)
    seed()
    check("an emoji-only comment",
          commit(comment_writes(BOB, "😀🎉"), uid=BOB), True)
    seed()
    check("a non-member cannot comment",
          commit(comment_writes(CAROL, "hi"), uid=CAROL), False)
    seed()
    check("a member cannot comment under another name",
          commit(comment_writes(BOB, "hi", author=ALICE), uid=BOB), False)

    print("\ninvites")
    check("anybody reads a live invite",
          get("invites/GOA4K2", uid=CAROL), True)
    check("nobody can list invites",
          request("GET", "invites", uid=CAROL), False)

    # Whoever joins bumps the preview, because the owner is not there to
    # do it and the next person should not be told the group is emptier
    # than it is. Those two fields and no others.
    seed()
    check("a member bumps the joined count and names",
          patch("invites/GOA4K2", {"preview": {"name": "Goa, December",
                                               "joined": 3,
                                               "maxPeople": 4,
                                               "memberNames": ["Alice", "Bob", "C"]}},
                uid=BOB), True)
    seed()
    check("a member cannot raise the cap through the invite",
          patch("invites/GOA4K2", {"preview": {"name": "Goa, December",
                                               "joined": 2,
                                               "maxPeople": 50,
                                               "memberNames": ["Alice", "Bob"]}},
                uid=BOB), False)
    seed()
    check("a member cannot rename the group through the invite",
          patch("invites/GOA4K2", {"preview": {"name": "Mine now",
                                               "joined": 2,
                                               "maxPeople": 4,
                                               "memberNames": ["Alice", "Bob"]}},
                uid=BOB), False)
    seed()
    check("a stranger cannot touch the preview",
          patch("invites/GOA4K2", {"preview": {"name": "Goa, December",
                                               "joined": 3,
                                               "maxPeople": 4,
                                               "memberNames": ["Alice", "Bob", "C"]}},
                uid=CAROL), False)
    seed()
    check("a member cannot switch the invite off",
          patch("invites/GOA4K2", {"active": False}, uid=BOB), False)

    print("\nprofiles — push tokens")
    seed()
    check("you store a token on your own profile",
          patch_field(f"users/{ALICE}", "pushTokens", {"tok_a": True}, uid=ALICE), True)
    seed()
    check("you cannot store one on somebody else's",
          patch_field(f"users/{BOB}", "pushTokens", {"tok_b": True}, uid=ALICE), False)
    seed()
    check("you cannot read another person's tokens",
          get(f"users/{BOB}", uid=ALICE), False)
    seed()
    check("no junk keys alongside them",
          patch_field(f"users/{ALICE}", "isAdmin", True, uid=ALICE), False)

    print("\nview links")
    check("anybody reads a live share", get("shares/tok_on", uid=CAROL), True)
    check("nobody reads a switched-off share",
          get("shares/tok_off", uid=CAROL), False)
    check("a non-member cannot list shares",
          request("GET", "shares", uid=CAROL), False)
    # Deleting a group and opening the share screen both look the link
    # up by groupId, so a member has to be able to query for it.
    check("a member reads their group's switched-off link",
          get("shares/tok_off", uid=BOB), True)
    check("a non-member cannot read a switched-off link",
          get("shares/tok_off", uid=CAROL), False)
    check("member updates a share",
          patch("shares/tok_on", {"active": False}, uid=BOB), True)
    seed()
    check("non-member cannot update a share",
          patch("shares/tok_on", {"active": False}, uid=CAROL), False)

    print("\nprofiles")
    check("you read your own profile", get("users/alice", uid=ALICE), True)
    check("you cannot read someone else's profile",
          get("users/alice", uid=BOB), False)
    check("nobody can list the user directory",
          request("GET", "users", uid=ALICE), False)


if __name__ == "__main__":
    run()
    print(f"\n{PASSED} passed, {len(FAILED)} failed")
    for name in FAILED:
        print(f"  - {name}")
    sys.exit(1 if FAILED else 0)
