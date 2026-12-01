import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'notification_service.dart';
import 'storage_service.dart';

class UserService {
  static final _db = FirebaseFirestore.instance;
  static String get uid => FirebaseAuth.instance.currentUser!.uid;

  static DocumentReference<Map<String, dynamic>> ref(String id) => _db.collection('users').doc(id);

  static Stream<DocumentSnapshot<Map<String, dynamic>>> stream(String id) => ref(id).snapshots();

  static Future<Map<String, dynamic>> me() async => (await ref(uid).get()).data() ?? {};

  static Stream<bool> isFollowing(String other) =>
      ref(other).collection('followers').doc(uid).snapshots().map((s) => s.exists);

  static Future<void> toggleFollow(String other, bool currentlyFollowing) async {
    final batch = _db.batch();
    final mine = ref(uid).collection('following').doc(other);
    final theirs = ref(other).collection('followers').doc(uid);
    if (currentlyFollowing) {
      batch.delete(mine);
      batch.delete(theirs);
      batch.update(ref(uid), {'followingCount': FieldValue.increment(-1)});
      batch.update(ref(other), {'followersCount': FieldValue.increment(-1)});
    } else {
      batch.set(mine, {'at': FieldValue.serverTimestamp()});
      batch.set(theirs, {'at': FieldValue.serverTimestamp()});
      batch.update(ref(uid), {'followingCount': FieldValue.increment(1)});
      batch.update(ref(other), {'followersCount': FieldValue.increment(1)});
    }
    await batch.commit();
    if (!currentlyFollowing) {
      await NotificationService.send(toUid: other, type: 'follow');
    }
  }

  static Future<void> updateProfile({required String name, required String bio, File? photo}) async {
    final data = <String, dynamic>{'name': name.trim(), 'bio': bio.trim()};
    if (photo != null) data['photoUrl'] = await StorageService.upload(photo, 'avatars', uid);
    await ref(uid).update(data);
  }

  static Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> search(String q) async {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return [];
    final r = await _db
        .collection('users')
        .where('username', isGreaterThanOrEqualTo: s)
        .where('username', isLessThanOrEqualTo: '$s')
        .limit(20)
        .get();
    return r.docs;
  }
}
