import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../services/download_service.dart';
import '../services/storage_service.dart';

class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key});

  String _formatBytes(int bytes) {
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final storage = context.read<StorageService>();
    final downloadService = context.read<DownloadService>();
    final player = context.read<PlayerProvider>();
    final totalBytes = downloadService.getTotalDownloadedBytes();

    final entries = library.downloads.entries.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Downloads'),
        actions: [
          if (entries.isNotEmpty)
            TextButton(
              onPressed: library.clearAllDownloads,
              child: const Text('Clear all', style: TextStyle(color: Colors.redAccent)),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Storage Used', style: TextStyle(fontWeight: FontWeight.w600)),
                Text(_formatBytes(totalBytes), style: const TextStyle(color: Color(0xFF1DB954))),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...entries.map((e) {
            final track = storage.getCachedTrack(e.key);
            if (track == null) return const SizedBox.shrink();
            final size = (e.value['sizeBytes'] as num?)?.toInt() ?? 0;
            return ListTile(
              title: Text(track.title),
              subtitle: Text('${track.artist} · ${_formatBytes(size)}'),
              onTap: () => player.playQueue([track]),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => library.removeDownload(track.id),
              ),
            );
          }),
        ],
      ),
    );
  }
}
