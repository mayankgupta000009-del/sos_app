import 'package:flutter/foundation.dart';

import 'contact_service.dart';
import 'sos_service.dart';
import 'verification_service.dart';

// ═══════════════════════════════════════════════════════════════════
// kavach_service_contracts.dart
//
// Minimal interfaces for the services KavachListener depends on.
// The real classes (SOSService, SirenService, RecordingService,
// VerificationService) each already have every method these
// interfaces require — this file just names that shape so
// KavachListener can depend on the abstraction instead of the
// concrete implementation.
//
// WHY: SOSService/SirenService/RecordingService construct real
// platform plugins (MethodChannel, AudioPlayer) in their field
// initializers. That's correct for the running app, but it means
// creating one of them in a plain Dart unit test (no Flutter engine
// attached) can throw MissingPluginException even if every method is
// overridden — the plugin object itself never got to talk to a real
// platform. Depending on these interfaces instead lets tests use
// pure-Dart fakes with no plugin channel involved at all, while
// changing nothing about how the real app behaves.
// ═══════════════════════════════════════════════════════════════════

abstract class SOSSender {
  Future<SOSResult> sendSOS(ContactService contactService);
}

abstract class SirenPlayer {
  Future<void> startSirenTimes({
    int times = 3,
    VoidCallback? onFinished,
  });
  Future<void> stopSiren();
}

abstract class RecordingStarter {
  Future<void> startRecording({Function(String path)? onSaved});
}

abstract class DistressVerifier {
  Future<VerificationResult> analyseKeyword(String keyword);
}
