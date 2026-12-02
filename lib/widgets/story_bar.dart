import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../screens/story_viewer.dart';
import '../services/story_service.dart';
import '../services/user_service.dart';
import '../theme.dart';
import 'common.dart';

class StoryBar extends StatelessWidget {
  /// Users the current user follows (private accounts' stories are hidden from everyone else).
  final Set<String> following;
  const StoryBar({super.key, required this.following});

  Future<void> _addStory(BuildContext context) async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (x == null) return;
    if (context.mounted) showMsg(context, 'Uploading story...');
    await StoryService.create(File(x.path));
    if (context.mounted) showMsg(context, 'Story added');
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: StoryService.active(),
      builder: (context, snap) {
        final groups = <String, List<Map<String, dynamic>>>{};
        for (final d in snap.data?.docs ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[]) {
          final m = {...d.data(), 'id': d.id};
          if (!UserService.canSeeStory(m, following)) continue;
          (groups[m['uid'] as String] ??= []).add(m);
        }
        for (final g in groups.values) {
          g.sort((a, b) => (a['createdAt'] as Timestamp).compareTo(b['createdAt'] as Timestamp));
        }
        final entries = groups.entries.toList();

        return SizedBox(
          height: 104,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            children: [
              _item(
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    const CircleAvatar(
                        radius: 32, backgroundColor: RunakstaTheme.card, child: Icon(Icons.person, size: 30)),
                    Container(
                      decoration: const BoxDecoration(color: RunakstaTheme.accent, shape: BoxShape.circle),
                      child: const Icon(Icons.add, size: 20),
                    ),
                  ],
                ),
                label: 'Your story',
                onTap: () => _addStory(context),
              ),
              for (final e in entries)
                _item(
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: e.value.any((x) => x['closeFriendsOnly'] == true)
                          ? const LinearGradient(colors: [Color(0xFF1DB954), Color(0xFF7CFC9A)])
                          : RunakstaTheme.brandGradient,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: RunakstaTheme.bg),
                      child: Avatar(url: e.value.first['userPhoto'] as String?, radius: 28),
                    ),
                  ),
                  label: (e.value.first['username'] as String?) ?? '',
                  onTap: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => StoryViewer(stories: e.value))),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _item({required Widget child, required String label, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          children: [
            child,
            const SizedBox(height: 4),
            SizedBox(
              width: 70,
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11)),
            ),
          ],
        ),
      ),
    );
  }
}
