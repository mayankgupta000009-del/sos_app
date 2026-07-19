import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SettingsService — User preferences and app configuration
/// 
/// Stores customizable settings using SharedPreferences.

class KavachSettings {
  // Countdown timer duration (1-10 seconds)
  final int countdownSeconds;
  
  // Recording duration in minutes (5-30)
  final int recordingMinutes;
  
  // Number of times siren plays (1-10)
  final int sirenPlayCount;
  
  // Repeat keyword threshold (2-5)
  final int repeatThreshold;
  
  // Enable/disable features
  final bool aiVerificationEnabled;
  final bool sirenEnabled;
  final bool recordingEnabled;
  final bool screenLockEnabled;
  final bool hapticFeedbackEnabled;
  final bool serverSyncEnabled;
  final bool notificationsEnabled;
  
  // Emergency contact number (police, ambulance)
  final String emergencyServiceNumber;
  
  // Custom SOS message
  final String customMessage;
  
  // App has been onboarded
  final bool hasCompletedOnboarding;
  
  // Vibration pattern intensity
  final String vibrationIntensity; // 'light', 'medium', 'strong'
  
  // Live location update interval (5-60 seconds)
  final int locationUpdateInterval;

  const KavachSettings({
    this.countdownSeconds = 3,
    this.recordingMinutes = 10,
    this.sirenPlayCount = 3,
    this.repeatThreshold = 3,
    this.aiVerificationEnabled = true,
    this.sirenEnabled = true,
    this.recordingEnabled = true,
    this.screenLockEnabled = true,
    this.hapticFeedbackEnabled = true,
    this.serverSyncEnabled = true,
    this.notificationsEnabled = true,
    this.emergencyServiceNumber = '112',
    this.customMessage = '',
    this.hasCompletedOnboarding = false,
    this.vibrationIntensity = 'medium',
    this.locationUpdateInterval = 10,
  });

  KavachSettings copyWith({
    int? countdownSeconds,
    int? recordingMinutes,
    int? sirenPlayCount,
    int? repeatThreshold,
    bool? aiVerificationEnabled,
    bool? sirenEnabled,
    bool? recordingEnabled,
    bool? screenLockEnabled,
    bool? hapticFeedbackEnabled,
    bool? serverSyncEnabled,
    bool? notificationsEnabled,
    String? emergencyServiceNumber,
    String? customMessage,
    bool? hasCompletedOnboarding,
    String? vibrationIntensity,
    int? locationUpdateInterval,
  }) {
    return KavachSettings(
      countdownSeconds: countdownSeconds ?? this.countdownSeconds,
      recordingMinutes: recordingMinutes ?? this.recordingMinutes,
      sirenPlayCount: sirenPlayCount ?? this.sirenPlayCount,
      repeatThreshold: repeatThreshold ?? this.repeatThreshold,
      aiVerificationEnabled:
          aiVerificationEnabled ?? this.aiVerificationEnabled,
      sirenEnabled: sirenEnabled ?? this.sirenEnabled,
      recordingEnabled: recordingEnabled ?? this.recordingEnabled,
      screenLockEnabled: screenLockEnabled ?? this.screenLockEnabled,
      hapticFeedbackEnabled:
          hapticFeedbackEnabled ?? this.hapticFeedbackEnabled,
      serverSyncEnabled: serverSyncEnabled ?? this.serverSyncEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      emergencyServiceNumber:
          emergencyServiceNumber ?? this.emergencyServiceNumber,
      customMessage: customMessage ?? this.customMessage,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      vibrationIntensity: vibrationIntensity ?? this.vibrationIntensity,
      locationUpdateInterval:
          locationUpdateInterval ?? this.locationUpdateInterval,
    );
  }
}

class SettingsService {
  static const String _prefix = 'kavach_setting_';
  
  KavachSettings _settings = const KavachSettings();
  
  KavachSettings get settings => _settings;

  Future<void> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      _settings = KavachSettings(
        countdownSeconds: prefs.getInt('${_prefix}countdownSeconds') ?? 3,
        recordingMinutes: prefs.getInt('${_prefix}recordingMinutes') ?? 10,
        sirenPlayCount: prefs.getInt('${_prefix}sirenPlayCount') ?? 3,
        repeatThreshold: prefs.getInt('${_prefix}repeatThreshold') ?? 3,
        aiVerificationEnabled: 
            prefs.getBool('${_prefix}aiVerificationEnabled') ?? true,
        sirenEnabled: prefs.getBool('${_prefix}sirenEnabled') ?? true,
        recordingEnabled: prefs.getBool('${_prefix}recordingEnabled') ?? true,
        screenLockEnabled: prefs.getBool('${_prefix}screenLockEnabled') ?? true,
        hapticFeedbackEnabled: 
            prefs.getBool('${_prefix}hapticFeedbackEnabled') ?? true,
        serverSyncEnabled: prefs.getBool('${_prefix}serverSyncEnabled') ?? true,
        notificationsEnabled: 
            prefs.getBool('${_prefix}notificationsEnabled') ?? true,
        emergencyServiceNumber: 
            prefs.getString('${_prefix}emergencyServiceNumber') ?? '112',
        customMessage: prefs.getString('${_prefix}customMessage') ?? '',
        hasCompletedOnboarding: 
            prefs.getBool('${_prefix}hasCompletedOnboarding') ?? false,
        vibrationIntensity: 
            prefs.getString('${_prefix}vibrationIntensity') ?? 'medium',
        locationUpdateInterval: 
            prefs.getInt('${_prefix}locationUpdateInterval') ?? 10,
      );
      
      debugPrint('[Settings] Loaded settings');
    } catch (e) {
      debugPrint('[Settings] Load error: $e');
    }
  }

  Future<void> saveSettings(KavachSettings newSettings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      await prefs.setInt(
          '${_prefix}countdownSeconds', newSettings.countdownSeconds);
      await prefs.setInt(
          '${_prefix}recordingMinutes', newSettings.recordingMinutes);
      await prefs.setInt('${_prefix}sirenPlayCount', newSettings.sirenPlayCount);
      await prefs.setInt(
          '${_prefix}repeatThreshold', newSettings.repeatThreshold);
      await prefs.setBool('${_prefix}aiVerificationEnabled',
          newSettings.aiVerificationEnabled);
      await prefs.setBool('${_prefix}sirenEnabled', newSettings.sirenEnabled);
      await prefs.setBool(
          '${_prefix}recordingEnabled', newSettings.recordingEnabled);
      await prefs.setBool(
          '${_prefix}screenLockEnabled', newSettings.screenLockEnabled);
      await prefs.setBool('${_prefix}hapticFeedbackEnabled',
          newSettings.hapticFeedbackEnabled);
      await prefs.setBool(
          '${_prefix}serverSyncEnabled', newSettings.serverSyncEnabled);
      await prefs.setBool(
          '${_prefix}notificationsEnabled', newSettings.notificationsEnabled);
      await prefs.setString('${_prefix}emergencyServiceNumber',
          newSettings.emergencyServiceNumber);
      await prefs.setString('${_prefix}customMessage', newSettings.customMessage);
      await prefs.setBool('${_prefix}hasCompletedOnboarding',
          newSettings.hasCompletedOnboarding);
      await prefs.setString(
          '${_prefix}vibrationIntensity', newSettings.vibrationIntensity);
      await prefs.setInt('${_prefix}locationUpdateInterval',
          newSettings.locationUpdateInterval);
      
      _settings = newSettings;
      debugPrint('[Settings] Saved settings');
    } catch (e) {
      debugPrint('[Settings] Save error: $e');
    }
  }

  Future<void> resetToDefaults() async {
    await saveSettings(const KavachSettings());
    debugPrint('[Settings] Reset to defaults');
  }

  Future<void> completeOnboarding() async {
    await saveSettings(_settings.copyWith(hasCompletedOnboarding: true));
  }
}
