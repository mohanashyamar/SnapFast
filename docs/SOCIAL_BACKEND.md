# Social: what ships in 0.7 and the backend design for groups

## What ships now (no server)
- **Share cards**: Journey → "Share my progress" draws a 1080×1350 PNG on the device (streak ring, fasts completed and longest fast, footer) and opens the Android share sheet through a FileProvider (`cache/share/`). No data leaves the phone unless the user shares it.
- **Friend invites**: "Invite a friend" shares a text with an 8-character code and a Play Store link:
  `https://play.google.com/store/apps/details?id=com.snapfast.app&referrer=utm_source%3Dinvite%26utm_content%3D<CODE>`.
  The code is random and not linked to an account. It does nothing yet. Once a backend exists, the Play Install Referrer API can read it on first launch so the two people can be connected.

## Not built: private groups and challenges
These need accounts and a server. The proposed design:

| Piece | Choice | Why |
|---|---|---|
| Auth | Firebase Auth (Google Sign-In + anonymous upgrade) | No passwords to store; anonymous users can try first |
| Store | Cloud Firestore | Offline cache, realtime listeners, security rules |
| Server logic | Cloud Functions (TypeScript) | Validates invite redemption and challenge scoring |
| Push | FCM | "Your friend finished their fast" nudges (opt-in) |

### Data model (Firestore)
```
users/{uid}            displayName, avatarColor, createdAt          (no health data)
groups/{gid}           name, ownerUid, memberUids[≤20], inviteCode, createdAt
groups/{gid}/feed/{id} uid, type: "fast_done"|"streak"|"badge", value, at
challenges/{cid}       gid, kind: "fasts_in_days"|"streak", goal, startDay, endDay
challenges/{cid}/progress/{uid}  count, updatedAt
invites/{code}         gid?, inviterUid, expiresAt, uses
```
### Privacy rules
- Only **events the user chooses to share** are uploaded: "fast done (hours)", "streak N", "badge X". No meals, photos, weight, cycle or pregnancy data is ever sent.
- Security rules: a user can read a group only if `request.auth.uid in resource.data.memberUids`; feed writes only with `uid == request.auth.uid`; groups are capped at 20 members.
- Leaving a group deletes that user's feed items; deleting the account deletes `users/{uid}` and all of the user's items (a Cloud Function triggered on auth delete).
- Data Safety form would need updating: "App activity, shared with other users you choose".

### Flow
1. A creates a group and gets `inviteCode`; shares the link (same format as today).
2. B installs; the Install Referrer gives the code; after sign-in a Function `redeemInvite(code)` adds B to `memberUids`.
3. When a fast ends, the app (if the user has turned on "share to group") writes one feed event; a Function updates challenge progress and sends FCM to members who opted in.

Rough effort: 2–3 weeks for one developer, plus a privacy review. Cost on the Firebase free tier is about zero below a few thousand daily users.
