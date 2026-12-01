import 'package:flutter/material.dart';

import '../services/chat_service.dart';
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
          Text(widget.otherName),
        ]),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder(
              stream: ChatService.messages(widget.chatId),
              builder: (context, snap) {
                if (snap.hasError) return const Center(child: Text('Say hi 👋'));
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final docs = snap.data!.docs;
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final m = docs[i].data();
                    final mine = m['from'] == me;
                    return Align(
                      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 3),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
                        decoration: BoxDecoration(
                          color: mine ? RunakstaTheme.accent : RunakstaTheme.card,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(m['text'] ?? ''),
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
