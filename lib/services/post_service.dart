import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../utils/media_utils.dart';
import 'notification_service.dart';
import 'storage_service.dart';
import 'user_service.dart';

typedef QSnap = QuerySnapshot<Map<String, dynamic>>;

/// Handles both `posts` (photos, carousels) and `reels` (videos) collections.
class PostService {
  static final _db = FirebaseFirestore.instance;
  static String get uid => FirebaseAuth.instance.currentUser!.uid;

  // ---------------------------------------------------------------- create

  static Future<void> create({
    required List<File> files, // several images = carousel; one video for reels
    required String caption,
    required String collection, // 'posts' or 'reels'
    List<String> taggedUsernames = const [],
  }) async {
    final me = await UserService.me();
    final isReel = collection == 'reels';
    final urls = <String>[];
    for (final f in files) {
      urls.add(await StorageService.upload(f, collection, uid, ext: isReel ? 'mp4' : 'jpg'));
    }
    final tagged = await UserService.uidsForUsernames(taggedUsernames);
    final ref = await _db.collection(collection).add({
      'uid': uid,
      'username': me['username'],
      'userPhoto': me['photoUrl'],
      'mediaUrl': urls.first,
      'mediaUrls': urls,
      'ownerPrivate': me['isPrivate'] == true,
      'caption': caption.trim(),
      'hashtags': extractHashtags(caption),
      'taggedUids': tagged,
      'likesCount': 0,
      'commentsCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (!isReel) {
      await UserService.ref(uid).update({'postsCount': FieldValue.increment(1)});
    }
    for (final t in tagged) {
      await NotificationService.send(toUid: t, type: 'tag', postId: ref.id);
    }
  }

  static Future<void> delete(String collection, String id) async {
    await _db.collection(collection).doc(id).delete();
    if (collection == 'posts') {
      await UserService.ref(uid).update({'postsCount': FieldValue.increment(-1)});
    }
  }

  // --------------------------------------------------------------- streams

  static Stream<QSnap> feed() =>
      _db.collection('posts').orderBy('createdAt', descending: true).limit(50).snapshots();

  static Stream<QSnap> explore() =>
      _db.collection('posts').orderBy('createdAt', descending: true).limit(90).snapshots();

  static Stream<QSnap> byHashtag(String tag) =>
      _db.collection('posts').where('hashtags', arrayContains: tag.toLowerCase()).limit(60).snapshots();

  static Stream<QSnap> reels() =>
      _db.collection('reels').orderBy('createdAt', descending: true).limit(30).snapshots();

  static Stream<QSnap> userPosts(String userId) =>
      _db.collection('posts').where('uid', isEqualTo: userId).snapshots();

  static Stream<QSnap> userReels(String userId) =>
      _db.collection('reels').where('uid', isEqualTo: userId).snapshots();

  static Stream<QSnap> tagged(String userId) =>
      _db.collection('posts').where('taggedUids', arrayContains: userId).snapshots();

  // ----------------------------------------------------------------- likes

  static Stream<bool> isLiked(String collection, String id) =>
      _db.collection(collection).doc(id).collection('likes').doc(uid).snapshots().map((s) => s.exists);

  static Stream<QSnap> likers(String collection, String id) => _db
      .collection(collection)
      .doc(id)
      .collection('likes')
      .orderBy('at', descending: true)
      .limit(100)
      .snapshots();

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

  // ----------------------------------------------------------------- saved

  static Stream<bool> isSaved(String id) =>
      UserService.ref(uid).collection('saved').doc(id).snapshots().map((s) => s.exists);

  static Future<void> toggleSave(String collection, String id, String mediaUrl, bool saved) async {
    final r = UserService.ref(uid).collection('saved').doc(id);
    if (saved) {
      await r.delete();
    } else {
      await r.set({'collection': collection, 'mediaUrl': mediaUrl, 'at': FieldValue.serverTimestamp()});
    }
  }

  static Stream<QSnap> savedItems() =>
      UserService.ref(uid).collection('saved').orderBy('at', descending: true).snapshots();

  // -------------------------------------------------------------- comments

  static Stream<QSnap> comments(String collection, String id) => _db
      .collection(collection)
      .doc(id)
      .collection('comments')
      .orderBy('createdAt', descending: true)
      .snapshots();

  /// [parentId] makes this a reply; [replyToUid] is who gets the "replied" notification.
  static Future<void> addComment(
    String collection,
    String id,
    String text,
    String ownerUid, {
    String? parentId,
    String? replyToUid,
  }) async {
    final me = await UserService.me();
    final ref = _db.collection(collection).doc(id);
    final batch = _db.batch();
    batch.set(ref.collection('comments').doc(), {
      'uid': uid,
      'username': me['username'],
      'userPhoto': me['photoUrl'],
      'text': text.trim(),
      'parentId': parentId,
      'likesCount': 0,
      'pinned': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(ref, {'commentsCount': FieldValue.increment(1)});
    await batch.commit();
    await NotificationService.send(
      toUid: replyToUid ?? ownerUid,
      type: parentId == null ? 'comment' : 'reply',
      postId: id,
      text: text.trim(),
    );
  }

  static Stream<bool> isCommentLiked(String collection, String postId, String commentId) => _db
      .collection(collection)
      .doc(postId)
      .collection('comments')
      .doc(commentId)
      .collection('likes')
      .doc(uid)
      .snapshots()
      .map((s) => s.exists);

  static Future<void> toggleCommentLike(String collection, String postId, String commentId, bool liked) async {
    final ref = _db.collection(collection).doc(postId).collection('comments').doc(commentId);
    final batch = _db.batch();
    if (liked) {
      batch.delete(ref.collection('likes').doc(uid));
      batch.update(ref, {'likesCount': FieldValue.increment(-1)});
    } else {
      batch.set(ref.collection('likes').doc(uid), {'at': FieldValue.serverTimestamp()});
      batch.update(ref, {'likesCount': FieldValue.increment(1)});
    }
    await batch.commit();
  }

  static Future<void> pinComment(String collection, String postId, String commentId, bool pinned) => _db
      .collection(collection)
      .doc(postId)
      .collection('comments')
      .doc(commentId)
      .update({'pinned': pinned});

  static Future<void> deleteComment(String collection, String postId, String commentId) async {
    final ref = _db.collection(collection).doc(postId);
    final batch = _db.batch();
    batch.delete(ref.collection('comments').doc(commentId));
    batch.update(ref, {'commentsCount': FieldValue.increment(-1)});
    await batch.commit();
  }
}
