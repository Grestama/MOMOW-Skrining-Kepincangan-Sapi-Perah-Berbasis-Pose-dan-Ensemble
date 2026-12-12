import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Manages local-only cattle photos and examination videos inside app storage.
abstract interface class MediaStorageService {
  Future<String?> savePhoto(String sourcePath);
  Future<String?> saveVideo(String sourcePath);
  Future<void> deleteFileIfOwned(String? filePath);
  Future<void> clearAllMedia();
}

class LocalMediaStorageService implements MediaStorageService {
  LocalMediaStorageService({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;

  Future<Directory> _mediaRoot() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'momow_media'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  @override
  Future<String?> savePhoto(String sourcePath) =>
      _copyIntoFolder(sourcePath, 'photos', defaultExt: '.jpg');

  @override
  Future<String?> saveVideo(String sourcePath) =>
      _copyIntoFolder(sourcePath, 'videos', defaultExt: '.mp4');

  Future<String?> _copyIntoFolder(
    String sourcePath,
    String subfolder, {
    required String defaultExt,
  }) async {
    final src = File(sourcePath);
    if (!await src.exists()) return null;

    final root = await _mediaRoot();
    final targetDir = Directory(p.join(root.path, subfolder));
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final ext = p.extension(sourcePath).isEmpty
        ? defaultExt
        : p.extension(sourcePath);
    final dstPath = p.join(targetDir.path, '${_uuid.v4()}$ext');
    await src.copy(dstPath);
    return dstPath;
  }

  @override
  Future<void> deleteFileIfOwned(String? filePath) async {
    if (filePath == null || filePath.isEmpty) return;
    try {
      final root = await _mediaRoot();
      if (!p.isWithin(root.path, filePath)) return;
      final f = File(filePath);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {
      // Ignore missing or already deleted files
    }
  }

  @override
  Future<void> clearAllMedia() async {
    try {
      final root = await _mediaRoot();
      if (await root.exists()) {
        await root.delete(recursive: true);
      }
    } catch (_) {
      // Ignore cleanup errors
    }
  }
}

/// Lightweight no-op media service for unit/widget tests without platform channels.
class InMemoryMediaStorageService implements MediaStorageService {
  @override
  Future<String?> savePhoto(String sourcePath) async => sourcePath;

  @override
  Future<String?> saveVideo(String sourcePath) async => sourcePath;

  @override
  Future<void> deleteFileIfOwned(String? filePath) async {}

  @override
  Future<void> clearAllMedia() async {}
}
