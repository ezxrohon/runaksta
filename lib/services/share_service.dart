import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Shares a Runaksta photo/video through the Android share sheet.
/// Instagram (Feed, Stories, Reels, Direct) appears there if it is installed,
/// along with WhatsApp, Telegram and any other app.
class ShareService {
  static Future<void> shareMedia(
    BuildContext context,
    String url, {
    bool isVideo = false,
    String? caption,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(content: Text('Preparing to share...')));
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/runaksta_${DateTime.now().millisecondsSinceEpoch}.${isVideo ? 'mp4' : 'jpg'}');

      // Stream to disk so large videos don't sit in memory.
      final client = http.Client();
      try {
        final res = await client.send(http.Request('GET', Uri.parse(url)));
        if (res.statusCode != 200) throw Exception('Download failed (${res.statusCode})');
        final sink = file.openWrite();
        await res.stream.pipe(sink);
      } finally {
        client.close();
      }

      messenger.hideCurrentSnackBar();
      final text = (caption == null || caption.trim().isEmpty) ? 'Shared from Runaksta' : '$caption\n\nShared from Runaksta';
      await Share.shareXFiles(
        [XFile(file.path, mimeType: isVideo ? 'video/mp4' : 'image/jpeg')],
        text: text,
      );
    } catch (e) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text('Could not share: $e')));
    }
  }
}
