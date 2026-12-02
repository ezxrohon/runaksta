import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/post_service.dart';
import '../services/user_service.dart';
import '../utils/media_utils.dart';
import '../widgets/post_card.dart';

/// Posts for one hashtag.
class HashtagScreen extends StatelessWidget {
  final String tag;
  const HashtagScreen({super.key, required this.tag});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('#$tag')),
      body: StreamBuilder<Set<String>>(
        stream: UserService.followingIds(),
        builder: (context, f) {
          final following = f.data ?? <String>{};
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: PostService.byHashtag(tag),
            builder: (context, snap) {
              if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final docs = sortNewest(snap.data!.docs).where((d) => UserService.canSee(d.data(), following)).toList();
              if (docs.isEmpty) return Center(child: Text('No posts with #$tag yet'));
              return GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3, mainAxisSpacing: 2, crossAxisSpacing: 2),
                itemCount: docs.length,
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('Post')),
                        body: ListView(children: [PostCard(doc: docs[i])]),
                      ),
                    ),
                  ),
                  child: CachedNetworkImage(imageUrl: docs[i].data()['mediaUrl'] ?? '', fit: BoxFit.cover),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
