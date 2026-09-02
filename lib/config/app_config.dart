// AppConfig — server URLs and feature settings live here.
//
// ⚠️ THIS FILE IS IN .gitignore — NEVER COMMIT IT
// Share app_config.example.dart instead (has no real values)
//
// SECURITY FIX: API keys are no longer hardcoded string literals.
// They now come from String.fromEnvironment(), which reads values
// passed at BUILD TIME via --dart-define — the key text never
// appears anywhere in this file, in version control, or in any
// chat/upload. Nothing in this file needs to change between
// machines or CI runners; only the build command differs.
//
// HOW TO BUILD/RUN WITH REAL KEYS:
//
//   flutter run \
//     --dart-define=GEMINI_API_KEY=your_actual_key_here \
//     --dart-define=SERVER_API_KEY=your_actual_key_here
//
//   flutter build apk --release \
//     --dart-define=GEMINI_API_KEY=your_actual_key_here \
//     --dart-define=SERVER_API_KEY=your_actual_key_here
//
// To avoid retyping this every time, put the same flags in a
// gitignored JSON file and use --dart-define-from-file instead:
//
//   // secrets.json  (add this filename to .gitignore too!)
//   {
//     "GEMINI_API_KEY": "your_actual_key_here",
//     "SERVER_API_KEY": "your_actual_key_here"
//   }
//
//   flutter run --dart-define-from-file=secrets.json
//
// ⚠️ IMPORTANT: the previous keys that were hardcoded in this file
// were shared in chat/uploads during development and should be
// treated as compromised — rotate both (new Gemini key from
// https://aistudio.google.com/app/apikey, new server key with
// `node -e "console.log(require('crypto').randomBytes(24).toString('hex'))"`,
// then update the API_KEY environment variable on Render to match)
// before using this build for anything beyond local testing.

class AppConfig {
  // ── Server URLs ───────────────────────────────────────────────
  // Not secret (just endpoints), so these stay as plain constants.
  // Update if you deploy to a different Render URL.
  static const String serverBaseUrl = 'https://kavach-server-v2c2.onrender.com';

  static const String serverUrl =
      'https://kavach-server-v2c2.onrender.com/api/sos';

  static const String locationUrl =
      'https://kavach-server-v2c2.onrender.com/api/location';

  // ── Server API Key (ADMIN key — dashboard GET/DELETE only) ─────
  // NOTE: this is the admin/dashboard key, NOT what the app uses to
  // authenticate its own SOS/location writes anymore — those now use
  // a per-device token from DeviceAuthService (see services/
  // device_auth_service.dart). This constant is kept only in case
  // you build an in-app admin view later; it is not currently read
  // by any SOS-sending code path.
  static const String serverApiKey = String.fromEnvironment(
    'SERVER_API_KEY',
    defaultValue: '',
  );

  // ── AI API Key (Gemini) ────────────────────────────────────────
  // Get your free key at: https://aistudio.google.com/app/apikey
  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  // ── Configuration Validation ───────────────────────────────────
  static bool get isConfigured {
    return geminiApiKey.isNotEmpty;
  }

  static String get configurationStatus {
    if (!isConfigured) {
      return '⚠️ Configuration Required: pass --dart-define=GEMINI_API_KEY=... at build time';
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
