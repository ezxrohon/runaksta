import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'user_service.dart';

class ChatService {
  static final _db = FirebaseFirestore.instance;
  static String get uid => FirebaseAuth.instance.currentUser!.uid;

  static String chatId(String a, String b) {
    final l = [a, b]..sort();
    return l.join('_');
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> chats() =>
      _db.collection('chats').where('members', arrayContains: uid).snapshots();

  static Stream<QuerySnapshot<Map<String, dynamic>>> messages(String id) => _db
      .collection('chats')
      .doc(id)
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots();

  /// Sends a text message. [extra] adds fields for special messages, e.g.
  /// {'type': 'story_reply', 'storyUrl': ...} or {'type': 'post', 'postId': ..., 'collection': ..., 'thumb': ...}.
  static Future<void> send(String otherUid, String text, {Map<String, dynamic> extra = const {}}) async {
    final t = text.trim();
    if (t.isEmpty && extra.isEmpty) return;
    final me = await UserService.me();
    final other = (await UserService.ref(otherUid).get()).data() ?? {};
    final id = chatId(uid, otherUid);
    final chatRef = _db.collection('chats').doc(id);
    final preview = t.isNotEmpty ? t : (extra['type'] == 'post' ? 'Sent a post' : 'Sent an attachment');
    await chatRef.set({
      'members': [uid, otherUid],
      'users': {
        uid: {'username': me['username'], 'photoUrl': me['photoUrl']},
        otherUid: {'username': other['username'], 'photoUrl': other['photoUrl']},
      },
      'lastMessage': preview,
      'lastAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await chatRef.collection('messages').add({
      'from': uid,
      'text': t,
      'seen': false,
      'createdAt': FieldValue.serverTimestamp(),
      ...extra,
    });
  }

  /// Marks incoming messages as seen (only called when the reader has read receipts on).
  static Future<void> markSeen(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) async {
    final batch = _db.batch();
    var n = 0;
    for (final d in docs) {
      final m = d.data();
      if (m['from'] != uid && m['seen'] != true) {
        batch.update(d.reference, {'seen': true, 'seenAt': FieldValue.serverTimestamp()});
        n++;
      }
    }
    if (n > 0) await batch.commit();
  }

  /// Adds (or removes) the current user's emoji reaction on a message.
  static Future<void> react(String chatId, String messageId, String emoji, {bool remove = false}) => _db
      .collection('chats')
      .doc(chatId)
      .collection('messages')
      .doc(messageId)
      .update({'reactions.$uid': remove ? FieldValue.delete() : emoji});
}
