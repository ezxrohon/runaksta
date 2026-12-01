import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/user_service.dart';
import '../theme.dart';
import 'common.dart';

/// Avatar with a green dot when the user is online (respecting both sides' privacy).
class PresenceAvatar extends StatelessWidget {
  final String uid;
  final String? url;
  final double radius;
  final Map<String, dynamic> me;
  const PresenceAvatar({super.key, required this.uid, required this.me, this.url, this.radius = 24});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: UserService.stream(uid),
      builder: (context, snap) {
        final other = snap.data?.data() ?? {};
        final online = UserService.presenceText(other, me) == 'Active now';
        return Stack(
          children: [
            Avatar(url: url, radius: radius),
            if (online)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 13,
                  height: 13,
                  decoration: BoxDecoration(
                    color: Colors.greenAccent,
                    shape: BoxShape.circle,
                    border: Border.all(color: RunakstaTheme.bg, width: 2),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
