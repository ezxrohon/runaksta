import 'package:flutter/material.dart';

import '../services/chat_service.dart';
import '../services/user_service.dart';
import 'common.dart';

/// "Send to..." bottom sheet: pick people you follow and DM them a post.
Future<void> showSendSheet(
  BuildContext context, {
  required String postId,
  required String collection,
  required String thumb,
  required String caption,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => _SendSheet(postId: postId, collection: collection, thumb: thumb, caption: caption),
  );
}

class _SendSheet extends StatefulWidget {
  final String postId, collection, thumb, caption;
  const _SendSheet({required this.postId, required this.collection, required this.thumb, required this.caption});

  @override
  State<_SendSheet> createState() => _SendSheetState();
}

class _SendSheetState extends State<_SendSheet> {
  late final Future<List<Map<String, dynamic>>> _people = UserService.followedProfiles();
  final _sent = <String>{};

  Future<void> _send(String uid) async {
    setState(() => _sent.add(uid));
    await ChatService.send(uid, '', extra: {
      'type': 'post',
      'postId': widget.postId,
      'collection': widget.collection,
      'thumb': widget.thumb,
      'caption': widget.caption,
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.55,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Send to', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            ),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _people,
                builder: (context, snap) {
                  if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                  final list = snap.data!;
                  if (list.isEmpty) {
                    return const Center(child: Text('Follow people to send them posts'));
                  }
                  return ListView(
                    children: [
                      for (final u in list)
                        ListTile(
                          leading: Avatar(url: u['photoUrl'] as String?, radius: 22),
                          title: Text(u['username'] ?? ''),
                          subtitle: Text(u['name'] ?? ''),
                          trailing: _sent.contains(u['uid'])
                              ? const Text('Sent', style: TextStyle(color: Colors.white54))
                              : FilledButton(onPressed: () => _send(u['uid'] as String), child: const Text('Send')),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
