import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'package:uuid/uuid.dart';

import 'contact_service.dart';
import 'device_auth_service.dart';
import 'kavach_service_contracts.dart';
import '../config/app_config.dart';

// ═══════════════════════════════════════════════════════════════════
// SOSService — Emergency alert lifecycle
//
// KEY FIXES in this version:
//
//   FIX 1 — Non-blocking server ping
//     _pingServer() is now fire-and-forget (unawaited).
//     SMS fires first and fast. Server is notified in background.
//     Render cold-start (was 10s freeze) no longer blocks the user.
//
//   FIX 2 — Location fallback
//     If GPS takes too long, falls back to last known position.
//     If that's also null, SOS still sends with "Location unavailable".
//
//   FIX 3 — SMS is always first
//     Contacts receive SMS regardless of server status.
//     Server ping result is logged but never blocks anything.
// ═══════════════════════════════════════════════════════════════════

class SOSResult {
  final bool success;
  final String message;
  final String? sessionId;

  SOSResult({
    required this.success,
    required this.message,
    this.sessionId,
  });
}

class SOSService implements SOSSender {
  String get _serverUrl => AppConfig.serverUrl;
  String get _locationUrl => AppConfig.locationUrl;

  static const _smsChannel = MethodChannel('com.example.mobile_app/sms');
  static const _uuid = Uuid();

  final DeviceAuthService _deviceAuth = DeviceAuthService();

  bool _isSending = false;
  Timer? _locationTimer;
  String? _activeSessionId;

  // ════════════════════════════════════════════════════════════════
  // MAIN SOS TRIGGER
  //
  // Order of operations (all non-blocking after SMS):
  //   1. Get location + device info (max 8s, fallback if slow)
  //   2. Send SMS to all contacts           ← USER SEES THIS FAST
  //   3. Ping server (fire-and-forget)      ← background, no wait
  //   4. Start live GPS tracking every 10s  ← background
  // ════════════════════════════════════════════════════════════════

  @override
  Future<SOSResult> sendSOS(ContactService contactService) async {
    if (_isSending) {
      return SOSResult(success: false, message: 'SOS already in progress');
    }
    _isSending = true;
    debugPrint('[SOS] sendSOS() called');

    try {
      // Collect device info + location in parallel (max 8s total)
      final results = await Future.wait([
        _getLocationWithFallback(),
        _getDeviceName(),
        _getDeviceIP(),
      ]).timeout(
        const Duration(seconds: 8),
        onTimeout: () => [null, 'Unknown Device', 'IP unavailable'],
      );

      final position = results[0] as Position?;
      final deviceName = results[1] as String;
      final deviceIP = results[2] as String;

      final lat = position?.latitude;
      final lng = position?.longitude;
      final mapsLink = (lat != null && lng != null)
          ? 'https://maps.google.com/?q=$lat,$lng'
          : 'Location unavailable';

      final timestamp = DateTime.now();
      _activeSessionId = _uuid.v4();

      debugPrint('[SOS] Location: $lat, $lng');
      debugPrint('[SOS] Device: $deviceName | IP: $deviceIP');
      debugPrint('[SOS] Session: $_activeSessionId');

      // ── Step 1: Send SMS (awaited — must confirm before returning) ──
      bool smsSent = false;
      try {
        smsSent = await _sendSMS(
          contacts: contactService,
          lat: lat,
          lng: lng,
          mapsLink: mapsLink,
          deviceName: deviceName,
          timestamp: timestamp,
        );
      } catch (e) {
        debugPrint('[SOS] ⚠️ SMS error (non-fatal): $e');
      }

      // ── Step 2: Ping server (FIRE AND FORGET — no await) ──────────
      // Render free tier cold-starts take 10-30s. We must NOT await this.
      // Server will get the ping when it wakes up.
      _pingServerAsync(
        lat: lat,
        lng: lng,
        mapsLink: mapsLink,
        deviceName: deviceName,
        deviceIP: deviceIP,
        timestamp: timestamp,
        sessionId: _activeSessionId!,
      );

      // ── Step 3: Start live GPS tracking (background) ──────────────
      _startLiveTracking(deviceName, deviceIP);

      return SOSResult(
        success: true,
        message: 'SOS sent${smsSent ? " + SMS" : " (no contacts)"}',
        sessionId: _activeSessionId,
      );
    } catch (e) {
      debugPrint('[SOS] ❌ Error: $e');
      return SOSResult(success: false, message: 'SOS failed: $e');
    } finally {
      _isSending = false;
    }
  }

  // ════════════════════════════════════════════════════════════════
  // LIVE GPS TRACKING — every 10 seconds, background
  // ════════════════════════════════════════════════════════════════

  void _startLiveTracking(String deviceName, String deviceIP) {
    _locationTimer?.cancel();
    debugPrint('[SOS] 📍 Live tracking started — every 10 seconds');

    _locationTimer = Timer.periodic(
      const Duration(seconds: 10),
      (timer) async {
        if (_activeSessionId == null) {
          timer.cancel();
          return;
        }
        try {
          final position = await _getLocationWithFallback();
          final lat = position?.latitude;
          final lng = position?.longitude;
          if (lat == null || lng == null) return;

          final token = await _deviceAuth.ensureToken();
          if (token == null) {
            debugPrint('[SOS] ⚠️ No device token yet — skipping this location update');
            return;
          }

          final mapsLink = 'https://maps.google.com/?q=$lat,$lng';
          debugPrint('[SOS] 📍 Live: $lat, $lng');

          await http
              .post(
                Uri.parse(_locationUrl),
                headers: {
                  'Content-Type': 'application/json',
                  'x-device-token': token,
                },
                body: jsonEncode({
                  'session_id': _activeSessionId,
                  'latitude': lat,
                  'longitude': lng,
                  'maps_link': mapsLink,
                  'device_name': deviceName,
                  'device_ip': deviceIP,
                  'timestamp': DateTime.now().toIso8601String(),
                }),
              )
              .timeout(const Duration(seconds: 8));
          debugPrint('[SOS] ✅ Live location sent');
        } catch (e) {
          debugPrint('[SOS] ⚠️ Live location error: $e');
        }
      },
    );
  }

  void stopLiveTracking() {
    _locationTimer?.cancel();
    _locationTimer = null;
    _activeSessionId = null;
    debugPrint('[SOS] Live tracking stopped');
  }

  // ════════════════════════════════════════════════════════════════
  // LOCATION — with fallback chain
  //
  //   1. Try high-accuracy GPS (5s max)
  //   2. Fall back to last known position
  //   3. Fall back to low-accuracy GPS (5s max)
  //   4. Return null if all fail (SOS still fires)
  // ════════════════════════════════════════════════════════════════

  Future<Position?> _getLocationWithFallback() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint('[SOS] ⚠️ Location service disabled');
        return null;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        debugPrint('[SOS] ⚠️ Location permission denied');
        return null;
      }

      // Try high accuracy first (fast devices get this in <2s)
      try {
        return await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 5),
        );
      } catch (_) {
        debugPrint('[SOS] ⚠️ High-accuracy GPS timed out — trying last known');
      }

      // Fallback 1: last known position (instant)
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        debugPrint('[SOS] 📍 Using last known position');
        return lastKnown;
      }

      // Fallback 2: low accuracy (much faster acquisition)
      try {
        return await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.low,
          timeLimit: const Duration(seconds: 5),
        );
      } catch (_) {
        debugPrint('[SOS] ⚠️ Low-accuracy GPS also failed');
      }

      return null;
    } catch (e) {
      debugPrint('[SOS] ⚠️ Location error: $e');
      return null;
    }
  }

  // ════════════════════════════════════════════════════════════════
  // DEVICE INFO
  // ════════════════════════════════════════════════════════════════

  Future<String> _getDeviceName() async {
    try {
      final info = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final a = await info.androidInfo;
        return '${a.manufacturer} ${a.model}';
      } else if (Platform.isIOS) {
        final i = await info.iosInfo;
        return i.name;
      }
    } catch (e) {
      debugPrint('[SOS] ⚠️ Device info error: $e');
    }
    return 'Unknown Device';
  }

  Future<String> _getDeviceIP() async {
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback) return addr.address;
        }
      }
    } catch (e) {
      debugPrint('[SOS] ⚠️ IP error: $e');
    }
    return 'IP unavailable';
  }

  // ════════════════════════════════════════════════════════════════
  // SMS — via native Android SmsManager
  // ════════════════════════════════════════════════════════════════

  Future<bool> _sendSMS({
    required ContactService contacts,
    double? lat,
    double? lng,
    required String mapsLink,
    required String deviceName,
    required DateTime timestamp,
  }) async {
    if (contacts.contacts.isEmpty) {
      debugPrint('[SOS] ⚠️ No emergency contacts saved');
      return false;
    }

    final trackingLink =
        '${AppConfig.serverBaseUrl}/track/${_activeSessionId ?? ""}';

    final message = 'KAVACH SOS ALERT!\n'
        'Device: $deviceName\n'
        'Time: ${_fmt(timestamp)}\n'
        'Location: $mapsLink\n'
        '${lat != null ? 'Coords: $lat, $lng\n' : ''}'
        'Live Tracking: $trackingLink\n'
        'PLEASE HELP IMMEDIATELY';

    debugPrint('[SOS] Sending SMS to ${contacts.contacts.length} contacts...');

    bool anySent = false;

    if (Platform.isAndroid) {
      for (final contact in contacts.contacts) {
        try {
          final success = await _smsChannel.invokeMethod<bool>('sendSMS', {
                'phone': contact.phone,
                'message': message,
              }) ??
              false;
          debugPrint(
              '[SOS] ${success ? "✅" : "❌"} SMS → ${contact.name} (${contact.phone})');
          if (success) anySent = true;
        } catch (e) {
          debugPrint('[SOS] ⚠️ SMS error for ${contact.name}: $e');
        }
      }
    } else if (Platform.isIOS) {
      // iOS: opens SMS compose screen (system limitation)
      for (final contact in contacts.contacts) {
        try {
          final smsUri = Uri(
            scheme: 'sms',
            path: contact.phone,
            queryParameters: {'body': message},
          );
          if (await canLaunchUrl(smsUri)) {
            await launchUrl(smsUri);
            anySent = true;
            debugPrint('[SOS] ✅ SMS launched for ${contact.name} (iOS)');
          }
        } catch (e) {
          debugPrint('[SOS] ⚠️ iOS SMS error for ${contact.name}: $e');
        }
      }
    }

    return anySent;
  }

  // ════════════════════════════════════════════════════════════════
  // SERVER PING — FIRE AND FORGET
  //
  // This method is called with unawaited() — the caller does NOT
  // wait for this to complete. Render cold-start (10-30s) no longer
  // freezes the SOS sequence. The server gets the ping eventually.
  // ════════════════════════════════════════════════════════════════

  void _pingServerAsync({
    double? lat,
    double? lng,
    required String mapsLink,
    required String deviceName,
    required String deviceIP,
    required DateTime timestamp,
    required String sessionId,
  }) {
    // Intentionally not awaited — runs in background
    _pingServer(
      lat: lat,
      lng: lng,
      mapsLink: mapsLink,
      deviceName: deviceName,
      deviceIP: deviceIP,
      timestamp: timestamp,
      sessionId: sessionId,
    ).then((_) {
      // Success logged inside _pingServer
    }).catchError((e) {
      debugPrint('[SOS] ⚠️ Background server ping failed: $e');
    });
  }

  Future<bool> _pingServer({
    double? lat,
    double? lng,
    required String mapsLink,
    required String deviceName,
    required String deviceIP,
    required DateTime timestamp,
    required String sessionId,
  }) async {
    try {
      final token = await _deviceAuth.ensureToken();
      if (token == null) {
        debugPrint('[SOS] ⚠️ No device token available — server ping skipped');
        return false;
      }

      final response = await http
          .post(
            Uri.parse(_serverUrl),
            headers: {
              'Content-Type': 'application/json',
              'x-device-token': token,
            },
            body: jsonEncode({
              'event': 'SOS_TRIGGERED',
              'session_id': sessionId,
              'timestamp': timestamp.toIso8601String(),
              'device_name': deviceName,
              'device_ip': deviceIP,
              'latitude': lat,
              'longitude': lng,
              'maps_link': mapsLink,
            }),
          )
          .timeout(const Duration(seconds: 30)); // generous — it's background

      debugPrint('[SOS] Server response: ${response.statusCode}');
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[SOS] ⚠️ Server ping failed: $e');
      return false;
    }
  }

  // ════════════════════════════════════════════════════════════════
  // HELPERS
  // ════════════════════════════════════════════════════════════════

  String _fmt(DateTime dt) => '${dt.day.toString().padLeft(2, "0")}/'
      '${dt.month.toString().padLeft(2, "0")}/'
      '${dt.year} '
      '${dt.hour.toString().padLeft(2, "0")}:'
      '${dt.minute.toString().padLeft(2, "0")}:'
      '${dt.second.toString().padLeft(2, "0")}';

  void dispose() {
    stopLiveTracking();
  }
}
