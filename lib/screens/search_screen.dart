import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/post_service.dart';
import '../services/user_service.dart';
import '../utils/media_utils.dart';
import '../widgets/common.dart';
import '../widgets/post_card.dart';
import 'hashtag_screen.dart';
import 'profile_screen.dart';

/// Explore tab: search people / #hashtags, plus a grid of recent posts.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _results = [];
  String _q = '';

  bool get _isTag => _q.startsWith('#');

  Future<void> _search(String q) async {
    setState(() => _q = q.trim());
    if (_isTag || _q.isEmpty) {
      setState(() => _results = []);
      return;
    }
    final r = await UserService.search(q);
    if (mounted) setState(() => _results = r);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          onChanged: _search,
          decoration: const InputDecoration(hintText: 'Search people or #hashtags', prefixIcon: Icon(Icons.search)),
        ),
      ),
      body: _q.isEmpty ? _grid() : _list(),
    );
  }

  Widget _list() {
    if (_isTag) {
      final tag = _q.substring(1).toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '');
      if (tag.isEmpty) return const SizedBox();
      return ListView(children: [
        ListTile(
          leading: const CircleAvatar(child: Icon(Icons.tag)),
          title: Text('#$tag'),
          subtitle: const Text('See posts with this hashtag'),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HashtagScreen(tag: tag))),
        ),
      ]);
    }
    return ListView.builder(
      itemCount: _results.length,
      itemBuilder: (_, i) {
        final u = _results[i].data();
        return ListTile(
          leading: Avatar(url: u['photoUrl'] as String?, radius: 22),
          title: Text(u['username'] ?? ''),
          subtitle: Text(u['name'] ?? ''),
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => ProfileScreen(uid: _results[i].id))),
        );
      },
    );
  }

  Widget _grid() {
    return StreamBuilder<Set<String>>(
      stream: UserService.followingIds(),
      builder: (context, f) {
        final following = f.data ?? <String>{};
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: PostService.explore(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final docs = sortNewest(snap.data!.docs).where((d) => UserService.canSee(d.data(), following)).toList();
            if (docs.isEmpty) return const Center(child: Text('Nothing to explore yet'));
            return GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, mainAxisSpacing: 2, crossAxisSpacing: 2),
              itemCount: docs.length,
              itemBuilder: (_, i) {
                final multi = ((docs[i].data()['mediaUrls'] as List?)?.length ?? 1) > 1;
                return GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('Explore')),
                        body: ListView(children: [PostCard(doc: docs[i])]),
                      ),
                    ),
                  ),
                  child: Stack(fit: StackFit.expand, children: [
                    CachedNetworkImage(imageUrl: docs[i].data()['mediaUrl'] ?? '', fit: BoxFit.cover),
                    if (multi)
                      const Positioned(top: 6, right: 6, child: Icon(Icons.collections, size: 18)),
                  ]),
                );
              },
            );
          },
        );
      },
    );
  }
}
