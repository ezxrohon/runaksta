import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/user_service.dart';
import '../widgets/common.dart';
import 'profile_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _results = [];

  Future<void> _search(String q) async {
    final r = await UserService.search(q);
    if (mounted) setState(() => _results = r);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: false,
          onChanged: _search,
          decoration: const InputDecoration(hintText: 'Search people', prefixIcon: Icon(Icons.search)),
        ),
      ),
      body: ListView.builder(
        itemCount: _results.length,
        itemBuilder: (_, i) {
          final u = _results[i].data();
          return ListTile(
            leading: Avatar(url: u['photoUrl'] as String?, radius: 22),
            title: Text(u['username'] ?? ''),
            subtitle: Text(u['name'] ?? ''),
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => ProfileScreen(uid: _results[i].id))),
          );
        },
      ),
    );
  }
}
