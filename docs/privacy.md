# SnapFast privacy

This page is the honest description of the 2.36.0 app. It is a draft for a lawyer before you publish it. It replaces the older line that said meal analysis stayed on the device.

## What stays on the phone

Meals, fasts, water, weight, body measurements, custom foods, fiber, sugar, sodium, recipes, meal plans, lessons, the starter plan, challenges, and settings stay on the phone. Android automatic backup is off. The local database (`snapfast.db`) and meal photos are excluded from cloud backup and from device-transfer rules, so a phone restore does not copy them. A challenge never leaves the phone. An optional circle can share only the fasting signal you choose, such as fasting now or finished a fast today. It does not share weight, meals, or photos. You can leave or delete what you wrote. A progress PDF is made on the phone and leaves only if you share it yourself. An encrypted backup leaves the phone only if you sign in and tap Back up. SnapFast cannot read that backup. A lost passphrase cannot be recovered.

## What can leave the phone

If you agree, these go to SnapFast's vision proxy and then to a cloud model (xAI Grok, unless you have selected another analyzer) so the app can estimate a meal:

- a meal photo
- a typed description of a meal
- the transcript of a voice description
- a nutrition-label photo

SnapFast's proxy does not store the photo, the transcript, or the label. The model may keep the request for a limited time under its own policy. Zero-data retention is a setting on the SnapFast model account and is not a promise until that account has it turned on.

Pro coach sends the message you type to the same proxy and then to the model. The proxy does not store the chat. The history stays on the phone until you clear it, and it is not part of the encrypted backup. If you agree, the request can also include a short note: whether a fast is underway, and today's meal names. It does not include photos, calories, weight, or age. You can chat without that note.

Barcode lookup sends the barcode to a food database. It does not send a photo.

Purchases are handled by Google Play or the App Store. SnapFast sees whether Pro is active. It does not see your card. The price you see is the store's price.

App Check sends a device-integrity token with vision calls when Firebase is configured. It is not your name.

## What is not collected

There are no ads. The log is not sold. A missed day is not uploaded by itself. Declining the estimate keeps the photo, the words, and the label on the phone, and you can log by hand.

## Not medical advice

Estimates, lessons, drink notes, recipes, progress reports, coach replies, and fasting stages are general information. They are not a diagnosis or a prescription. A message about an eating disorder, pregnancy, a health condition, or medication is answered with a note to talk to a doctor or a counsellor. Coach does not give a phone number.
