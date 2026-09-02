import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'kavach_service_contracts.dart';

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

class SirenService implements SirenPlayer {
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;

  static const _nativeChannel = MethodChannel('com.example.mobile_app/siren');

  VoidCallback? _pendingOnFinished;
  bool _finishedCallbackFired = false;

  SirenService() {
    _nativeChannel.setMethodCallHandler(_handleNativeCall);
  }

  // ── Handles 'onSirenComplete' pushed from MainActivity.kt the
  // moment the native MediaPlayer actually finishes its Nth play —
  // this replaces the old fixed-timer guess with the real event. ──
  Future<void> _handleNativeCall(MethodCall call) async {
    if (call.method == 'onSirenComplete') {
      _fireFinished();
    }
  }

  void _fireFinished() {
    if (_finishedCallbackFired) return; // guard against double-fire
    _finishedCallbackFired = true;
    _isPlaying = false;
    debugPrint('[Siren] ✅ Siren complete (native event)');
    _pendingOnFinished?.call();
    _pendingOnFinished = null;
  }

  // ── Play siren exactly [times] times, then stop ────────────────
  // onFinished: called after all plays complete (start recording here)
  @override
  Future<void> startSirenTimes({
    int times = 3,
    VoidCallback? onFinished,
  }) async {
    if (_isPlaying) return;
    _isPlaying = true;
    _finishedCallbackFired = false;
    _pendingOnFinished = onFinished;
    debugPrint('[Siren] Starting siren ($times plays)...');

    // PRIMARY: native Android
    if (Platform.isAndroid) {
      try {
        await _nativeChannel.invokeMethod('playSirenTimes', {'times': times});
        debugPrint('[Siren] ✅ Native siren started ($times plays)');
        // The real completion signal now arrives via
        // _handleNativeCall('onSirenComplete') from MainActivity.kt.
        // This timer is only a safety net in case that event is ever
        // lost (e.g. a MethodChannel hiccup) — it fires much later
        // than the real event normally would, so under normal
        // operation _fireFinished() will already have run by the
        // time this timer completes and the guard above no-ops it.
        _armFallbackTimer(times);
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

  // ── Fallback safety net — only fires if the native
  // 'onSirenComplete' event is somehow never received. Uses a longer
  // margin than the old implementation since it's no longer the
  // primary signal and false-triggering early would start recording
  // over the tail of the siren. ────────────────────────────────────
  void _armFallbackTimer(int times) {
    final waitMs = (times * 4000) + 3000;
    Future.delayed(Duration(milliseconds: waitMs), () {
      if (_finishedCallbackFired) return; // native event already fired
      debugPrint(
          '[Siren] ⚠️ No native completion event received — using fallback timer');
      _fireFinished();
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

  @override
  Future<void> stopSiren() async {
    if (!_isPlaying) return;
    _isPlaying = false;
    // User-initiated stop — mark as handled so the fallback timer
    // (if still pending) won't fire onFinished afterwards, and clear
    // the pending callback since kavach_listener already checks
    // _sosTriggered itself before starting recording.
    _finishedCallbackFired = true;
    _pendingOnFinished = null;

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
