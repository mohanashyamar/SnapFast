import 'dart:math';

/// A circle shares a chosen fasting signal and nothing else.
class CircleShare {
  const CircleShare._();

  static const off = 'off';
  static const fasting = 'fasting';
  static const finished = 'finished';
  static const both = 'both';
  static const choices = {off, fasting, finished, both};
}

class CircleStatus {
  const CircleStatus._();

  static const quiet = 'quiet';
  static const fasting = 'fasting';
  static const finished = 'finished';
  static const choices = {quiet, fasting, finished};
}

/// The only document a circle is allowed to publish for one person.
class CirclePulse {
  const CirclePulse({required this.share, required this.status});

  final String share;
  final String status;

  static const keys = {'share', 'status'};

  static CirclePulse publish({required String share, required String status}) {
    final chosen = CircleShare.choices.contains(share) ? share : CircleShare.off;
    var visible = CircleStatus.quiet;
    if (chosen == CircleShare.fasting && status == CircleStatus.fasting) visible = CircleStatus.fasting;
    if (chosen == CircleShare.finished && status == CircleStatus.finished) visible = CircleStatus.finished;
    if (chosen == CircleShare.both && (status == CircleStatus.fasting || status == CircleStatus.finished)) {
      visible = status;
    }
    return CirclePulse(share: chosen, status: visible);
  }

  Map<String, String> toMap() => {'share': share, 'status': status};

  bool get leaksPrivate => toMap().keys.any((key) => !keys.contains(key));
}

class InviteCode {
  const InviteCode._();

  /// Twenty letters from a 24-character alphabet, with no digits. That is about 90 bits.
  static const length = 20;
  static const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
  static const life = Duration(days: 7);

  /// Successful redemptions of one code. The owner is already the first person.
  static const maxUses = 11;

  /// Redemptions one account may attempt in an hour.
  static const maxHolds = 5;

  static final _secret = RegExp('^[$alphabet]{$length}\$');
  static final _circleId = RegExp(r'^[A-Za-z0-9]{2,40}$');

  static String make(Random random) => List.generate(length, (_) => alphabet[random.nextInt(alphabet.length)]).join();

  /// The secret itself. A friend pastes [share], which also carries the circle id.
  static bool valid(String code) => _secret.hasMatch(code);

  static String share(String circleId, String secret) => '$circleId-$secret';

  /// Null when the token is short, mistyped, or missing a circle id. The app does not look the code up.
  static ({String circleId, String secret})? parse(String raw) {
    final trimmed = raw.trim();
    final split = trimmed.lastIndexOf('-');
    if (split <= 0) return null;
    final circleId = trimmed.substring(0, split);
    final secret = trimmed.substring(split + 1);
    if (!_circleId.hasMatch(circleId) || !_secret.hasMatch(secret)) return null;
    return (circleId: circleId, secret: secret);
  }
}

class CirclePerson {
  const CirclePerson({required this.uid, required this.name, required this.status});

  final String uid;
  final String name;
  final String status;
}

class CircleCheer {
  const CircleCheer({
    required this.fromUid,
    required this.toUid,
    this.phrase = '',
    this.reaction = '',
    this.note = '',
    this.atMs = 0,
  });

  final String fromUid;
  final String toUid;
  final String phrase;
  final String reaction;
  final String note;

  /// Milliseconds when the cheer was sent. Zero means the time was not stored.
  final int atMs;
}

/// A cheer waiting on the phone until the circle can take it.
class QueuedCheer {
  const QueuedCheer({required this.toUid, required this.phrase, required this.reaction, required this.note});

  final String toUid;
  final String phrase;
  final String reaction;
  final String note;

  Map<String, String> toJson() => {'toUid': toUid, 'phrase': phrase, 'reaction': reaction, 'note': note};

  static QueuedCheer? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final toUid = raw['toUid'];
    if (toUid is! String || toUid.isEmpty) return null;
    final phrase = raw['phrase'] is String ? raw['phrase'] as String : '';
    final reaction = raw['reaction'] is String ? raw['reaction'] as String : '';
    final note = raw['note'] is String ? raw['note'] as String : '';
    if (!CheerText.phraseOk(phrase) || !CheerText.reactionOk(reaction)) return null;
    return QueuedCheer(toUid: toUid, phrase: phrase, reaction: reaction, note: CheerText.note(note) ?? '');
  }
}

/// Preset phrases and light reactions. Notes stay short and kind.
class CheerText {
  const CheerText._();

  static const maxNote = 80;
  static const phrases = <String, String>{
    'here': 'Glad you are here.',
    'gently': 'Taking it gently.',
    'with': 'With you.',
    'hello': 'A quiet hello.',
    'rest': 'Rest looks good.',
  };
  static const reactions = <String, String>{
    'here': 'Here',
    'warm': 'Warm',
    'steady': 'Steady',
    'soft': 'Soft',
  };

  /// Whole words only. The same list is refused in firestore.rules.
  static const blocked = ['fuck', 'shit', 'bitch', 'asshole', 'bastard', 'cunt', 'dick', 'piss', 'damn'];

  static bool phraseOk(String id) => id.isEmpty || phrases.containsKey(id);

  static bool reactionOk(String id) => id.isEmpty || reactions.containsKey(id);

  /// Empty is fine. Null means the note is too long or unkind.
  static String? note(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.length > maxNote) return null;
    if (trimmed.isEmpty) return '';
    final lower = trimmed.toLowerCase();
    for (final word in blocked) {
      if (RegExp('\\b${RegExp.escape(word)}\\b').hasMatch(lower)) return null;
    }
    return trimmed;
  }

  static bool get emojiFree {
    final emoji = RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]', unicode: true);
    final text = [...phrases.values, ...reactions.values].join(' ');
    return !emoji.hasMatch(text);
  }

  static String line(CircleCheer cheer) {
    final parts = <String>[
      if (phrases.containsKey(cheer.phrase)) phrases[cheer.phrase]!,
      if (reactions.containsKey(cheer.reaction)) reactions[cheer.reaction]!,
    ];
    if (parts.isEmpty) return CircleCopy.cheerGentle;
    return parts.join(' ');
  }
}

/// Twelve cheers an hour. A full window returns null.
class CheerWindow {
  const CheerWindow._();

  static const hourMs = 3600000;
  static const max = 12;

  static int? nextCount({required bool exists, required int count, required int windowMs, required int nowMs, int limit = max}) {
    if (!exists || nowMs - windowMs >= hourMs) return 1;
    if (count >= limit) return null;
    return count + 1;
  }
}

class CircleView {
  const CircleView({
    required this.mode,
    this.circleId = '',
    this.name = '',
    this.inviteCode = '',
    this.members = const [],
    this.cheers = const [],
    this.notice = '',
    this.pending = false,
    this.delivered = false,
  });

  final String mode;
  final String circleId;
  final String name;
  final String inviteCode;
  final List<CirclePerson> members;
  final List<CircleCheer> cheers;
  final String notice;

  /// A cheer is still on the phone. The pebble stays locked.
  final bool pending;

  /// This call delivered a cheer the circle accepted.
  final bool delivered;

  bool get offline => mode == 'offline';
  bool get ready => mode == 'ready';

  static const offlineView = CircleView(mode: 'offline', notice: CircleCopy.offline);

  CircleView copy({
    String? mode,
    String? circleId,
    String? name,
    String? inviteCode,
    List<CirclePerson>? members,
    List<CircleCheer>? cheers,
    String? notice,
    bool? pending,
    bool? delivered,
  }) {
    return CircleView(
      mode: mode ?? this.mode,
      circleId: circleId ?? this.circleId,
      name: name ?? this.name,
      inviteCode: inviteCode ?? this.inviteCode,
      members: members ?? this.members,
      cheers: cheers ?? this.cheers,
      notice: notice ?? this.notice,
      pending: pending ?? this.pending,
      delivered: delivered ?? this.delivered,
    );
  }
}

class CircleCopy {
  const CircleCopy._();

  static const title = 'Circles';
  static const hub = 'A private circle, if you want one';
  static const lead = 'Two to twelve people. No rankings.';
  static const offline = 'Circles are offline. This build has no account set up.';
  static const unreachable = 'The circle could not be reached. Your log is still on this phone.';
  static const empty = 'No circle yet.';
  static const create = 'Create a circle';
  static const join = 'Join with a code';
  static const joinHint = 'Invite code';
  static const leave = 'Leave';
  static const deleteData = 'Delete my data';
  static const cheer = 'Cheer';
  static const cheerGentle = 'A quiet cheer';
  static const note = 'A short note';
  static const noteHint = 'A short note, if you want one.';
  static const noteHintCount = 'A short note. 80 letters is enough.';
  static const send = 'Send';
  static const back = 'Back';
  static const kinder = 'Try a kinder note.';
  static const shorter = 'A shorter note is enough.';
  static const later = 'A little later is fine.';
  static const unknownCode = 'That code does not match a circle.';
  static const copyCode = 'Copy the code';
  static const codeCopied = 'The code is copied.';
  static const inviteTitle = 'A key for a friend';
  static const shareCode = 'Share';
  static const more = 'More';
  static const keepHere = 'Keep them here';
  static const confirmBlock = 'Block their cheers in this circle?';
  static const confirmReport = 'Send a quiet report?';
  static const shareLead = 'Share a gentle status, if you want.';
  static const words = 'Kind words';
  static const block = 'Block';
  static const report = 'Report';
  static const fasting = 'Fasting';
  static const resting = 'Resting';
  static const notShared = 'Not shared';
  static const shareBoth = 'Fasting or resting';
  static const membersGentle = 'A small circle';
  static const anonymous = 'Use this phone only';
  static const link = 'Email me a link';
  static const linkNeeds = 'Email link needs a continue address in this build.';
  static const linkSent = 'The link is on its way.';
  static const signedIn = 'Signed in for this circle.';
  static const full = 'This circle is full.';
  static const reportSent = 'The report is saved.';
  static const left = 'You left the circle.';
  static const deleted = 'Your circle data is deleted.';

  static String statusLine(String status) => switch (status) {
        CircleStatus.fasting => fasting,
        CircleStatus.finished => resting,
        _ => notShared,
      };

  static String shareLabel(String share) => switch (share) {
        CircleShare.fasting => fasting,
        CircleShare.finished => resting,
        CircleShare.both => shareBoth,
        _ => notShared,
      };

  static String inviteLine(String code) => 'Join my circle with this code: $code';

  /// Relative time. Gentle mode stays in words, with no digits.
  static String? ago(int atMs, int nowMs, {required bool gentle}) {
    if (atMs <= 0) return null;
    final delta = nowMs - atMs;
    if (delta < 60000) return 'Just now';
    if (gentle) {
      if (delta < 3600000) return 'A little while ago';
      if (delta < 86400000) return 'Earlier today';
      return 'A previous day';
    }
    if (delta < 3600000) return '${delta ~/ 60000} min';
    if (delta < 86400000) return '${delta ~/ 3600000} h';
    final days = delta ~/ 86400000;
    if (days == 1) return 'Yesterday';
    return '$days d';
  }

  static String membersLine(int count, {required bool gentle}) {
    if (gentle || count < 2) return membersGentle;
    return '$count people';
  }
}
