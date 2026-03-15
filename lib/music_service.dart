import 'package:audioplayers/audioplayers.dart';

class MusicService {
  static final MusicService _instance = MusicService._internal();
  factory MusicService() => _instance;

  MusicService._internal();

  final AudioPlayer _player = AudioPlayer();

  final List<String> _playlist = [
    'music/Saturday Saturday.mp3',
    'music/Naal Nachna.mp3',
    'music/Party All Night.mp3',
    'music/Hookah Bar.mp3',
  ];

  int _currentIndex = 0;
  bool _isPlaying = false;

  String get currentSong => _playlist[_currentIndex].split('/').last;
  bool get isPlaying => _isPlaying;

  Future<void> init() async {
    _player.onPlayerComplete.listen((event) {
      playNext();
    });

    await play();
  }

  Future<void> play() async {
    await _player.play(AssetSource(_playlist[_currentIndex]));
    _isPlaying = true;
  }

  Future<void> stop() async {
    await _player.pause();
    _isPlaying = false;
  }

  Future<void> playNext() async {
    _currentIndex = (_currentIndex + 1) % _playlist.length;
    await play();
  }

  Future<void> dispose() async {
    await _player.dispose();
  }

  Future<void> resume() async {
    await _player.resume();
    _isPlaying = true;
  }
}