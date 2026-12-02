import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/chat_service.dart';
import '../services/share_service.dart';
import '../services/story_service.dart';
import '../services/user_service.dart';
import '../widgets/common.dart';

class StoryViewer extends StatefulWidget {
  final List<Map<String, dynamic>> stories; // each map has an 'id' field
  const StoryViewer({super.key, required this.stories});

  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer> {
  int _i = 0;
  Timer? _timer;
  final _reply = TextEditingController();
  final _focus = FocusNode();

  static const _emojis = ['😂', '😮', '😍', '😢', '👏', '🔥'];

  Map<String, dynamic> get _s => widget.stories[_i];
  bool get _isOwner => _s['uid'] == UserService.uid;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      // Pause the story while the keyboard is open.
      if (_focus.hasFocus) {
        _timer?.cancel();
      } else {
        _show(markView: false);
      }
    });
    _show();
  }

  void _show({bool markView = true}) {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 5), _next);
    if (markView && !_isOwner && _s['id'] != null) {
      StoryService.markViewed(_s['id'] as String);
    }
  }

  void _next() {
    if (_i < widget.stories.length - 1) {
      setState(() => _i++);
      _show();
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _sendReply(String text) async {
    final t = text.trim();
    if (t.isEmpty) return;
    _reply.clear();
    _focus.unfocus();
    await ChatService.send(_s['uid'] as String, t, extra: {
      'type': 'story_reply',
      'storyUrl': _s['mediaUrl'],
    });
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sent')));
  }

  Future<void> _showViewers() async {
    _timer?.cancel();
    final id = _s['id'] as String;
    await showModalBottomSheet(
      context: context,
      builder: (_) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: StoryService.views(id),
        builder: (context, snap) {
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return const SizedBox(height: 160, child: Center(child: Text('No views yet')));
          }
          return ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Seen by ${docs.length}', style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              for (final d in docs)
                ListTile(
                  leading: Avatar(url: d.data()['userPhoto'] as String?, radius: 20),
                  title: Text(d.data()['username'] ?? ''),
                ),
            ],
          );
        },
      ),
    );
    if (mounted) _show(markView: false);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _reply.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    return Scaffold(
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () {
                  if (_focus.hasFocus) {
                    _focus.unfocus();
                  } else {
                    _next();
                  }
                },
                child: CachedNetworkImage(imageUrl: s['mediaUrl'] ?? '', fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 8, left: 8, right: 8,
              child: Row(
                children: List.generate(
                  widget.stories.length,
                  (i) => Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: i <= _i ? Colors.white : Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 18, left: 12,
              child: Row(
                children: [
                  Avatar(url: s['userPhoto'] as String?, radius: 16),
                  const SizedBox(width: 8),
                  Text(s['username'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                  if (s['closeFriendsOnly'] == true) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.star, size: 16, color: Colors.greenAccent),
                  ],
                ],
              ),
            ),
            if (_isOwner && s['id'] != null)
              Positioned(
                bottom: 16, left: 0, right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: StoryService.views(s['id'] as String),
                      builder: (context, snap) => TextButton.icon(
                        onPressed: _showViewers,
                        icon: const Icon(Icons.visibility_outlined),
                        label: Text('${snap.data?.docs.length ?? 0}'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    TextButton.icon(
                      onPressed: () async {
                        _timer?.cancel();
                        await ShareService.shareMedia(context, s['mediaUrl'] ?? '');
                        if (mounted) _show(markView: false);
                      },
                      icon: const Icon(Icons.send_outlined),
                      label: const Text('Share'),
                    ),
                  ],
                ),
              )
            else
              Positioned(
                bottom: 8, left: 12, right: 12,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (final e in _emojis)
                          GestureDetector(
                            onTap: () => _sendReply(e),
                            child: Text(e, style: const TextStyle(fontSize: 28)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _reply,
                      focusNode: _focus,
                      onSubmitted: _sendReply,
                      decoration: InputDecoration(
                        hintText: 'Send message to ${s['username'] ?? ''}',
                        suffixIcon: IconButton(
                            icon: const Icon(Icons.send), onPressed: () => _sendReply(_reply.text)),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
