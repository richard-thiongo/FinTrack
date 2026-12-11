import 'package:audioplayers/audioplayers.dart';

/// Plays the bundled mechanical tick (`assets/audio/odometer_tick.mp3`)
/// in sync with the rolling `MeterNumber` odometer digits.
class OdometerAudioPlayer {
  OdometerAudioPlayer._();

  static final OdometerAudioPlayer instance = OdometerAudioPlayer._();

  static const int _poolSize = 3;
  static const int _minTickIntervalMs = 55;

  final List<AudioPlayer> _pool = <AudioPlayer>[];
  int _nextPlayerIndex = 0;
  int _lastTickMs = 0;
  bool _muted = false;
  bool _initialized = false;

  bool get isMuted => _muted;

  void setMuted(bool muted) {
    _muted = muted;
  }

  void toggleMuted() {
    _muted = !_muted;
  }

  Future<void> _ensurePool() async {
    if (_initialized) return;
    _initialized = true;
    try {
      for (int i = 0; i < _poolSize; i++) {
        final player = AudioPlayer();
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setVolume(0.55);
        _pool.add(player);
      }
    } catch (_) {
      // Gracefully no-op in headless/test environments without audio plugins.
    }
  }

  /// Triggers a single mechanical tick if not muted and not throttled.
  Future<void> playTick() async {
    if (_muted) return;
    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastTickMs < _minTickIntervalMs) return;
    _lastTickMs = nowMs;

    await _ensurePool();
    if (_pool.isEmpty) return;

    final player = _pool[_nextPlayerIndex];
    _nextPlayerIndex = (_nextPlayerIndex + 1) % _pool.length;

    try {
      await player.stop();
      await player.play(AssetSource('audio/odometer_tick.mp3'));
    } catch (_) {
      // Ignore platform audio errors in tests or unsupported environments.
    }
  }
}
