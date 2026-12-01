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
  File? _file;
  final _caption = TextEditingController();
  bool _busy = false;

  Future<void> _pick() async {
    final picker = ImagePicker();
    final XFile? x = _kind == _Kind.reel
        ? await picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(seconds: 90))
        : await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (x != null) setState(() => _file = File(x.path));
  }

  Future<void> _share() async {
    if (_file == null) return;
    setState(() => _busy = true);
    try {
      switch (_kind) {
        case _Kind.post:
          await PostService.create(file: _file!, caption: _caption.text, collection: 'posts');
          break;
        case _Kind.reel:
          await PostService.create(file: _file!, caption: _caption.text, collection: 'reels');
          break;
        case _Kind.story:
          await StoryService.create(_file!);
          break;
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showMsg(context, 'Upload failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New'),
        actions: [
          TextButton(
            onPressed: (_file == null || _busy) ? null : _share,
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
              _file = null;
            }),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _pick,
            child: Container(
              height: 300,
              decoration: BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.circular(16),
              ),
              clipBehavior: Clip.antiAlias,
              child: _file == null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add_photo_alternate_outlined, size: 48),
                          const SizedBox(height: 8),
                          Text(_kind == _Kind.reel ? 'Tap to choose a video' : 'Tap to choose a photo'),
                        ],
                      ),
                    )
                  : _kind == _Kind.reel
                      ? const Center(child: Icon(Icons.check_circle, size: 56, color: Colors.greenAccent))
                      : Image.file(_file!, fit: BoxFit.cover, width: double.infinity),
            ),
          ),
          if (_kind != _Kind.story) ...[
            const SizedBox(height: 16),
            TextField(controller: _caption, maxLines: 3, decoration: const InputDecoration(hintText: 'Write a caption...')),
          ],
        ],
      ),
    );
  }
}
