import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../services/storage_service.dart';
import '../services/youtube_service.dart';
import '../widgets/track_tile.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  late final YouTubeService _yt;
  List<Track> _results = [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _yt = YouTubeService(context.read<StorageService>());
  }

  Future<void> _submit(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    await context.read<LibraryProvider>().addSearchQuery(trimmed);
    try {
      final list = await _yt.search(trimmed);
      setState(() => _results = list);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _yt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final player = context.read<PlayerProvider>();

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onSubmitted: _submit,
              decoration: InputDecoration(
                hintText: 'Search songs, artists, or albums...',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: const Color(0xFF242424),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          if (_loading) const LinearProgressIndicator(color: Color(0xFF1DB954)),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ),
          Expanded(
            child: _results.isEmpty
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
                    children: [
                      const Text(
                        'Recent Searches',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      ...library.searchHistory.map(
                        (q) => ListTile(
                          leading: const Icon(Icons.history_rounded, color: Color(0xFFB3B3B3)),
                          title: Text(q),
                          onTap: () {
                            _controller.text = q;
                            _submit(q);
                          },
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 92),
                    itemCount: _results.length,
                    itemBuilder: (context, idx) {
                      final track = _results[idx];
                      return TrackTile(
                        track: track,
                        onTap: () => player.playQueue(_results, startIndex: idx),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
