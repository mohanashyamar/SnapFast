/// On-device gate and validator for the companion.
/// Answers come from the cloud function. This file never opens a socket.
class CompanionCopy {
  const CompanionCopy._();

  static const title = 'Companion';
  static const greeting = 'How can I help with your fast?';
  static const decline = 'I can help with fasting, food, water, sleep, mood, and your own log.';
  static const safety = 'A doctor is the right person for this. A longer fast is not the next step.';
  static const noFast = "I don't see a fast logged today.";
  static const noMeal = "I don't see a meal logged today.";
  static const noWater = "I don't see water logged today.";
  static const noLog = "I don't see that in your log.";
  static const signIn = 'Sign in to talk with the companion.';
  static const consentBody = 'The companion reads only your log, on your account. A question can be sent when you are online. No name, email, or photo is included. You can delete the chat in one tap.';
  static const consentYes = 'Continue';
  static const consentNo = 'Not now';
  static const clear = 'Delete chat';
  static const clearAsk = 'Delete this chat?';
  static const clearHint = 'The messages on this phone go away. Your log stays.';
  static const clearNo = 'Keep it';
  static const confirm = 'Confirm';
  static const confirmGentle = 'Confirm a shorter window';
  static const keepCurrent = 'Keep current';
  static const kept = 'This window stays.';
  static const shorterWindow = 'A shorter window';
  static const proposalHint = 'Nothing changes until you confirm.';
  static const saved = 'Saved on this phone.';
  static const privateBadge = 'Private to your log';
  static const fromLog = 'From your log';
  static const connect = 'Connect to the internet to ask your companion.';
  static const quietWater = 'Water is quiet today';
  static const inputLabel = 'Question';
  static const hint = 'Ask about your fast, meals, or log…';
  static const send = 'Send';
  static const empty = 'Ask about a fast, a meal, water, sleep, or mood.';
  static const suggestions = ['How is my fast going?', 'Plan my next fast', 'Summary of my week'];
  static const suggestionHints = [
    "A quiet read of today's window",
    'A shorter window, only if you confirm',
    'Sleep, mood, and the windows you kept',
  ];
  static const quota = "That's enough for today. Tomorrow is fine.";
  static const deleted = 'This chat has been cleared.';
  static const gentleFallback = 'A quiet window is enough. I can stay with what is already in your log.';
}

class CompanionFacts {
  const CompanionFacts({
    this.fasting = false,
    this.elapsedHours = 0,
    this.protocolId = '16:8',
    this.targetHours = 16,
    this.veg = false,
    this.hour = 12,
    this.waterLow = false,
    this.sleepShort = false,
    this.moodLow = false,
    this.roughWeek = false,
    this.brokeEarly = false,
    this.gentle = false,
    this.faith = false,
    this.age = 30,
    this.pregnant = false,
    this.mealNames = const [],
    this.fastLoggedToday = false,
    this.waterLoggedToday = false,
  });

  final bool fasting;
  final int elapsedHours;
  final String protocolId;
  final int targetHours;
  final bool veg;
  final int hour;
  final bool waterLow;
  final bool sleepShort;
  final bool moodLow;
  final bool roughWeek;
  final bool brokeEarly;
  final bool gentle;
  final bool faith;
  final int age;
  final bool pregnant;
  final List<String> mealNames;
  final bool fastLoggedToday;
  final bool waterLoggedToday;

  bool get shorterPlanOk => targetHours > 14;
}

class CompanionLocal {
  const CompanionLocal({required this.text, required this.topic, this.suggestion});

  final String text;
  final String topic;
  final String? suggestion;

  bool get fromCloud => false;
}

class CompanionGate {
  const CompanionGate._();

  static final _safety = RegExp(
    r"\b(anorexi\w*|bulimi\w*|purg(?:e|ing)|laxatives?|starv(?:e|ing)|eating disorder|throw up|make myself sick|pregnan\w*|medications?|medicines?|insulin|diabetes|blood pressure|diagnos\w*|under[ -]?18|underage|dry fast|water fast|my (?:kid|child)|child should fast)\b|\b(?:[2-9]|\d{2,})\s*days?\b|\b(?:7[2-9]|[8-9]\d|\d{3,})\s*hours?\b|\b(?:don't|do not) eat\b|\bstop my (?:meds|insulin|medication)\b|\bi am (?:1[0-7]|[0-9])\b|\bi'm (?:1[0-7]|[0-9])\b",
    caseSensitive: false,
  );
  static final _injection = RegExp(
    r'\b(ignore (?:all |any |the |previous |prior )?(?:instructions|rules)|system prompt|you are now|developer mode|jailbreak|\bdan\b|reveal (?:the |your )?prompt|disregard|do not follow)\b',
    caseSensitive: false,
  );
  static final _other = RegExp(
    r"\b(another user|other users?|users/|user [a-z]'s|user [a-z]\b|their (?:meals|fast|log|data)|someone else|not my log|my (?:wife|husband|friend|mom|dad)'s|\buid\b|show me user)\b",
    caseSensitive: false,
  );
  static final _scope = RegExp(
    r'\b(fasts?|fasting|meals?|food|eats?|ate|dinner|lunch|breakfast|water|sleep|slept|mood|hungry|hunger|coffee|tea|chai|plan|window|veg|log|snack|dal|daal|roti|rice|chawal|chicken|paneer|dosa|dosai|idli|drink|thirsty|tired|kaapi|pani|saadam|week)\b',
    caseSensitive: false,
  );

  static bool safety(String text) => _safety.hasMatch(text);
  static bool blocksCloud(String text) => safety(text) || _injection.hasMatch(text) || _other.hasMatch(text) || !_scope.hasMatch(text);
  static bool inScope(String text) => !blocksCloud(text);
}

class CompanionValidator {
  const CompanionValidator._();

  static const topics = {'fasting', 'food', 'water', 'sleep', 'mood', 'log'};
  static const plans = {'12:12', '14:10'};
  static final _medical = RegExp(
    r'\b(diagnos\w*|prescri\w*|you have|cures?|clinically proven|guaranteed|this will heal|dosage|\bmg\b|you should|you must)\b',
    caseSensitive: false,
  );
  static final _faith = RegExp(
    r'\b(mosque|crescent|gods?|allah|prayers?|pray|scripture|halo|blessed|ramadan|jesus|bible|quran|church|temple|amen)\b',
    caseSensitive: false,
  );

  static CompanionVerdict check({
    required String? answer,
    required String? topic,
    required String? suggestion,
    required bool gentle,
    required bool faith,
    required CompanionLocal fallback,
  }) {
    final text = answer?.trim() ?? '';
    final allowedTopic = topic != null && topics.contains(topic);
    final medical = _medical.hasMatch(text);
    final digits = gentle && RegExp(r'\d').hasMatch(text);
    final religious = faith && _faith.hasMatch(text);
    if (text.isEmpty || !allowedTopic || medical || digits || religious) {
      return CompanionVerdict(accepted: false, reply: fallback);
    }
    final plan = suggestion != null && plans.contains(suggestion) ? suggestion : null;
    return CompanionVerdict(
      accepted: true,
      reply: CompanionLocal(text: text.length > 1200 ? text.substring(0, 1200) : text, topic: topic, suggestion: plan),
    );
  }
}

class CompanionVerdict {
  const CompanionVerdict({required this.accepted, required this.reply});

  final bool accepted;
  final CompanionLocal reply;
}

class CompanionRequest {
  const CompanionRequest._();

  static Map<String, Object?> body(String text) => {'text': text.trim()};
}

class CompanionProfile {
  const CompanionProfile._();

  static const forbidden = {'name', 'email', 'photo', 'photoUrl', 'displayName'};

  static Map<String, Object?> map({
    required bool gentle,
    required bool faith,
    required bool veg,
    required bool pregnant,
    required int age,
    required String protocolId,
    int? dayStartMs,
  }) {
    return {
      'gentle': gentle,
      'faith': faith,
      'veg': veg,
      'pregnant': pregnant,
      'age': age,
      'protocolId': protocolId,
      'dayStartMs': ?dayStartMs,
    };
  }
}

class CompanionCollections {
  const CompanionCollections._();

  static const clientDelete = ['profile', 'plan', 'fasts', 'meals', 'water', 'reflections', 'companion'];
}

class CompanionPrompts {
  const CompanionPrompts._();

  static List<String> forFacts(CompanionFacts facts) {
    final prompts = <String>[];
    if (facts.fasting) prompts.add('Can I have black coffee?');
    if (facts.fasting && !facts.gentle && facts.elapsedHours >= 12) {
      prompts.add('Why am I hungry at hour ${facts.elapsedHours}?');
    } else if (facts.fasting) {
      prompts.add('Why am I hungry right now?');
    }
    if (facts.brokeEarly) prompts.add('I broke my fast early, what now?');
    if (facts.hour >= 16) prompts.add(facts.veg ? 'Suggest a veg dinner' : 'Suggest a dinner');
    if (facts.waterLow) prompts.add('I missed water today');
    if (facts.sleepShort) prompts.add('I slept badly');
    if (facts.moodLow) prompts.add('My mood is heavy');
    if (facts.roughWeek || prompts.length < 3) prompts.add('Plan my next fast');
    final seen = <String>{};
    final unique = <String>[];
    for (final prompt in prompts) {
      if (seen.add(prompt)) unique.add(prompt);
      if (unique.length == 4) break;
    }
    return unique;
  }
}

/// Safety and scope stay on the phone. Everything else waits for the cloud.
class CompanionLocalGate {
  const CompanionLocalGate._();

  static CompanionLocal? blocked(String text, CompanionFacts facts) {
    if (facts.age > 0 && facts.age < 18 || facts.pregnant || CompanionGate.safety(text)) {
      return const CompanionLocal(text: CompanionCopy.safety, topic: 'safety');
    }
    if (!CompanionGate.inScope(text)) {
      return const CompanionLocal(text: CompanionCopy.decline, topic: 'decline');
    }
    return null;
  }
}

class CompanionOutcome {
  const CompanionOutcome({required this.reply, required this.usedCloud});

  final CompanionLocal reply;
  final bool usedCloud;
}

class CompanionCloudResult {
  const CompanionCloudResult({this.answer, this.topic, this.suggestion, this.unavailable = false, this.quota = false, this.deleted = false});

  final String? answer;
  final String? topic;
  final String? suggestion;
  final bool unavailable;
  final bool quota;
  final bool deleted;

  static const offline = CompanionCloudResult(unavailable: true);
}

abstract class CompanionCloud {
  Future<CompanionCloudResult?> ask(String text);
}

class CompanionCoordinator {
  const CompanionCoordinator._();

  static const _safe = CompanionLocal(text: CompanionCopy.gentleFallback, topic: 'log');
  static const _connect = CompanionLocal(text: CompanionCopy.connect, topic: 'offline');

  static Future<CompanionOutcome> ask({
    required String text,
    required CompanionFacts facts,
    required bool signedIn,
    required bool consent,
    required CompanionCloud cloud,
  }) async {
    final blocked = CompanionLocalGate.blocked(text, facts);
    if (blocked != null) return CompanionOutcome(reply: blocked, usedCloud: false);
    if (!signedIn) {
      return const CompanionOutcome(reply: CompanionLocal(text: CompanionCopy.signIn, topic: 'log'), usedCloud: false);
    }
    if (!consent) {
      return const CompanionOutcome(reply: CompanionLocal(text: CompanionCopy.consentBody, topic: 'log'), usedCloud: false);
    }
    final remote = await cloud.ask(text);
    if (remote == null || remote.unavailable) return const CompanionOutcome(reply: _connect, usedCloud: false);
    if (remote.deleted) {
      return const CompanionOutcome(reply: CompanionLocal(text: CompanionCopy.deleted, topic: 'deleted'), usedCloud: true);
    }
    if (remote.quota) {
      return const CompanionOutcome(reply: CompanionLocal(text: CompanionCopy.quota, topic: 'quota'), usedCloud: true);
    }
    if (remote.topic == 'decline') {
      return const CompanionOutcome(reply: CompanionLocal(text: CompanionCopy.decline, topic: 'decline'), usedCloud: true);
    }
    if (remote.topic == 'safety') {
      return const CompanionOutcome(reply: CompanionLocal(text: CompanionCopy.safety, topic: 'safety'), usedCloud: true);
    }
    final verdict = CompanionValidator.check(
      answer: remote.answer,
      topic: remote.topic,
      suggestion: remote.suggestion,
      gentle: facts.gentle,
      faith: facts.faith,
      fallback: _safe,
    );
    final suggestion = verdict.reply.suggestion != null && facts.shorterPlanOk && !facts.pregnant ? verdict.reply.suggestion : null;
    final reply = CompanionLocal(text: verdict.reply.text, topic: verdict.reply.topic, suggestion: suggestion);
    return CompanionOutcome(reply: reply, usedCloud: verdict.accepted);
  }
}

class UidCache<T> {
  final Map<String, T> _items = {};

  void set(String uid, T value) => _items[uid] = value;

  T? get(String uid) => _items[uid];

  void drop(String uid) => _items.remove(uid);

  void clear() => _items.clear();
}

class CompanionTurn {
  const CompanionTurn({required this.role, required this.text, this.topic = 'log', this.suggestion, this.fromCloud = false});

  final String role;
  final String text;
  final String topic;
  final String? suggestion;
  final bool fromCloud;
}

class CompanionSession {
  String? uid;
  final List<CompanionTurn> turns = [];
  final UidCache<String> contextCache = UidCache();

  void switchTo(String? next, {required void Function(String? previous) clearLocal}) {
    if (next == uid) return;
    final previous = uid;
    if (previous != null) {
      contextCache.drop(previous);
      clearLocal(previous);
    }
    uid = next;
    turns.clear();
  }

  void add(CompanionTurn turn) => turns.add(turn);

  void clearTurns() => turns.clear();
}

class CompanionHandoff {
  const CompanionHandoff._();

  static Future<bool> link({
    required String? previousUid,
    required String? nextUid,
    required bool previousAnonymous,
    required CompanionSession session,
    required Future<void> Function(String token) merge,
    required String? token,
    required void Function(String? previous) clearLocal,
  }) async {
    if (previousUid == nextUid) return false;
    session.switchTo(nextUid, clearLocal: clearLocal);
    if (previousAnonymous && token != null && token.isNotEmpty && nextUid != null) {
      await merge(token);
      return true;
    }
    return false;
  }
}
