import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:timeago/timeago.dart' as timeago;

import 'notification_service.dart';
import 'storage_service.dart';

class UserService {
  static final _db = FirebaseFirestore.instance;
  static String get uid => FirebaseAuth.instance.currentUser!.uid;

  static DocumentReference<Map<String, dynamic>> ref(String id) => _db.collection('users').doc(id);

  static Stream<DocumentSnapshot<Map<String, dynamic>>> stream(String id) => ref(id).snapshots();

  static Future<Map<String, dynamic>> me() async => (await ref(uid).get()).data() ?? {};

  // ---------------------------------------------------------------- follow

  static Stream<bool> isFollowing(String other) =>
      ref(other).collection('followers').doc(uid).snapshots().map((s) => s.exists);

  static Stream<bool> hasRequested(String other) =>
      ref(other).collection('followRequests').doc(uid).snapshots().map((s) => s.exists);

  static Stream<Set<String>> followingIds() =>
      ref(uid).collection('following').snapshots().map((s) => s.docs.map((d) => d.id).toSet());

  /// Writes the follow relation + counters. Used for direct follows and for accepting requests.
  static Future<void> _link(String follower, String target, {String? alsoDeleteRequest}) async {
    final batch = _db.batch();
    batch.set(ref(follower).collection('following').doc(target), {'at': FieldValue.serverTimestamp()});
    batch.set(ref(target).collection('followers').doc(follower), {'at': FieldValue.serverTimestamp()});
    batch.update(ref(follower), {'followingCount': FieldValue.increment(1)});
    batch.update(ref(target), {'followersCount': FieldValue.increment(1)});
    if (alsoDeleteRequest != null) {
      batch.delete(ref(target).collection('followRequests').doc(alsoDeleteRequest));
    }
    await batch.commit();
  }

  /// Follow a public account, or send a follow request to a private one.
  static Future<void> follow(String other, {required bool otherPrivate}) async {
    if (otherPrivate) {
      final u = await me();
      await ref(other).collection('followRequests').doc(uid).set({
        'username': u['username'],
        'name': u['name'],
        'photoUrl': u['photoUrl'],
        'at': FieldValue.serverTimestamp(),
      });
      await NotificationService.send(toUid: other, type: 'follow_request');
      return;
    }
    await _link(uid, other);
    await NotificationService.send(toUid: other, type: 'follow');
  }

  static Future<void> unfollow(String other) async {
    final batch = _db.batch();
    batch.delete(ref(uid).collection('following').doc(other));
    batch.delete(ref(other).collection('followers').doc(uid));
    batch.update(ref(uid), {'followingCount': FieldValue.increment(-1)});
    batch.update(ref(other), {'followersCount': FieldValue.increment(-1)});
    await batch.commit();
  }

  static Future<void> cancelRequest(String other) =>
      ref(other).collection('followRequests').doc(uid).delete();

  static Stream<QuerySnapshot<Map<String, dynamic>>> requests() =>
      ref(uid).collection('followRequests').orderBy('at', descending: true).snapshots();

  static Future<void> acceptRequest(String requester) async {
    await _link(requester, uid, alsoDeleteRequest: requester);
    await NotificationService.send(toUid: requester, type: 'follow_accepted');
  }

  static Future<void> declineRequest(String requester) =>
      ref(uid).collection('followRequests').doc(requester).delete();

  // --------------------------------------------------------------- privacy

  /// Posts/reels/stories carry `ownerPrivate` so feeds can hide them from non-followers.
  static bool canSee(Map<String, dynamic> item, Set<String> following) {
    if (item['ownerPrivate'] != true) return true;
    final owner = item['uid'];
    return owner == uid || following.contains(owner);
  }

  static Future<void> setPrivate(bool value) async {
    await ref(uid).update({'isPrivate': value});
    for (final c in ['posts', 'reels', 'stories']) {
      final q = await _db.collection(c).where('uid', isEqualTo: uid).get();
      for (var i = 0; i < q.docs.length; i += 400) {
        final b = _db.batch();
        for (final d in q.docs.skip(i).take(400)) {
          b.update(d.reference, {'ownerPrivate': value});
        }
        await b.commit();
      }
    }
  }

  static Future<void> setReadReceipts(bool value) => ref(uid).update({'readReceipts': value});

  // ---------------------------------------------------------- close friends

  static Stream<Set<String>> closeFriendsStream() =>
      ref(uid).collection('closeFriends').snapshots().map((s) => s.docs.map((d) => d.id).toSet());

  static Future<List<String>> closeFriendIds() async =>
      (await ref(uid).collection('closeFriends').get()).docs.map((d) => d.id).toList();

  static Future<void> setCloseFriend(String other, bool value) {
    final r = ref(uid).collection('closeFriends').doc(other);
    return value ? r.set({'at': FieldValue.serverTimestamp()}) : r.delete();
  }

  /// Private-account rule plus the close-friends audience stored on the story.
  static bool canSeeStory(Map<String, dynamic> story, Set<String> following) {
    if (!canSee(story, following)) return false;
    if (story['closeFriendsOnly'] == true) {
      return story['uid'] == uid || (story['audience'] as List?)?.contains(uid) == true;
    }
    return true;
  }

  // ------------------------------------------------------------ lookups

  static Future<String?> uidForUsername(String name) async {
    final n = name.trim().replaceAll('@', '').toLowerCase();
    if (n.isEmpty) return null;
    final d = await _db.collection('usernames').doc(n).get();
    return d.data()?['uid'] as String?;
  }

  static Future<List<String>> uidsForUsernames(List<String> names) async {
    final out = <String>[];
    for (final n in names) {
      final id = await uidForUsername(n);
      if (id != null && !out.contains(id)) out.add(id);
    }
    return out;
  }

  /// Profiles of people the current user follows (used by "send to" and close friends).
  static Future<List<Map<String, dynamic>>> followedProfiles() async {
    final ids = (await ref(uid).collection('following').limit(60).get()).docs.map((d) => d.id).toList();
    final docs = await Future.wait(ids.map((id) => ref(id).get()));
    return docs.where((d) => d.exists).map((d) => {...d.data()!, 'uid': d.id}).toList();
  }

  static Future<void> setShowActivity(bool value) async {
    await ref(uid).update({'showActivity': value});
    await setOnline(value);
  }

  // -------------------------------------------------------------- presence

  /// When "show activity status" is off we never publish online/last seen at all.
  static Future<void> setOnline(bool online) async {
    try {
      final u = await me();
      final show = u['showActivity'] != false;
      await ref(uid).update({
        'isOnline': show && online,
        'lastSeen': show ? FieldValue.serverTimestamp() : null,
      });
    } catch (_) {}
  }

  /// "Active now" / "Active 5 minutes ago", or null when hidden by either side.
  static String? presenceText(Map<String, dynamic> other, Map<String, dynamic> me) {
    if (other['showActivity'] == false || me['showActivity'] == false) return null;
    if (other['isOnline'] == true) return 'Active now';
    final t = other['lastSeen'];
    if (t is Timestamp) return 'Active ${timeago.format(t.toDate())}';
    return null;
  }

  // --------------------------------------------------------------- profile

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
