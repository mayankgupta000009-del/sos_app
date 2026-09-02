import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SOSHistoryService — Tracks history of SOS events
///
/// Stores locally using SharedPreferences.
/// Each event records: timestamp, location, duration, contacts notified, etc.

class SOSEvent {
  final String id;
  final DateTime timestamp;
  final String? latitude;
  final String? longitude;
  final String? mapsLink;
  final int contactsNotified;
  final bool wasAutomatic; // true if triggered by voice, false if manual
  final String? triggerReason; // keyword that triggered or "manual"
  final Duration duration;
  final bool wasSuccessful;
  final String? notes;

  SOSEvent({
    required this.id,
    required this.timestamp,
    this.latitude,
    this.longitude,
    this.mapsLink,
    required this.contactsNotified,
    required this.wasAutomatic,
    this.triggerReason,
    required this.duration,
    required this.wasSuccessful,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'latitude': latitude,
        'longitude': longitude,
        'mapsLink': mapsLink,
        'contactsNotified': contactsNotified,
        'wasAutomatic': wasAutomatic,
        'triggerReason': triggerReason,
        'durationSeconds': duration.inSeconds,
        'wasSuccessful': wasSuccessful,
        'notes': notes,
      };

  factory SOSEvent.fromJson(Map<String, dynamic> json) => SOSEvent(
        id: json['id'],
        timestamp: DateTime.parse(json['timestamp']),
        latitude: json['latitude'],
        longitude: json['longitude'],
        mapsLink: json['mapsLink'],
        contactsNotified: json['contactsNotified'] ?? 0,
        wasAutomatic: json['wasAutomatic'] ?? false,
        triggerReason: json['triggerReason'],
        duration: Duration(seconds: json['durationSeconds'] ?? 0),
        wasSuccessful: json['wasSuccessful'] ?? true,
        notes: json['notes'],
      );

  String get formattedDate {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${timestamp.day} ${months[timestamp.month - 1]} ${timestamp.year}';
  }

  String get formattedTime {
    final hour = timestamp.hour;
    final minute = timestamp.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }

  String get formattedDuration {
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m ${duration.inSeconds % 60}s';
    }
    return '${duration.inSeconds}s';
  }
}

class SOSHistoryService {
  static const String _key = 'sos_history';
  static const int _maxHistoryItems = 100;

  List<SOSEvent> _events = [];

  List<SOSEvent> get events => List.unmodifiable(_events);
  int get eventCount => _events.length;

  Future<void> loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_key) ?? [];
      _events = raw.map((e) => SOSEvent.fromJson(jsonDecode(e))).toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      debugPrint('[SOSHistory] Loaded ${_events.length} events');
    } catch (e) {
      debugPrint('[SOSHistory] Load error: $e');
      _events = [];
    }
  }

  Future<void> addEvent(SOSEvent event) async {
    _events.insert(0, event); // Add to beginning (most recent first)

    // Keep only recent events
    if (_events.length > _maxHistoryItems) {
      _events = _events.take(_maxHistoryItems).toList();
    }

    await _saveHistory();
    debugPrint('[SOSHistory] Added event: ${event.id}');
  }

  Future<void> deleteEvent(String id) async {
    _events.removeWhere((e) => e.id == id);
    await _saveHistory();
  }

  Future<void> clearAll() async {
    _events.clear();
    await _saveHistory();
    debugPrint('[SOSHistory] History cleared');
  }

  Future<void> _saveHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = _events.map((e) => jsonEncode(e.toJson())).toList();
      await prefs.setStringList(_key, raw);
    } catch (e) {
      debugPrint('[SOSHistory] Save error: $e');
    }
  }

  // Statistics
  int get totalEvents => _events.length;
  int get automaticEvents => _events.where((e) => e.wasAutomatic).length;
  int get manualEvents => _events.where((e) => !e.wasAutomatic).length;
  int get successfulEvents => _events.where((e) => e.wasSuccessful).length;

  SOSEvent? get lastEvent => _events.isNotEmpty ? _events.first : null;
}
