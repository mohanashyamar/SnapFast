# Private circles

Circles are optional. SnapFast works with no account and no network. A circle is 1 to 12 people in the existing `snapfast-staging` Firebase project. There is no leaderboard. Gentle mode does not show a count of people or cheers.

Members publish only a pulse: `share` is `off`, `fasting`, `finished`, or `both`, and `status` is `quiet`, `fasting`, or `finished`. The screen shows that as not shared, fasting, or resting. The rules reject any other field, so weight, meals, and photos cannot be written. A cheer is `kind: cheer`, plus an optional preset phrase, a light reaction word, and a note of at most 80 letters. A profane note is refused. Twelve cheers an hour is the limit, kept on `rates/{uid}`. A missed challenge day stays on the phone and is never a fail.

A cheer that the circle accepts earns the Circle Friend pebble. If the circle cannot be reached, the cheer waits on the phone and the pebble stays locked. A build with no Firebase project shows the offline sentence and does not pretend a cheer was sent.

## Data

```
circles/{id}                         ownerUid, name, inviteCode, memberCount
circles/{id}/members/{uid}           uid, name
circles/{id}/pulses/{uid}            share, status
circles/{id}/cheers/{id}             fromUid, toUid, kind, optional phrase, reaction, note, at
circles/{id}/rates/{uid}             count, window
circles/{id}/reports/{id}            fromUid, targetUid, note
invites/{code}                       circleId, ownerUid, expiresAt, uses
inviteHolds/{uid}                    count, window
memberships/{uid}                    circleId
blocks/{uid}/targets/{other}        uid
```

An invite code is twenty letters. A friend pastes `circleId-code`. The code expires after seven days and can be redeemed eleven times. One account can redeem five times an hour. Nobody can read or list `invites`, including the owner. The rules look the code up when it is redeemed. `users/{uid}` is still only the encrypted backup, and anonymous sign-in cannot read it.

Leave deletes that person's member row, pulse, cheers, rate, and membership. Cheers they sent and cheers sent to them both go. Delete my data also deletes the reports they wrote, their blocks, and their invite hold. If they own the circle, the invite goes too. Deleting the account runs that same cleanup before the login is removed. A report someone else wrote stays for the project owner, who can read it with the Admin SDK. The app cannot list other people's reports.

## Rules

`firestore.rules` is the source. Deploy it only when you mean to replace the rules already on staging:

```
npx -y firebase-tools@latest deploy --only firestore:rules --project snapfast-staging
```

Check them first:

```
cd firestore
npm install
npm test
```

That starts the Firestore emulator and runs `rules.test.js`. Java is required.

## Auth

Anonymous sign-in is already enabled on `snapfast-staging`. Email link is optional. In Authentication → Sign-in method, enable Email link, and authorize the continue domain. Build with:

```
--dart-define=CIRCLE_EMAIL_LINK_URL=https://your-host.example/circles
--dart-define=CIRCLE_ANDROID_PACKAGE=com.snapfast.app.staging
```

Until `CIRCLE_EMAIL_LINK_URL` is an https address, the app does not send a link. The circle screen then says the link needs a continue address. Anonymous sign-in still works when Firebase is configured. A build with no Firebase values never contacts the network for a circle.

## Challenges

A 7, 14, or 30 day challenge stays in settings on the phone. A day that is not marked is slate `#6B7785`. It does not reset the other days. "With a circle" only publishes the fasting signal the person already chose. It does not upload the challenge.
