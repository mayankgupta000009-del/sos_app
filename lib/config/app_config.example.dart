// app_config.example.dart — TEMPLATE FILE (safe to commit)
//
// This file is the *committed* reference copy of AppConfig. The real
// app_config.dart (gitignored) should look structurally identical to
// this — the only thing that differs between machines/CI is the
// --dart-define flags passed at build time, not any file content.
//
// See the comment block at the top of app_config.dart for the full
// --dart-define / --dart-define-from-file build instructions.

class AppConfig {
  // ── Server URLs ───────────────────────────────────────────────
  // Your Node.js backend server URL (deployed on Render, Railway, etc.)
  static const String serverBaseUrl = 'https://your-server.onrender.com';

  static const String serverUrl = 'https://your-server.onrender.com/api/sos';

  static const String locationUrl =
      'https://your-server.onrender.com/api/location';

  // ── Server API Key (ADMIN key — dashboard GET/DELETE only) ─────
  // Not used by the app's own SOS/location writes — those authenticate
  // with a per-device token from DeviceAuthService instead. Only
  // relevant if you build an in-app admin view.
  static const String serverApiKey = String.fromEnvironment(
    'SERVER_API_KEY',
    defaultValue: '',
  );

  // ── AI API Key (Gemini) ────────────────────────────────────────
  // Get your free API key at: https://aistudio.google.com/app/apikey
  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  // ── Configuration Flags ────────────────────────────────────────
  static const bool enableAiVerification = true;
  static const bool enableServerSync = true;
  static const bool enableDebugLogging = true;

  // ── Feature Settings ───────────────────────────────────────────
  static const int maxEmergencyContacts = 5;
  static const int recordingDurationMinutes = 10;
  static const int sirenPlayCount = 3;
  static const int countdownSeconds = 3;

  // ── Validation ─────────────────────────────────────────────────
  static bool get isConfigured => geminiApiKey.isNotEmpty;

  static String get configurationStatus {
    if (!isConfigured) {
      return '⚠️ Configuration Required: pass --dart-define=GEMINI_API_KEY=... at build time';
    }
    return '✅ Configuration Valid';
  }
}
