# SnapFast privacy

This page is the honest description of the 2.8 app. It is a draft for a lawyer before you publish it. It replaces the older line that said meal analysis stayed on the device.

## What stays on the phone

Meals, fasts, water, weight, custom foods, lessons, the starter plan, and settings stay on the phone. An encrypted backup leaves the phone only if you sign in and tap Back up. SnapFast cannot read that backup. A lost passphrase cannot be recovered.

## What can leave the phone

If you agree, these go to SnapFast's vision proxy and then to a cloud model (xAI Grok, unless you have selected another analyzer) so the app can estimate a meal:

- a meal photo
- a typed description of a meal
- the transcript of a voice description
- a nutrition-label photo

SnapFast's proxy does not store the photo, the transcript, or the label. The model may keep the request for a limited time under its own policy. Zero-data retention is a setting on the SnapFast model account and is not a promise until that account has it turned on.

Barcode lookup sends the barcode to a food database. It does not send a photo.

Purchases are handled by Google Play or the App Store. SnapFast sees whether Pro is active. It does not see your card. The price you see is the store's price.

App Check sends a device-integrity token with vision calls when Firebase is configured. It is not your name.

## What is not collected

There are no ads. The log is not sold. A missed day is not uploaded by itself. Declining the estimate keeps the photo, the words, and the label on the phone, and you can log by hand.

## Not medical advice

Estimates, lessons, drink notes, and fasting stages are general information. They are not a diagnosis or a prescription.
