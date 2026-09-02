import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';

/// DeviceAuthService — registers this install with the Kavach server and
/// caches the resulting device token.
///
/// The server (server.js) auths all write endpoints (/api/sos,
/// /api/location, /api/witness, /api/suspect, /api/trips) with a
/// per-device `x-device-token` header, obtained once from
/// POST /api/register-device. Previously sos_service.dart was sending
/// `x-api-key` (the ADMIN dashboard key) instead — every write was
/// silently rejected with 401, which is why live tracking never worked.
///
/// This service is the fix: call `ensureToken()` before any authenticated
/// request. It registers once, persists the token locally, and re-registers
/// automatically if the server ever reports the token as invalid/revoked.
class DeviceAuthService {
  static const _prefsKey = 'kavach_device_token';

  String? _cachedToken;

  /// Returns a valid device token, registering with the server if needed.
  /// Returns null if registration fails (caller should treat writes as
  /// best-effort and not block the SOS flow on this).
  Future<String?> ensureToken() async {
    if (_cachedToken != null) return _cachedToken;

    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(_prefsKey);
      if (stored != null && stored.isNotEmpty) {
        _cachedToken = stored;
        return _cachedToken;
      }
    } catch (e) {
      debugPrint('[DeviceAuth] ⚠️ Prefs read failed: $e');
    }

    return _registerDevice();
  }

  /// Call this if a request comes back 401 with the cached token — the
  /// token may have been revoked server-side. Clears the cache and
  /// registers a fresh one.
  Future<String?> refreshToken() async {
    _cachedToken = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
    } catch (_) {}
    return _registerDevice();
  }

  Future<String?> _registerDevice() async {
    try {
      final response = await http
          .post(
            Uri.parse('${AppConfig.serverBaseUrl}/api/register-device'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'device_model': Platform.isAndroid ? 'Android' : 'iOS',
              'platform': Platform.operatingSystem,
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        debugPrint('[DeviceAuth] ⚠️ Register failed: ${response.statusCode}');
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final token = data['device_token'] as String?;
      if (token == null || token.isEmpty) {
        debugPrint('[DeviceAuth] ⚠️ No token in register response');
        return null;
      }

      _cachedToken = token;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefsKey, token);
      } catch (e) {
        debugPrint('[DeviceAuth] ⚠️ Failed to persist token: $e');
        // still usable this session even if persistence failed
      }

      debugPrint('[DeviceAuth] ✅ Device registered');
      return token;
    } catch (e) {
      debugPrint('[DeviceAuth] ⚠️ Register error: $e');
      return null;
    }
  }
}
