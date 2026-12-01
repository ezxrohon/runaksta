import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'user_service.dart';

/// In-app notifications stored at users/{uid}/notifications.
class NotificationService {
  static final _db = FirebaseFirestore.instance;

  static Future<void> send({
    required String toUid,
    required String type, // like | comment | follow
    String? postId,
    String? text,
  }) async {
    final me = FirebaseAuth.instance.currentUser!.uid;
    if (toUid == me) return;
    final u = await UserService.me();
    await _db.collection('users').doc(toUid).collection('notifications').add({
      'type': type,
      'fromUid': me,
      'fromUsername': u['username'],
      'fromPhoto': u['photoUrl'],
      'postId': postId,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> stream() => _db
      .collection('users')
      .doc(UserService.uid)
      .collection('notifications')
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots();
}
