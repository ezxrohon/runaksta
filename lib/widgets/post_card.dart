import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../screens/comments_screen.dart';
import '../screens/hashtag_screen.dart';
import '../screens/likers_screen.dart';
import '../screens/profile_screen.dart';
import '../services/post_service.dart';
import '../services/share_service.dart';
import 'common.dart';
import 'send_sheet.dart';

class PostCard extends StatefulWidget {
  final DocumentSnapshot<Map<String, dynamic>> doc;
  final String collection;
  const PostCard({super.key, required this.doc, this.collection = 'posts'});

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  int _page = 0;
  bool _heart = false;

  Map<String, dynamic> get d => widget.doc.data() ?? {};

  List<String> get _urls {
    final l = (d['mediaUrls'] as List?)?.cast<String>() ?? [];
    return l.isNotEmpty ? l : [(d['mediaUrl'] as String?) ?? ''];
  }

  void _burst() {
    setState(() => _heart = true);
    Future.delayed(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _heart = false);
    });
  }

  /// Caption with tappable #hashtags.
  Widget _caption(BuildContext context, String caption) {
    final base = DefaultTextStyle.of(context).style;
    final spans = <InlineSpan>[
      TextSpan(text: '${d['username'] ?? ''} ', style: const TextStyle(fontWeight: FontWeight.w600)),
    ];
    final re = RegExp(r'#([A-Za-z0-9_]+)');
    var last = 0;
    for (final m in re.allMatches(caption)) {
      if (m.start > last) spans.add(TextSpan(text: caption.substring(last, m.start)));
      final tag = m.group(1)!;
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: GestureDetector(
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => HashtagScreen(tag: tag.toLowerCase()))),
          child: Text('#$tag', style: base.copyWith(color: Colors.lightBlueAccent)),
        ),
      ));
      last = m.end;
    }
    if (last < caption.length) spans.add(TextSpan(text: caption.substring(last)));
    return RichText(text: TextSpan(style: base, children: spans));
  }

  @override
  Widget build(BuildContext context) {
    final collection = widget.collection;
    final id = widget.doc.id;
    final owner = (d['uid'] as String?) ?? '';
    final me = FirebaseAuth.instance.currentUser!.uid;
    final created = (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    final likes = (d['likesCount'] as num?)?.toInt() ?? 0;
    final comments = (d['commentsCount'] as num?)?.toInt() ?? 0;
    final caption = (d['caption'] as String?) ?? '';
    final urls = _urls;

    return StreamBuilder<bool>(
      stream: PostService.isLiked(collection, id),
      builder: (context, snap) {
        final liked = snap.data ?? false;
        void like() => PostService.toggleLike(collection, id, liked, owner);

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
                      onSelected: (_) => PostService.delete(collection, id),
                      itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Delete'))],
                    )
                  : null,
            ),
            // Media (swipe for carousels)
            GestureDetector(
              onDoubleTap: () {
                if (!liked) like();
                _burst();
              },
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AspectRatio(
                    aspectRatio: 1,
                    child: PageView.builder(
                      itemCount: urls.length,
                      onPageChanged: (i) => setState(() => _page = i),
                      itemBuilder: (_, i) => CachedNetworkImage(
                        imageUrl: urls[i],
                        width: double.infinity,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => const Center(child: CircularProgressIndicator()),
                        errorWidget: (_, __, ___) => const Icon(Icons.broken_image),
                      ),
                    ),
                  ),
                  if (urls.length > 1)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                        child: Text('${_page + 1}/${urls.length}', style: const TextStyle(fontSize: 12)),
                      ),
                    ),
                  AnimatedOpacity(
                    opacity: _heart ? 1 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: const Icon(Icons.favorite, color: Colors.white, size: 96),
                  ),
                ],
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
                      builder: (_) => CommentsScreen(collection: collection, postId: id, ownerUid: owner),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Send in a message',
                  icon: const Icon(Icons.send_outlined),
                  onPressed: () => showSendSheet(
                    context,
                    postId: id,
                    collection: collection,
                    thumb: urls.first,
                    caption: caption,
                  ),
                ),
                if (urls.length > 1)
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        urls.length,
                        (i) => Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == _page ? Colors.lightBlueAccent : Colors.white24,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  const Spacer(),
                IconButton(
                  tooltip: 'Share to Instagram or other apps',
                  icon: const Icon(Icons.ios_share),
                  onPressed: () => ShareService.shareMedia(context, urls[_page.clamp(0, urls.length - 1)],
                      caption: caption),
                ),
                StreamBuilder<bool>(
                  stream: PostService.isSaved(id),
                  builder: (context, s) {
                    final saved = s.data ?? false;
                    return IconButton(
                      icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
                      onPressed: () => PostService.toggleSave(collection, id, urls.first, saved),
                    );
                  },
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => LikersScreen(collection: collection, postId: id)),
                ),
                child: Text(likes == 1 ? '1 like' : '$likes likes',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            if (caption.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                child: _caption(context, caption),
              ),
            if (comments > 0)
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CommentsScreen(collection: collection, postId: id, ownerUid: owner),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                  child: Text('View all $comments comments', style: const TextStyle(color: Colors.white54)),
                ),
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
