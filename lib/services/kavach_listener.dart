import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'notification_service.dart';
import 'contact_service.dart';
import 'verification_service.dart';
import 'kavach_service_contracts.dart';

// ═══════════════════════════════════════════════════════════════════
// KavachListener — fixed version
//
// FIXES in this version:
//
//   FIX 1 — Gemini 429 rate limit
//     Added _lastGeminiCall timestamp. Minimum 10s between calls.
//     If rate-limited: safety-first → proceed with countdown.
//
//   FIX 2 — Keyword counter reset after verification
//     Counter is now preserved during verification. Keywords
//     received while Gemini is thinking still count toward
//     the repeat threshold.
//
//   FIX 3 — SOS sequence order
//     OLD: siren loops → SMS → recording (all at once)
//     NEW: siren plays 3 times → siren stops → recording starts
//          SMS and server ping fire immediately in parallel.
//          If user stops SOS before siren finishes → no recording.
//
//   FIX 4 — Screen lock on SOS
//     Calls native 'lockScreen' MethodChannel after SOS fires.
//     Only the user can unlock. Prevents attacker stopping phone.
// ═══════════════════════════════════════════════════════════════════

class KavachListener {
  static const _speechChannel = MethodChannel('com.example.mobile_app/speech');
  static const _sirenChannel = MethodChannel('com.example.mobile_app/siren');

  final NotificationService _notif = NotificationService();
  final DistressVerifier _verifier;

  final SOSSender sosService;
  final SirenPlayer sirenService;
  final RecordingStarter recordingService;
  final ContactService contactService;

  bool _protectionMode = false;
  bool _sosTriggered = false;
  bool _isCountingDown = false;
  bool _isVerifying = false;
  bool _sirenDone = false; // tracks if siren finished before user stopped

  // ── Repeat counter ──────────────────────────────────────────────
  int _keywordCount = 0;
  Timer? _keywordResetTimer;
  static const int _repeatThreshold = 3;
  static const int _repeatWindowSecs = 8;

  // ── Gemini rate-limit cooldown ──────────────────────────────────
  // Free tier: 15 requests/minute. Min 10s between calls is safe.
  DateTime? _lastGeminiCall;
  static const int _geminiCooldownSecs = 10;

  Timer? _countdownTimer;

  Function(String status)? onStatusUpdate;
  Function(bool sosActive)? onSosStateChange;
  Function(int seconds)? onCountdownTick;
  Function()? onCountdownStart;
  Function()? onCountdownCancel;
  Function()? onRecordingStarted; // new — tells UI recording began
  Function()? onNetworkWarning; // new — native reports no usable network for speech

  KavachListener({
    required this.sosService,
    required this.sirenService,
    required this.recordingService,
    required this.contactService,
    DistressVerifier? verificationService,
    this.onStatusUpdate,
    this.onSosStateChange,
    this.onCountdownTick,
    this.onCountdownStart,
    this.onCountdownCancel,
    this.onRecordingStarted,
    this.onNetworkWarning,
  }) : _verifier = verificationService ?? VerificationService() {
    if (Platform.isAndroid) {
      _speechChannel.setMethodCallHandler((call) async {
        switch (call.method) {
          case 'onKeywordDetected':
            final keyword = call.arguments as String? ?? '';
            debugPrint('[Kavach] Keyword: "$keyword"');
            if (_protectionMode && !_sosTriggered) {
              _handleKeywordHit(keyword);
            }
            break;
          case 'onStatusUpdate':
            final status = call.arguments as String? ?? '';
            if (status == 'listening' &&
                _protectionMode &&
                !_sosTriggered &&
                !_isCountingDown &&
                !_isVerifying) {
              onStatusUpdate?.call('सुन रहा हूँ... Listening...');
            } else if (status == 'no_network') {
              // Native side detected several consecutive
              // SpeechRecognizer network errors in a row — Android's
              // voice recognition needs a working internet connection,
              // and without one the mic silently does nothing from the
              // user's perspective. Surface this clearly instead of
              // leaving the user wondering why saying the trigger
              // phrase had no effect.
              debugPrint('[Kavach] ⚠️ Native reports no usable network for speech recognition');
              onStatusUpdate?.call(
                  '⚠️ No internet — voice detection paused. Check your connection.');
              onNetworkWarning?.call();
            }
            break;
        }
      });
    }
  }

  // ════════════════════════════════════════════════════════════════
  // START PROTECTION
  // ════════════════════════════════════════════════════════════════

  Future<bool> startProtection() async {
    if (_protectionMode) return true;
    _keywordCount = 0;
    _keywordResetTimer?.cancel();
    _protectionMode = true;
    _sosTriggered = false;

    if (Platform.isAndroid) {
      try {
        await _speechChannel.invokeMethod('startListening');
        debugPrint('[Kavach] ✅ Native mic started');
      } catch (e) {
        debugPrint('[Kavach] ⚠️ Native start: $e');
      }
    }

    await _notif.showProtectionOn();
    onStatusUpdate?.call('सुन रहा हूँ... Listening...');
    return true;
  }

  // ════════════════════════════════════════════════════════════════
  // KEYWORD HIT
  //
  // FIX 2: _isVerifying no longer blocks counting.
  // Keywords received during verification still increment counter.
  // Repeat threshold fires immediately even during Gemini wait.
  // ════════════════════════════════════════════════════════════════

  // TEST HOOK: in production, _handleKeywordHit is only reachable via
  // the native speech MethodChannel handler above, which is only
  // registered when Platform.isAndroid is true — unreachable from a
  // host-run `flutter test`. This exposes the same logic under a
  // @visibleForTesting name so the keyword-counting / repeat-threshold
  // state machine can actually be unit tested. Not called anywhere in
  // production code — behavior is unchanged.
  @visibleForTesting
  void debugHandleKeywordHit(String keyword) => _handleKeywordHit(keyword);

  void _handleKeywordHit(String keyword) {
    if (_isCountingDown || _sosTriggered) return;

    _keywordCount++;
    debugPrint('[Kavach] Hit #$_keywordCount — "$keyword"');

    _keywordResetTimer?.cancel();
    _keywordResetTimer = Timer(
      const Duration(seconds: _repeatWindowSecs),
      () {
        _keywordCount = 0;
        debugPrint('[Kavach] Counter reset after silence');
      },
    );

    // Repeat threshold — immediate SOS regardless of verification
    if (_keywordCount >= _repeatThreshold) {
      debugPrint('[Kavach] 🔥 Repeat threshold — immediate SOS');
      _keywordCount = 0;
      _keywordResetTimer?.cancel();
      _isVerifying = false;
      _cancelCountdownSilently();
      _handleSOSTrigger();
      return;
    }

    // Already verifying with Gemini — don't send another request
    if (_isVerifying) {
      debugPrint('[Kavach] Already verifying — waiting for result');
      return;
    }

    _runGeminiVerification(keyword);
  }

  // ════════════════════════════════════════════════════════════════
  // GEMINI VERIFICATION — with rate-limit cooldown
  //
  // FIX 1: Check _lastGeminiCall. If < 10s ago → safety-first
  // (treat as distress and proceed). This prevents 429 errors.
  // ════════════════════════════════════════════════════════════════

  Future<void> _runGeminiVerification(String keyword) async {
    _isVerifying = true;
    onStatusUpdate?.call('🤖 AI verifying...');
    debugPrint('[Kavach] Sending "$keyword" to Gemini...');

    // Rate-limit check
    final now = DateTime.now();
    if (_lastGeminiCall != null) {
      final secondsSinceLast = now.difference(_lastGeminiCall!).inSeconds;
      if (secondsSinceLast < _geminiCooldownSecs) {
        debugPrint('[Kavach] Gemini cooldown ($secondsSinceLast s < '
            '$_geminiCooldownSecs s) — safety-first countdown');
        _isVerifying = false;
        if (_protectionMode && !_sosTriggered) {
          onStatusUpdate?.call('⚠️ Distress detected — SOS starting...');
          _startCountdown();
        }
        return;
      }
    }

    _lastGeminiCall = now;

    try {
      final result = await _verifier.analyseKeyword(keyword);
      debugPrint('[Kavach] Gemini: $result');

      if (!_protectionMode || _sosTriggered) {
        _isVerifying = false;
        return;
      }

      _isVerifying = false;

      if (result.isDistress) {
        debugPrint('[Kavach] Gemini confirmed distress — countdown');
        onStatusUpdate?.call('⚠️ Distress confirmed...');
        _startCountdown();
      } else {
        debugPrint('[Kavach] Gemini: false alarm');
        _keywordCount = 0;
        onStatusUpdate?.call('✅ No danger — still listening');
        Future.delayed(const Duration(seconds: 2), () {
          if (_protectionMode && !_sosTriggered) {
            onStatusUpdate?.call('सुन रहा हूँ... Listening...');
          }
        });
      }
    } catch (e) {
      debugPrint('[Kavach] Gemini error — safety-first: $e');
      _isVerifying = false;
      if (_protectionMode && !_sosTriggered) _startCountdown();
    }
  }

  // ════════════════════════════════════════════════════════════════
  // 3-SECOND COUNTDOWN
  // ════════════════════════════════════════════════════════════════

  void _startCountdown() {
    if (_isCountingDown || _sosTriggered) return;
    _isCountingDown = true;
    onCountdownStart?.call();
    onStatusUpdate?.call('⚠️ SOS in 3 seconds... Tap to cancel');

    int remaining = 3;
    onCountdownTick?.call(remaining);

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      remaining--;
      onCountdownTick?.call(remaining);
      if (remaining <= 0) {
        timer.cancel();
        _isCountingDown = false;
        await _handleSOSTrigger();
      } else {
        onStatusUpdate?.call('⚠️ SOS in $remaining seconds...');
      }
    });
  }

  void cancelCountdown() {
    if (!_isCountingDown) return;
    _countdownTimer?.cancel();
    _isCountingDown = false;
    _keywordCount = 0;
    _keywordResetTimer?.cancel();
    onCountdownCancel?.call();
    onStatusUpdate?.call('✅ SOS cancelled — still listening');
    Future.delayed(const Duration(milliseconds: 800), () {
      if (_protectionMode && !_sosTriggered) {
        onStatusUpdate?.call('सुन रहा हूँ... Listening...');
      }
    });
  }

  void _cancelCountdownSilently() {
    _countdownTimer?.cancel();
    _isCountingDown = false;
  }

  // ════════════════════════════════════════════════════════════════
  // FULL SOS SEQUENCE — new order
  //
  // FIX 3 — new sequence:
  //   1. Mark SOS active, notify contacts, lock screen
  //   2. SMS + server ping (fire immediately, non-blocking)
  //   3. Siren plays 3 times
  //   4. Siren finishes → recording starts automatically
  //   5. If user taps STOP before siren finishes → no recording
  //
  // FIX 4 — screen lock
  //   Calls 'lockScreen' on the native siren channel.
  //   User must unlock with PIN/biometric to stop the SOS.
  // ════════════════════════════════════════════════════════════════

  Future<void> _handleSOSTrigger() async {
    if (_sosTriggered) return;
    _sosTriggered = true;
    _sirenDone = false;
    onSosStateChange?.call(true);
    debugPrint('[Kavach] 🚨 SOS SEQUENCE START');
    onStatusUpdate?.call('🚨 SOS triggered!');

    // Step 1 — SOS notification
    try {
      await _notif.showSOSTriggered();
    } catch (_) {}

    // Step 2 — SMS + server ping (non-blocking — returns fast)
    onStatusUpdate?.call('📤 Sending SOS alerts...');
    try {
      await sosService.sendSOS(contactService);
      debugPrint('[Kavach] ✅ SOS alerts sent');
    } catch (e) {
      debugPrint('[Kavach] ⚠️ SMS/server: $e');
    }

    // Step 3 — Lock screen (attacker cannot stop the app)
    _lockScreen();

    // Step 4 — Siren plays 3 times, then recording starts
    onStatusUpdate?.call('🔊 Siren active...');
    try {
      await sirenService.startSirenTimes(
        times: 3,
        onFinished: () async {
          // Step 5 — Siren done → start recording
          _sirenDone = true;
          if (!_sosTriggered) {
            debugPrint(
                '[Kavach] SOS stopped before siren finished — no recording');
            return;
          }
          debugPrint('[Kavach] Siren complete — starting recording');
          onStatusUpdate?.call('🎙️ Recording evidence (10 min)...');
          try {
            await recordingService.startRecording();
            await _notif.showRecordingStarted();
            onRecordingStarted?.call();
            debugPrint('[Kavach] ✅ Recording started');
            onStatusUpdate?.call('🚨 SOS Active | Recording in background');
          } catch (e) {
            debugPrint('[Kavach] ⚠️ Recording: $e');
          }
        },
      );
      debugPrint('[Kavach] ✅ Siren started (3 plays)');
    } catch (e) {
      debugPrint('[Kavach] ⚠️ Siren: $e');
      // Siren failed — start recording immediately as fallback
      _startRecordingDirect();
    }

    debugPrint('[Kavach] ✅ SOS SEQUENCE COMPLETE');
  }

  Future<void> _startRecordingDirect() async {
    if (!_sosTriggered) return;
    try {
      await recordingService.startRecording();
      await _notif.showRecordingStarted();
      onRecordingStarted?.call();
      onStatusUpdate?.call('🚨 SOS Active | Recording in background');
    } catch (e) {
      debugPrint('[Kavach] ⚠️ Direct recording: $e');
    }
  }

  // ── Screen lock ─────────────────────────────────────────────────
  void _lockScreen() {
    if (Platform.isAndroid) {
      try {
        _sirenChannel.invokeMethod('lockScreen');
        debugPrint('[Kavach] 🔒 Screen locked');
      } catch (e) {
        debugPrint('[Kavach] ⚠️ Screen lock: $e');
      }
    }
  }

  // Releases the screen pin (startLockTask) set by _lockScreen — call
  // this only when the user has explicitly interacted with the SOS
  // screen to stop it themselves, never automatically.
  void _unlockScreen() {
    if (Platform.isAndroid) {
      try {
        _sirenChannel.invokeMethod('unlockScreen');
        debugPrint('[Kavach] 🔓 Screen unpinned');
      } catch (e) {
        debugPrint('[Kavach] ⚠️ Screen unlock: $e');
      }
    }
  }

  // ════════════════════════════════════════════════════════════════
  // MANUAL SOS
  // ════════════════════════════════════════════════════════════════

  Future<void> manualSOS() async {
    if (!_isCountingDown && !_sosTriggered) _startCountdown();
  }

  Future<void> immediateManualSOS() async {
    _cancelCountdownSilently();
    await _handleSOSTrigger();
  }

  // ════════════════════════════════════════════════════════════════
  // STOP SOS
  // If siren not done yet → no recording starts (onFinished skipped)
  // If siren already done → recording already started, continues
  // ════════════════════════════════════════════════════════════════

  Future<void> stopSOS() async {
    if (!_sosTriggered) return;
    _sosTriggered = false; // must set BEFORE sirenService.stopSiren()
    // so onFinished callback skips recording

    try {
      await sirenService.stopSiren();
    } catch (_) {}
    try {
      await _notif.showSOSStopped();
    } catch (_) {}

    // Release the screen pin set by _lockScreen() in _handleSOSTrigger.
    // This only runs from an explicit user action (stopSOS is called
    // from the UI's cancel button), never automatically.
    _unlockScreen();

    _keywordCount = 0;
    onSosStateChange?.call(false);

    if (_sirenDone) {
      // Recording already started — let it continue
      onStatusUpdate?.call('🎙️ Recording continues in background...');
      debugPrint('[Kavach] SOS stopped — recording continues 10 min');
    } else {
      // User stopped before siren finished — no recording
      onStatusUpdate?.call('✅ SOS stopped — Protection active');
      debugPrint('[Kavach] SOS stopped before siren done — no recording');
    }
  }

  // ════════════════════════════════════════════════════════════════
  // STOP PROTECTION
  // ════════════════════════════════════════════════════════════════

  Future<void> stopProtection() async {
    _protectionMode = false;
    _sosTriggered = false;
    _isCountingDown = false;
    _isVerifying = false;
    _keywordCount = 0;
    _keywordResetTimer?.cancel();
    _countdownTimer?.cancel();
    _unlockScreen(); // safety net in case a pin was still active

    if (Platform.isAndroid) {
      try {
        await _speechChannel.invokeMethod('stopListening');
      } catch (_) {}
    }
    try {
      await sirenService.stopSiren();
    } catch (_) {}
    try {
      await _notif.showProtectionOff();
      Future.delayed(const Duration(seconds: 3), () => _notif.cancelAll());
    } catch (_) {}

    onSosStateChange?.call(false);
    onStatusUpdate?.call('Protection mode OFF');
    debugPrint('[Kavach] 🛡️ Protection OFF');
  }

  Future<void> stopFlutterSTTOnly() async {
    debugPrint('[Kavach] App backgrounded — native mic continues');
  }

  // ════════════════════════════════════════════════════════════════
  // STATE SYNC — called from HomeScreen on app resume
  //
  // While Flutter was backgrounded, native KavachService may have:
  //   - triggered a native SOS (recording started)
  //   - kept listening
  //   - been stopped by the user via notification
  //
  // This queries native truth and updates local + Riverpod state
  // so the UI doesn't show stale information.
  //
  // Returns a map: {isListening, isRecording, userWantsProtection}
  // Returns null if query failed (treat as "no change").
  // ════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>?> syncStateFromNative() async {
    if (!Platform.isAndroid) return null;
    try {
      final result = await _speechChannel.invokeMethod('getStatus');
      if (result is Map) {
        final isRecording = result['isRecording'] as bool? ?? false;
        final isListening = result['isListening'] as bool? ?? false;
        final wantsProtection = result['userWantsProtection'] as bool? ?? false;

        debugPrint('[Kavach] 🔄 Native sync — '
            'listening: $isListening, recording: $isRecording, '
            'wantsProtection: $wantsProtection');

        // Sync local flags to match native truth
        _protectionMode = wantsProtection;

        // If native already started a recording while we were away,
        // reflect that — but DON'T flip _sosTriggered to true, since
        // siren/SMS already fired natively and re-triggering them
        // from Flutter would be wrong. Just inform the UI.
        return {
          'isListening': isListening,
          'isRecording': isRecording,
          'isProtected': wantsProtection,
        };
      }
    } catch (e) {
      debugPrint('[Kavach] ⚠️ State sync failed: $e');
    }
    return null;
  }

  bool get isProtectionActive => _protectionMode;
  bool get isSosActive => _sosTriggered;
  bool get isCountingDown => _isCountingDown;
  bool get isVerifying => _isVerifying;
}
