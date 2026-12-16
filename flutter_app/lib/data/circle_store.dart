import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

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

  Future<CircleView> cheer(String toUid);

  Future<CircleView> block(String uid);

  Future<CircleView> report(String uid, String note);

  Future<CircleView> leave();

  Future<CircleView> deleteMyData();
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
  Future<CircleView> cheer(String toUid) async => CircleView.offlineView;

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
  CirclePulse _pulse = CirclePulse.publish(share: CircleShare.off, status: CircleStatus.quiet);
  String uid = 'local';

  void seed(CircleView view) => _view = view;

  CirclePulse get pulse => _pulse;

  @override
  Future<CircleView> load() async => _visible();

  @override
  Future<CircleView> create(String name) async {
    final code = InviteCode.make(_random);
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
    if (!InviteCode.valid(code) || _view.members.length >= 12) {
      return CircleView(mode: _view.mode, notice: CircleCopy.full, members: _view.members, inviteCode: _view.inviteCode, name: _view.name, circleId: _view.circleId, cheers: _view.cheers);
    }
    final people = [..._view.members, CirclePerson(uid: uid, name: 'A member', status: CircleStatus.quiet)];
    _view = CircleView(mode: 'ready', circleId: 'joined', name: 'A circle', inviteCode: code, members: people, cheers: _view.cheers);
    return _visible();
  }

  @override
  Future<CircleView> publish(CirclePulse pulse) async {
    _pulse = pulse;
    _view = _withStatus(uid, pulse.status);
    return _visible();
  }

  @override
  Future<CircleView> cheer(String toUid) async {
    if (_blocked.contains(toUid) || toUid == uid) return _visible();
    _view = CircleView(
      mode: 'ready',
      circleId: _view.circleId,
      name: _view.name,
      inviteCode: _view.inviteCode,
      members: _view.members,
      cheers: [..._view.cheers, CircleCheer(fromUid: uid, toUid: toUid)],
    );
    return _visible();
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
    _view = const CircleView(mode: 'empty', notice: CircleCopy.left);
    return _view;
  }

  @override
  Future<CircleView> deleteMyData() async {
    _blocked.clear();
    _view = const CircleView(mode: 'empty', notice: CircleCopy.deleted);
    _pulse = CirclePulse.publish(share: CircleShare.off, status: CircleStatus.quiet);
    return _view;
  }

  CircleView _visible() {
    final people = _view.members.where((person) => !_blocked.contains(person.uid)).toList();
    return CircleView(mode: _view.mode, circleId: _view.circleId, name: _view.name, inviteCode: _view.inviteCode, members: people, cheers: _view.cheers, notice: _view.notice);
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
  FirestoreCircleStore(this.accounts, {this._firestore, this.queue, Random? random}) : _random = random ?? Random.secure();

  final AccountService accounts;
  final FirebaseFirestore? _firestore;
  final SyncQueue? queue;
  final Random _random;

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
        return _read(membership);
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
        batch.set(_db.collection('invites').doc(code), {'circleId': id, 'ownerUid': uid});
        batch.set(_db.collection('circles').doc(id).collection('members').doc(uid), {'uid': uid, 'name': 'A member'});
        batch.set(_db.collection('circles').doc(id).collection('pulses').doc(uid), CirclePulse.publish(share: CircleShare.off, status: CircleStatus.quiet).toMap());
        batch.set(_db.collection('memberships').doc(uid), {'circleId': id});
        await batch.commit();
        return _read(id);
      });

  @override
  Future<CircleView> join(String code) => _guard(() async {
        final uid = _uid;
        if (uid == null || !InviteCode.valid(code)) return CircleView.offlineView;
        final invite = await _db.collection('invites').doc(code).get();
        final circleId = invite.data()?['circleId'];
        if (circleId is! String || circleId.isEmpty) return const CircleView(mode: 'empty', notice: CircleCopy.empty);
        final circle = _db.collection('circles').doc(circleId);
        await _db.runTransaction((tx) async {
          final snap = await tx.get(circle);
          final count = (snap.data()?['memberCount'] as num?)?.toInt() ?? 0;
          if (count >= 12) throw StateError('full');
          tx.update(circle, {'memberCount': count + 1});
          tx.set(circle.collection('members').doc(uid), {'uid': uid, 'name': 'A member'});
          tx.set(circle.collection('pulses').doc(uid), CirclePulse.publish(share: CircleShare.off, status: CircleStatus.quiet).toMap());
          tx.set(_db.collection('memberships').doc(uid), {'circleId': circleId});
        });
        return _read(circleId);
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
  Future<CircleView> cheer(String toUid) {
    final uid = _uid;
    final stamp = DateTime.now().toUtc().millisecondsSinceEpoch;
    final id = 'cheer:${uid ?? 'signed-out'}:$toUid:$stamp';
    return _durable(
      id: id,
      kind: 'cheer',
      body: {'fromUid': uid ?? '', 'toUid': toUid, 'kind': 'cheer'},
      send: () async {
        final circleId = uid == null ? null : await _membership(uid);
        if (uid == null || circleId == null || uid == toUid) return CircleView.offlineView;
        await _db.collection('circles').doc(circleId).collection('cheers').doc(id).set({'fromUid': uid, 'toUid': toUid, 'kind': 'cheer'});
        return _read(circleId);
      },
    );
  }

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
      final batch = _db.batch();
      if (count <= 1) {
        batch.delete(circle);
        final code = snap.data()?['inviteCode'];
        if (code is String && code.isNotEmpty) batch.delete(_db.collection('invites').doc(code));
      } else {
        batch.update(circle, {'memberCount': count - 1});
      }
      batch.delete(circle.collection('members').doc(uid));
      batch.delete(circle.collection('pulses').doc(uid));
      batch.delete(_db.collection('memberships').doc(uid));
      final cheers = await circle.collection('cheers').where('fromUid', isEqualTo: uid).get();
      for (final doc in cheers.docs) {
        batch.delete(doc.reference);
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
    }
    return CircleView(mode: 'empty', notice: deleteReports ? CircleCopy.deleted : CircleCopy.left);
  }

  Future<String?> _membership(String uid) async {
    final found = await _db.collection('memberships').doc(uid).get();
    final circleId = found.data()?['circleId'];
    return circleId is String && circleId.isNotEmpty ? circleId : null;
  }

  Future<CircleView> _read(String circleId) async {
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
    return CircleView(
      mode: 'ready',
      circleId: circleId,
      name: (data['name'] as String?) ?? 'A circle',
      inviteCode: (data['inviteCode'] as String?) ?? '',
      members: people,
      cheers: [
        for (final cheer in cheers.docs)
          if (cheer.data()['kind'] == 'cheer' && cheer.data()['fromUid'] is String && cheer.data()['toUid'] is String)
            CircleCheer(fromUid: cheer.data()['fromUid'] as String, toUid: cheer.data()['toUid'] as String),
      ],
    );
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
