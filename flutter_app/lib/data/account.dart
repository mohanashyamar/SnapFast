import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../boot.dart';
import '../config.dart';
import '../debug_log.dart';
import '../domain/backup.dart';
import '../domain/companion.dart';
import '../domain/surface_copy.dart';
import '../platform/google_client.dart';
import 'vision_client.dart';

class AccountService {
  bool get configured => AppConfig.firebaseConfigured;

  User? get user {
    if (!AppBoot.accountReady(configured: configured, firebaseReady: AppBoot.firebaseReady)) return null;
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (error) {
      debugNote('account', error);
      return null;
    }
  }

  bool get canBackup {
    final u = user;
    return u != null && !u.isAnonymous;
  }

  Future<UserCredential> signInEmail(String email, String password) async {
    final auth = FirebaseAuth.instance;
    try {
      return await auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
        return auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      }
      rethrow;
    }
  }

  Future<UserCredential> signInGoogle({String? resourceClientId}) async {
    final id = GoogleClientId.resolve(dartDefine: AppConfig.googleWebClientId, resource: resourceClientId);
    if (id.isEmpty) throw SnapGoogleException(GoogleClientId.missingNotice);
    await GoogleSignIn.instance.initialize(serverClientId: id);
    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) throw SnapGoogleException('Google did not return an id token');
    return FirebaseAuth.instance.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
  }

  Future<UserCredential> signInAnonymous() => FirebaseAuth.instance.signInAnonymously();

  /// True only when the caller already has consent and there is no signed-in user.
  /// An estimate must not create an anonymous id before that consent.
  static bool shouldSignInAnonymously({required bool allowAnonymous, required bool hasUser}) => allowAnonymous && !hasUser;

  /// App Check token, Firebase id token, and uid. The vision Worker keys quota off the uid.
  /// SnapFast does not copy these tokens into preferences. The Firebase SDK keeps them.
  /// [allowAnonymous] is set only after the person has agreed to an estimate or a coach send.
  Future<VisionHeaders> visionHeaders({bool allowAnonymous = false}) async {
    if (!configured) return const VisionHeaders();
    var appCheck = '';
    try {
      appCheck = await FirebaseAppCheck.instance.getToken() ?? '';
    } catch (error) {
      debugNote('app check', error);
    }
    var current = FirebaseAuth.instance.currentUser;
    if (shouldSignInAnonymously(allowAnonymous: allowAnonymous, hasUser: current != null)) {
      current = (await FirebaseAuth.instance.signInAnonymously()).user;
    }
    if (current == null) return VisionHeaders(appCheck: appCheck);
    final token = await current.getIdToken() ?? '';
    return VisionHeaders(appCheck: appCheck, bearer: token, uid: current.uid);
  }

  Future<void> signOut() async {
    if (AppConfig.googleWebClientId.isNotEmpty) {
      await GoogleSignIn.instance.signOut();
    }
    await FirebaseAuth.instance.signOut();
  }

  Future<void> upload(Uint8List bytes) async {
    if (!canBackup) throw StateError('Sign in with email or Google before backup');
    final parts = BackupChunks.split(bytes);
    final uid = user!.uid;
    final db = FirebaseFirestore.instance;
    await db.collection('users').doc(uid).collection('backup').doc('meta').set({
      'parts': parts.length,
      'updatedAt': FieldValue.serverTimestamp(),
      'v': 1,
    });
    for (var i = 0; i < parts.length; i++) {
      await db.collection('users').doc(uid).collection('chunks').doc('$i').set({'d': Blob(parts[i])});
    }
  }

  Future<Uint8List> download() async {
    if (!canBackup) throw StateError('Sign in with email or Google before restore');
    final uid = user!.uid;
    final db = FirebaseFirestore.instance;
    final meta = await db.collection('users').doc(uid).collection('backup').doc('meta').get();
    final parts = (meta.data()?['parts'] as num?)?.toInt() ?? 0;
    if (parts <= 0) return Uint8List(0);
    if (parts > BackupChunks.maxParts) throw StateError('backup has $parts parts');
    final chunks = <Uint8List>[];
    for (var i = 0; i < parts; i++) {
      final doc = await db.collection('users').doc(uid).collection('chunks').doc('$i').get();
      final raw = doc.data()?['d'];
      if (raw is! Blob) throw StateError('missing chunk $i');
      if (raw.bytes.length > BackupChunks.maxChunk) throw StateError('chunk $i is too large');
      chunks.add(Uint8List.fromList(raw.bytes));
    }
    return BackupChunks.join(chunks);
  }

  Future<void> deleteAccount() async {
    if (!configured) throw StateError(SurfaceCopy.accountOffline);
    final u = user;
    if (u == null || u.isAnonymous) throw StateError(SurfaceCopy.accountMissing);
    final uid = u.uid;
    final db = FirebaseFirestore.instance;
    final chunks = await db.collection('users').doc(uid).collection('chunks').get();
    for (final doc in chunks.docs) {
      await doc.reference.delete();
    }
    await db.collection('users').doc(uid).collection('backup').doc('meta').delete();
    for (final name in CompanionCollections.clientDelete) {
      final rows = await db.collection('users').doc(uid).collection(name).get();
      for (final doc in rows.docs) {
        await doc.reference.delete();
      }
    }
    await u.delete();
  }

  /// Email-link sign-in for a circle. Returns false until a continue URL is set.
  Future<bool> sendEmailLink(String email) async {
    const url = AppConfig.emailLinkUrl;
    if (!configured || !url.startsWith('https://') || !email.contains('@')) return false;
    await FirebaseAuth.instance.sendSignInLinkToEmail(
      email: email.trim(),
      actionCodeSettings: ActionCodeSettings(
        url: url,
        handleCodeInApp: true,
        androidPackageName: AppConfig.circleAndroidPackage,
        androidInstallApp: true,
        iOSBundleId: AppConfig.circleIosBundle,
      ),
    );
    return true;
  }

  Future<void> completeEmailLink(String email, String link) async {
    if (!configured || !link.contains('oobCode')) return;
    await FirebaseAuth.instance.signInWithEmailLink(email: email.trim(), emailLink: link);
  }
}
