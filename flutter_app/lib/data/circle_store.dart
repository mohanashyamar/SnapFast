import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../debug_log.dart';
import '../domain/circles.dart';
import '../domain/sync_outbox.dart';
import 'account.dart';

abstract class CircleStore {
  String get selfId => '';

  Future<CircleView> load();

  Future<CircleView> create(String name);

  Future<CircleView> join(String code);

  Future<CircleView> publish(CirclePulse pulse);

  Future<CircleView> cheer(String toUid, {String phrase = '', String reaction = '', String note = ''});

  Future<CircleView> sendLink(String email);

  Future<CircleView> block(String uid);

  Future<CircleView> report(String uid, String note);

  Future<CircleView> leave();

  Future<CircleView> deleteMyData();
}

abstract class CheerOutbox {
  Future<List<QueuedCheer>> read();

  Future<void> write(List<QueuedCheer> items);
}

class MemoryCheerOutbox implements CheerOutbox {
  List<QueuedCheer> items = const [];

  @override
  Future<List<QueuedCheer>> read() async => [...items];

  @override
  Future<void> write(List<QueuedCheer> items) async {
    this.items = [...items];
  }
}

class PrefsCheerOutbox implements CheerOutbox {
  static const key = 'snapfast.circle.cheers';

  @override
  Future<List<QueuedCheer>> read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return [
      for (final item in decoded)
        if (QueuedCheer.fromJson(item) != null) QueuedCheer.fromJson(item)!,
    ];
  }

  @override
  Future<void> write(List<QueuedCheer> items) async {
    final prefs = await SharedPreferences.getInstance();
    if (items.isEmpty) {
      await prefs.remove(key);
      return;
    }
    await prefs.setString(key, jsonEncode([for (final item in items) item.toJson()]));
  }
}

class OfflineCircleStore implements CircleStore {
  const OfflineCircleStore();

  @override
  String get selfId => '';

  @override
  Future<CircleView> load() async => CircleView.offlineView;

  @override
  Future<CircleView> create(String name) async => CircleView.offlineView;

  @override
  Future<CircleView> join(String code) async => CircleView.offlineView;

  @override
  Future<CircleView> publish(CirclePulse pulse) async => CircleView.offlineView;

  @override
  Future<CircleView> cheer(String toUid, {String phrase = '', String reaction = '', String note = ''}) async => CircleView.offlineView;

  @override
  Future<CircleView> sendLink(String email) async => CircleView.offlineView;

  @override
  Future<CircleView> block(String uid) async => CircleView.offlineView;

  @override
  Future<CircleView> report(String uid, String note) async => CircleView.offlineView;

  @override
  Future<CircleView> leave() async => CircleView.offlineView;

  @override
  Future<CircleView> deleteMyData() async => CircleView.offlineView;
}

/// In-memory circle used by tests and by the screen before an account exists.
class MemoryCircleStore implements CircleStore {
  MemoryCircleStore({Random? random}) : _random = random ?? Random(1);

  final Random _random;
  CircleView _view = const CircleView(mode: 'empty', notice: CircleCopy.empty);

  @override
  String get selfId => uid;
  final Set<String> _blocked = {};
  final List<QueuedCheer> _queue = [];
  CirclePulse _pulse = CirclePulse.publish(share: CircleShare.off, status: CircleStatus.quiet);
  String uid = 'local';

  /// When false, a cheer waits on the phone and does not count as delivered.
  bool online = true;

  /// Email link stays off until a build sets a continue address.
  bool links = false;

  void seed(CircleView view) => _view = view;

  List<QueuedCheer> get queued => [..._queue];

  CirclePulse get pulse => _pulse;

  @override
  Future<CircleView> load() async {
    if (_view.offline) return CircleView.offlineView;
    final delivered = online && _queue.isNotEmpty && _view.ready;
    if (delivered) _flush();
    return _visible(delivered: delivered, keepNotice: !delivered);
  }

  @override
  Future<CircleView> create(String name) async {
    final code = InviteCode.share('local', InviteCode.make(_random));
    _queue.clear();
    _view = CircleView(
      mode: 'ready',
      circleId: 'local',
      name: _clip(name, 'A circle', 32),
      inviteCode: code,
      members: [CirclePerson(uid: uid, name: 'A member', status: CircleStatus.quiet)],
    );
    return _visible();
  }

  @override
  Future<CircleView> join(String code) async {
    if (InviteCode.parse(code) == null) return _visible(notice: CircleCopy.unknownCode);
    if (_view.members.length >= 12) return _visible(notice: CircleCopy.full);
    final people = [..._view.members, CirclePerson(uid: uid, name: 'A member', status: CircleStatus.quiet)];
    _view = CircleView(mode: 'ready', circleId: 'joined', name: _view.name.isEmpty ? 'A circle' : _view.name, inviteCode: code, members: people, cheers: _view.cheers);
    return _visible();
  }

  @override
  Future<CircleView> publish(CirclePulse pulse) async {
    _pulse = pulse;
    _view = _withStatus(uid, pulse.status);
    return _visible();
  }

  @override
  Future<CircleView> cheer(String toUid, {String phrase = '', String reaction = '', String note = ''}) async {
    if (_blocked.contains(toUid) || toUid == uid || !_view.ready) return _visible(keepNotice: true);
    if (!CheerText.phraseOk(phrase) || !CheerText.reactionOk(reaction)) return _visible(notice: CircleCopy.kinder);
    final cleaned = CheerText.note(note);
    if (cleaned == null) {
      final trimmed = note.trim();
      return _visible(notice: trimmed.length > CheerText.maxNote ? CircleCopy.shorter : CircleCopy.kinder);
    }
    final draft = QueuedCheer(toUid: toUid, phrase: phrase, reaction: reaction, note: cleaned);
    if (!online) {
      _queue.add(draft);
      return _visible(notice: CircleCopy.unreachable);
    }
    _flush();
    _accept(draft);
    return _visible(delivered: true);
  }

  @override
  Future<CircleView> sendLink(String email) async {
    if (!links || !email.contains('@')) return _visible(notice: CircleCopy.linkNeeds);
    return _visible(notice: CircleCopy.linkSent);
  }

  @override
  Future<CircleView> block(String other) async {
    _blocked.add(other);
    return _visible();
  }

  @override
  Future<CircleView> report(String uid, String note) async {
    final trimmed = note.trim();
    if (trimmed.isEmpty || trimmed.length > 140) return _view;
    return CircleView(mode: _view.mode, circleId: _view.circleId, name: _view.name, inviteCode: _view.inviteCode, members: _visible().members, cheers: _view.cheers, notice: CircleCopy.reportSent);
  }

  @override
  Future<CircleView> leave() async {
    _queue.clear();
    _view = const CircleView(mode: 'empty', notice: CircleCopy.left);
    return _view;
  }

  @override
  Future<CircleView> deleteMyData() async {
    _blocked.clear();
    _queue.clear();
    _view = const CircleView(mode: 'empty', notice: CircleCopy.deleted);
    _pulse = CirclePulse.publish(share: CircleShare.off, status: CircleStatus.quiet);
    return _view;
  }

  void _accept(QueuedCheer draft) {
    _view = CircleView(
      mode: 'ready',
      circleId: _view.circleId,
      name: _view.name,
      inviteCode: _view.inviteCode,
      members: _view.members,
      cheers: [
        ..._view.cheers,
        CircleCheer(fromUid: uid, toUid: draft.toUid, phrase: draft.phrase, reaction: draft.reaction, note: draft.note, atMs: DateTime.now().millisecondsSinceEpoch),
      ],
    );
  }

  void _flush() {
    for (final draft in _queue) {
      _accept(draft);
    }
    _queue.clear();
  }

  CircleView _visible({String? notice, bool keepNotice = false, bool delivered = false}) {
    final people = _view.members.where((person) => !_blocked.contains(person.uid)).toList();
    final cheers = [for (final cheer in _view.cheers) if (!_blocked.contains(cheer.fromUid)) cheer];
    return CircleView(
      mode: _view.mode,
      circleId: _view.circleId,
      name: _view.name,
      inviteCode: _view.inviteCode,
      members: people,
      cheers: cheers,
      notice: notice ?? (keepNotice ? _view.notice : ''),
      pending: _queue.isNotEmpty,
      delivered: delivered,
    );
  }

  CircleView _withStatus(String id, String status) {
    final people = [
      for (final person in _view.members)
        person.uid == id ? CirclePerson(uid: person.uid, name: person.name, status: status) : person,
    ];
    return CircleView(mode: _view.mode == 'empty' ? 'ready' : _view.mode, circleId: _view.circleId, name: _view.name, inviteCode: _view.inviteCode, members: people, cheers: _view.cheers);
  }

  static String _clip(String raw, String fallback, int max) {
    final trimmed = raw.trim().replaceAll('\n', ' ');
    if (trimmed.isEmpty) return fallback;
    return trimmed.length <= max ? trimmed : trimmed.substring(0, max);
  }
}

class FirestoreCircleStore implements CircleStore {
  FirestoreCircleStore(this.accounts, {this._firestore, this.queue, CheerOutbox? outbox, Random? random})
      : _outbox = outbox ?? PrefsCheerOutbox(),
        _random = random ?? Random.secure();

  final AccountService accounts;
  final FirebaseFirestore? _firestore;
  final SyncQueue? queue;
  final CheerOutbox _outbox;
  final Random _random;
  CircleView _cached = const CircleView(mode: 'empty');

  @override
  String get selfId => accounts.user?.uid ?? '';

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  String? get _uid => accounts.user?.uid;

  @override
  Future<CircleView> load() => _guard(() async {
        final uid = _uid;
        if (uid == null) return CircleView.offlineView;
        final membership = await _membership(uid);
        if (membership == null) return const CircleView(mode: 'empty', notice: CircleCopy.empty);
        final delivered = await _flush(membership, uid);
        return _read(membership, delivered: delivered);
      });

  @override
  Future<CircleView> create(String name) => _guard(() async {
        final uid = _uid;
        if (uid == null) return CircleView.offlineView;
        final code = InviteCode.make(_random);
        final id = _db.collection('circles').doc().id;
        final batch = _db.batch();
        batch.set(_db.collection('circles').doc(id), {
          'ownerUid': uid,
          'name': MemoryCircleStore._clip(name, 'A circle', 32),
          'inviteCode': code,
          'memberCount': 1,
        });
        batch.set(_db.collection('invites').doc(code), {
          'circleId': id,
          'ownerUid': uid,
          'expiresAt': Timestamp.fromDate(DateTime.now().toUtc().add(InviteCode.life)),
          'uses': 0,
        });
        batch.set(_db.collection('circles').doc(id).collection('members').doc(uid), {'uid': uid, 'name': 'A member'});
        batch.set(_db.collection('circles').doc(id).collection('pulses').doc(uid), CirclePulse.publish(share: CircleShare.off, status: CircleStatus.quiet).toMap());
        batch.set(_db.collection('memberships').doc(uid), {'circleId': id});
        await batch.commit();
        return _read(id);
      });

  @override
  Future<CircleView> join(String code) => _guard(() async {
        final uid = _uid;
        if (uid == null) return CircleView.offlineView;
        final parsed = InviteCode.parse(code);
        if (parsed == null) return const CircleView(mode: 'empty', notice: CircleCopy.unknownCode);
        final holdRef = _db.collection('inviteHolds').doc(uid);
        final hold = await holdRef.get();
        final window = hold.data()?['window'];
        final windowMs = window is Timestamp ? window.millisecondsSinceEpoch : 0;
        final count = (hold.data()?['count'] as num?)?.toInt() ?? 0;
        final now = DateTime.now().millisecondsSinceEpoch;
        final next = CheerWindow.nextCount(
          exists: hold.exists,
          count: count,
          windowMs: windowMs,
          nowMs: now,
          limit: InviteCode.maxHolds,
        );
        if (next == null) return const CircleView(mode: 'empty', notice: CircleCopy.later);
        final circle = _db.collection('circles').doc(parsed.circleId);
        try {
          final batch = _db.batch();
          batch.update(circle, {'memberCount': FieldValue.increment(1)});
          batch.set(circle.collection('members').doc(uid), {'uid': uid, 'name': 'A member'});
          batch.set(circle.collection('pulses').doc(uid), CirclePulse.publish(share: CircleShare.off, status: CircleStatus.quiet).toMap());
          batch.set(_db.collection('memberships').doc(uid), {'circleId': parsed.circleId});
          batch.update(_db.collection('invites').doc(parsed.secret), {'uses': FieldValue.increment(1)});
          final reset = !hold.exists || now - windowMs >= CheerWindow.hourMs;
          if (reset) {
            batch.set(holdRef, {'count': 1, 'window': FieldValue.serverTimestamp()});
          } else {
            batch.update(holdRef, {'count': next});
          }
          await batch.commit();
        } on FirebaseException {
          return const CircleView(mode: 'empty', notice: CircleCopy.unknownCode);
        }
        return _read(parsed.circleId);
      });

  @override
  Future<CircleView> publish(CirclePulse pulse) {
    final uid = _uid;
    return _durable(
      id: 'pulse:${uid ?? 'signed-out'}',
      kind: 'pulse',
      body: Map<String, Object?>.from(pulse.toMap()),
      send: () async {
        final circleId = uid == null ? null : await _membership(uid);
        if (uid == null || circleId == null) return CircleView.offlineView;
        await _db.collection('circles').doc(circleId).collection('pulses').doc(uid).set(pulse.toMap());
        return _read(circleId);
      },
    );
  }

  @override
  Future<CircleView> cheer(String toUid, {String phrase = '', String reaction = '', String note = ''}) {
    final uid = _uid;
    final stamp = DateTime.now().toUtc().millisecondsSinceEpoch;
    final id = 'cheer:${uid ?? 'signed-out'}:$toUid:$stamp';
    return _durable(
      id: id,
      kind: 'cheer',
      body: {
        'fromUid': uid ?? '',
        'toUid': toUid,
        'kind': 'cheer',
        if (phrase.isNotEmpty) 'phrase': phrase,
        if (reaction.isNotEmpty) 'reaction': reaction,
        if (note.isNotEmpty) 'note': note,
      },
      send: () async {
        final circleId = uid == null ? null : await _membership(uid);
        if (uid == null || circleId == null || uid == toUid) return CircleView.offlineView;
        if (!CheerText.phraseOk(phrase) || !CheerText.reactionOk(reaction)) {
          final view = await _read(circleId);
          return view.copy(notice: CircleCopy.kinder);
        }
        final cleaned = CheerText.note(note);
        if (cleaned == null) {
          final view = await _read(circleId);
          return view.copy(notice: note.trim().length > CheerText.maxNote ? CircleCopy.shorter : CircleCopy.kinder);
        }
        final draft = QueuedCheer(toUid: toUid, phrase: phrase, reaction: reaction, note: cleaned);
        try {
          await _commit(circleId, uid, draft, docId: id);
        } on StateError {
          final view = await _read(circleId);
          return view.copy(notice: CircleCopy.later);
        } on FirebaseException catch (error) {
          if (!_hold(error)) rethrow;
          final waiting = [...await _outbox.read(), draft];
          await _outbox.write(waiting);
          if (!_cached.ready) return CircleView(mode: 'offline', circleId: circleId, notice: CircleCopy.unreachable, pending: true);
          return _cached.copy(notice: CircleCopy.unreachable, pending: true, delivered: false);
        }
        await _flush(circleId, uid);
        return _read(circleId, delivered: true);
      },
    );
  }

  @override
  Future<CircleView> sendLink(String email) => _guard(() async {
        if (!accounts.configured) return CircleView.offlineView;
        final sent = await accounts.sendEmailLink(email);
        final notice = sent ? CircleCopy.linkSent : CircleCopy.linkNeeds;
        final uid = _uid;
        if (uid == null) return CircleView(mode: 'offline', notice: notice);
        final membership = await _membership(uid);
        if (membership == null) return CircleView(mode: 'empty', notice: notice);
        final view = await _read(membership);
        return view.copy(notice: notice, delivered: false);
      });

  @override
  Future<CircleView> block(String other) => _guard(() async {
        final uid = _uid;
        if (uid == null || other == uid) return CircleView.offlineView;
        await _db.collection('blocks').doc(uid).collection('targets').doc(other).set({'uid': other});
        final circleId = await _membership(uid);
        if (circleId == null) return const CircleView(mode: 'empty', notice: CircleCopy.empty);
        return _read(circleId);
      });

  @override
  Future<CircleView> report(String target, String note) => _guard(() async {
        final uid = _uid;
        final trimmed = note.trim();
        final circleId = uid == null ? null : await _membership(uid);
        if (uid == null || circleId == null || trimmed.isEmpty || trimmed.length > 140) return CircleView.offlineView;
        await _db.collection('circles').doc(circleId).collection('reports').add({'fromUid': uid, 'targetUid': target, 'note': trimmed});
        final view = await _read(circleId);
        return CircleView(mode: view.mode, circleId: view.circleId, name: view.name, inviteCode: view.inviteCode, members: view.members, cheers: view.cheers, notice: CircleCopy.reportSent);
      });

  @override
  Future<CircleView> leave() => _guard(() => _drop(deleteReports: false));

  @override
  Future<CircleView> deleteMyData() => _guard(() => _drop(deleteReports: true));

  Future<CircleView> _drop({required bool deleteReports}) async {
    final uid = _uid;
    if (uid == null) return CircleView.offlineView;
    final circleId = await _membership(uid);
    if (circleId != null) {
      final circle = _db.collection('circles').doc(circleId);
      final snap = await circle.get();
      final count = (snap.data()?['memberCount'] as num?)?.toInt() ?? 1;
      final owner = snap.data()?['ownerUid'] == uid;
      final code = snap.data()?['inviteCode'];
      final batch = _db.batch();
      if (count <= 1) {
        batch.delete(circle);
      } else {
        batch.update(circle, {'memberCount': count - 1});
      }
      if (code is String && code.isNotEmpty && (count <= 1 || owner)) {
        batch.delete(_db.collection('invites').doc(code));
      }
      batch.delete(circle.collection('members').doc(uid));
      batch.delete(circle.collection('pulses').doc(uid));
      batch.delete(circle.collection('rates').doc(uid));
      batch.delete(_db.collection('memberships').doc(uid));
      final cheers = await circle.collection('cheers').get();
      for (final doc in cheers.docs) {
        final from = doc.data()['fromUid'];
        final to = doc.data()['toUid'];
        if (from == uid || to == uid) batch.delete(doc.reference);
      }
      if (deleteReports) {
        final reports = await circle.collection('reports').where('fromUid', isEqualTo: uid).get();
        for (final doc in reports.docs) {
          batch.delete(doc.reference);
        }
      }
      await batch.commit();
    }
    if (deleteReports) {
      final blocks = await _db.collection('blocks').doc(uid).collection('targets').get();
      for (final doc in blocks.docs) {
        await doc.reference.delete();
      }
      await _db.collection('inviteHolds').doc(uid).delete();
    }
    await _outbox.write(const []);
    _cached = const CircleView(mode: 'empty');
    return CircleView(mode: 'empty', notice: deleteReports ? CircleCopy.deleted : CircleCopy.left);
  }

  Future<String?> _membership(String uid) async {
    final found = await _db.collection('memberships').doc(uid).get();
    final circleId = found.data()?['circleId'];
    return circleId is String && circleId.isNotEmpty ? circleId : null;
  }

  Future<CircleView> _read(String circleId, {bool delivered = false}) async {
    final uid = _uid;
    final circle = await _db.collection('circles').doc(circleId).get();
    final data = circle.data();
    if (data == null || uid == null) return const CircleView(mode: 'empty', notice: CircleCopy.empty);
    final blocked = await _db.collection('blocks').doc(uid).collection('targets').get();
    final hidden = blocked.docs.map((doc) => doc.id).toSet();
    final members = await _db.collection('circles').doc(circleId).collection('members').get();
    final people = <CirclePerson>[];
    for (final member in members.docs) {
      if (hidden.contains(member.id)) continue;
      final pulse = await _db.collection('circles').doc(circleId).collection('pulses').doc(member.id).get();
      final status = pulse.data()?['status'];
      people.add(CirclePerson(
        uid: member.id,
        name: (member.data()['name'] as String?) ?? 'A member',
        status: status is String && CircleStatus.choices.contains(status) ? status : CircleStatus.quiet,
      ));
    }
    final cheers = await _db.collection('circles').doc(circleId).collection('cheers').get();
    final pending = (await _outbox.read()).isNotEmpty;
    final view = CircleView(
      mode: 'ready',
      circleId: circleId,
      name: (data['name'] as String?) ?? 'A circle',
      inviteCode: _token(circleId, (data['inviteCode'] as String?) ?? ''),
      members: people,
      pending: pending,
      delivered: delivered,
      cheers: [
        for (final cheer in cheers.docs)
          if (_cheerFrom(cheer.data(), hidden) != null) _cheerFrom(cheer.data(), hidden)!,
      ],
    );
    _cached = view;
    return view;
  }

  String _token(String circleId, String secret) {
    if (!InviteCode.valid(secret)) return '';
    return InviteCode.share(circleId, secret);
  }

  CircleCheer? _cheerFrom(Map<String, dynamic>? data, Set<String> hidden) {
    if (data == null || data['kind'] != 'cheer') return null;
    final fromUid = data['fromUid'];
    final toUid = data['toUid'];
    if (fromUid is! String || toUid is! String || hidden.contains(fromUid)) return null;
    final phrase = data['phrase'] is String ? data['phrase'] as String : '';
    final reaction = data['reaction'] is String ? data['reaction'] as String : '';
    final note = data['note'] is String ? data['note'] as String : '';
    final at = data['at'];
    return CircleCheer(
      fromUid: fromUid,
      toUid: toUid,
      phrase: CheerText.phraseOk(phrase) ? phrase : '',
      reaction: CheerText.reactionOk(reaction) ? reaction : '',
      note: CheerText.note(note) ?? '',
      atMs: at is num ? at.toInt() : 0,
    );
  }

  Future<void> _commit(String circleId, String uid, QueuedCheer draft, {String? docId}) async {
    final circle = _db.collection('circles').doc(circleId);
    final rateRef = circle.collection('rates').doc(uid);
    final cheerRef = docId == null ? circle.collection('cheers').doc() : circle.collection('cheers').doc(docId);
    await _db.runTransaction((tx) async {
      final rate = await tx.get(rateRef);
      final window = rate.data()?['window'];
      final windowMs = window is Timestamp ? window.millisecondsSinceEpoch : 0;
      final count = (rate.data()?['count'] as num?)?.toInt() ?? 0;
      final now = DateTime.now().millisecondsSinceEpoch;
      final next = CheerWindow.nextCount(exists: rate.exists, count: count, windowMs: windowMs, nowMs: now);
      if (next == null) throw StateError('rate');
      final reset = !rate.exists || now - windowMs >= CheerWindow.hourMs;
      if (reset) {
        tx.set(rateRef, {'count': 1, 'window': FieldValue.serverTimestamp()});
      } else {
        tx.update(rateRef, {'count': next});
      }
      tx.set(cheerRef, {
        'fromUid': uid,
        'toUid': draft.toUid,
        'kind': 'cheer',
        if (draft.phrase.isNotEmpty) 'phrase': draft.phrase,
        if (draft.reaction.isNotEmpty) 'reaction': draft.reaction,
        if (draft.note.isNotEmpty) 'note': draft.note,
        'at': DateTime.now().millisecondsSinceEpoch,
      });
    });
  }

  Future<bool> _flush(String circleId, String uid) async {
    final queued = await _outbox.read();
    if (queued.isEmpty) return false;
    final left = <QueuedCheer>[];
    var delivered = false;
    for (var i = 0; i < queued.length; i++) {
      try {
        await _commit(circleId, uid, queued[i]);
        delivered = true;
      } on StateError {
        continue;
      } on FirebaseException catch (error) {
        if (_hold(error)) {
          left.addAll(queued.sublist(i));
          break;
        }
      }
    }
    await _outbox.write(left);
    return delivered;
  }

  bool _hold(FirebaseException error) {
    const codes = {'unavailable', 'network-request-failed', 'deadline-exceeded', 'cancelled'};
    return codes.contains(error.code);
  }

  Future<CircleView> _durable({
    required String id,
    required String kind,
    required Map<String, Object?> body,
    required Future<CircleView> Function() send,
  }) async {
    final pending = queue;
    if (pending != null && _uid != null) {
      await pending.enqueue(SyncOp(
        id: id,
        kind: kind,
        body: body,
        updatedUtcMs: DateTime.now().toUtc().millisecondsSinceEpoch,
      ));
    }
    final view = await _guard(send);
    if (pending != null && view.mode != 'offline') await pending.ack(id);
    return view;
  }

  Future<CircleView> _guard(Future<CircleView> Function() body) async {
    try {
      return await body();
    } on StateError {
      return const CircleView(mode: 'empty', notice: CircleCopy.full);
    } catch (error) {
      debugNote('circle', error);
      return const CircleView(mode: 'offline', notice: CircleCopy.unreachable);
    }
  }
}

abstract class CircleAuth {
  bool get configured;
  bool get signedIn;
  Future<String> anonymous();
  Future<String> sendLink(String email);
  Future<String> finishLink(String email, String link);
}

class OfflineCircleAuth implements CircleAuth {
  const OfflineCircleAuth();

  @override
  bool get configured => false;

  @override
  bool get signedIn => false;

  @override
  Future<String> anonymous() async => CircleCopy.offline;

  @override
  Future<String> sendLink(String email) async => CircleCopy.offline;

  @override
  Future<String> finishLink(String email, String link) async => CircleCopy.offline;
}

class FirebaseCircleAuth implements CircleAuth {
  FirebaseCircleAuth(this.accounts);

  final AccountService accounts;

  @override
  bool get configured => accounts.configured;

  @override
  bool get signedIn => accounts.user != null;

  @override
  Future<String> anonymous() async {
    if (!configured) return CircleCopy.offline;
    await accounts.signInAnonymous();
    return CircleCopy.signedIn;
  }

  @override
  Future<String> sendLink(String email) async {
    if (!configured) return CircleCopy.offline;
    final sent = await accounts.sendEmailLink(email);
    return sent ? CircleCopy.linkSent : CircleCopy.linkNeeds;
  }

  @override
  Future<String> finishLink(String email, String link) async {
    if (!configured) return CircleCopy.offline;
    await accounts.completeEmailLink(email, link);
    return CircleCopy.signedIn;
  }
}
