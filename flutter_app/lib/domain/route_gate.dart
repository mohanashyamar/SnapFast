import '../debug_log.dart';

/// Decides where a location goes. Unknown paths stay unmatched so the router can show a missing page.
class RouteGate {
  const RouteGate._();

  static const missing = 'That page is not here.';

  static bool known(String location) {
    const exact = {'/onboarding', '/today', '/journal', '/progress', '/timer', '/snap', '/me', '/companion'};
    if (exact.contains(location)) return true;
    return location.startsWith('/me/');
  }

  /// Null means stay. An unknown path then reaches the missing page instead of Today.
  static String? redirect({required bool onboarded, required String location}) {
    if (!onboarded && location != '/onboarding') return '/onboarding';
    if (onboarded && location == '/onboarding') return '/today';
    return null;
  }
}

/// Paths that did not match a page. The query string is dropped so tokens stay out of the log.
class RouteLog {
  const RouteLog._();

  static final seen = <String>[];

  static void missing(String path) {
    final clean = path.split('?').first;
    seen.add(clean);
    debugPath(clean);
  }

  static void resetForTest() => seen.clear();
}
