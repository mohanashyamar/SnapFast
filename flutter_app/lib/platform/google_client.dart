class SnapGoogleException implements Exception {
  SnapGoogleException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Web OAuth client used as the Google server client id.
class GoogleClientId {
  const GoogleClientId._();

  static const missingNotice =
      'Google sign-in needs a web OAuth client. Pass --dart-define=GOOGLE_WEB_CLIENT_ID=... or add default_web_client_id from google-services.json.';

  static String resolve({required String dartDefine, String? resource}) {
    final fromDefine = dartDefine.trim();
    if (fromDefine.isNotEmpty) return fromDefine;
    return (resource ?? '').trim();
  }
}
