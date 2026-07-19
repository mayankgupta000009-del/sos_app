// app_config.example.dart — TEMPLATE FILE (safe to commit)
//
// INSTRUCTIONS:
//   1. Copy this file to app_config.dart
//   2. Replace placeholder values with your actual API keys
//   3. Never commit app_config.dart to version control
//
// ⚠️ app_config.dart is in .gitignore — keep your keys safe!

class AppConfig {
  // ── Server URLs ───────────────────────────────────────────────
  // Your Node.js backend server URL (deployed on Render, Railway, etc.)
  static const String serverBaseUrl = 'https://your-server.onrender.com';

  static const String serverUrl = 'https://your-server.onrender.com/api/sos';

  static const String locationUrl =
      'https://your-server.onrender.com/api/location';

  // ── Server API Key ────────────────────────────────────────────
  // Generate with: node -e "console.log(require('crypto').randomBytes(24).toString('hex'))"
  // Must match API_KEY environment variable on your server
  static const String serverApiKey = 'YOUR_SERVER_API_KEY_HERE';

  // ── AI API Key (Gemini) ────────────────────────────────────────
  // Get your free API key at: https://aistudio.google.com/app/apikey
  // This is used for AI-powered distress verification
  static const String geminiApiKey = 'YOUR_GEMINI_API_KEY_HERE';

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
  static bool get isConfigured {
    return geminiApiKey != 'YOUR_GEMINI_API_KEY_HERE' &&
        serverApiKey != 'YOUR_SERVER_API_KEY_HERE' &&
        geminiApiKey.isNotEmpty &&
        serverApiKey.isNotEmpty;
  }

  static String get configurationStatus {
    if (!isConfigured) {
      return '⚠️ Configuration Required: Please set API keys in app_config.dart';
    }
    return '✅ Configuration Valid';
  }
}
