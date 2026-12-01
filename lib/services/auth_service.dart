import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'user_service.dart';

class AuthService {
  static final _auth = FirebaseAuth.instance;
  static final _db = FirebaseFirestore.instance;

  /// Returns an error message, or null on success.
  static Future<String?> signUp({
    required String email,
    required String password,
    required String username,
    required String name,
  }) async {
    final uname = username.trim().toLowerCase();
    if (!RegExp(r'^[a-z0-9._]{3,20}$').hasMatch(uname)) {
      return 'Username must be 3-20 characters: letters, numbers, . or _';
    }
    try {
      final taken = await _db.collection('usernames').doc(uname).get();
      if (taken.exists) return 'Username already taken';

      final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      final id = cred.user!.uid;
      final batch = _db.batch();
      batch.set(_db.collection('usernames').doc(uname), {'uid': id});
      batch.set(_db.collection('users').doc(id), {
        'username': uname,
        'name': name.trim(),
        'bio': '',
        'photoUrl': '',
        'postsCount': 0,
        'followersCount': 0,
        'followingCount': 0,
        'isPrivate': false,
        'showActivity': true,
        'readReceipts': true,
        'isOnline': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? e.code;
    } catch (e) {
      return e.toString();
    }
  }

  static Future<String?> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? e.code;
    }
  }

  static Future<void> signOut() async {
    await UserService.setOnline(false);
    await _auth.signOut();
  }
}
