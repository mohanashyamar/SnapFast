/// Calm guidance when a platform surface is missing, denied, or empty.
class PlatformGuidance {
  const PlatformGuidance._();

  static const healthMissing = 'Health Connect is not on this phone. SnapFast keeps working without it.';
  static const healthNeedsUpdate = 'Health Connect needs an update before sync can start. Your logs stay on this phone until then.';
  static const healthReady = 'Health sync is ready.';
  static const healthDenied = 'Health permission is off. Nothing is shared until you allow it.';
  static const healthDisconnected = 'Health sync is off. Your logs stay on this phone.';
  static const healthEmpty = 'Nothing new to sync yet. Meals, water, and weight will move once they are logged.';
  static const healthEmptyQuiet = 'Nothing new to share yet. Your day stays on this phone.';
  static const healthSyncedQuiet = 'Sync finished. Your logs are up to date.';

  static const backupSignedOut = 'Sign in with email or Google before a backup. Anonymous sign-in cannot write one.';
  static const backupPassword = 'Choose a password of at least eight characters. It stays on this phone.';
  static const backupSaved = 'Backup saved.';
  static const backupEmptySaved = 'Settings saved. There were no meals or fasts yet.';
  static const backupRestoreSignedOut = 'Sign in with email or Google before restore.';
  static const backupRestored = 'Backup restored. Meals, fasts, water, weight, and settings are back.';
  static const backupEmptyRestored = 'That backup had no meals, fasts, water, or weight. Settings were brought back.';
  static const backupNothing = 'That backup was empty. Nothing was changed.';
  static const backupCorrupt = 'That file could not be read. Nothing was changed. Save a fresh backup and try that file.';
  static const backupIncompatible = 'That backup is from a different SnapFast version. Nothing was changed.';
  static const backupPasswordMismatch = 'That password did not open the backup. Nothing was changed.';
  static const backupLocalMissing = 'No saved JSON was found on this phone. Save JSON and CSV first.';
  static const exportSaved = 'Saved JSON, meals, fasts, and water in the app documents folder.';
  static const exportEmpty = 'Nothing is logged yet. An empty export was saved so the folder is ready.';
  static const exportFailed = 'Could not save the export.';

  static const remindersDenied = 'Notification permission is off. Reminders stay quiet until you allow them.';
  static const remindersOff = 'Reminders are off. SnapFast still keeps your day on this phone.';
  static const remindersOn = 'Reminders are on. They wait outside quiet hours.';
  static const remindersHint = 'If notifications are blocked, reminders stay off and SnapFast still runs quietly.';

  static const onboardingHealth = 'This is an acknowledgement, not a diagnosis. You can continue once it is checked.';
  static const onboardingSkipBody = 'Body details can wait. Calm defaults stay in place, and you can add them later.';
  static const onboardingUnclearBody = 'Those details did not read clearly, so calm defaults stay in place.';
  static const onboardingSignInMissing = 'Sign-in is not set up in this build. You can keep using SnapFast on this phone.';

  static String healthEmptyFor({required bool gentle, required bool faith}) => gentle || faith ? healthEmptyQuiet : healthEmpty;

  /// Home-screen and watch line. Calm tones leave out percents and scores.
  static String widgetLine({
    required bool calm,
    required bool inWindow,
    required String protocol,
    required double progress,
  }) {
    if (calm) return inWindow ? 'Eating window' : 'Fasting quietly';
    final pct = (progress.clamp(0, 1) * 100).round();
    return inWindow ? '$protocol · eating' : '$protocol · $pct%';
  }

  static String healthSynced({required int count, required bool gentle, required bool faith}) {
    if (count <= 0) return healthEmptyFor(gentle: gentle, faith: faith);
    if (gentle || faith) return healthSyncedQuiet;
    return 'Synced $count records.';
  }
}
