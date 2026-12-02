import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/chat_service.dart';
import '../services/user_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/post_card.dart';
import 'reels_screen.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  final String otherUid;
  final String otherName;
  final String? otherPhoto;
  const ChatScreen({
    super.key,
    required this.chatId,
    required this.otherUid,
    required this.otherName,
    this.otherPhoto,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _c = TextEditingController();
  Map<String, dynamic> _me = {};

  static const _emojis = ['❤️', '😂', '😮', '😢', '🔥', '👍'];

  @override
  void initState() {
    super.initState();
    UserService.me().then((u) {
      if (mounted) setState(() => _me = u);
    });
  }

  bool get _receipts => _me['readReceipts'] != false;

  Future<void> _send() async {
    final t = _c.text;
    _c.clear();
    await ChatService.send(widget.otherUid, t);
  }

  void _pickReaction(String messageId, String? current) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final e in _emojis)
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    ChatService.react(widget.chatId, messageId, e, remove: current == e);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: current == e ? Colors.white12 : null,
                    ),
                    child: Text(e, style: const TextStyle(fontSize: 30)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPost(Map<String, dynamic> m) {
    final collection = (m['collection'] as String?) ?? 'posts';
    final id = m['postId'] as String?;
    if (id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(collection == 'reels' ? 'Reel' : 'Post')),
          body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection(collection).doc(id).snapshots(),
            builder: (context, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              if (!snap.data!.exists) return const Center(child: Text('This post is no longer available'));
              return collection == 'reels'
                  ? ReelItem(doc: snap.data!, active: true)
                  : ListView(children: [PostCard(doc: snap.data!)]);
            },
          ),
        ),
      ),
    );
  }

  Widget _bubbleContent(Map<String, dynamic> m, bool mine) {
    final type = m['type'] as String?;
    final text = (m['text'] as String?) ?? '';
    final maxW = MediaQuery.of(context).size.width * 0.72;

    if (type == 'post') {
      return GestureDetector(
        onTap: () => _openPost(m),
        child: Container(
          width: maxW,
          decoration: BoxDecoration(
            color: RunakstaTheme.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white12),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: CachedNetworkImage(imageUrl: (m['thumb'] as String?) ?? '', fit: BoxFit.cover),
              ),
              if ((m['caption'] as String?)?.isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(m['caption'], maxLines: 2, overflow: TextOverflow.ellipsis),
                ),
            ],
          ),
        ),
      );
    }

    final bubble = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      constraints: BoxConstraints(maxWidth: maxW),
      decoration: BoxDecoration(
        color: mine ? RunakstaTheme.accent : RunakstaTheme.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(text),
    );

    if (type == 'story_reply') {
      return Column(
        crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(mine ? 'You replied to their story' : 'Replied to your story',
                style: const TextStyle(fontSize: 11, color: Colors.white54)),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 90,
              height: 150,
              child: CachedNetworkImage(imageUrl: (m['storyUrl'] as String?) ?? '', fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 4),
          bubble,
        ],
      );
    }
    return bubble;
  }

  @override
  Widget build(BuildContext context) {
    final me = ChatService.uid;
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          Avatar(url: widget.otherPhoto, radius: 16),
          const SizedBox(width: 10),
          Expanded(
            child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: UserService.stream(widget.otherUid),
              builder: (context, snap) {
                final status = UserService.presenceText(snap.data?.data() ?? {}, _me);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.otherName, style: const TextStyle(fontSize: 16)),
                    if (status != null)
                      Text(status,
                          style: TextStyle(
                              fontSize: 12,
                              color: status == 'Active now' ? Colors.greenAccent : Colors.white54)),
                  ],
                );
              },
            ),
          ),
        ]),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: ChatService.messages(widget.chatId),
              builder: (context, snap) {
                if (snap.hasError) return const Center(child: Text('Say hi 👋'));
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final docs = snap.data!.docs;

                // Mark incoming messages as seen while this chat is open (if receipts are on).
                if (_receipts && _me.isNotEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) => ChatService.markSeen(docs));
                }

                final lastMine = docs.indexWhere((d) => d.data()['from'] == me);
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final m = docs[i].data();
                    final mine = m['from'] == me;
                    final showSeen = i == lastMine && m['seen'] == true && _receipts;
                    final reactions = (m['reactions'] as Map?)?.cast<String, dynamic>() ?? {};
                    final myReaction = reactions[me] as String?;
                    return Align(
                      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onLongPress: () => _pickReaction(docs[i].id, myReaction),
                            onDoubleTap: () => ChatService.react(widget.chatId, docs[i].id, '❤️',
                                remove: myReaction == '❤️'),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: _bubbleContent(m, mine),
                            ),
                          ),
                          if (reactions.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(top: 1),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: RunakstaTheme.card,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white12),
                              ),
                              child: Text(reactions.values.toSet().join(' ') +
                                  (reactions.length > 1 ? ' ${reactions.length}' : '')),
                            ),
                          if (showSeen)
                            const Padding(
                              padding: EdgeInsets.only(right: 4, bottom: 4),
                              child: Text('Seen', style: TextStyle(fontSize: 11, color: Colors.white54)),
                            ),
                        ],
                      ),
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
                  Expanded(
                    child: TextField(
                      controller: _c,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(hintText: 'Message...'),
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
