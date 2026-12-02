import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/user_service.dart';
import 'close_friends_screen.dart';
import 'follow_requests_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: UserService.stream(UserService.uid),
        builder: (context, snap) {
          final u = snap.data?.data() ?? {};
          return ListView(
            children: [
              const _Header('Privacy'),
              SwitchListTile(
                secondary: const Icon(Icons.lock_outline),
                title: const Text('Private account'),
                subtitle: const Text('Only approved followers can see your posts, reels and stories'),
                value: u['isPrivate'] == true,
                onChanged: (v) => UserService.setPrivate(v),
              ),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: UserService.requests(),
                builder: (context, s) {
                  final n = s.data?.docs.length ?? 0;
                  return ListTile(
                    leading: const Icon(Icons.person_add_alt_1_outlined),
                    title: const Text('Follow requests'),
                    trailing: n > 0
                        ? CircleAvatar(radius: 12, child: Text('$n', style: const TextStyle(fontSize: 12)))
                        : const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const FollowRequestsScreen())),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.star_border),
                title: const Text('Close friends'),
                subtitle: const Text('Choose who can see your close friends stories'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const CloseFriendsScreen())),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.circle, size: 18, color: Colors.greenAccent),
                title: const Text('Show activity status'),
                subtitle: const Text(
                    'Let people see when you are online. If you turn this off, you will not see others\' status either.'),
                value: u['showActivity'] != false,
                onChanged: (v) => UserService.setShowActivity(v),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.done_all),
                title: const Text('Read receipts'),
                subtitle: const Text(
                    'Show "Seen" on messages you have read. If you turn this off, you will not see "Seen" on yours either.'),
                value: u['readReceipts'] != false,
                onChanged: (v) => UserService.setReadReceipts(v),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.redAccent),
                title: const Text('Log out', style: TextStyle(color: Colors.redAccent)),
                onTap: () async {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                  await AuthService.signOut();
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String text;
  const _Header(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(text, style: const TextStyle(color: Colors.white54, fontWeight: FontWeight.w600)),
      );
}
