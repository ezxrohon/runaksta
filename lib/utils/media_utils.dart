import 'package:cloud_firestore/cloud_firestore.dart';

final _tagRe = RegExp(r'#([A-Za-z0-9_]+)');

/// Lower-case hashtags found in [text] (without the #), no duplicates.
List<String> extractHashtags(String text) =>
    _tagRe.allMatches(text).map((m) => m.group(1)!.toLowerCase()).toSet().toList();

/// Cloudinary returns a still frame of a video when the extension is swapped for .jpg.
String thumbUrl(String url) {
  if (url.contains('/video/upload/')) {
    final dot = url.lastIndexOf('.');
    if (dot > url.lastIndexOf('/')) return '${url.substring(0, dot)}.jpg';
  }
  return url;
}

/// Newest first; documents whose server timestamp is still pending come first.
List<QueryDocumentSnapshot<Map<String, dynamic>>> sortNewest(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
  int ms(QueryDocumentSnapshot<Map<String, dynamic>> d) =>
      (d.data()['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 1 << 60;
  final list = docs.toList()..sort((a, b) => ms(b).compareTo(ms(a)));
  return list;
}
