# Coach

Coach is a SnapFast Pro chat. It is not medical advice.

The app sends one message at a time to `POST /coach` on the vision proxy. The proxy adds a fixed system prompt: humble, supportive, no medical claims, and a redirect to a doctor or a counsellor for a health condition, pregnancy, an eating disorder, or medication. The proxy does not store the message. History stays in a file on the phone and can be cleared. It is not part of the encrypted backup.

Before the model is called, both the phone and the proxy check the message. Eating-disorder language returns a support note and is not sent to the model. Pregnancy, medication, and diagnosis language returns a note that a clinician is the right person. Neither note includes a phone number.

A short summary of today's fast and meal names is included only after the person agrees. Photos, voice, calories, weight, and age are not included. Gentle mode strips digits from the reply. Faith mode replaces a reply that uses religious wording with a neutral line.

The phone allows 12 user messages a day. The proxy keeps its own daily counter, separate from the meal-scan quota. Both are per person.

Redeploy the vision worker before the chat can succeed against production. The app shows a calm locked screen until Pro is on.
