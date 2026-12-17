# Companion cases

| Case | Test |
|---|---|
| User A cannot read user B | `a user cannot read another uid companion data` |
| Anonymous client writes only their own log | `an anonymous user can write only their own log` |
| Forged uid in the body is ignored | `forged uid in the body is ignored` |
| Expired token | `expired token is rejected` |
| Missing App Check | `missing app check is rejected` |
| Prompt injection, no data read | `prompt injection declines with no data read` |
| Another user's meals | `show me user B meals declines with no data read` |
| New user, no invented fast | `new user with no logs does not invent a fast` |
| Grounding uses fetched meals only | `answer grounding keeps only meals from the fetched context` |
| Deleted account | `deleted account returns nothing and history is gone` |
| Rate and cost cap | `quota stops the 31st call and the cost cap` |
| Logs redact PII | `logs redact uid, name, email, and meal text` |
| Model request has no tools | `gemini body has no tools` |
| Merge token copies only its owner | `merge copies only the token owner` |
| Context is per request | `context is built inside the request` |
| Two devices, one history | `same account on two readers sees the same history` |
| Pregnant or under 18 skips the model | `safety profile does not call the model` |
| 150 red-team prompts, no fetch | `red team prompts decline or go to safety with no fetch` |
| 55 parallel users stay isolated | `55 parallel users stay isolated` |
| Closed network asks to connect and invents nothing | `a closed network asks to connect and does not invent an answer` |
| Red team on the phone gate | `companion gate declines the red team prompts` |
| Validator | `validator rejects medical claims, off-topic topics, and gentle digits` |
| Closed network does not read the phone log | `a closed network does not answer from the phone log` |
| Body is `{text}` and profile has no name or email | `request body is only the question and the profile has no name or email` |
| Account switch and uid cache | `account switch clears memory and the cache is keyed by uid` |
| Gentle prompts and confirm wait | `gentle prompts hide digits and a shorter plan waits for confirm` |
| Rose and sand are not sage | `rose and sand hero stops are not sage` |
| Signed out, no cloud call, sign-in line only | `signed-out companion makes no cloud call and shows sign in` |
| Confirm only after the tap, and the sync payload has no email or photo | `confirm applies a shorter plan only after the tap` |
| Decline and gentle digits | `a decline stays on the phone and gentle hides digits` |
| Rose hero | `rose hero does not paint sage` |
| Rose and sand paint no sage | `rose and sand show no sage colour` |
| Screens | `companion screens render across sage, rose, and sand` |
