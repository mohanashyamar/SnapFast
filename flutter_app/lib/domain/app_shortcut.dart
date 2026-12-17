/// Long-press actions on the Android icon, plus home-widget confirms.
enum SnapShortcut { start, end, snap, water, confirmStart, confirmEnd, openHome }

class SnapShortcuts {
  const SnapShortcuts._();

  static SnapShortcut? parse(String? raw) => switch (raw) {
        'start' => SnapShortcut.start,
        'end' => SnapShortcut.end,
        'snap' => SnapShortcut.snap,
        'water' => SnapShortcut.water,
        'confirm-start' => SnapShortcut.confirmStart,
        'confirm-end' => SnapShortcut.confirmEnd,
        'open-home' => SnapShortcut.openHome,
        _ => null,
      };
}
