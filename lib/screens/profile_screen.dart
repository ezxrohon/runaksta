import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/chat_service.dart';
import '../services/post_service.dart';
import '../services/user_service.dart';
import '../widgets/common.dart';
import '../widgets/post_card.dart';
import 'chat_screen.dart';
import 'edit_profile_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  final String uid;
  const ProfileScreen({super.key, required this.uid});

  bool get _isMe => uid == UserService.uid;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: UserService.stream(uid),
          builder: (_, s) {
            final u = s.data?.data() ?? {};
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(u['username'] ?? ''),
                if (u['isPrivate'] == true) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.lock, size: 16),
                ],
              ],
            );
          },
        ),
        actions: [
          if (_isMe)
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              onPressed: () =>
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
            ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: UserService.stream(uid),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final u = snap.data!.data() ?? {};
          if (_isMe) return _content(context, u, true);
          return StreamBuilder<bool>(
            stream: UserService.isFollowing(uid),
            builder: (context, f) => _content(context, u, f.data ?? false),
          );
        },
      ),
    );
  }

  Widget _content(BuildContext context, Map<String, dynamic> u, bool following) {
    final locked = !_isMe && u['isPrivate'] == true && !following;
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Avatar(url: u['photoUrl'] as String?, radius: 42),
              const SizedBox(width: 20),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _stat('Posts', u['postsCount']),
                    _stat('Followers', u['followersCount']),
                    _stat('Following', u['followingCount']),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(u['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
              if ((u['bio'] ?? '').toString().isNotEmpty) Text(u['bio']),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _isMe ? _editButton(context) : _followRow(context, u, following),
        ),
        const SizedBox(height: 12),
        const Divider(height: 1),
        if (locked)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 50, horizontal: 24),
            child: Column(
              children: [
                Icon(Icons.lock_outline, size: 54),
                SizedBox(height: 12),
                Text('This account is private', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                SizedBox(height: 6),
                Text('Follow this account to see their posts, reels and stories.',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
              ],
            ),
          )
        else
          _grid(context),
      ],
    );
  }

  Widget _stat(String label, dynamic n) => Column(
        children: [
          Text('${n ?? 0}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.white60)),
        ],
      );

  Widget _editButton(BuildContext context) => OutlinedButton(
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(40)),
        onPressed: () =>
            Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
        child: const Text('Edit profile'),
      );

  Widget _followRow(BuildContext context, Map<String, dynamic> u, bool following) {
    return StreamBuilder<bool>(
      stream: UserService.hasRequested(uid),
      builder: (context, snap) {
        final requested = snap.data ?? false;
        final label = following ? 'Unfollow' : (requested ? 'Requested' : 'Follow');
        return Row(
          children: [
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(40),
                  backgroundColor: (following || requested) ? Colors.white12 : null,
                ),
                onPressed: () {
                  if (following) {
                    UserService.unfollow(uid);
                  } else if (requested) {
                    UserService.cancelRequest(uid);
                  } else {
                    UserService.follow(uid, otherPrivate: u['isPrivate'] == true);
                  }
                },
                child: Text(label),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(40)),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(
                      chatId: ChatService.chatId(UserService.uid, uid),
                      otherUid: uid,
                      otherName: u['username'] ?? '',
                      otherPhoto: u['photoUrl'] as String?,
                    ),
                  ),
                ),
                child: const Text('Message'),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _grid(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: PostService.userPosts(uid),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()));
        }
        final docs = snap.data!.docs.toList()
          ..sort((a, b) {
            final ta = (a['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 1 << 60;
            final tb = (b['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 1 << 60;
            return tb.compareTo(ta);
          });
        if (docs.isEmpty) {
          return const Padding(padding: EdgeInsets.all(40), child: Center(child: Text('No posts yet')));
        }
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, mainAxisSpacing: 2, crossAxisSpacing: 2),
          itemCount: docs.length,
          itemBuilder: (_, i) => GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => _PostDetail(id: docs[i].id)),
            ),
            child: CachedNetworkImage(imageUrl: docs[i]['mediaUrl'] ?? '', fit: BoxFit.cover),
          ),
        );
      },
    );
  }
}

class _PostDetail extends StatelessWidget {
  final String id;
  const _PostDetail({required this.id});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Post')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('posts').doc(id).snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          if (!snap.data!.exists) return const Center(child: Text('Post deleted'));
          return ListView(children: [PostCard(doc: snap.data!)]);
        },
      ),
    );
  }
}
