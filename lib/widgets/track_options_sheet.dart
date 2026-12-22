import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';

class TrackOptionsSheet extends StatelessWidget {
  final Track track;
  const TrackOptionsSheet({super.key, required this.track});

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final player = context.read<PlayerProvider>();
    final liked = library.isLiked(track.id);
    final downloaded = library.isDownloaded(track.id);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(liked ? Icons.favorite_rounded : Icons.favorite_border_rounded),
            title: Text(liked ? 'Remove from Liked Songs' : 'Like Song'),
            onTap: () {
              library.toggleLike(track);
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.queue_music_rounded),
            title: const Text('Add to Up Next'),
            onTap: () {
              player.handler.appendToQueue(track);
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: Icon(downloaded ? Icons.download_done_rounded : Icons.download_rounded),
            title: Text(downloaded ? 'Remove Offline Download' : 'Download for Offline'),
            onTap: () async {
              Navigator.pop(context);
              if (downloaded) {
                await library.removeDownload(track.id);
              } else {
                await library.downloadTrack(track);
              }
            },
          ),
          ...library.playlists.map(
            (pl) => ListTile(
              leading: const Icon(Icons.playlist_add_rounded),
              title: Text('Add to ${pl.name}'),
              onTap: () {
                library.addTrackToPlaylist(pl.id, track);
                Navigator.pop(context);
              },
            ),
          ),
        ],
      ),
    );
  }
}
