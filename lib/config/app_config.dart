// AppConfig — All secret keys and server URLs live here.
//
// ⚠️ THIS FILE IS IN .gitignore — NEVER COMMIT IT
// Share app_config.example.dart instead (has no real values)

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
}
