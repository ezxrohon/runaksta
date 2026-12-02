import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/post_service.dart';
import '../services/story_service.dart';
import '../widgets/common.dart';

class CreateScreen extends StatefulWidget {
  const CreateScreen({super.key});

  @override
  State<CreateScreen> createState() => _CreateScreenState();
}

enum _Kind { post, story, reel }

class _CreateScreenState extends State<CreateScreen> {
  _Kind _kind = _Kind.post;
  List<File> _files = [];
  final _caption = TextEditingController();
  final _tags = TextEditingController(); // "@user1 @user2"
  bool _closeFriends = false;
  bool _busy = false;

  Future<void> _pick() async {
    final picker = ImagePicker();
    if (_kind == _Kind.reel) {
      final x = await picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(seconds: 90));
      if (x != null) setState(() => _files = [File(x.path)]);
    } else if (_kind == _Kind.post) {
      // Several photos = a swipeable carousel (max 10, like Instagram).
      final xs = await picker.pickMultiImage(imageQuality: 85, limit: 10);
      if (xs.isNotEmpty) setState(() => _files = xs.take(10).map((x) => File(x.path)).toList());
    } else {
      final x = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (x != null) setState(() => _files = [File(x.path)]);
    }
  }

  List<String> get _taggedNames =>
      _tags.text.split(RegExp(r'[\s,]+')).map((s) => s.replaceAll('@', '').trim()).where((s) => s.isNotEmpty).toList();

  Future<void> _share() async {
    if (_files.isEmpty) return;
    setState(() => _busy = true);
    try {
      switch (_kind) {
        case _Kind.post:
          await PostService.create(
              files: _files, caption: _caption.text, collection: 'posts', taggedUsernames: _taggedNames);
          break;
        case _Kind.reel:
          await PostService.create(files: _files, caption: _caption.text, collection: 'reels');
          break;
        case _Kind.story:
          await StoryService.create(_files.first, closeFriendsOnly: _closeFriends);
          break;
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showMsg(context, 'Upload failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _preview() {
    if (_files.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.add_photo_alternate_outlined, size: 48),
            const SizedBox(height: 8),
            Text(_kind == _Kind.reel
                ? 'Tap to choose a video'
                : _kind == _Kind.post
                    ? 'Tap to choose photos (up to 10)'
                    : 'Tap to choose a photo'),
          ],
        ),
      );
    }
    if (_kind == _Kind.reel) {
      return const Center(child: Icon(Icons.check_circle, size: 56, color: Colors.greenAccent));
    }
    if (_files.length == 1) return Image.file(_files.first, fit: BoxFit.cover, width: double.infinity);
    return PageView(children: [for (final f in _files) Image.file(f, fit: BoxFit.cover)]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New'),
        actions: [
          TextButton(
            onPressed: (_files.isEmpty || _busy) ? null : _share,
            child: _busy
                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Share'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<_Kind>(
            segments: const [
              ButtonSegment(value: _Kind.post, label: Text('Post'), icon: Icon(Icons.image)),
              ButtonSegment(value: _Kind.story, label: Text('Story'), icon: Icon(Icons.auto_awesome)),
              ButtonSegment(value: _Kind.reel, label: Text('Reel'), icon: Icon(Icons.movie)),
            ],
            selected: {_kind},
            onSelectionChanged: (s) => setState(() {
              _kind = s.first;
              _files = [];
            }),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _pick,
            child: Container(
              height: 300,
              decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(16)),
              clipBehavior: Clip.antiAlias,
              child: _preview(),
            ),
          ),
          if (_files.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('${_files.length} photos - swipe to preview',
                  textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54)),
            ),
          if (_kind != _Kind.story) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _caption,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Write a caption... use #hashtags'),
            ),
          ],
          if (_kind == _Kind.post) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _tags,
              decoration: const InputDecoration(
                hintText: 'Tag people: @username @username',
                prefixIcon: Icon(Icons.person_pin_outlined),
              ),
            ),
          ],
          if (_kind == _Kind.story)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.star, color: Colors.greenAccent),
              title: const Text('Close friends only'),
              subtitle: const Text('Only people on your close friends list can see this story'),
              value: _closeFriends,
              onChanged: (v) => setState(() => _closeFriends = v),
            ),
        ],
      ),
    );
  }
}
