import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/chat_service.dart';
import '../services/user_service.dart';
import '../widgets/presence_avatar.dart';
import 'chat_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  Map<String, dynamic> _me = {};

  @override
  void initState() {
    super.initState();
    UserService.me().then((u) {
      if (mounted) setState(() => _me = u);
    });
  }

  @override
  Widget build(BuildContext context) {
    final me = ChatService.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: ChatService.chats(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snap.data!.docs.toList()
            ..sort((a, b) {
              final ta = (a['lastAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 1 << 60;
              final tb = (b['lastAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 1 << 60;
              return tb.compareTo(ta);
            });
          if (docs.isEmpty) {
            return const Center(
                child: Text('No chats yet.\nOpen a profile and tap Message.', textAlign: TextAlign.center));
          }
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final d = docs[i].data();
              final otherUid = (d['members'] as List).firstWhere((m) => m != me) as String;
              final other = (d['users'] as Map?)?[otherUid] as Map? ?? {};
              return ListTile(
                leading: PresenceAvatar(
                  uid: otherUid,
                  me: _me,
                  url: other['photoUrl'] as String?,
                  radius: 24,
                ),
                title: Text(other['username'] ?? ''),
                subtitle: Text(d['lastMessage'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(
                      chatId: docs[i].id,
                      otherUid: otherUid,
                      otherName: other['username'] ?? '',
                      otherPhoto: other['photoUrl'] as String?,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
