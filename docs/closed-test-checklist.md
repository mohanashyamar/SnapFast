# Closed test

A new personal Play Console account has to run a closed test before production. Google's rule is at least 12 testers opted in for 14 days in a row. Invite a few more than 12, so a dropout does not end the run. This file is the checklist. It does not start the test for you.

## Before you open the track

- [ ] Create the monthly and yearly base plans on `snapfast_premium`, and the one-time product `snapfast_lifetime`, in Play Console. The app reads those ids from config and shows the store's price. It does not ship a price of its own.
- [ ] Ramadan times stay available without Pro. Confirm that on a tester phone.
- [ ] Add a license-test account so you can buy without a real charge.
- [ ] Publish `docs/privacy.md` and fill Data safety from `docs/play-data-safety.md`.
- [ ] Production Worker uses `APP_CHECK_VERIFY=true`. Register a debug token before a staging build calls it. See `docs/app-check.md`.
- [ ] Upload an app bundle built from the release you want testers to use. A staging APK is not the Play artifact.

## Testers

- [ ] Create a closed testing track and an email list.
- [ ] Invite at least 14 people. Ask them to opt in and open the app on day one.
- [ ] Keep the track open for 14 days. Testers who drop out do not count for that day.
- [ ] Add a feedback link in the release notes. A short form is enough: what felt confusing, what felt unkind, what broke.

## Store listing, humble

Short description

A quiet fasting timer and meal log. Missed days are not marked as failures.

Full description

SnapFast is a fasting timer and a meal log for people who want the numbers to be optional.

You can photograph a meal, describe it, say it, or scan a label. Estimates are guesses you can edit. They are not medical advice.

Gentle mode hides the figures and keeps fasts shorter. Faith mode stays plain: no points and no religious pictures. Ramadan times stay free.

A missed day is shown in slate. There is no streak to buy back.

Pro, if you want it, is a monthly or yearly subscription, or a one-time lifetime purchase. The price is the one Play shows. There are no ads.

## After 14 days

- [ ] Read the form before you answer production-access questions.
- [ ] Fix crashes testers actually hit. Do not add features during the 14 days unless a tester is blocked.
