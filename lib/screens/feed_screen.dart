import 'package:flutter/material.dart';

import '../services/post_service.dart';
import '../widgets/common.dart';
import '../widgets/post_card.dart';
import '../widgets/story_bar.dart';
import 'chat_list_screen.dart';
import 'notifications_screen.dart';

class FeedScreen extends StatelessWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const GradientText('Runaksta', size: 30),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite_border),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.send_outlined),
            onPressed: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatListScreen())),
          ),
        ],
      ),
      body: StreamBuilder(
        stream: PostService.feed(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snap.data!.docs;
          return ListView.builder(
            itemCount: docs.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) return const StoryBar();
              return PostCard(doc: docs[i - 1]);
            },
          );
        },
      ),
    );
  }
}
