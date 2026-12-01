import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/user_service.dart';
import '../widgets/common.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _name = TextEditingController();
  final _bio = TextEditingController();
  String? _photoUrl;
  File? _photo;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    UserService.me().then((u) {
      if (!mounted) return;
      setState(() {
        _name.text = u['name'] ?? '';
        _bio.text = u['bio'] ?? '';
        _photoUrl = u['photoUrl'] as String?;
      });
    });
  }

  Future<void> _pick() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80, maxWidth: 800);
    if (x != null) setState(() => _photo = File(x.path));
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await UserService.updateProfile(name: _name.text, bio: _bio.text, photo: _photo);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showMsg(context, 'Could not save: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit profile'),
        actions: [TextButton(onPressed: _busy ? null : _save, child: const Text('Save'))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: GestureDetector(
              onTap: _pick,
              child: _photo != null
                  ? CircleAvatar(radius: 52, backgroundImage: FileImage(_photo!))
                  : Avatar(url: _photoUrl, radius: 52),
            ),
          ),
          TextButton(onPressed: _pick, child: const Text('Change photo')),
          const SizedBox(height: 12),
          TextField(controller: _name, decoration: const InputDecoration(hintText: 'Name')),
          const SizedBox(height: 12),
          TextField(controller: _bio, maxLines: 3, decoration: const InputDecoration(hintText: 'Bio')),
        ],
      ),
    );
  }
}
