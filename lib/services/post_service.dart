import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'notification_service.dart';
import 'storage_service.dart';
import 'user_service.dart';

/// Handles both `posts` (photos) and `reels` (videos) collections.
class PostService {
  static final _db = FirebaseFirestore.instance;
  static String get uid => FirebaseAuth.instance.currentUser!.uid;

  static Future<void> create({
    required File file,
    required String caption,
    required String collection, // 'posts' or 'reels'
  }) async {
    final me = await UserService.me();
    final isReel = collection == 'reels';
    final url = await StorageService.upload(file, collection, uid, ext: isReel ? 'mp4' : 'jpg');
    await _db.collection(collection).add({
      'uid': uid,
      'username': me['username'],
      'userPhoto': me['photoUrl'],
      'mediaUrl': url,
      'ownerPrivate': me['isPrivate'] == true,
      'caption': caption.trim(),
      'likesCount': 0,
      'commentsCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (!isReel) {
      await UserService.ref(uid).update({'postsCount': FieldValue.increment(1)});
    }
  }

  static Future<void> delete(String collection, String id) async {
    await _db.collection(collection).doc(id).delete();
    if (collection == 'posts') {
      await UserService.ref(uid).update({'postsCount': FieldValue.increment(-1)});
    }
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> feed() =>
      _db.collection('posts').orderBy('createdAt', descending: true).limit(50).snapshots();

  static Stream<QuerySnapshot<Map<String, dynamic>>> reels() =>
      _db.collection('reels').orderBy('createdAt', descending: true).limit(30).snapshots();

  static Stream<QuerySnapshot<Map<String, dynamic>>> userPosts(String userId) =>
      _db.collection('posts').where('uid', isEqualTo: userId).snapshots();

  static Stream<bool> isLiked(String collection, String id) =>
      _db.collection(collection).doc(id).collection('likes').doc(uid).snapshots().map((s) => s.exists);

  static Future<void> toggleLike(String collection, String id, bool liked, String ownerUid) async {
    final ref = _db.collection(collection).doc(id);
    final likeRef = ref.collection('likes').doc(uid);
    final batch = _db.batch();
    if (liked) {
      batch.delete(likeRef);
      batch.update(ref, {'likesCount': FieldValue.increment(-1)});
    } else {
      batch.set(likeRef, {'at': FieldValue.serverTimestamp()});
      batch.update(ref, {'likesCount': FieldValue.increment(1)});
    }
    await batch.commit();
    if (!liked) {
      await NotificationService.send(toUid: ownerUid, type: 'like', postId: id);
    }
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> comments(String collection, String id) => _db
      .collection(collection)
      .doc(id)
      .collection('comments')
      .orderBy('createdAt', descending: true)
      .snapshots();

  static Future<void> addComment(String collection, String id, String text, String ownerUid) async {
    final me = await UserService.me();
    final ref = _db.collection(collection).doc(id);
    final batch = _db.batch();
    batch.set(ref.collection('comments').doc(), {
      'uid': uid,
      'username': me['username'],
      'userPhoto': me['photoUrl'],
      'text': text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(ref, {'commentsCount': FieldValue.increment(1)});
    await batch.commit();
    await NotificationService.send(toUid: ownerUid, type: 'comment', postId: id, text: text.trim());
  }
}
