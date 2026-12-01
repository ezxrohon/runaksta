import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../screens/comments_screen.dart';
import '../screens/profile_screen.dart';
import '../services/post_service.dart';
import '../services/share_service.dart';
import 'common.dart';

class PostCard extends StatelessWidget {
  final DocumentSnapshot<Map<String, dynamic>> doc;
  final String collection;
  const PostCard({super.key, required this.doc, this.collection = 'posts'});

  @override
  Widget build(BuildContext context) {
    final d = doc.data() ?? {};
    final owner = (d['uid'] as String?) ?? '';
    final me = FirebaseAuth.instance.currentUser!.uid;
    final created = (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    final likes = (d['likesCount'] as num?)?.toInt() ?? 0;
    final comments = (d['commentsCount'] as num?)?.toInt() ?? 0;
    final caption = (d['caption'] as String?) ?? '';

    return StreamBuilder<bool>(
      stream: PostService.isLiked(collection, doc.id),
      builder: (context, snap) {
        final liked = snap.data ?? false;
        void like() => PostService.toggleLike(collection, doc.id, liked, owner);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              leading: Avatar(url: d['userPhoto'] as String?, radius: 18),
              title: Text(d['username'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => ProfileScreen(uid: owner))),
              trailing: owner == me
                  ? PopupMenuButton<String>(
                      onSelected: (_) => PostService.delete(collection, doc.id),
                      itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Delete'))],
                    )
                  : null,
            ),
            GestureDetector(
              onDoubleTap: () {
                if (!liked) like();
              },
              child: CachedNetworkImage(
                imageUrl: d['mediaUrl'] ?? '',
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (_, __) => const AspectRatio(
                    aspectRatio: 1, child: Center(child: CircularProgressIndicator())),
                errorWidget: (_, __, ___) =>
                    const AspectRatio(aspectRatio: 1, child: Icon(Icons.broken_image)),
              ),
            ),
            Row(
              children: [
                IconButton(
                  icon: Icon(liked ? Icons.favorite : Icons.favorite_border,
                      color: liked ? Colors.redAccent : null),
                  onPressed: like,
                ),
                IconButton(
                  icon: const Icon(Icons.mode_comment_outlined),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          CommentsScreen(collection: collection, postId: doc.id, ownerUid: owner),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Share to Instagram or other apps',
                  icon: const Icon(Icons.send_outlined),
                  onPressed: () => ShareService.shareMedia(
                    context,
                    d['mediaUrl'] ?? '',
                    caption: caption,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text('$likes likes', style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            if (caption.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                child: RichText(
                  text: TextSpan(
                    style: DefaultTextStyle.of(context).style,
                    children: [
                      TextSpan(text: '${d['username'] ?? ''} ', style: const TextStyle(fontWeight: FontWeight.w600)),
                      TextSpan(text: caption),
                    ],
                  ),
                ),
              ),
            if (comments > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                child: Text('View all $comments comments', style: const TextStyle(color: Colors.white54)),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 18),
              child: Text(timeago.format(created), style: const TextStyle(color: Colors.white38, fontSize: 12)),
            ),
          ],
        );
      },
    );
  }
}
