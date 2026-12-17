import 'package:cloud_firestore/cloud_firestore.dart';

/// The log sent to the signed-in user's own Firestore documents.
/// The callable never receives this map. It reads the documents itself.
class CompanionSyncPayload {
  const CompanionSyncPayload({
    required this.profile,
    required this.plan,
    required this.meals,
    required this.fasts,
    required this.water,
    required this.reflections,
  });

  final Map<String, Object?> profile;
  final Map<String, Object?> plan;
  final List<Map<String, Object?>> meals;
  final List<Map<String, Object?>> fasts;
  final List<Map<String, Object?>> water;
  final List<Map<String, Object?>> reflections;

  Map<String, Object?> toMap() => {
        'profile': profile,
        'plan': plan,
        'meals': meals,
        'fasts': fasts,
        'water': water,
        'reflections': reflections,
      };
}

abstract class CompanionSync {
  Future<void> push(String uid, CompanionSyncPayload payload);
}

class MemoryCompanionSync implements CompanionSync {
  String? uid;
  CompanionSyncPayload? last;

  @override
  Future<void> push(String uid, CompanionSyncPayload payload) async {
    this.uid = uid;
    last = payload;
  }
}

class FirestoreCompanionSync implements CompanionSync {
  @override
  Future<void> push(String uid, CompanionSyncPayload payload) async {
    final root = FirebaseFirestore.instance.collection('users').doc(uid);
    final batch = FirebaseFirestore.instance.batch();
    batch.set(root.collection('profile').doc('self'), _row(payload.profile));
    batch.set(root.collection('plan').doc('current'), _row(payload.plan));
    _put(batch, root, 'meals', payload.meals, 'm');
    _put(batch, root, 'fasts', payload.fasts, 'f');
    _put(batch, root, 'water', payload.water, 'w');
    _put(batch, root, 'reflections', payload.reflections, 'r');
    await batch.commit();
  }

  Map<String, dynamic> _row(Map<String, Object?> row) => Map<String, dynamic>.from(row);

  void _put(WriteBatch batch, DocumentReference<Map<String, dynamic>> root, String collection, List<Map<String, Object?>> rows, String prefix) {
    for (var i = 0; i < rows.length && i < 40; i++) {
      batch.set(root.collection(collection).doc('$prefix-$i'), _row(rows[i]));
    }
  }
}
