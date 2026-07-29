import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/app_config.dart';
import 'config/kavach_theme.dart';
import 'providers/kavach_providers.dart';
import 'services/ai_service.dart';
import 'services/contact_service.dart';
import 'services/notification_service.dart';
import 'services/permission_service.dart';
import 'services/settings_service.dart';
import 'services/sos_history_service.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Step 0: Validate configuration
  try {
    if (!AppConfig.isConfigured) {
      debugPrint('[Main] ⚠️ ${AppConfig.configurationStatus}');
      debugPrint(
          '[Main] Please configure API keys in lib/config/app_config.dart');
      debugPrint(
          '[Main] Copy app_config.example.dart to app_config.dart and update keys');
    } else {
      debugPrint('[Main] ✅ ${AppConfig.configurationStatus}');
    }
  } catch (e) {
    debugPrint('[Main] Configuration check failed: $e');
  }

  // Step 1: Request all permissions (with error handling)
  try {
    await PermissionService.requestAllPermissions();
  } catch (e) {
    debugPrint('[Main] Permission request failed: $e');
  }

  // Step 2: Initialize notifications (with error handling)
  try {
    await NotificationService().init();
  } catch (e) {
    debugPrint('[Main] Notification init failed: $e');
  }

  // Step 3: Load AI models (with error handling)
  final aiService = AIService();
  try {
    await aiService.initModels();
  } catch (e) {
    debugPrint('[Main] AI model init failed: $e');
  }

  // Step 4: Load saved contacts (with error handling)
  final contactService = ContactService();
  try {
    await contactService.loadContacts();
  } catch (e) {
    debugPrint('[Main] Contact load failed: $e');
  }

  // Step 5: Load user settings (NEW)
  final settingsService = SettingsService();
  try {
    await settingsService.loadSettings();
  } catch (e) {
    debugPrint('[Main] Settings load failed: $e');
  }

  // Step 6: Load SOS history (NEW)
  final historyService = SOSHistoryService();
  try {
    await historyService.loadHistory();
  } catch (e) {
    debugPrint('[Main] History load failed: $e');
  }

  runApp(
    ProviderScope(
      overrides: [
        aiServiceProvider.overrideWithValue(aiService),
        contactServiceProvider.overrideWithValue(contactService),
      ],
      child: KavachApp(
        settingsService: settingsService,
        historyService: historyService,
      ),
    ),
  );
}

class KavachApp extends ConsumerStatefulWidget {
  final SettingsService settingsService;
  final SOSHistoryService historyService;

  const KavachApp({
    super.key,
    required this.settingsService,
    required this.historyService,
  });

  @override
  ConsumerState<KavachApp> createState() => _KavachAppState();
}

class _KavachAppState extends ConsumerState<KavachApp> {
  bool _showSplash = true;
  bool _showOnboarding = false;

  @override
  void initState() {
    super.initState();
    _checkOnboarding();
  }

  void _checkOnboarding() {
    // Show onboarding if user hasn't completed it
    _showOnboarding = !widget.settingsService.settings.hasCompletedOnboarding;
  }

  Widget _currentScreen(AIService aiService, ContactService contactService) {
    if (_showSplash) {
      return SplashScreen(
        key: const ValueKey('splash'),
        onComplete: () {
          if (mounted) {
            setState(() => _showSplash = false);
          }
        },
      );
    }

    if (_showOnboarding) {
      return OnboardingScreen(
        key: const ValueKey('onboarding'),
        onComplete: () async {
          await widget.settingsService.completeOnboarding();
          if (mounted) {
            setState(() => _showOnboarding = false);
          }
        },
      );
    }

    return HomeScreen(
      key: const ValueKey('home'),
      aiService: aiService,
      contactService: contactService,
      settingsService: widget.settingsService,
      historyService: widget.historyService,
    );
  }

  @override
  Widget build(BuildContext context) {
    final aiService = ref.watch(aiServiceProvider);
    final contactService = ref.watch(contactServiceProvider);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Kavach — AI SOS Protection',
      theme: KavachTheme.lightTheme,
      darkTheme: KavachTheme.darkTheme,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 800),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: child,
        ),
        child: _currentScreen(aiService, contactService),
      ),
    );
  }
}
