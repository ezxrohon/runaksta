import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../widgets/common.dart';

class StoryViewer extends StatefulWidget {
  final List<Map<String, dynamic>> stories;
  const StoryViewer({super.key, required this.stories});

  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer> {
  int _i = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 5), _next);
  }

  void _next() {
    if (_i < widget.stories.length - 1) {
      setState(() => _i++);
      _start();
    } else {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.stories[_i];
    return GestureDetector(
      onTap: _next,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: CachedNetworkImage(imageUrl: s['mediaUrl'] ?? '', fit: BoxFit.contain),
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
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
