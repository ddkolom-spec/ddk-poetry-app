import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'api_service.dart';

class AudioPlayerService extends ChangeNotifier {
  static final AudioPlayerService instance = AudioPlayerService._();
  AudioPlayerService._() {
    _player.playerStateStream.listen((state) {
      isPlaying = state.playing;
      if (state.processingState == ProcessingState.completed) {
        isPlaying = false;
        playNext();
      }
      notifyListeners();
    });
    _player.positionStream.listen((pos) {
      position = pos;
      notifyListeners();
    });
    _player.durationStream.listen((dur) {
      duration = dur ?? Duration.zero;
      notifyListeners();
    });
  }

  final AudioPlayer _player = AudioPlayer();
  List<Map<String, dynamic>> queue = [];
  int currentIndex = -1;
  bool isPlaying = false;
  Duration position = Duration.zero;
  Duration duration = Duration.zero;

  Map<String, dynamic>? get currentItem =>
      (currentIndex >= 0 && currentIndex < queue.length) ? queue[currentIndex] : null;

  Future<void> playItem(Map<String, dynamic> item, {List<Map<String, dynamic>>? playlist}) async {
    if (playlist != null && playlist.isNotEmpty) {
      queue = List<Map<String, dynamic>>.from(playlist);
      currentIndex = queue.indexWhere((e) => e['id'] == item['id']);
      if (currentIndex < 0) {
        queue.insert(0, item);
        currentIndex = 0;
      }
    } else {
      final idx = queue.indexWhere((e) => e['id'] == item['id']);
      if (idx >= 0) {
        currentIndex = idx;
      } else {
        queue.insert(0, item);
        currentIndex = 0;
      }
    }

    final url = (item['audio_url'] ?? '').toString();
    if (url.isEmpty) return;

    await _player.setUrl(url);
    await _player.play();
    final rid = int.tryParse(item['id'].toString()) ?? 0;
    if (rid > 0) {
      ApiService.trackStat('recitation', rid, 'listen');
    }
    notifyListeners();
  }

  Future<void> togglePlay() async {
    if (currentItem == null) return;
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
    notifyListeners();
  }

  Future<void> seek(Duration pos) async {
    await _player.seek(pos);
  }

  Future<void> playNext() async {
    if (queue.isEmpty) return;
    final nextIdx = (currentIndex + 1) % queue.length;
    await playItem(queue[nextIdx]);
  }

  Future<void> stop() async {
    await _player.stop();
    currentIndex = -1;
    isPlaying = false;
    notifyListeners();
  }
}
