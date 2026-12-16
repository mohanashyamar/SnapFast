/// Play-side checks that can be read from the repo without a device.
class ReleaseAudit {
  const ReleaseAudit._();

  static const blockedPermissions = [
    'android.permission.QUERY_ALL_PACKAGES',
    'android.permission.READ_SMS',
    'android.permission.RECEIVE_SMS',
    'android.permission.READ_CONTACTS',
    'android.permission.ACCESS_FINE_LOCATION',
    'android.permission.ACCESS_BACKGROUND_LOCATION',
    'android.permission.READ_CALL_LOG',
  ];

  static List<String> manifestIssues(String xml) {
    final issues = <String>[];
    if (!xml.contains('android.permission.INTERNET')) issues.add('INTERNET');
    if (!xml.contains('android.permission.CAMERA')) issues.add('CAMERA');
    if (!xml.contains('android.permission.RECORD_AUDIO')) issues.add('RECORD_AUDIO');
    if (!xml.contains('android.hardware.camera" android:required="false"')) issues.add('camera-optional');
    if (!xml.contains('android:windowSoftInputMode="adjustResize"')) issues.add('adjustResize');
    if (!xml.contains('android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver"')) {
      issues.add('boot-receiver');
    }
    if (!xml.contains('android.permission.RECEIVE_BOOT_COMPLETED')) issues.add('boot');
    if (!xml.contains('android.permission.SCHEDULE_EXACT_ALARM')) issues.add('exact-alarm');
    if (!xml.contains('android.intent.action.MY_PACKAGE_REPLACED')) issues.add('package-replaced');
    if (!xml.contains('android:allowBackup="false"')) issues.add('allowBackup');
    if (!xml.contains('android:dataExtractionRules="@xml/data_extraction_rules"')) issues.add('extraction');
    if (!xml.contains('android:fullBackupContent="@xml/backup_rules"')) issues.add('fullBackup');
    for (final name in blockedPermissions) {
      if (xml.contains(name)) issues.add(name);
    }
    return issues;
  }

  static List<String> releaseBuildIssues(String gradle) {
    final issues = <String>[];
    if (!gradle.contains('isMinifyEnabled = true')) issues.add('minify');
    if (!gradle.contains('isShrinkResources = true')) issues.add('shrink');
    if (!gradle.contains('proguard-android-optimize.txt')) issues.add('proguard');
    if (!gradle.contains('A prod release needs SNAPFAST_KEYSTORE')) issues.add('keystore');
    if (!gradle.contains('signingConfigs.getByName("debug")')) issues.add('staging-sign');
    return issues;
  }
}
