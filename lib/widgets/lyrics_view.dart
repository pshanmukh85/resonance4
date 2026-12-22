import 'package:flutter/material.dart';

import '../models/lyric_line.dart';
import '../models/track.dart';
import '../services/lyrics_service.dart';

class LyricsView extends StatefulWidget {
  final Track track;
  final Duration position;

  const LyricsView({super.key, required this.track, required this.position});

  @override
  State<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends State<LyricsView> {
  final LyricsService _service = LyricsService();
  late Future<LyricsResult> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchLyrics(widget.track);
  }

  @override
  void didUpdateWidget(covariant LyricsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.track.id != widget.track.id) {
      _future = _service.fetchLyrics(widget.track);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LyricsResult>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF1DB954)));
        }
        final result = snap.data;
        if (result == null || !result.found) {
          return const Center(child: Text('No lyrics found on lrclib.net.'));
        }
        if (result.instrumental) {
          return const Center(child: Text('Instrumental track.'));
        }
        if (result.hasSynced) {
          var activeIndex = -1;
          for (var i = 0; i < result.syncedLines.length; i++) {
            if (result.syncedLines[i].timestamp <= widget.position) {
              activeIndex = i;
            }
          }
          return ListView.builder(
            itemCount: result.syncedLines.length,
            itemBuilder: (ctx, i) {
              final active = i == activeIndex;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  result.syncedLines[i].text,
                  style: TextStyle(
                    fontSize: active ? 22 : 18,
                    fontWeight: active ? FontWeight.bold : FontWeight.w500,
                    color: active ? Colors.white : Colors.white54,
                  ),
                ),
              );
            },
          );
        }
        return SingleChildScrollView(
          child: Text(
            result.plainLyrics ?? '',
            style: const TextStyle(fontSize: 18, height: 1.6),
          ),
        );
      },
    );
  }
}
