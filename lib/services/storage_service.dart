import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Uploads media to Cloudinary (free plan, no credit card needed).
///
/// The cloud name and unsigned upload preset are passed at build time:
///   --dart-define=CLOUDINARY_CLOUD_NAME=...  --dart-define=CLOUDINARY_UPLOAD_PRESET=...
/// (the GitHub workflow does this from repository secrets).
class StorageService {
  static const _cloudName = String.fromEnvironment('CLOUDINARY_CLOUD_NAME');
  static const _preset = String.fromEnvironment('CLOUDINARY_UPLOAD_PRESET');

  /// Uploads [file] and returns its public https URL.
  /// [folder], [uid] and [ext] are kept for API compatibility with the callers.
  static Future<String> upload(File file, String folder, String uid, {String ext = 'jpg'}) async {
    if (_cloudName.isEmpty || _preset.isEmpty) {
      throw Exception('Cloudinary is not configured (missing CLOUDINARY_CLOUD_NAME / CLOUDINARY_UPLOAD_PRESET)');
    }
    // "auto" lets Cloudinary detect image vs video.
    final uri = Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/auto/upload');
    final req = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _preset
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final res = await http.Response.fromStream(await req.send());
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      final msg = (body['error'] as Map?)?['message'] ?? res.body;
      throw Exception('Upload failed: $msg');
    }
    return body['secure_url'] as String;
  }
}
