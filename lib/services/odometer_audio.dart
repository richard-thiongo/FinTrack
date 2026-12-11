import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';

/// Plays the bundled mechanical tick (`assets/audio/odometer_tick.mp3`)
/// in sync with the rolling `MeterNumber` odometer digits.
class OdometerAudioPlayer {
  OdometerAudioPlayer._();

  static final OdometerAudioPlayer instance = OdometerAudioPlayer._();

  static const int _minTickIntervalMs = 55;

  AudioPool? _pool;
  Future<AudioPool>? _poolFuture;
  int _lastTickMs = 0;
  bool _muted = false;

  bool get isMuted => _muted;

  Future<void> prepare() async {
    try {
      await _ensurePool();
    } catch (error, stackTrace) {
      debugPrint('Unable to prepare odometer audio: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  void setMuted(bool muted) {
    _muted = muted;
  }

  void toggleMuted() {
    _muted = !_muted;
  }

  Future<AudioPool> _ensurePool() {
    final existingPool = _pool;
    if (existingPool != null) return Future<AudioPool>.value(existingPool);
    return _poolFuture ??= _createPool();
  }

  Future<AudioPool> _createPool() async {
    try {
      final pool = await AudioPool.createFromAsset(
        path: 'audio/odometer_tick.mp3',
        minPlayers: 1,
        maxPlayers: 3,
      );
      _pool = pool;
      return pool;
    } catch (error, stackTrace) {
      _poolFuture = null;
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  /// Triggers a single mechanical tick if not muted and not throttled.
  Future<void> playTick() async {
    if (_muted) return;
    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastTickMs < _minTickIntervalMs) return;
    _lastTickMs = nowMs;

    try {
      final pool = await _ensurePool();
      await pool.start(volume: 0.55);
    } catch (error, stackTrace) {
      debugPrint('Unable to play odometer tick: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}
