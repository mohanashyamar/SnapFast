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

  static const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ';

  static String make(Random random) => List.generate(8, (_) => alphabet[random.nextInt(alphabet.length)]).join();

  static bool valid(String code) => RegExp('^[$alphabet]{8}\$').hasMatch(code);
}

class CirclePerson {
  const CirclePerson({required this.uid, required this.name, required this.status});

  final String uid;
  final String name;
  final String status;
}

class CircleCheer {
  const CircleCheer({required this.fromUid, required this.toUid});

  final String fromUid;
  final String toUid;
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
  });

  final String mode;
  final String circleId;
  final String name;
  final String inviteCode;
  final List<CirclePerson> members;
  final List<CircleCheer> cheers;
  final String notice;

  bool get offline => mode == 'offline';
  bool get ready => mode == 'ready';

  static const offlineView = CircleView(mode: 'offline', notice: CircleCopy.offline);

  int cheersFor(String uid) => cheers.where((cheer) => cheer.toUid == uid).length;
}

class CircleCopy {
  const CircleCopy._();

  static const title = 'Circles';
  static const hub = 'A private circle, if you want one';
  static const lead = 'Two to twelve people. No rankings.';
  static const offline = 'Circles need an account. The rest of SnapFast stays on this phone.';
  static const unreachable = 'The circle could not be reached. Your log is still on this phone.';
  static const empty = 'No circle yet.';
  static const create = 'Create a circle';
  static const join = 'Join with a code';
  static const leave = 'Leave';
  static const deleteData = 'Delete my data';
  static const cheer = 'Cheer';
  static const cheerGentle = 'A quiet cheer';
  static const block = 'Block';
  static const report = 'Report';
  static const fasting = 'Fasting now';
  static const finished = 'Finished a fast today';
  static const quiet = 'Quiet';
  static const shareOff = 'Share nothing';
  static const shareBoth = 'Either signal';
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
        CircleStatus.finished => finished,
        _ => quiet,
      };

  static String membersLine(int count, {required bool gentle}) {
    if (gentle || count < 2) return membersGentle;
    return '$count people';
  }
}
