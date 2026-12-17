/// User-facing copy for the 2.8 surfaces. Widgets read these constants.
class SurfaceCopy {
  const SurfaceCopy._();

  static const lessonsTitle = 'Lessons';
  static const programTitle = 'Starter plan';
  static const drinksTitle = 'Drinks';
  static const privacyTitle = 'Privacy';
  static const lessonsIntro = 'One short read a day. Earlier ones stay open. Nothing is lost if you skip a day.';
  static const lessonsLoading = 'Opening the lessons.';
  static const lessonsFailed = 'The lessons did not open. You can try again.';
  static const lessonsEmpty = 'No lessons are bundled in this build.';
  static const lessonsRetry = 'Try again';
  static const lessonsOpen = 'Open';
  static const lessonsLater = 'Later';
  static const lessonSheet = 'Lesson';

  static const programOff = 'An optional two week walk from a shorter window toward yours.';
  static const programEmpty = 'The plan is off. It can wait.';
  static const programStart = 'Start the plan';
  static const programLeave = 'Leave the plan';
  static const programEase = 'Soften today';
  static const programHold = 'Hold this day';
  static const programResume = 'Continue';
  static const programTimer = 'Open the timer';
  static const programLesson = 'Read a lesson';
  static const programLoading = 'Looking at your days.';
  static const programFailed = 'Your days could not be read. The plan is still here.';
  static const programHeld = 'Held for now.';
  static const programDaySheet = 'This day';
  static const programToday = 'Today on the plan';
  static const programQuiet = 'A quiet earlier day';
  static const programAhead = 'A later day';

  static String programDay(int index) => 'Day $index of 14';

  static String programDayMissed(int index) => 'Day $index of 14, not logged';

  static const drinksKept = 'Usually kept';
  static const drinksBreak = 'May break a fast';

  static const privacyStaysTitle = 'What stays on this phone';
  static const privacyStaysBody = 'Meals, fasts, water, weight, lessons, and settings stay on this phone. This phone\'s automatic backup does not copy the log or meal photos. An encrypted backup leaves only if you choose it. SnapFast cannot read that backup.';
  static const privacyLeavesTitle = 'What can leave';
  static const privacyLeavesBody = 'If you agree, a meal photo, typed description, voice transcript, or nutrition-label photo is sent to SnapFast\'s nutrition proxy and then to a cloud model (Grok, from xAI) for an estimate. A saved photo stays on this phone for the journal and is removed when you delete the meal. The proxy does not store the photo or the transcript. The request asks the provider not to keep the photo, and that zero-data retention stays off until it is enabled on the SnapFast xAI account. Until then the provider may keep a meal photo for about 30 days. If this build has Firebase, agreeing can create an anonymous id on this phone so the free-scan quota can be counted. Coach messages go to the same proxy and are not stored there. A short note about today\'s fast and meal names is included only if you agree. The chat stays on this phone. Barcode lookup uses a food database. Purchases are handled by the store, which shows its own price. SnapFast Pro is stored only after the server verifies the receipt.';
  static const privacyCrashTitle = 'Crash reports';
  static const privacyCrashBody = 'Crash reports stay off until you turn them on in Appearance. A report can leave this phone. It does not include your name, email, meals, or photos. This build sends nothing when no reporting address is set.';
  static const privacyNotTitle = 'What is not collected';
  static const privacyNotBody = 'There are no ads and no sale of your log. A missed day is not sent anywhere. You can decline AI estimates and still log by hand. This is not medical advice.';

  static const consentTitle = 'Before an estimate';
  static const consentBody = 'A photo, a typed meal, a voice transcript, or a label photo goes to SnapFast\'s nutrition proxy, then to a cloud model (Grok, from xAI), for an estimate. A saved photo stays on this phone for your journal and is removed when you delete the meal. The proxy does not keep the photo. If this build has Firebase, agreeing can create an anonymous id on this phone so the free-scan quota can be counted. You can decline and log by hand.';
  static const consentAgree = 'Agree and continue';
  static const consentSkip = 'Not now';

  static const proMonthly = 'Monthly';
  static const proYearly = 'Yearly';
  static const proLifetime = 'Lifetime';
  static const proYearlyDetail = 'One payment a year';
  static const proMonthlyDetail = 'Billed each month';
  static const proLifetimeDetail = 'One payment, on this phone';
  static const proRestore = 'Restore purchases';
  static const proWaiting = 'Waiting for the store price.';
  static const proNoPlan = 'The store has no plan yet.';
  static const proPricesPending = 'Prices will show here once the store lists SnapFast Pro.';
  static const backupOffline = 'Backup is offline. This build has no account set up.';
  static const accountOffline = 'Account deletion is offline. This build has no account set up.';
  static const accountMissing = 'There is no account to delete.';
  static const accountFailed = 'The account could not be deleted. Nothing on this phone was cleared.';
  static const accountDeleted = 'The account is deleted, and the log on this phone is cleared.';
  static const accountRecent = 'Sign in again, then delete the account. The last sign-in has to be from the past five minutes.';
  static const accountHandoff = 'This phone\'s log belongs to another account. Confirm before sending it with this sign-in.';
  static const restBanner = 'Resting. Reminders are paused.';
  static const restResume = 'Resume';
  static const restStart = 'Rest';
  static const crashReports = 'Crash reports';
  static const crashReportsOn = 'Off until you turn this on. A report leaves out your name, email, and log.';
  static const crashReportsOff = 'This build has no crash reporting set up.';
  static const fastComplete = 'Fast complete';
  static const proNote = 'Pro is the snapfast_premium subscription, with monthly and yearly plans, plus a one-time snapfast_lifetime purchase. The price is the store price. Ramadan times stay free. There are no ads.';
  static const proPreview = 'Staging Pro preview';
  static const proPreviewNote = 'Staging and debug only. Unlocks 30-day charts and premium palettes. No charge and no ads.';
}
