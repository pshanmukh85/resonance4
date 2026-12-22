import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../services/storage_service.dart';
import 'downloads_screen.dart';
import 'playlist_detail_screen.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  Future<void> _createPlaylistDialog(BuildContext context) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('New Playlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Playlist name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1DB954)),
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                context.read<LibraryProvider>().createPlaylist(controller.text);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Create', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final storage = context.read<StorageService>();
    final player = context.read<PlayerProvider>();

    final likedTracks = library.likedIds
        .map(storage.getCachedTrack)
        .whereType<Track>()
        .toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
        children: [
          Row(
            children: [
              const Text('Your Library', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const Spacer(),
              IconButton(
                tooltip: 'Import Local Audio',
                icon: const Icon(Icons.folder_open_rounded),
                onPressed: library.scanLocalAudio,
              ),
              IconButton(
                tooltip: 'Create Playlist',
                icon: const Icon(Icons.add_rounded),
                onPressed: () => _createPlaylistDialog(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.favorite_rounded, color: Color(0xFF1DB954)),
            title: const Text('Liked Songs'),
            subtitle: Text('${likedTracks.length} songs'),
            onTap: likedTracks.isEmpty ? null : () => player.playQueue(likedTracks),
          ),
          ListTile(
            leading: const Icon(Icons.download_done_rounded, color: Color(0xFF1DB954)),
            title: const Text('Downloads'),
            subtitle: Text('${library.downloads.length} offline tracks'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DownloadsScreen()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.audio_file_rounded),
            title: const Text('Local Files (MP3, FLAC, M4A)'),
            subtitle: Text('${library.localTracks.length} scanned tracks'),
            onTap: () {
              if (library.localTracks.isNotEmpty) {
                player.playQueue(library.localTracks);
              } else {
                library.scanLocalAudio();
              }
            },
          ),
          const Divider(height: 28),
          ...library.playlists.map(
            (pl) => ListTile(
              leading: const Icon(Icons.queue_music_rounded),
              title: Text(pl.name),
              subtitle: Text('${pl.trackIds.length} songs'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => PlaylistDetailScreen(playlistId: pl.id)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
