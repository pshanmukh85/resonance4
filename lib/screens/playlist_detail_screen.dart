import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../services/storage_service.dart';
import '../widgets/track_tile.dart';

class PlaylistDetailScreen extends StatelessWidget {
  final String playlistId;
  const PlaylistDetailScreen({super.key, required this.playlistId});

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final storage = context.read<StorageService>();
    final player = context.read<PlayerProvider>();

    final playlist = library.playlists.firstWhere((p) => p.id == playlistId);
    final tracks = playlist.trackIds
        .map(storage.getCachedTrack)
        .whereType<Track>()
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(playlist.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () {
              library.deletePlaylist(playlist.id);
              Navigator.pop(context);
            },
          ),
        ],
      ),
      body: tracks.isEmpty
          ? const Center(child: Text('No tracks in this playlist yet.'))
          : ListView.builder(
              itemCount: tracks.length,
              itemBuilder: (ctx, i) => TrackTile(
                track: tracks[i],
                onTap: () => player.playQueue(tracks, startIndex: i),
              ),
            ),
    );
  }
}
