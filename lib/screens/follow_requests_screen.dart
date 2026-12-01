import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/user_service.dart';
import '../widgets/common.dart';
import 'profile_screen.dart';

class FollowRequestsScreen extends StatelessWidget {
  const FollowRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Follow requests')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: UserService.requests(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snap.data!.docs;
          if (docs.isEmpty) return const Center(child: Text('No pending requests'));
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final d = docs[i].data();
              final id = docs[i].id;
              return ListTile(
                leading: Avatar(url: d['photoUrl'] as String?, radius: 22),
                title: Text(d['username'] ?? ''),
                subtitle: Text(d['name'] ?? ''),
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => ProfileScreen(uid: id))),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FilledButton(
                      onPressed: () => UserService.acceptRequest(id),
                      child: const Text('Confirm'),
                    ),
                    const SizedBox(width: 6),
                    OutlinedButton(
                      onPressed: () => UserService.declineRequest(id),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
