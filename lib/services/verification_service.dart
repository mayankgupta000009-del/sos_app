import 'dart:async'; // ← FIX: TimeoutException lives here
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'kavach_service_contracts.dart';
import '../config/app_config.dart';

// ═══════════════════════════════════════════════════════════════════
// VerificationService — Gemini AI distress classification
//
// FIX: Added  import 'dart:async'  — TimeoutException is defined
// there, not in dart:core.
//
// PURPOSE:
//   After keyword detected (hit #1 or #2), sends keyword text to
//   Gemini 2.0 Flash and asks: "Is this person in genuine distress?"
//
//   DISTRESS → countdown starts → SOS fires
//   SAFE     → false alarm, reset counter, keep listening
//   UNSURE   → treat as distress (safety-first)
//   ERROR    → treat as distress (safety-first)
//
//   Hit #3+ → bypasses this service entirely → instant SOS
// ═══════════════════════════════════════════════════════════════════

class VerificationResult {
  final bool isDistress;
  final String reason;
  final double confidence;
  final bool isError;

  const VerificationResult({
    required this.isDistress,
    required this.reason,
    this.confidence = 1.0,
    this.isError = false,
  });

  // Safety-first: if AI fails for any reason, proceed with SOS
  static const VerificationResult error = VerificationResult(
    isDistress: true,
    reason: 'Verification error — proceeding for safety',
    confidence: 0.0,
    isError: true,
  );

  static const VerificationResult falseAlarm = VerificationResult(
    isDistress: false,
    reason: 'No distress detected',
    confidence: 0.9,
  );

  @override
  String toString() => 'VerificationResult(distress=$isDistress, '
      'confidence=${confidence.toStringAsFixed(2)}, '
      'reason=$reason)';
}

class VerificationService implements DistressVerifier {
  static const String _geminiEndpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/'
      'gemini-2.0-flash:generateContent';

  // 6 seconds max — if Gemini is slow, safety-first kicks in
  static const Duration _timeout = Duration(seconds: 6);

  // ════════════════════════════════════════════════════════════════
  // TEXT VERIFICATION — used in demo (no audio buffer needed)
  //
  // Sends the detected keyword string to Gemini.
  // Gemini analyses word pattern + repetition to judge distress.
  // ════════════════════════════════════════════════════════════════

  @override
  Future<VerificationResult> analyseKeyword(String keyword) async {
    debugPrint('[Verify] Text verification for: "$keyword"');

    const apiKey = AppConfig.geminiApiKey;
    if (apiKey.isEmpty || apiKey == 'YOUR_GEMINI_API_KEY') {
      debugPrint('[Verify] No Gemini API key — skipping, safety-first');
      return VerificationResult.error;
    }

    try {
      final response = await http
          .post(
            Uri.parse('$_geminiEndpoint?key=$apiKey'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(_buildTextPrompt(keyword)),
          )
          .timeout(_timeout);

      if (response.statusCode != 200) {
        debugPrint('[Verify] Gemini error ${response.statusCode}');
        return VerificationResult.error;
      }

      return _parseResponse(response.body);
    } on TimeoutException {
      debugPrint('[Verify] Gemini timed out — safety-first, proceeding');
      return VerificationResult.error;
    } catch (e) {
      debugPrint('[Verify] Verification failed: $e');
      return VerificationResult.error;
    }
  }

  // ════════════════════════════════════════════════════════════════
  // AUDIO VERIFICATION — production use (requires audio clip file)
  // Call this when TFLite + audio buffer is implemented.
  // ════════════════════════════════════════════════════════════════

  Future<VerificationResult> analyseAudio(String audioFilePath) async {
    debugPrint('[Verify] Audio verification: $audioFilePath');

    const apiKey = AppConfig.geminiApiKey;
    if (apiKey.isEmpty || apiKey == 'YOUR_GEMINI_API_KEY') {
      return VerificationResult.error;
    }

    try {
      final file = File(audioFilePath);
      if (!await file.exists()) {
        debugPrint('[Verify] Audio file not found: $audioFilePath');
        return VerificationResult.error;
      }

      final bytes = await file.readAsBytes();
      final base64Data = base64Encode(bytes);
      final mimeType =
          audioFilePath.endsWith('.mp4') ? 'audio/mp4' : 'audio/wav';

      final response = await http
          .post(
            Uri.parse('$_geminiEndpoint?key=$apiKey'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(_buildAudioPrompt(base64Data, mimeType)),
          )
          .timeout(_timeout);

      if (response.statusCode != 200) return VerificationResult.error;
      return _parseResponse(response.body);
    } on TimeoutException {
      debugPrint('[Verify] Audio verification timed out — safety-first');
      return VerificationResult.error;
    } catch (e) {
      debugPrint('[Verify] Audio verification failed: $e');
      return VerificationResult.error;
    }
  }

  // ════════════════════════════════════════════════════════════════
  // PROMPT BUILDERS
  // ════════════════════════════════════════════════════════════════

  Map<String, dynamic> _buildTextPrompt(String keyword) {
    return {
      'contents': [
        {
          'parts': [
            {
              'text':
                  '''You are a safety system for an emergency SOS app in India.
A voice detection system heard: "$keyword"

This app monitors distress keywords in Hindi, English, and other Indian languages.
Words like "bachao", "madad", "help" can appear in normal conversation.

Classify based on the keyword pattern:
- Single distress word (bachao, help, madad) → UNSURE
- Repeated words (bachao bachao, help help) → DISTRESS  
- Normal sentence context → SAFE
- Multiple distress keywords → DISTRESS

Respond ONLY in this exact JSON format, no other text:
{"classification":"DISTRESS","confidence":0.8,"reason":"Repeated distress keyword"}

classification must be exactly: DISTRESS, SAFE, or UNSURE
confidence must be 0.0 to 1.0'''
            }
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0.1,
        'maxOutputTokens': 100,
      }
    };
  }

  Map<String, dynamic> _buildAudioPrompt(String base64Audio, String mimeType) {
    return {
      'contents': [
        {
          'parts': [
            {
              'inline_data': {
                'mime_type': mimeType,
                'data': base64Audio,
              }
            },
            {
              'text':
                  '''You are an emergency safety system for a personal SOS app.

Listen to this audio. The app detected a potential distress keyword.
Is the speaker genuinely in distress, fear, or danger?

Listen for: panic/fear in voice tone, genuine calls for help,
distress words in any Indian language or English.

Respond ONLY in this exact JSON format, no other text:
{"classification":"DISTRESS","confidence":0.85,"reason":"Panicked voice"}

classification must be exactly: DISTRESS, SAFE, or UNSURE'''
            }
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0.1,
        'maxOutputTokens': 100,
      }
    };
  }

  // ════════════════════════════════════════════════════════════════
  // PARSE GEMINI RESPONSE
  // ════════════════════════════════════════════════════════════════

  VerificationResult _parseResponse(String responseBody) {
    try {
      final decoded = jsonDecode(responseBody) as Map<String, dynamic>;
      final candidates = decoded['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) {
        return VerificationResult.error;
      }

      final parts = (candidates[0]['content'] as Map?)?['parts'] as List?;
      if (parts == null || parts.isEmpty) return VerificationResult.error;

      final rawText = (parts[0]['text'] as String? ?? '').trim();
      debugPrint('[Verify] Gemini raw: $rawText');

      // Strip markdown fences if Gemini wraps in ```json
      final cleaned =
          rawText.replaceAll('```json', '').replaceAll('```', '').trim();

      final parsed = jsonDecode(cleaned) as Map<String, dynamic>;
      final classification =
          (parsed['classification'] as String? ?? '').toUpperCase();
      final confidence = (parsed['confidence'] as num? ?? 0.5).toDouble();
      final reason = parsed['reason'] as String? ?? 'No reason given';

      debugPrint('[Verify] $classification ($confidence) — $reason');

      switch (classification) {
        case 'DISTRESS':
          return VerificationResult(
              isDistress: true, reason: reason, confidence: confidence);
        case 'SAFE':
          return VerificationResult(
              isDistress: false, reason: reason, confidence: confidence);
        case 'UNSURE':
        default:
          // UNSURE → safety-first → treat as distress
          return VerificationResult(
              isDistress: true,
              reason: 'Unsure — safety-first: $reason',
              confidence: confidence * 0.7);
      }
    } catch (e) {
      debugPrint('[Verify] Parse error: $e');
      return VerificationResult.error;
    }
  }
}
