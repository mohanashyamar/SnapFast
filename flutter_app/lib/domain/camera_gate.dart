/// What went wrong with a meal photo, without showing a platform error.
enum CameraFault { denied, deniedForever, revoked, missing, storage, capture }

class CameraGate {
  const CameraGate._();

  static const deniedMessage = 'Camera access is off. You can pick a photo instead.';
  static const deniedForeverMessage = 'Camera access is off in settings. You can pick a photo instead.';
  static const revokedMessage = 'Camera access stopped. You can try again or pick a photo.';
  static const missingMessage = 'This phone has no camera. You can pick a photo instead.';
  static const storageMessage = 'Storage is too full for a photo. You can free a little space and try again.';
  static const captureMessage = 'The photo did not save. You can try again or pick a photo.';

  static CameraFault classify(Object error, {required bool hadCamera, bool camerasFound = true}) {
    final text = error.toString();
    if (_storage(text)) return CameraFault.storage;
    if (!camerasFound || text.contains('no camera') || text.contains('cameraNotFound')) return CameraFault.missing;
    final deniedForever = text.contains('CameraAccessDeniedWithoutPrompt') || text.contains('permanentlyDenied');
    final denied = deniedForever || text.contains('CameraAccessDenied') || text.contains('denied');
    if (hadCamera && denied) return CameraFault.revoked;
    if (deniedForever) return CameraFault.deniedForever;
    if (denied) return CameraFault.denied;
    if (!hadCamera && !camerasFound) return CameraFault.missing;
    return CameraFault.capture;
  }

  static String message(CameraFault fault) => switch (fault) {
        CameraFault.denied => deniedMessage,
        CameraFault.deniedForever => deniedForeverMessage,
        CameraFault.revoked => revokedMessage,
        CameraFault.missing => missingMessage,
        CameraFault.storage => storageMessage,
        CameraFault.capture => captureMessage,
      };

  static bool _storage(String text) {
    final lower = text.toLowerCase();
    return lower.contains('enospc') || lower.contains('no space') || lower.contains('disk full') || lower.contains('too large');
  }
}
