import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../models/track.dart';
import 'storage_service.dart';

class YouTubeService {
  final YoutubeExplode _yt = YoutubeExplode();
  final StorageService _storage;

  YouTubeService(this._storage);

  /// Searches YouTube via youtube_explode_dart, falling back automatically to a
  /// configurable Piped API instance if rate-limited or blocked.
  Future<List<Track>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    try {
      final results = await _yt.search.search(trimmed);
      final tracks = results.take(20).map((video) {
        return Track(
          id: 'yt_${video.id.value}',
          title: video.title,
          artist: video.author,
          album: 'Stream',
          duration: video.duration ?? Duration.zero,
          artworkUrl: video.thumbnails.highResUrl,
          source: TrackSource.youtube,
        );
      }).toList();
      for (final t in tracks) {
        await _storage.cacheTrack(t);
      }
      return tracks;
    } catch (_) {
      return _searchPiped(trimmed);
    }
  }

  Future<List<Track>> _searchPiped(String query) async {
    final base = _storage.getPipedInstanceUrl().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/search?q=${Uri.encodeQueryComponent(query)}&filter=music_songs');
    final response = await http.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('Search failed on Piped fallback (${response.statusCode})');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final items = (data['items'] as List?) ?? const [];
    final tracks = <Track>[];
    for (final raw in items.take(20)) {
      final item = raw as Map<String, dynamic>;
      final url = item['url']?.toString() ?? '';
      final videoId = Uri.tryParse('https://youtube.com$url')?.queryParameters['v'] ?? '';
      if (videoId.isEmpty) continue;
      final track = Track(
        id: 'yt_$videoId',
        title: item['title']?.toString() ?? 'Unknown Title',
        artist: item['uploaderName']?.toString() ?? 'Unknown Artist',
        album: 'Piped Stream',
        duration: Duration(seconds: (item['duration'] as num?)?.toInt() ?? 0),
        artworkUrl: item['thumbnail']?.toString() ?? '',
        source: TrackSource.piped,
      );
      tracks.add(track);
      await _storage.cacheTrack(track);
    }
    return tracks;
  }

  /// Resolves the highest-bitrate audio-only stream URL for a track.
  Future<String> resolveAudioStreamUrl(Track track) async {
    if (track.localPath != null && track.localPath!.isNotEmpty) {
      return track.localPath!;
    }
    final videoId = track.id.replaceFirst('yt_', '');
    try {
      final manifest = await _yt.videos.streamsClient.getManifest(videoId);
      final audioOnly = manifest.audioOnly;
      if (audioOnly.isEmpty) {
        throw Exception('No audio-only stream found.');
      }
      final best = audioOnly.withHighestBitrate();
      return best.url.toString();
    } catch (_) {
      return _resolvePipedStream(videoId);
    }
  }

  Future<String> _resolvePipedStream(String videoId) async {
    final base = _storage.getPipedInstanceUrl().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/streams/$videoId');
    final response = await http.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('Piped stream lookup failed (${response.statusCode})');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final streams = List<Map<String, dynamic>>.from(data['audioStreams'] ?? const []);
    streams.sort((a, b) => ((b['bitrate'] as num?) ?? 0).compareTo((a['bitrate'] as num?) ?? 0));
    if (streams.isEmpty) throw Exception('No Piped audio stream available.');
    return streams.first['url'].toString();
  }

  void dispose() {
    _yt.close();
  }
}
