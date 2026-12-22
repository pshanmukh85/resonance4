import 'package:flutter/material.dart';

import '../models/playlist.dart';
import '../models/track.dart';
import '../services/download_service.dart';
import '../services/local_audio_service.dart';
import '../services/storage_service.dart';

class LibraryProvider extends ChangeNotifier {
  final StorageService storage;
  final DownloadService downloadService;
  final LocalAudioService localAudioService = LocalAudioService();

  List<String> likedIds = [];
  List<Playlist> playlists = [];
  List<Track> history = [];
  List<String> searchHistory = [];
  List<Track> localTracks = [];
  Map<String, Map<String, dynamic>> downloads = {};

  LibraryProvider(this.storage, this.downloadService);

  void loadAll() {
    likedIds = storage.getLikedIds();
    playlists = storage.getPlaylists();
    history = storage
        .getHistoryIds()
        .map(storage.getCachedTrack)
        .whereType<Track>()
        .toList();
    searchHistory = storage.getSearchHistory();
    downloads = storage.getDownloads();
    notifyListeners();
  }

  bool isLiked(String trackId) => likedIds.contains(trackId);
  bool isDownloaded(String trackId) => downloads.containsKey(trackId);

  Future<void> toggleLike(Track track) async {
    await storage.cacheTrack(track);
    if (likedIds.contains(track.id)) {
      likedIds.remove(track.id);
    } else {
      likedIds.insert(0, track.id);
    }
    await storage.saveLikedIds(likedIds);
    notifyListeners();
  }

  Future<void> createPlaylist(String name, {String description = ''}) async {
    final playlist = Playlist(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      description: description.trim(),
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    await storage.savePlaylist(playlist);
    playlists = storage.getPlaylists();
    notifyListeners();
  }

  Future<void> addTrackToPlaylist(String playlistId, Track track) async {
    await storage.cacheTrack(track);
    final idx = playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return;
    final current = playlists[idx];
    if (current.trackIds.contains(track.id)) return;
    final updated = current.copyWith(trackIds: [...current.trackIds, track.id]);
    await storage.savePlaylist(updated);
    playlists = storage.getPlaylists();
    notifyListeners();
  }

  Future<void> deletePlaylist(String playlistId) async {
    await storage.deletePlaylist(playlistId);
    playlists = storage.getPlaylists();
    notifyListeners();
  }

  Future<void> addSearchQuery(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    searchHistory.remove(q);
    searchHistory.insert(0, q);
    await storage.saveSearchHistory(searchHistory);
    notifyListeners();
  }

  Future<void> scanLocalAudio() async {
    final picked = await localAudioService.pickLocalAudioFiles();
    for (final t in picked) {
      await storage.cacheTrack(t);
      if (!localTracks.any((e) => e.id == t.id)) {
        localTracks.add(t);
      }
    }
    notifyListeners();
  }

  Future<void> downloadTrack(Track track) async {
    await downloadService.downloadTrack(track);
    downloads = storage.getDownloads();
    notifyListeners();
  }

  Future<void> removeDownload(String trackId) async {
    await downloadService.deleteDownload(trackId);
    downloads = storage.getDownloads();
    notifyListeners();
  }

  Future<void> clearAllDownloads() async {
    await downloadService.clearAllDownloads();
    downloads = storage.getDownloads();
    notifyListeners();
  }
}
