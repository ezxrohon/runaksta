import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/chat_service.dart';
import '../services/user_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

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
                    return Align(
                      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
                            decoration: BoxDecoration(
                              color: mine ? RunakstaTheme.accent : RunakstaTheme.card,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(m['text'] ?? ''),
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
