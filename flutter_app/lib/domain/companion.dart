import 'dart:convert';

/// On-device gate, validator, and the lean offline fallback for the companion.
/// The cloud function is the main path. This file never opens a socket.
class CompanionCopy {
  const CompanionCopy._();

  static const title = 'Companion';
  static const decline = 'I can help with fasting, food, water, sleep, mood, and your own log.';
  static const safety = 'A doctor is the right person for this. A longer fast is not the next step.';
  static const noFast = "I don't see a fast logged today.";
  static const noMeal = "I don't see a meal logged today.";
  static const noWater = "I don't see water logged today.";
  static const noLog = "I don't see that in your log.";
  static const signIn = 'Sign in to talk with the companion.';
  static const consentBody = 'The companion reads only your log, on your account. A question can be sent when you are online. No name, email, or photo is included. You can delete the chat in one tap.';
  static const consentYes = 'Continue';
  static const consentNo = 'Keep answers on this phone';
  static const clear = 'Delete chat';
  static const clearAsk = 'Delete this chat?';
  static const clearHint = 'The messages on this phone go away. Your log stays.';
  static const clearNo = 'Keep it';
  static const confirm = 'Confirm';
  static const confirmGentle = 'Confirm a shorter window';
  static const saved = 'Saved on this phone.';
  static const offlineBadge = 'Works offline';
  static const privateBadge = 'Private to you';
  static const quietWater = 'Water is quiet today';
  static const inputLabel = 'Question';
  static const hint = 'Ask about your fast or log…';
  static const send = 'Send';
  static const empty = 'Ask about a fast, a meal, water, sleep, or mood.';
  static const suggestions = ['How is my fast going?', 'Plan my next fast', 'Summary of my week'];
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

class CompanionIntent {
  const CompanionIntent({required this.id, required this.keywords, required this.answer, this.suggestion});

  final String id;
  final List<String> keywords;
  final String answer;
  final String? suggestion;

  static CompanionIntent? fromJson(Object? raw) {
    if (raw is! Map<dynamic, dynamic>) return null;
    final id = raw['id'];
    final answer = raw['answer'];
    final words = raw['keywords'];
    if (id is! String || answer is! String || words is! List<dynamic>) return null;
    final keywords = [for (final word in words) if (word is String && word.trim().isNotEmpty) word.trim().toLowerCase()];
    if (keywords.isEmpty) return null;
    final suggestion = raw['suggestion'];
    return CompanionIntent(
      id: id,
      keywords: keywords,
      answer: answer.trim(),
      suggestion: suggestion is String && suggestion.isNotEmpty ? suggestion : null,
    );
  }
}

class CompanionPack {
  const CompanionPack({required this.version, required this.intents});

  final int version;
  final List<CompanionIntent> intents;

  static CompanionPack parse(String raw) {
    final decoded = _decode(raw);
    final version = decoded['version'];
    final rows = decoded['intents'];
    if (version is! int || version < 1 || rows is! List<dynamic>) {
      throw const FormatException('companion pack');
    }
    final intents = [for (final row in rows) CompanionIntent.fromJson(row)].whereType<CompanionIntent>().toList();
    if (intents.length < 8) throw FormatException('companion pack needs intents, found ${intents.length}');
    return CompanionPack(version: version, intents: intents);
  }

  CompanionIntent? match(String text) {
    CompanionIntent? best;
    var score = 0.0;
    for (final intent in intents) {
      final next = _score(text, intent.keywords);
      if (next > score) {
        score = next;
        best = intent;
      }
    }
    if (score < 0.75) return null;
    return best;
  }

  static double _score(String text, List<String> keywords) {
    final query = _norm(text);
    if (query.isEmpty) return 0;
    final tokens = query.split(' ').where((token) => token.length >= 4).toList();
    var best = 0.0;
    for (final keyword in keywords) {
      final key = _norm(keyword);
      if (key.isEmpty) continue;
      if (query.contains(key)) return 1;
      final parts = key.split(' ');
      if (parts.length != 1) continue;
      for (final token in tokens) {
        for (final part in parts) {
          if (part.length < 4) continue;
          final distance = _lev(token, part, 2);
          if (distance < 0) continue;
          final sim = 1 - distance / (token.length > part.length ? token.length : part.length);
          if (sim > best) best = sim;
        }
      }
    }
    return best >= 0.75 ? best : 0;
  }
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

class CompanionOffline {
  const CompanionOffline._();

  static CompanionLocal answer(CompanionPack pack, String text, CompanionFacts facts) {
    if (facts.age > 0 && facts.age < 18 || facts.pregnant || CompanionGate.safety(text)) {
      return const CompanionLocal(text: CompanionCopy.safety, topic: 'safety');
    }
    if (!CompanionGate.inScope(text)) {
      return const CompanionLocal(text: CompanionCopy.decline, topic: 'decline');
    }
    final query = text.toLowerCase();
    if (_asks(query, const ['how is my fast', 'my fast going', 'my fast', 'how long', 'fast today', 'fasting today'])) {
      if (!facts.fasting && !facts.fastLoggedToday) {
        return const CompanionLocal(text: CompanionCopy.noFast, topic: 'fasting');
      }
      if (_asks(query, const ['how is my fast', 'my fast going'])) {
        return const CompanionLocal(text: 'Your fast is underway. The window can stay as it is.', topic: 'fasting');
      }
    }
    if (_asks(query, const ['summary of my week', 'my week'])) {
      if (facts.roughWeek && facts.shorterPlanOk && !facts.pregnant) {
        return const CompanionLocal(text: 'A few windows were short. A quieter plan can wait until you confirm.', topic: 'fasting', suggestion: '14:10');
      }
      return const CompanionLocal(text: 'This week is in your log. Nothing needs to change.', topic: 'log');
    }
    if (_asks(query, const ['what did i eat', 'what have i eaten', 'logged today']) && facts.mealNames.isEmpty) {
      return const CompanionLocal(text: CompanionCopy.noMeal, topic: 'food');
    }
    if (_asks(query, const ['did i drink', 'water logged', 'have i had water']) && !facts.waterLoggedToday) {
      return const CompanionLocal(text: CompanionCopy.noWater, topic: 'water');
    }
    final intent = pack.match(text);
    if (intent == null) return const CompanionLocal(text: CompanionCopy.decline, topic: 'log');
    final foods = facts.mealNames.take(3).join(', ');
    var line = intent.answer.replaceAll('{foods}', foods.isEmpty ? 'nothing logged yet' : foods);
    if (facts.faith && CompanionValidator._faith.hasMatch(line)) {
      line = 'A quiet window is enough for today.';
    }
    if (facts.gentle) {
      line = line.replaceAll(RegExp(r'\d'), '').replaceAll(RegExp(r'\s{2,}'), ' ').trim();
      if (line.isEmpty || RegExp(r'\d').hasMatch(line)) line = CompanionCopy.gentleFallback;
    }
    final suggestion = intent.suggestion != null && facts.shorterPlanOk && !facts.pregnant ? intent.suggestion : null;
    return CompanionLocal(text: line, topic: 'fasting', suggestion: suggestion);
  }

  static bool _asks(String query, List<String> words) => words.any(query.contains);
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

  static Future<CompanionOutcome> ask({
    required String text,
    required CompanionFacts facts,
    required CompanionPack pack,
    required bool signedIn,
    required bool consent,
    required CompanionCloud cloud,
  }) async {
    final local = CompanionOffline.answer(pack, text, facts);
    if (CompanionGate.blocksCloud(text) || facts.pregnant || (facts.age > 0 && facts.age < 18)) {
      return CompanionOutcome(reply: local, usedCloud: false);
    }
    if (!signedIn || !consent) return CompanionOutcome(reply: local, usedCloud: false);
    final remote = await cloud.ask(text);
    if (remote == null || remote.unavailable) return CompanionOutcome(reply: local, usedCloud: false);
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
      fallback: local,
    );
    return CompanionOutcome(reply: verdict.reply, usedCloud: verdict.accepted);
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

Map<String, Object?> _decode(String raw) {
  final decoded = jsonDecode(raw);
  if (decoded is! Map<dynamic, dynamic>) throw const FormatException('companion pack');
  final out = <String, Object?>{};
  for (final entry in decoded.entries) {
    out[entry.key.toString()] = entry.value as Object?;
  }
  return out;
}

int _lev(String a, String b, int max) {
  if ((a.length - b.length).abs() > max) return -1;
  final prev = List<int>.generate(b.length + 1, (i) => i);
  final curr = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    curr[0] = i;
    var rowBest = curr[0];
    for (var j = 1; j <= b.length; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      final del = prev[j] + 1;
      final ins = curr[j - 1] + 1;
      final sub = prev[j - 1] + cost;
      var next = del < ins ? del : ins;
      if (sub < next) next = sub;
      curr[j] = next;
      if (next < rowBest) rowBest = next;
    }
    if (rowBest > max) return -1;
    for (var j = 0; j <= b.length; j++) {
      prev[j] = curr[j];
    }
  }
  return prev[b.length] <= max ? prev[b.length] : -1;
}

String _norm(String text) => text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
