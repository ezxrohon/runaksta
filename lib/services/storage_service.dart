import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

class StorageService {
  /// Uploads [file] to `<folder>/<uid>/<random>.<ext>` and returns its download URL.
  static Future<String> upload(File file, String folder, String uid, {String ext = 'jpg'}) async {
    final ref = FirebaseStorage.instance.ref('$folder/$uid/${const Uuid().v4()}.$ext');
    await ref.putFile(file);
    return ref.getDownloadURL();
  }
}
