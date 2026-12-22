import 'dart:async';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:palette_generator/palette_generator.dart';

import '../models/track.dart';
import '../services/audio_handler.dart';
import '../services/storage_service.dart';

enum RepeatOption { off, all, one }

class PlayerProvider extends ChangeNotifier {
  final ResonanceAudioHandler handler;
  final StorageService storage;

  bool shuffle = false;
  RepeatOption repeatMode = RepeatOption.off;
  double speed = 1.0;
  Color accentBackground = const Color(0xFF1D4C33);

  Timer? _sleepTimer;
  Duration? sleepRemaining;

  PlayerProvider(this.handler, this.storage) {
    handler.player.playingStream.listen((_) => notifyListeners());
    handler.player.positionStream.listen((_) => notifyListeners());
    handler.player.durationStream.listen((_) => notifyListeners());
    handler.mediaItem.listen((item) {
      if (item?.artUri != null) {
        _extractPalette(item!.artUri.toString());
      }
      notifyListeners();
    });
  }

  Track? get currentTrack => handler.currentTrack;
  List<Track> get queue => handler.queueTracks;
  int get currentIndex => handler.currentIndex;
  bool get isPlaying => handler.player.playing;
  Duration get position => handler.player.position;
  Duration get duration => handler.player.duration ?? currentTrack?.duration ?? Duration.zero;

  Future<void> playQueue(List<Track> tracks, {int startIndex = 0}) async {
    await handler.playTracks(tracks, startIndex: startIndex);
    notifyListeners();
  }

  Future<void> playAtIndex(int index) async {
    await handler.playAtIndex(index);
    notifyListeners();
  }

  Future<void> togglePlayPause() async {
    if (isPlaying) {
      await handler.pause();
    } else {
      await handler.play();
    }
    notifyListeners();
  }

  Future<void> seek(Duration pos) async {
    await handler.seek(pos);
    notifyListeners();
  }

  Future<void> next() async {
    await handler.skipToNext();
    notifyListeners();
  }

  Future<void> previous() async {
    await handler.skipToPrevious();
    notifyListeners();
  }

  Future<void> toggleShuffle() async {
    shuffle = !shuffle;
    await handler.player.setShuffleModeEnabled(shuffle);
    notifyListeners();
  }

  Future<void> cycleRepeat() async {
    repeatMode = switch (repeatMode) {
      RepeatOption.off => RepeatOption.all,
      RepeatOption.all => RepeatOption.one,
      RepeatOption.one => RepeatOption.off,
    };
    final loop = switch (repeatMode) {
      RepeatOption.off => LoopMode.off,
      RepeatOption.all => LoopMode.all,
      RepeatOption.one => LoopMode.one,
    };
    await handler.player.setLoopMode(loop);
    notifyListeners();
  }

  Future<void> setSpeed(double value) async {
    speed = value.clamp(0.5, 2.0);
    await handler.setSpeed(speed);
    notifyListeners();
  }

  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    sleepRemaining = duration;
    if (duration == null) {
      notifyListeners();
      return;
    }
    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (sleepRemaining == null) {
        timer.cancel();
        return;
      }
      final next = sleepRemaining! - const Duration(seconds: 1);
      if (next <= Duration.zero) {
        timer.cancel();
        sleepRemaining = null;
        handler.pause();
      } else {
        sleepRemaining = next;
      }
      notifyListeners();
    });
    notifyListeners();
  }

  void reorderQueue(int oldIndex, int newIndex) {
    handler.reorderQueue(oldIndex, newIndex);
    notifyListeners();
  }

  void removeFromQueue(int index) {
    handler.removeAtQueueIndex(index);
    notifyListeners();
  }

  Future<void> _extractPalette(String artUrl) async {
    try {
      final palette = await PaletteGenerator.fromImageProvider(
        NetworkImage(artUrl),
        maximumColorCount: 8,
      );
      final dominant = palette.darkMutedColor?.color ??
          palette.dominantColor?.color ??
          const Color(0xFF1D4C33);
      accentBackground = Color.lerp(dominant, const Color(0xFF121212), 0.35)!;
      notifyListeners();
    } catch (_) {
      accentBackground = const Color(0xFF1D4C33);
    }
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    super.dispose();
  }
}
