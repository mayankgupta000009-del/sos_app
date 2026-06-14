import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/ai_service.dart';
import '../services/contact_service.dart';
import '../services/notification_service.dart';
import '../services/recording_service.dart';
import '../services/siren_service.dart';
import '../services/sos_service.dart';

// ═══════════════════════════════════════════════════════════════════
// KavachState — immutable state object
//
// This is the SINGLE SOURCE OF TRUTH for all app state.
// HomeScreen reads from here via ref.watch(kavachProvider).
// KavachListener writes to here via the notifier.
// No local bool state anywhere in the UI.
// ═══════════════════════════════════════════════════════════════════

class KavachState {
  final bool isProtectionActive;
  final bool isSosActive;
  final bool isRecording;
  final bool isCountdownActive;
  final int countdownSeconds;
  final String statusHindi;
  final String statusEnglish;
  final String? errorMessage;
  final bool isLoading;

  const KavachState({
    this.isProtectionActive = false,
    this.isSosActive = false,
    this.isRecording = false,
    this.isCountdownActive = false,
    this.countdownSeconds = 3,
    this.statusHindi = 'आप सुरक्षित हैं',
    this.statusEnglish = 'Protection is off • Tap to activate',
    this.errorMessage,
    this.isLoading = false,
  });

  // Sentinel lets copyWith explicitly pass null to clear errorMessage
  KavachState copyWith({
    bool? isProtectionActive,
    bool? isSosActive,
    bool? isRecording,
    bool? isCountdownActive,
    int? countdownSeconds,
    String? statusHindi,
    String? statusEnglish,
    Object? errorMessage = _sentinel,
    bool? isLoading,
  }) {
    return KavachState(
      isProtectionActive: isProtectionActive ?? this.isProtectionActive,
      isSosActive: isSosActive ?? this.isSosActive,
      isRecording: isRecording ?? this.isRecording,
      isCountdownActive: isCountdownActive ?? this.isCountdownActive,
      countdownSeconds: countdownSeconds ?? this.countdownSeconds,
      statusHindi: statusHindi ?? this.statusHindi,
      statusEnglish: statusEnglish ?? this.statusEnglish,
      errorMessage: errorMessage == _sentinel
          ? this.errorMessage
          : errorMessage as String?,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

const Object _sentinel = Object();

// ═══════════════════════════════════════════════════════════════════
// KavachNotifier — all state mutations live here
//
// HomeScreen calls these methods via:
//   ref.read(kavachProvider.notifier).setProtection(true)
//
// KavachListener wires its callbacks directly to these methods
// inside HomeScreen.initState() — see home_screen.dart.
// ═══════════════════════════════════════════════════════════════════

class KavachNotifier extends StateNotifier<KavachState> {
  KavachNotifier() : super(const KavachState());

  // ── Protection ────────────────────────────────────────────────

  void setProtection(bool active) {
    state = state.copyWith(
      isProtectionActive: active,
      statusHindi: active ? 'सुरक्षा चालू है' : 'आप सुरक्षित हैं',
      statusEnglish: active
          ? 'Listening for distress keywords'
          : 'Protection is off • Tap to activate',
      // Clear any previous error when protection toggles
      errorMessage: null,
    );
  }

  // ── SOS ───────────────────────────────────────────────────────

  void setSosActive(bool active) {
    state = state.copyWith(
      isSosActive: active,
      statusHindi: active ? 'मदद आ रही है!' : state.statusHindi,
      statusEnglish:
          active ? 'SOS Active — Help is on the way!' : state.statusEnglish,
    );
  }

  void setSosAlertsSent() {
    state = state.copyWith(
      statusHindi: 'अलर्ट भेज दिया गया',
      statusEnglish: 'Emergency alerts sent to contacts',
    );
  }

  // ── Countdown ─────────────────────────────────────────────────

  void startCountdown() {
    state = state.copyWith(
      isCountdownActive: true,
      countdownSeconds: 3,
      statusHindi: 'SOS शुरू होने वाला है',
      statusEnglish: 'SOS in 3 seconds — tap to cancel',
    );
  }

  void updateCountdown(int seconds) {
    state = state.copyWith(
      countdownSeconds: seconds,
      statusEnglish: 'SOS in $seconds seconds — tap to cancel',
    );
  }

  void cancelCountdown() {
    state = state.copyWith(
      isCountdownActive: false,
      countdownSeconds: 3,
      statusHindi:
          state.isProtectionActive ? 'सुरक्षा चालू है' : 'आप सुरक्षित हैं',
      statusEnglish: state.isProtectionActive
          ? 'Listening for distress keywords'
          : 'Protection is off • Tap to activate',
    );
  }

  // ── Recording ─────────────────────────────────────────────────

  void setRecording(bool recording) {
    state = state.copyWith(
      isRecording: recording,
      statusHindi: recording ? 'रिकॉर्ड हो रहा है' : state.statusHindi,
      statusEnglish:
          recording ? 'Recording audio evidence (10 min)' : state.statusEnglish,
    );
  }

  // ── Status messages ───────────────────────────────────────────

  void setStatus(String hindi, String english) {
    state = state.copyWith(statusHindi: hindi, statusEnglish: english);
  }

  void setListening() {
    state = state.copyWith(
      statusHindi: 'सुन रहा हूँ...',
      statusEnglish: 'Listening for distress keywords',
    );
  }

  void setSendingAlerts() {
    state = state.copyWith(
      statusHindi: 'अलर्ट भेज रहे हैं',
      statusEnglish: 'Sending emergency alerts...',
    );
  }

  // ── Error ─────────────────────────────────────────────────────

  void setError(String? error) {
    state = state.copyWith(errorMessage: error);
  }

  void clearError() {
    state = state.copyWith(errorMessage: null);
  }

  // ── Loading ───────────────────────────────────────────────────

  void setLoading(bool loading) {
    state = state.copyWith(isLoading: loading);
  }

  // ── Compound resets ───────────────────────────────────────────

  /// Called when SOS is stopped (siren off, recording continues)
  void resetAfterSosStop() {
    state = state.copyWith(
      isSosActive: false,
      statusHindi:
          state.isProtectionActive ? 'सुरक्षा चालू है' : 'आप सुरक्षित हैं',
      statusEnglish: state.isProtectionActive
          ? 'Recording continues — Listening...'
          : 'Protection is off',
    );
  }

  /// Called when protection is fully stopped
  void resetAll() {
    state = const KavachState();
  }

  /// Called on app resume — syncs state with what native KavachService
  /// actually did while Flutter was backgrounded (e.g. native SOS
  /// already started a recording without Flutter's knowledge).
  void syncFromNative({
    required bool isProtected,
    required bool isRecording,
  }) {
    if (isRecording && !state.isRecording) {
      // Native already started recording (native-SOS path).
      // Reflect it in the UI without re-triggering siren/SMS.
      state = state.copyWith(
        isProtectionActive: isProtected,
        isRecording: true,
        statusHindi: '🎙️ रिकॉर्डिंग जारी है',
        statusEnglish: 'Recording in background (auto-triggered)',
      );
    } else if (isProtected != state.isProtectionActive) {
      state = state.copyWith(isProtectionActive: isProtected);
    }
  }
}

// ═══════════════════════════════════════════════════════════════════
// PROVIDERS
//
// All providers are here. HomeScreen uses:
//   ref.watch(kavachProvider)          — read state
//   ref.read(kavachProvider.notifier)  — call methods
// ═══════════════════════════════════════════════════════════════════

final kavachProvider = StateNotifierProvider<KavachNotifier, KavachState>(
  (ref) => KavachNotifier(),
);

final aiServiceProvider = Provider<AIService>((ref) => AIService());

final contactServiceProvider =
    Provider<ContactService>((ref) => ContactService());

final sosServiceProvider = Provider<SOSService>((ref) => SOSService());

final sirenServiceProvider = Provider<SirenService>((ref) => SirenService());

final recordingServiceProvider =
    Provider<RecordingService>((ref) => RecordingService());

final notificationServiceProvider =
    Provider<NotificationService>((ref) => NotificationService());
