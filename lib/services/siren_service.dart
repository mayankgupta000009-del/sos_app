import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

// ═══════════════════════════════════════════════════════════════════
// SirenService — plays siren exactly 3 times then stops
//
// PRIMARY  → native Android via MethodChannel
//            'playSirenTimes' plays siren N times using
//            MediaPlayer.OnCompletionListener counter.
//            Uses STREAM_ALARM — overrides silent/DND.
//
// FALLBACK → audioplayers (if native fails)
//            Plays once per call, caller loops 3 times.
//
// onFinished callback → called when 3 plays complete.
// Caller (kavach_listener) uses this to start recording.
// ═══════════════════════════════════════════════════════════════════

class SirenService {
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;

  static const _nativeChannel = MethodChannel('com.example.mobile_app/siren');

  // ── Play siren exactly [times] times, then stop ────────────────
  // onFinished: called after all plays complete (start recording here)
  Future<void> startSirenTimes({
    int times = 3,
    VoidCallback? onFinished,
  }) async {
    if (_isPlaying) return;
    _isPlaying = true;
    debugPrint('[Siren] Starting siren ($times plays)...');

    // PRIMARY: native Android
    if (Platform.isAndroid) {
      try {
        await _nativeChannel.invokeMethod('playSirenTimes', {'times': times});
        debugPrint('[Siren] ✅ Native siren started ($times plays)');
        // Native side fires the completion — we wait for it
        // Duration estimate: siren.mp3 length × times + buffer
        // We use a timer as fallback notification
        _waitForSirenCompletion(times, onFinished);
        return;
      } catch (e) {
        debugPrint('[Siren] ⚠️ Native failed: $e — using audioplayers');
      }
    }

    // FALLBACK: audioplayers — play times manually
    _playFallback(times, onFinished);
  }

  // Keep for backward compatibility (loops until stopSiren called)
  Future<void> startSiren() async {
    if (_isPlaying) return;
    _isPlaying = true;
    if (Platform.isAndroid) {
      try {
        await _nativeChannel.invokeMethod('startSiren');
        debugPrint('[Siren] ✅ Native siren looping');
        return;
      } catch (e) {
        debugPrint('[Siren] ⚠️ Native failed: $e');
      }
    }
    try {
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume(1.0);
      await _player.play(AssetSource('sounds/siren.mp3'));
    } catch (e) {
      debugPrint('[Siren] ❌ Siren failed: $e');
    }
  }

  // ── Wait for native side to finish, then call onFinished ────────
  void _waitForSirenCompletion(int times, VoidCallback? onFinished) {
    // Typical siren.mp3 is 2-4 seconds.
    // Wait (times × 3s) + 1s buffer, then fire callback.
    // If native side completes early, onFinished may be called via
    // a 'sirenComplete' callback (add to MainActivity if needed).
    final waitMs = (times * 3000) + 1000;
    Future.delayed(Duration(milliseconds: waitMs), () {
      _isPlaying = false;
      debugPrint('[Siren] ✅ Siren complete ($times plays)');
      onFinished?.call();
    });
  }

  // ── Audioplayers fallback — plays times sequentially ────────────
  Future<void> _playFallback(int times, VoidCallback? onFinished) async {
    for (int i = 0; i < times; i++) {
      if (!_isPlaying) break;
      try {
        await _player.setReleaseMode(ReleaseMode.release);
        await _player.setVolume(1.0);
        await _player.play(AssetSource('sounds/siren.mp3'));
        // Wait for this play to finish before next
        await _player.onPlayerComplete.first.timeout(
          const Duration(seconds: 5),
        );
        debugPrint('[Siren] Play ${i + 1}/$times complete');
      } catch (e) {
        debugPrint('[Siren] Play ${i + 1} error: $e');
      }
      if (i < times - 1) {
        await Future.delayed(const Duration(milliseconds: 300));
      }
    }
    _isPlaying = false;
    debugPrint('[Siren] ✅ All $times plays done (audioplayers)');
    onFinished?.call();
  }

  Future<void> stopSiren() async {
    if (!_isPlaying) return;
    _isPlaying = false;

    if (Platform.isAndroid) {
      try {
        await _nativeChannel.invokeMethod('stopSiren');
      } catch (_) {}
    }
    try {
      await _player.stop();
    } catch (_) {}
    debugPrint('[Siren] Siren stopped');
  }

  bool get isPlaying => _isPlaying;

  void dispose() {
    if (_isPlaying) stopSiren();
    _player.dispose();
  }
}
