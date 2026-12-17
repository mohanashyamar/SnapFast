# Companion

The companion is a free chat for fasting, food and meals, water, sleep, mood, and the signed-in user's own log. It is not a general assistant. Pro Coach stays on its own route.

## Version

2.39.0 (81). The latest `v1.3-wip` base is 2.38.0 (80), which includes gamification, food capture, onboarding and the fasting calendar, Health Connect, and Android home widgets. The companion version sits on top of that base.

## Data flow

1. The topic gate runs on the phone. Safety, prompt injection, and questions about someone else's data stop here. An off-topic question gets one polite line and is never sent.
2. When the person is signed in, has opted in, and the question is in scope, the app calls the `companion` Cloud Function with `{text}` only.
3. The function checks the Firebase ID token and App Check. The uid comes from `context.auth.uid`. A uid in the body is ignored.
4. The function reads that uid's Firestore log (`users/{uid}/profile`, `plan`, `fasts`, `meals`, `water`, `reflections`), builds a context object inside the request, and calls Gemini Flash with no tools.
5. The reply is JSON `{answer, topic, suggestion?}`. The phone validates it. Medical claims, off-topic topics, digits in Gentle mode, and religious wording in Faith mode are replaced with a safe line. They are not replaced with a canned meal answer.
6. A plan id of `12:12` or `14:10` is only a suggestion. It is saved when the person taps Confirm, and only if that protocol is allowed. `14:10` is not offered when the current plan is already `12:12`.

There is no offline pack. If the phone has no connection, or the callable fails because it is offline, the chat shows "Connect to the internet to ask your companion." The person can send again. The empty state says "Private to your log".

## Privacy

- Context is built per request. There is no module-level cache and no shared conversation memory.
- Quota lives at `users/{uid}/quota/companion`, in a transaction, before the model call: 30 calls a day and 3000 cost units at 100 units a call.
- Logs store a hash of the uid (first 16 hex of SHA-256). They do not store names, emails, or meal text.
- Chat history is `users/{uid}/companion/*` (the client may read and delete; the function writes) plus a local file. Account delete and the one-tap clear remove it.
- Profile documents may include `dayStartMs` so "today" follows the civil calendar. They do not include a name, email, or photo.
- Anonymous handoff uses a one-time merge token. The body uid is ignored. Only that token's `fromUid` is copied into the signed-in uid.

## Scope and safety

In scope: fasting, food and meals, water, sleep, mood, and the user's own log. Indian vegetarian and non-vegetarian food is understood by the model, from the signed-in log.

Safety (diabetes, pregnancy, under 18, medication, eating disorder, long or dry fasts) returns a doctor note and does not call the model. A profile that is pregnant or under 18 skips the model. The companion never encourages a longer fast.

Gentle mode hides digits. Faith mode has no religious imagery or wording. Missed items use the pause slate `#6B7785`.

## Rules

`users/{uid}` and backup chunks stay as they were: non-anonymous, and anonymous clients still cannot read backup. Companion collections are named explicitly. A client can write only their own log shapes. Quota and companion messages are not client-writable.
