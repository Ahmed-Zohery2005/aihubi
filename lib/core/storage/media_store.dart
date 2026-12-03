import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Saves generated media on the device and returns the file path.
abstract interface class MediaStore {
  Future<String> saveVideo(String baseName, List<int> bytes);
}

/// Writes into the app's private support directory, under `videos/`.
class AppMediaStore implements MediaStore {
  const AppMediaStore();

  @override
  Future<String> saveVideo(String baseName, List<int> bytes) async {
    final root = await getApplicationSupportDirectory();
    final directory = Directory('${root.path}${Platform.pathSeparator}videos');
    await directory.create(recursive: true);
    final safeName = baseName.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final file = File(
      '${directory.path}${Platform.pathSeparator}$safeName.mp4',
    );
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}
