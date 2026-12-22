import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../widgets/lyrics_view.dart';
import '../widgets/queue_sheet.dart';

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  bool _showLyrics = false;

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final library = context.watch<LibraryProvider>();
    final track = player.currentTrack;
    if (track == null) return const SizedBox.shrink();

    final liked = library.isLiked(track.id);
    final totalMs = player.duration.inMilliseconds.clamp(1, 99999999);
    final posMs = player.position.inMilliseconds.clamp(0, totalMs);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [player.accentBackground, const Color(0xFF121212)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
                      onPressed: () => Navigator.pop(context),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _showLyrics = !_showLyrics),
                      child: Text(
                        _showLyrics ? 'Cover Art' : 'Lyrics',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.queue_music_rounded),
                      onPressed: () => showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: const Color(0xFF181818),
                        builder: (_) => const QueueSheet(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: _showLyrics
                      ? LyricsView(track: track, position: player.position)
                      : Center(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: track.artworkUrl.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: track.artworkUrl,
                                    width: 300,
                                    height: 300,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    width: 300,
                                    height: 300,
                                    color: const Color(0xFF282828),
                                    child: const Icon(Icons.music_note_rounded, size: 72),
                                  ),
                          ),
                        ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Color(0xFFB3B3B3)),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        color: liked ? const Color(0xFF1DB954) : Colors.white,
                      ),
                      onPressed: () => library.toggleLike(track),
                    ),
                  ],
                ),
                Slider(
                  activeColor: const Color(0xFF1DB954),
                  inactiveColor: Colors.white24,
                  value: posMs.toDouble(),
                  max: totalMs.toDouble(),
                  onChanged: (v) => player.seek(Duration(milliseconds: v.round())),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_fmt(player.position), style: const TextStyle(fontSize: 12)),
                    Text(_fmt(player.duration), style: const TextStyle(fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.shuffle_rounded,
                        color: player.shuffle ? const Color(0xFF1DB954) : Colors.white70,
                      ),
                      onPressed: player.toggleShuffle,
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_previous_rounded, size: 36),
                      onPressed: player.previous,
                    ),
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: Colors.white,
                      child: IconButton(
                        iconSize: 36,
                        color: Colors.black,
                        icon: Icon(player.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                        onPressed: player.togglePlayPause,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_next_rounded, size: 36),
                      onPressed: player.next,
                    ),
                    IconButton(
                      icon: Icon(
                        player.repeatMode == RepeatOption.one
                            ? Icons.repeat_one_rounded
                            : Icons.repeat_rounded,
                        color: player.repeatMode != RepeatOption.off
                            ? const Color(0xFF1DB954)
                            : Colors.white70,
                      ),
                      onPressed: player.cycleRepeat,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.speed_rounded, size: 18),
                      label: Text('${player.speed}x'),
                      onPressed: () {
                        final options = [0.75, 1.0, 1.25, 1.5, 2.0];
                        final nextIdx = (options.indexOf(player.speed) + 1) % options.length;
                        player.setSpeed(options[nextIdx]);
                      },
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.bedtime_rounded, size: 18),
                      label: Text(
                        player.sleepRemaining == null
                            ? 'Sleep Timer'
                            : _fmt(player.sleepRemaining!),
                      ),
                      onPressed: () {
                        if (player.sleepRemaining == null) {
                          player.setSleepTimer(const Duration(minutes: 15));
                        } else {
                          player.setSleepTimer(null);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
