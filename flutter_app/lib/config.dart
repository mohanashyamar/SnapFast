/// Flutter `pubspec.yaml` version. About and Me read this so the label cannot drift.
class AppRelease {
  const AppRelease._();

  static const name = '2.39.0';
  static const code = 81;
  static const label = '$name+$code';
}

/// Values come from `--dart-define` or `--dart-define-from-file`.
/// A missing Firebase field leaves the account card signed-out and the app usable.
class AppConfig {
  const AppConfig._();

  static const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const appCheckDebug = bool.fromEnvironment('APP_CHECK_DEBUG');
  static const flavor = String.fromEnvironment('FLUTTER_APP_FLAVOR');
  static const stagingDefine = bool.fromEnvironment('STAGING');
  static bool get staging => flavor == 'staging' || stagingDefine;
  static const nutritionUrl = String.fromEnvironment(
    'NUTRITION_API_URL',
    defaultValue: 'https://snapfast-vision.snapfast-mohanashyam.workers.dev',
  );

  static bool get firebaseConfigured =>
      projectId.isNotEmpty && appId.isNotEmpty && apiKey.isNotEmpty && senderId.isNotEmpty;

  static bool get nutritionConfigured => nutritionUrl.startsWith('https://');

  /// Play Console product ids. Override with --dart-define when the console ids differ.
  static const subscriptionProductId = String.fromEnvironment('BILLING_SUBSCRIPTION_ID', defaultValue: 'snapfast_premium');
  static const lifetimeProductId = String.fromEnvironment('BILLING_LIFETIME_ID', defaultValue: 'snapfast_lifetime');

  /// Continue URL for circle email-link sign-in. Empty keeps that path off.
  static const emailLinkUrl = String.fromEnvironment('CIRCLE_EMAIL_LINK_URL');

  /// Empty unless the build passes `--dart-define=SENTRY_DSN=...`. Never commit a DSN.
  static const sentryDsn = String.fromEnvironment('SENTRY_DSN');
  static const circleAndroidPackage = String.fromEnvironment('CIRCLE_ANDROID_PACKAGE', defaultValue: 'com.snapfast.app');
  static const circleIosBundle = String.fromEnvironment('CIRCLE_IOS_BUNDLE', defaultValue: 'com.snapfast.app');
}
