import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:cloud_firestore/cloud_firestore.dart';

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

  Future<void> _send() async {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    _c.clear();
    await PostService.addComment(widget.collection, widget.postId, t, widget.ownerUid);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Comments')),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder(
              stream: PostService.comments(widget.collection, widget.postId),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final docs = snap.data!.docs;
                if (docs.isEmpty) return const Center(child: Text('No comments yet'));
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final d = docs[i].data();
                    final t = (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
                    return ListTile(
                      leading: Avatar(url: d['userPhoto'] as String?, radius: 18),
                      title: Text.rich(TextSpan(children: [
                        TextSpan(text: '${d['username'] ?? ''} ', style: const TextStyle(fontWeight: FontWeight.w600)),
                        TextSpan(text: d['text'] ?? ''),
                      ])),
                      subtitle: Text(timeago.format(t), style: const TextStyle(fontSize: 11)),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(child: TextField(controller: _c, decoration: const InputDecoration(hintText: 'Add a comment...'))),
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
