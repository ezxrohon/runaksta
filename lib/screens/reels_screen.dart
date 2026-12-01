import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../services/post_service.dart';
import '../services/share_service.dart';
import '../services/user_service.dart';
import '../widgets/common.dart';
import 'comments_screen.dart';

class ReelsScreen extends StatefulWidget {
  const ReelsScreen({super.key});

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(backgroundColor: Colors.transparent, title: const Text('Reels')),
      body: StreamBuilder<Set<String>>(
        stream: UserService.followingIds(),
        builder: (context, followSnap) {
          final following = followSnap.data ?? <String>{};
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: PostService.reels(),
            builder: (context, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              // Reels from private accounts only show for their followers (and the owner).
              final docs = snap.data!.docs.where((d) => UserService.canSee(d.data(), following)).toList();
              if (docs.isEmpty) return const Center(child: Text('No reels yet. Be the first!'));
              return PageView.builder(
                scrollDirection: Axis.vertical,
                itemCount: docs.length,
                onPageChanged: (p) => setState(() => _page = p),
                itemBuilder: (_, i) => ReelItem(doc: docs[i], active: i == _page),
              );
            },
          );
        },
      ),
    );
  }
}

class ReelItem extends StatefulWidget {
  final DocumentSnapshot<Map<String, dynamic>> doc;
  final bool active;
  const ReelItem({super.key, required this.doc, required this.active});

  @override
  State<ReelItem> createState() => _ReelItemState();
}

class _ReelItemState extends State<ReelItem> {
  late final VideoPlayerController _c;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    final url = (widget.doc.data()?['mediaUrl'] as String?) ?? '';
    _c = VideoPlayerController.networkUrl(Uri.parse(url))
      ..initialize().then((_) {
        if (!mounted) return;
        _c.setLooping(true);
        if (widget.active) _c.play();
        setState(() => _ready = true);
      });
  }

  @override
  void didUpdateWidget(ReelItem old) {
    super.didUpdateWidget(old);
    if (!_ready) return;
    widget.active ? _c.play() : _c.pause();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.doc.data() ?? {};
    final owner = (d['uid'] as String?) ?? '';
    return StreamBuilder<bool>(
      stream: PostService.isLiked('reels', widget.doc.id),
      builder: (context, snap) {
        final liked = snap.data ?? false;
        return GestureDetector(
          onTap: () => _c.value.isPlaying ? _c.pause() : _c.play(),
          onDoubleTap: () {
            if (!liked) PostService.toggleLike('reels', widget.doc.id, liked, owner);
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(color: Colors.black),
              if (_ready)
                Center(
                  child: AspectRatio(aspectRatio: _c.value.aspectRatio, child: VideoPlayer(_c)),
                )
              else
                const Center(child: CircularProgressIndicator()),
              Positioned(
                right: 12,
                bottom: 100,
                child: Column(
                  children: [
                    IconButton(
                      iconSize: 34,
                      icon: Icon(liked ? Icons.favorite : Icons.favorite_border,
                          color: liked ? Colors.redAccent : Colors.white),
                      onPressed: () => PostService.toggleLike('reels', widget.doc.id, liked, owner),
                    ),
                    Text('${d['likesCount'] ?? 0}'),
                    const SizedBox(height: 12),
                    IconButton(
                      iconSize: 32,
                      icon: const Icon(Icons.mode_comment_outlined),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CommentsScreen(collection: 'reels', postId: widget.doc.id, ownerUid: owner),
                        ),
                      ),
                    ),
                    Text('${d['commentsCount'] ?? 0}'),
                    const SizedBox(height: 12),
                    IconButton(
                      iconSize: 32,
                      tooltip: 'Share to Instagram or other apps',
                      icon: const Icon(Icons.send_outlined),
                      onPressed: () => ShareService.shareMedia(
                        context,
                        d['mediaUrl'] ?? '',
                        isVideo: true,
                        caption: d['caption'] as String?,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 14,
                right: 80,
                bottom: 28,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(children: [
                      Avatar(url: d['userPhoto'] as String?, radius: 16),
                      const SizedBox(width: 8),
                      Text(d['username'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ]),
                    const SizedBox(height: 6),
                    Text(d['caption'] ?? '', maxLines: 3, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
