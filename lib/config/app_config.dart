// AppConfig — All secret keys and server URLs live here.
//
// ⚠️ THIS FILE IS IN .gitignore — NEVER COMMIT IT
// Share app_config.example.dart instead (has no real values)
//
// SECURITY NOTE: These API keys are currently hardcoded for development.
// For production, use environment variables or secure key storage.

class AppConfig {
  // ── Server URLs ───────────────────────────────────────────────
  // Update to your new Render URL after deploying the new server.js
  static const String serverBaseUrl = 'https://kavach-server-v2c2.onrender.com';

  static const String serverUrl =
      'https://kavach-server-v2c2.onrender.com/api/sos';

  static const String locationUrl =
      'https://kavach-server-v2c2.onrender.com/api/location';

  // ── Server API Key ────────────────────────────────────────────
  // Must match API_KEY environment variable set on Render.
  // Generate with: node -e "console.log(require('crypto').randomBytes(24).toString('hex'))"
  static const String serverApiKey =
      '17d700224fb36ee2ff7bfe50d612bf710d8482dae0a56a1e';

  // ── AI API Key (Gemini) ────────────────────────────────────────
  // Get your free key at: https://aistudio.google.com/app/apikey
  static const String geminiApiKey = 'AIzaSyAMXEEE4OfvMZb3eke87A4UX-_3pIJ9BKY';

  // ── Configuration Validation ───────────────────────────────────
  static bool get isConfigured {
    return geminiApiKey.isNotEmpty &&
        serverApiKey.isNotEmpty &&
        geminiApiKey != 'YOUR_GEMINI_API_KEY_HERE';
  }

  static String get configurationStatus {
    if (!isConfigured) {
      return '⚠️ Configuration Required: Please set API keys';
    }
    return '✅ Configuration Valid';
  }

  // ── Feature Flags ──────────────────────────────────────────────
  static const bool enableAiVerification = true;
  static const bool enableServerSync = true;
  static const bool enableDebugLogging = true;

  // ── Feature Settings ───────────────────────────────────────────
  static const int maxEmergencyContacts = 5;
  static const int recordingDurationMinutes = 10;
  static const int sirenPlayCount = 3;
  static const int countdownSeconds = 3;
  static const int liveTrackingIntervalSeconds = 10;
}
