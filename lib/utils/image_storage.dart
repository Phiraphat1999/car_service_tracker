import 'dart:io';
import 'package:path_provider/path_provider.dart';

class ImageStorage {
  static Future<String> saveToAppDir(File file, {required String prefix}) async {
    final dir = await getApplicationDocumentsDirectory();
    final ext = file.path.split('.').last;
    final filename = '${prefix}_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final newPath = '${dir.path}/$filename';
    final saved = await file.copy(newPath);
    return saved.path;
  }
}
