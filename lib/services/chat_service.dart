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

  static Future<void> send(String otherUid, String text) async {
    final t = text.trim();
    if (t.isEmpty) return;
    final me = await UserService.me();
    final other = (await UserService.ref(otherUid).get()).data() ?? {};
    final id = chatId(uid, otherUid);
    final chatRef = _db.collection('chats').doc(id);
    await chatRef.set({
      'members': [uid, otherUid],
      'users': {
        uid: {'username': me['username'], 'photoUrl': me['photoUrl']},
        otherUid: {'username': other['username'], 'photoUrl': other['photoUrl']},
      },
      'lastMessage': t,
      'lastAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await chatRef.collection('messages').add({
      'from': uid,
      'text': t,
      'seen': false,
      'createdAt': FieldValue.serverTimestamp(),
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
}
