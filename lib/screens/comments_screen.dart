import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../services/post_service.dart';
import '../widgets/common.dart';

class CommentsScreen extends StatefulWidget {
  final String collection;
  final String postId;
  final String ownerUid;
  const CommentsScreen({super.key, required this.collection, required this.postId, required this.ownerUid});

  @override
  State<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends State<CommentsScreen> {
  final _c = TextEditingController();
  final _focus = FocusNode();
  Map<String, dynamic>? _replyTo; // {id, uid, username}

  String get _me => FirebaseAuth.instance.currentUser!.uid;
  bool get _iOwnPost => widget.ownerUid == _me;

  Future<void> _send() async {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    final reply = _replyTo;
    _c.clear();
    setState(() => _replyTo = null);
    await PostService.addComment(
      widget.collection,
      widget.postId,
      t,
      widget.ownerUid,
      parentId: reply?['id'] as String?,
      replyToUid: reply?['uid'] as String?,
    );
  }

  void _startReply(String parentId, Map<String, dynamic> c) {
    setState(() => _replyTo = {'id': parentId, 'uid': c['uid'], 'username': c['username']});
    _c.text = '@${c['username']} ';
    _c.selection = TextSelection.collapsed(offset: _c.text.length);
    _focus.requestFocus();
  }

  Widget _tile(QueryDocumentSnapshot<Map<String, dynamic>> doc, {required String parentId, bool reply = false}) {
    final d = doc.data();
    final t = (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    final likes = (d['likesCount'] as num?)?.toInt() ?? 0;
    final mine = d['uid'] == _me;
    return Padding(
      padding: EdgeInsets.only(left: reply ? 52 : 0),
      child: ListTile(
        onLongPress: (mine || _iOwnPost)
            ? () => showModalBottomSheet(
                  context: context,
                  builder: (_) => SafeArea(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      if (_iOwnPost && !reply)
                        ListTile(
                          leading: Icon(d['pinned'] == true ? Icons.push_pin : Icons.push_pin_outlined),
                          title: Text(d['pinned'] == true ? 'Unpin comment' : 'Pin comment'),
                          onTap: () {
                            Navigator.pop(context);
                            PostService.pinComment(widget.collection, widget.postId, doc.id, d['pinned'] != true);
                          },
                        ),
                      ListTile(
                        leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                        title: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
                        onTap: () {
                          Navigator.pop(context);
                          PostService.deleteComment(widget.collection, widget.postId, doc.id);
                        },
                      ),
                    ]),
                  ),
                )
            : null,
        leading: Avatar(url: d['userPhoto'] as String?, radius: reply ? 14 : 18),
        title: Text.rich(TextSpan(children: [
          TextSpan(text: '${d['username'] ?? ''} ', style: const TextStyle(fontWeight: FontWeight.w600)),
          TextSpan(text: d['text'] ?? ''),
        ])),
        subtitle: Wrap(spacing: 14, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text(timeago.format(t), style: const TextStyle(fontSize: 11)),
          if (likes > 0) Text('$likes ${likes == 1 ? 'like' : 'likes'}', style: const TextStyle(fontSize: 11)),
          GestureDetector(
            onTap: () => _startReply(parentId, d),
            child: const Text('Reply', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          ),
          if (d['pinned'] == true)
            const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.push_pin, size: 11),
              SizedBox(width: 2),
              Text('Pinned', style: TextStyle(fontSize: 11)),
            ]),
        ]),
        trailing: StreamBuilder<bool>(
          stream: PostService.isCommentLiked(widget.collection, widget.postId, doc.id),
          builder: (context, s) {
            final liked = s.data ?? false;
            return IconButton(
              iconSize: 18,
              icon: Icon(liked ? Icons.favorite : Icons.favorite_border, color: liked ? Colors.redAccent : null),
              onPressed: () => PostService.toggleCommentLike(widget.collection, widget.postId, doc.id, liked),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Comments')),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: PostService.comments(widget.collection, widget.postId),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final all = snap.data!.docs;
                if (all.isEmpty) return const Center(child: Text('No comments yet'));

                // Top-level comments: pinned first, then newest. Replies sit under their parent, oldest first.
                final tops = all.where((d) => d.data()['parentId'] == null).toList()
                  ..sort((a, b) {
                    final pa = a.data()['pinned'] == true ? 1 : 0;
                    final pb = b.data()['pinned'] == true ? 1 : 0;
                    return pb - pa;
                  });
                final replies = <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
                for (final d in all.reversed) {
                  final p = d.data()['parentId'] as String?;
                  if (p != null) (replies[p] ??= []).add(d);
                }
                return ListView(
                  children: [
                    for (final c in tops) ...[
                      _tile(c, parentId: c.id),
                      for (final r in replies[c.id] ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[])
                        _tile(r, parentId: c.id, reply: true),
                    ],
                  ],
                );
              },
            ),
          ),
          if (_replyTo != null)
            Container(
              color: Colors.white10,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(children: [
                Expanded(child: Text('Replying to ${_replyTo!['username']}', style: const TextStyle(fontSize: 12))),
                GestureDetector(
                  onTap: () => setState(() => _replyTo = null),
                  child: const Icon(Icons.close, size: 16),
                ),
              ]),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _c,
                      focusNode: _focus,
                      decoration: const InputDecoration(hintText: 'Add a comment...'),
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.send), onPressed: _send),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
