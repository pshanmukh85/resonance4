import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../widgets/track_tile.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final player = context.read<PlayerProvider>();
    final recent = library.history;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
        children: [
          Text(
            _greeting(),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text(
                  'Search for any song or import local MP3/FLAC/M4A files to start listening.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFFB3B3B3)),
                ),
              ),
            )
          else ...[
            const Text(
              'Recently Played',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            ...recent.asMap().entries.map(
                  (entry) => TrackTile(
                    track: entry.value,
                    onTap: () => player.playQueue(recent, startIndex: entry.key),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}
