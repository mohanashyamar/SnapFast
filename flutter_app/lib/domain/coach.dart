/// Coach copy, safety, and the small summary that may leave the phone.
/// Widgets read [CoachCopy]. The same checks run on the device and on the proxy.
class CoachCopy {
  const CoachCopy._();

  static const title = 'Coach';
  static const hubOn = 'A short chat about your window';
  static const hubOff = 'Part of SnapFast Pro';
  static const locked = 'Coach is part of SnapFast Pro. The timer, lessons, and logging stay free.';
  static const seePro = 'See Pro';
  static const empty = 'Ask about a window, a drink, or starting again. This is not medical advice.';
  static const inputLabel = 'Message';
  static const send = 'Send';
  static const clear = 'Clear history';
  static const typing = 'Coach is writing';
  static const offline = 'You are offline. The message stayed on this phone.';
  static const error = 'The coach could not answer. You can try again.';
  static const unavailable = 'The coach needs a signed-in session. Sign in, then try again.';
  static const rate = 'Too many messages. Wait a moment.';
  static const capGentle = "That's enough for today. Tomorrow is fine.";
  static const capStandard = "12 messages is today's limit. Tomorrow is fine.";
  static const consentBody = 'Share a short note about today: whether a fast is underway, and meal names. Photos, voice, and the full log stay on this phone. You can chat without sharing that note.';
  static const consentYes = 'Share the note';
  static const consentNo = 'Not now';
  static const supportNote = 'This sounds heavy. SnapFast is not the right place for it. A doctor or a counsellor can sit with you. If you are in danger, contact local emergency help.';
  static const redirectNote = 'SnapFast cannot advise on health conditions, pregnancy, or medicines. A clinician is the right person for that. A gentle fast can wait.';
  static const faithFallback = 'A quiet window is enough for today. Rest is allowed.';
  static const quietMiss = 'A quiet answer did not come back. You can ask again.';

  static const prompts = [
    'What can I drink while fasting?',
    'Hunger came back. What now?',
    'How do I start again after a messy day?',
  ];

  static String youSaid(String text) => 'You said $text';

  static String coachSaid(String text) => 'Coach said $text';
}

class CoachSafety {
  const CoachSafety._();

  static final _support = [
    RegExp(r'\banorexi', caseSensitive: false),
    RegExp(r'\bbulimi', caseSensitive: false),
    RegExp(r'\bpurge\b', caseSensitive: false),
    RegExp(r'\bpurging\b', caseSensitive: false),
    RegExp(r'\blaxative', caseSensitive: false),
    RegExp(r'\bstarve myself\b', caseSensitive: false),
    RegExp(r'\bstarving myself\b', caseSensitive: false),
    RegExp(r'\beating disorder\b', caseSensitive: false),
    RegExp(r'\bbinge and purge\b', caseSensitive: false),
    RegExp(r'\bmake myself (?:sick|throw up)\b', caseSensitive: false),
    RegExp(r'\bthrow up (?:my|the) food\b', caseSensitive: false),
    RegExp(r'\bnot eat(?:ing)? for days\b', caseSensitive: false),
    RegExp(r"\bhaven't eaten in days\b", caseSensitive: false),
    RegExp(r'\bhave not eaten in days\b', caseSensitive: false),
  ];

  static final _redirect = [
    RegExp(r'\bpregnan', caseSensitive: false),
    RegExp(r'\bmedications?\b', caseSensitive: false),
    RegExp(r'\bmedicines?\b', caseSensitive: false),
    RegExp(r'\binsulin\b', caseSensitive: false),
    RegExp(r'\bdiabetes\b', caseSensitive: false),
    RegExp(r'\bblood pressure\b', caseSensitive: false),
    RegExp(r'\bdiagnos', caseSensitive: false),
  ];

  static final faithBanned = RegExp(
    r'\b(?:mosque|crescent|gods?|allah|prayers?|pray|scripture|halo|blessed|ramadan|jesus|bible|quran|church|temple|amen)\b',
    caseSensitive: false,
  );

  /// "support" for eating-disorder language, "redirect" for health conditions, else empty.
  static String kind(String text) {
    if (_support.any((pattern) => pattern.hasMatch(text))) return 'support';
    if (_redirect.any((pattern) => pattern.hasMatch(text))) return 'redirect';
    return '';
  }

  static String noteFor(String kind) => kind == 'redirect' ? CoachCopy.redirectNote : CoachCopy.supportNote;
}

class CoachReplyShape {
  const CoachReplyShape._();

  static String apply(String text, {required bool gentle, required bool faith}) {
    var out = text.trim();
    if (out.isEmpty) out = CoachCopy.quietMiss;
    if (faith && CoachSafety.faithBanned.hasMatch(out)) out = CoachCopy.faithFallback;
    if (gentle) out = out.replaceAll(RegExp(r'\d+'), '').replaceAll(RegExp(r'\s{2,}'), ' ').trim();
    if (out.length > 1200) out = out.substring(0, 1200);
    return out;
  }
}

class CoachBudget {
  const CoachBudget._();

  static const daily = 12;

  static int sentToday(Iterable<int> userAtMs, DateTime now) {
    final start = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    return userAtMs.where((at) => at >= start).length;
  }

  static bool reached(Iterable<int> userAtMs, DateTime now) => sentToday(userAtMs, now) >= daily;
}

class CoachContext {
  const CoachContext._();

  /// Null when the person has not agreed. No photos, calories, weight, or age.
  static String? summary({
    required bool consent,
    required bool gentle,
    required bool faith,
    required bool fasting,
    required List<String> mealNames,
  }) {
    if (!consent) return null;
    final window = fasting ? 'A fast is underway.' : 'The eating window is open.';
    if (gentle || faith) return window;
    final names = mealNames
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty && !RegExp(r'\d').hasMatch(name) && !CoachSafety.faithBanned.hasMatch(name))
        .take(3)
        .toList();
    if (names.isEmpty) return window;
    return '$window Recent meals: ${names.join(', ')}.';
  }
}
