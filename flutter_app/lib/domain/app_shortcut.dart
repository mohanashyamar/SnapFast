/// Long-press actions on the Android icon.
enum SnapShortcut { start, end, snap, water }

class SnapShortcuts {
  const SnapShortcuts._();

  static SnapShortcut? parse(String? raw) => switch (raw) {
        'start' => SnapShortcut.start,
        'end' => SnapShortcut.end,
        'snap' => SnapShortcut.snap,
        'water' => SnapShortcut.water,
        _ => null,
      };
}
