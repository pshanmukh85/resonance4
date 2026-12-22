import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/player_provider.dart';

class QueueSheet extends StatelessWidget {
  const QueueSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final queue = player.queue;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.65,
      builder: (context, controller) => Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Up Next', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          Expanded(
            child: ReorderableListView.builder(
              scrollController: controller,
              itemCount: queue.length,
              onReorder: player.reorderQueue,
              itemBuilder: (ctx, i) {
                final track = queue[i];
                final active = i == player.currentIndex;
                return Dismissible(
                  key: ValueKey('${track.id}_$i'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Colors.redAccent,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    child: const Icon(Icons.delete_rounded),
                  ),
                  onDismissed: (_) => player.removeFromQueue(i),
                  child: ListTile(
                    leading: const Icon(Icons.drag_handle_rounded),
                    title: Text(
                      track.title,
                      style: TextStyle(color: active ? const Color(0xFF1DB954) : Colors.white),
                    ),
                    subtitle: Text(track.artist),
                    onTap: () => player.playAtIndex(i),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
