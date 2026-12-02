import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'storage_service.dart';
import 'user_service.dart';

class StoryService {
  static final _db = FirebaseFirestore.instance;
  static String get uid => FirebaseAuth.instance.currentUser!.uid;

  static Future<void> create(File file, {bool closeFriendsOnly = false}) async {
    final me = await UserService.me();
    final audience = closeFriendsOnly ? await UserService.closeFriendIds() : <String>[];
    final url = await StorageService.upload(file, 'stories', uid);
    final now = DateTime.now();
    await _db.collection('stories').add({
      'uid': uid,
      'username': me['username'],
      'userPhoto': me['photoUrl'],
      'mediaUrl': url,
      'ownerPrivate': me['isPrivate'] == true,
      'closeFriendsOnly': closeFriendsOnly,
      'audience': audience,
      'createdAt': Timestamp.fromDate(now),
      'expiresAt': Timestamp.fromDate(now.add(const Duration(hours: 24))),
    });
  }

  /// Stories that have not expired yet (24h).
  static Stream<QuerySnapshot<Map<String, dynamic>>> active() =>
      _db.collection('stories').where('expiresAt', isGreaterThan: Timestamp.now()).snapshots();

  /// Records that the current user viewed a story (shown to the story owner).
  static Future<void> markViewed(String storyId) async {
    try {
      final me = await UserService.me();
      await _db.collection('stories').doc(storyId).collection('views').doc(uid).set({
        'username': me['username'],
        'userPhoto': me['photoUrl'],
        'at': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> views(String storyId) => _db
      .collection('stories')
      .doc(storyId)
      .collection('views')
      .orderBy('at', descending: true)
      .snapshots();
}
