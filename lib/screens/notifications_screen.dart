import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../services/notification_service.dart';
import '../widgets/common.dart';
import 'follow_requests_screen.dart';
import 'profile_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  String _text(Map<String, dynamic> n) {
    switch (n['type']) {
      case 'like':
        return 'liked your post';
      case 'comment':
        return 'commented: ${n['text'] ?? ''}';
      case 'follow':
        return 'started following you';
      case 'reply':
        return 'replied: ${n['text'] ?? ''}';
      case 'tag':
        return 'tagged you in a post';
      case 'story_reply':
        return 'replied to your story';
      case 'follow_request':
        return 'requested to follow you';
      case 'follow_accepted':
        return 'accepted your follow request';
      default:
        return 'sent you a notification';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: NotificationService.stream(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snap.data!.docs;
          if (docs.isEmpty) return const Center(child: Text('Nothing yet'));
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final n = docs[i].data();
              final t = (n['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
              return ListTile(
                leading: Avatar(url: n['fromPhoto'] as String?, radius: 22),
                title: Text.rich(TextSpan(children: [
                  TextSpan(text: '${n['fromUsername'] ?? ''} ', style: const TextStyle(fontWeight: FontWeight.w600)),
                  TextSpan(text: _text(n)),
                ])),
                subtitle: Text(timeago.format(t), style: const TextStyle(fontSize: 11)),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => n['type'] == 'follow_request'
                        ? const FollowRequestsScreen()
                        : ProfileScreen(uid: n['fromUid'] ?? ''),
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
