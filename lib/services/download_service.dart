import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/track.dart';
import 'storage_service.dart';
import 'youtube_service.dart';

class DownloadService {
  final StorageService _storage;
  late final YouTubeService _yt;

  DownloadService(this._storage) {
    _yt = YouTubeService(_storage);
  }

  Future<Directory> _downloadsDir() async {
    final appDoc = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(appDoc.path, 'offline_audio'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> downloadTrack(Track track) async {
    final dir = await _downloadsDir();
    final safeId = track.id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final target = File(p.join(dir.path, '$safeId.m4a'));

    final streamUrl = await _yt.resolveAudioStreamUrl(track);
    final req = http.Request('GET', Uri.parse(streamUrl));
    final streamed = await req.send();
    if (streamed.statusCode != 200) {
      throw Exception('Failed to download audio (${streamed.statusCode})');
    }

    final sink = target.openWrite();
    await streamed.stream.pipe(sink);
    await sink.close();

    final size = await target.length();
    await _storage.cacheTrack(track);
    await _storage.saveDownload(track.id, target.path, size);
    return target;
  }

  Future<void> deleteDownload(String trackId) async {
    final path = _storage.getDownloadedPath(trackId);
    if (path != null) {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    }
    await _storage.deleteDownload(trackId);
  }

  Future<void> clearAllDownloads() async {
    final dir = await _downloadsDir();
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
    final all = _storage.getDownloads().keys.toList();
    for (final id in all) {
      await _storage.deleteDownload(id);
    }
  }

  int getTotalDownloadedBytes() {
    var total = 0;
    for (final entry in _storage.getDownloads().values) {
      total += (entry['sizeBytes'] as num?)?.toInt() ?? 0;
    }
    return total;
  }
}
