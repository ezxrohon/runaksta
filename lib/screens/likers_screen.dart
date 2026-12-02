import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/post_service.dart';
import '../services/user_service.dart';
import '../widgets/common.dart';
import 'profile_screen.dart';

/// "Liked by" list.
class LikersScreen extends StatelessWidget {
  final String collection;
  final String postId;
  const LikersScreen({super.key, required this.collection, required this.postId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Likes')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: PostService.likers(collection, postId),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snap.data!.docs;
          if (docs.isEmpty) return const Center(child: Text('No likes yet'));
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (_, i) => FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              future: UserService.ref(docs[i].id).get(),
              builder: (context, s) {
                final u = s.data?.data() ?? {};
                return ListTile(
                  leading: Avatar(url: u['photoUrl'] as String?, radius: 22),
                  title: Text(u['username'] ?? ''),
                  subtitle: Text(u['name'] ?? ''),
                  onTap: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => ProfileScreen(uid: docs[i].id))),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
