import 'package:flutter/material.dart';

import '../services/user_service.dart';
import '../widgets/common.dart';

/// Choose who sees your "Close friends only" stories (from people you follow).
class CloseFriendsScreen extends StatefulWidget {
  const CloseFriendsScreen({super.key});

  @override
  State<CloseFriendsScreen> createState() => _CloseFriendsScreenState();
}

class _CloseFriendsScreenState extends State<CloseFriendsScreen> {
  late final Future<List<Map<String, dynamic>>> _people = UserService.followedProfiles();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Close friends')),
      body: StreamBuilder<Set<String>>(
        stream: UserService.closeFriendsStream(),
        builder: (context, cf) {
          final chosen = cf.data ?? <String>{};
          return FutureBuilder<List<Map<String, dynamic>>>(
            future: _people,
            builder: (context, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final list = snap.data!;
              if (list.isEmpty) return const Center(child: Text('Follow people to add them here'));
              return ListView(
                children: [
                  for (final u in list)
                    CheckboxListTile(
                      secondary: Avatar(url: u['photoUrl'] as String?, radius: 22),
                      title: Text(u['username'] ?? ''),
                      subtitle: Text(u['name'] ?? ''),
                      value: chosen.contains(u['uid']),
                      onChanged: (v) => UserService.setCloseFriend(u['uid'] as String, v == true),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
