import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/kavach_providers.dart';
import '../services/ai_service.dart';
import '../services/contact_service.dart';
import '../services/kavach_listener.dart';
import '../services/recording_service.dart';
import '../services/settings_service.dart';
import '../services/siren_service.dart';
import '../services/sos_history_service.dart';
import '../services/sos_service.dart';
import '../widgets/countdown_dialog.dart';
import '../widgets/premium_widgets.dart';
import 'contacts_screen.dart';
import 'fake_call_screen.dart';
import 'safety_tips_screen.dart';
import 'settings_screen.dart';
import 'sos_history_screen.dart';

// ═══════════════════════════════════════════════════════════════════
// HomeScreen — ALIGNED VERSION
//
// KEY CHANGES from old version:
//
//   • Extends ConsumerStatefulWidget (was StatefulWidget)
//   • ALL state read from ref.watch(kavachProvider) — Riverpod
//   • NO local bool state (_protected, _sosActive, _recording removed)
//   • KavachListener callbacks call kavachProvider.notifier methods
//   • Server ping no longer blocks UI (sos_service fix)
//   • dispose() properly cleans up all services
// ═══════════════════════════════════════════════════════════════════

class HomeScreen extends ConsumerStatefulWidget {
  final AIService aiService;
  final ContactService contactService;
  final SettingsService? settingsService;
  final SOSHistoryService? historyService;

  const HomeScreen({
    super.key,
    required this.aiService,
    required this.contactService,
    this.settingsService,
    this.historyService,
  });

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  // ── Services ─────────────────────────────────────────────────────
  late final SOSService _sos;
  late final SirenService _siren;
  late final RecordingService _rec;
  late final KavachListener _kavach;

  // ── Palette ───────────────────────────────────────────────────────
  static const Color _cream = Color(0xFFFFF8F0);
  static const Color _card = Color(0xFFFFFFFF);
  static const Color _saffron = Color(0xFFFF6B2B);
  static const Color _crimson = Color(0xFFD32F2F);
  static const Color _forest = Color(0xFF2E7D32);
  static const Color _mint = Color(0xFF43A047);
  static const Color _ink = Color(0xFF1C1B20);
  static const Color _slate = Color(0xFF6B6880);
  static const Color _divider = Color(0xFFEDE8E0);

  // ── Animations ────────────────────────────────────────────────────
  late AnimationController _orbCtrl;
  late AnimationController _pulseCtrl;
  late AnimationController _waveCtrl;
  late AnimationController _entryCtrl;
  late AnimationController _idleCtrl;

  late Animation<double> _orbAnim;
  late Animation<double> _pulseAnim;
  late Animation<double> _waveAnim;
  late Animation<double> _entryAnim;
  late Animation<double> _idleAnim;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _sos = SOSService();
    _siren = SirenService();
    _rec = RecordingService();

    // ── Wire KavachListener callbacks → Riverpod notifier ───────────
    // This is where state flows: listener fires → notifier updates →
    // Riverpod rebuilds HomeScreen with new state. No local setState.
    _kavach = KavachListener(
      sosService: _sos,
      sirenService: _siren,
      recordingService: _rec,
      contactService: widget.contactService,
      onStatusUpdate: (s) {
        if (!mounted) return;
        final notifier = ref.read(kavachProvider.notifier);
        if (s.contains('Listening') || s.contains('सुन')) {
          notifier.setListening();
        } else if (s.contains('Recording') || s.contains('रिकॉर्ड')) {
          notifier.setRecording(true);
        } else if (s.contains('Sending') || s.contains('SMS')) {
          notifier.setSendingAlerts();
        } else if (s.contains('SOS Active') || s.contains('evidence')) {
          notifier.setSosAlertsSent();
        }
      },
      onSosStateChange: (active) {
        if (!mounted) return;
        ref.read(kavachProvider.notifier).setSosActive(active);
        if (active) {
          _pulseCtrl.repeat(reverse: true);
          _waveCtrl.repeat();
        } else {
          _pulseCtrl.stop();
          _waveCtrl.stop();
          _pulseCtrl.reset();
          _waveCtrl.reset();
        }
      },
      onCountdownStart: () {
        if (!mounted) return;
        ref.read(kavachProvider.notifier).startCountdown();
      },
      onCountdownTick: (seconds) {
        if (!mounted) return;
        ref.read(kavachProvider.notifier).updateCountdown(seconds);
      },
      onCountdownCancel: () {
        if (!mounted) return;
        ref.read(kavachProvider.notifier).cancelCountdown();
      },
      onNetworkWarning: () {
        if (!mounted) return;
        PremiumSnackBar.showWarning(
          context,
          'No internet connection — voice detection needs network access to work. Check your connection.',
        );
      },
    );

    // ── Animations ───────────────────────────────────────────────────
    _orbCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 8))
          ..repeat();
    _orbAnim = Tween<double>(begin: 0, end: 1).animate(_orbCtrl);

    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 550));
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.07)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _waveCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200));
    _waveAnim = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _waveCtrl, curve: Curves.easeOut));

    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _entryAnim =
        CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic);
    _entryCtrl.forward();

    _idleCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..repeat(reverse: true);
    _idleAnim = Tween<double>(begin: 0.85, end: 1.0)
        .animate(CurvedAnimation(parent: _idleCtrl, curve: Curves.easeInOut));
  }

  // ════════════════════════════════════════════════════════════════
  // ACTIONS
  // ════════════════════════════════════════════════════════════════

  Future<void> _toggleProtection() async {
    HapticFeedback.mediumImpact();
    final notifier = ref.read(kavachProvider.notifier);
    final isProtected = ref.read(kavachProvider).isProtectionActive;

    if (isProtected) {
      await _kavach.stopProtection();
      notifier.resetAll();
    } else {
      notifier.setLoading(true);
      final ok = await _kavach.startProtection();
      notifier.setLoading(false);
      if (ok) {
        notifier.setProtection(true);
      }
    }
  }

  Future<void> _triggerSOS() async {
    HapticFeedback.heavyImpact();
    // Show countdown — the countdown dialog reads from Riverpod state
    ref.read(kavachProvider.notifier).startCountdown();
  }

  Future<void> _onCountdownComplete() async {
    if (!mounted) return;
    ref.read(kavachProvider.notifier).cancelCountdown();
    ref.read(kavachProvider.notifier).setSosActive(true);
    _pulseCtrl.repeat(reverse: true);
    _waveCtrl.repeat();
    await _kavach.immediateManualSOS();
  }

  void _onCountdownCancel() {
    _kavach.cancelCountdown();
    ref.read(kavachProvider.notifier).cancelCountdown();
  }

  Future<void> _cancelSOS() async {
    HapticFeedback.mediumImpact();
    await _kavach.stopSOS();
    _pulseCtrl.stop();
    _waveCtrl.stop();
    _pulseCtrl.reset();
    _waveCtrl.reset();
    ref.read(kavachProvider.notifier).resetAfterSosStop();
  }

  // ════════════════════════════════════════════════════════════════
  // DISPOSE
  // ════════════════════════════════════════════════════════════════

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _orbCtrl.dispose();
    _pulseCtrl.dispose();
    _waveCtrl.dispose();
    _entryCtrl.dispose();
    _idleCtrl.dispose();
    _kavach.stopFlutterSTTOnly();
    _siren.dispose();
    _rec.dispose();
    super.dispose();
  }

  // ════════════════════════════════════════════════════════════════
  // APP LIFECYCLE — sync state with native on resume
  //
  // FIX: while Flutter was backgrounded, KavachService may have
  // triggered a native SOS (recording started, siren+SMS already
  // fired natively). Without this, the UI shows "not protected" and
  // a second SOS sequence can fire from the Flutter side — duplicate
  // SMS, second siren etc.
  //
  // On resume: query native truth, sync into Riverpod, do NOT
  // re-trigger siren/SMS — just reflect what already happened.
  // ════════════════════════════════════════════════════════════════

  @override
  void didChangeAppLifecycleState(AppLifecycleState appState) {
    super.didChangeAppLifecycleState(appState);
    if (appState == AppLifecycleState.resumed) {
      _syncWithNative();
    }
  }

  Future<void> _syncWithNative() async {
    final status = await _kavach.syncStateFromNative();
    if (status == null || !mounted) return;

    final notifier = ref.read(kavachProvider.notifier);
    notifier.syncFromNative(
      isProtected: status['isProtected'] as bool,
      isRecording: status['isRecording'] as bool,
    );

    // If native already started recording (native SOS path),
    // reflect "active" visuals without re-running the SOS sequence.
    if (status['isRecording'] == true &&
        !ref.read(kavachProvider).isSosActive) {
      debugPrint('[HomeScreen] Native already recording — syncing UI only');
    }
  }

  // ════════════════════════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    // ── READ STATE FROM RIVERPOD (single source of truth) ───────────
    final state = ref.watch(kavachProvider);
    final isProtected = state.isProtectionActive;
    final isSosActive = state.isSosActive;
    final isRecording = state.isRecording;
    final isCountdown = state.isCountdownActive;
    final statusH = state.statusHindi;
    final statusE = state.statusEnglish;

    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ));

    final mq = MediaQuery.of(context);
    final size = mq.size;

    return Scaffold(
      backgroundColor: _cream,
      body: Stack(
        children: [
          // ── Main screen ─────────────────────────────────────────
          AnimatedBuilder(
            animation: _entryAnim,
            builder: (_, child) => Opacity(
              opacity: _entryAnim.value,
              child: Transform.translate(
                offset: Offset(0, 28 * (1 - _entryAnim.value)),
                child: child,
              ),
            ),
            child: Stack(
              children: [
                // Gradient background
                Positioned.fill(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 600),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: isSosActive
                            ? [const Color(0xFFFFF0F0), _cream]
                            : isProtected
                                ? [const Color(0xFFF0FFF0), _cream]
                                : [const Color(0xFFFFF5EC), _cream],
                        stops: const [0.0, 0.45],
                      ),
                    ),
                  ),
                ),

                // Top curved header
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: _TopCurve(
                    color: isSosActive
                        ? _crimson
                        : isProtected
                            ? _forest
                            : _saffron,
                    height: size.height * 0.28,
                  ),
                ),

                // Content
                SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTopBar(),
                      SizedBox(height: size.height * 0.032),
                      _buildSOSOrb(size, isSosActive, isProtected),
                      SizedBox(height: size.height * 0.03),
                      _buildStatusCard(
                        isSosActive: isSosActive,
                        isProtected: isProtected,
                        isRecording: isRecording,
                        statusH: statusH,
                        statusE: statusE,
                      ),
                      const Spacer(),
                      _buildProtectionRow(isProtected),
                      const SizedBox(height: 12),
                      _buildBottomRow(),
                      SizedBox(height: mq.padding.bottom + 16),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Countdown overlay ────────────────────────────────────
          if (isCountdown)
            CountdownDialog(
              seconds: 3,
              onComplete: _onCountdownComplete,
              onCancel: _onCountdownCancel,
            ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  // TOP BAR
  // ════════════════════════════════════════════════════════════════

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 20, 0),
      child: Row(
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('KAVACH',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 6,
                    height: 1.0,
                  )),
              Text('कवच  —  आपकी सुरक्षा',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w500,
                  )),
            ],
          ),
          const Spacer(),
          // Menu button
          GestureDetector(
            onTap: _showMenuBottomSheet,
            child: Container(
              width: 38,
              height: 38,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35), width: 1),
              ),
              child: const Icon(
                Icons.grid_view_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          // Contacts button
          GestureDetector(
            onTap: () async {
              await Navigator.push(
                  context,
                  _pageRoute(
                      ContactsScreen(contactService: widget.contactService)));
              // Trigger rebuild so contact count updates
              ref.invalidate(contactServiceProvider);
              if (mounted) setState(() {});
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35), width: 1),
              ),
              child: Row(
                children: [
                  const Icon(Icons.people_rounded,
                      color: Colors.white, size: 16),
                  const SizedBox(width: 6),
                  Text('${widget.contactService.contacts.length}/5',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  // MENU BOTTOM SHEET — Quick access to features
  // ════════════════════════════════════════════════════════════════

  void _showMenuBottomSheet() {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            12,
            24,
            32 + MediaQuery.of(ctx).padding.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: _divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Text(
                'MENU',
                style: TextStyle(
                  color: _ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Access all features',
                style: TextStyle(color: _slate, fontSize: 12),
              ),
              const SizedBox(height: 20),

              _menuTile(
                icon: Icons.people_rounded,
                color: _saffron,
                title: 'Emergency Contacts',
                subtitle: '${widget.contactService.contacts.length}/5 contacts',
                onTap: () async {
                  Navigator.pop(ctx);
                  await Navigator.push(
                    context,
                    _pageRoute(
                        ContactsScreen(contactService: widget.contactService)),
                  );
                  if (mounted) setState(() {});
                },
              ),
              _menuTile(
                icon: Icons.history_rounded,
                color: Colors.blue,
                title: 'SOS History',
                subtitle: 'Past emergency events',
                onTap: () {
                  Navigator.pop(ctx);
                  if (widget.historyService != null) {
                    Navigator.push(
                      context,
                      _pageRoute(SOSHistoryScreen(
                          historyService: widget.historyService!)),
                    );
                  }
                },
              ),
              _menuTile(
                icon: Icons.phone_in_talk_rounded,
                color: _mint,
                title: 'Fake Call',
                subtitle: 'Escape difficult situations',
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    _pageRoute(const FakeCallScreen()),
                  );
                },
              ),
              _menuTile(
                icon: Icons.tips_and_updates_rounded,
                color: Colors.purple,
                title: 'Safety Tips',
                subtitle: 'Stay safe, stay informed',
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    _pageRoute(const SafetyTipsScreen()),
                  );
                },
              ),
              _menuTile(
                icon: Icons.settings_rounded,
                color: _slate,
                title: 'Settings',
                subtitle: 'Customize your protection',
                onTap: () {
                  Navigator.pop(ctx);
                  if (widget.settingsService != null) {
                    Navigator.push(
                      context,
                      _pageRoute(SettingsScreen(
                        settingsService: widget.settingsService!,
                        onTestSOS: () {
                          Navigator.pop(context);
                          _triggerSOS();
                        },
                        onOpenHistory: widget.historyService != null
                            ? () {
                                Navigator.push(
                                  context,
                                  _pageRoute(SOSHistoryScreen(
                                      historyService: widget.historyService!)),
                                );
                              }
                            : null,
                        onOpenSafetyTips: () {
                          Navigator.push(
                            context,
                            _pageRoute(const SafetyTipsScreen()),
                          );
                        },
                        onOpenFakeCall: () {
                          Navigator.push(
                            context,
                            _pageRoute(const FakeCallScreen()),
                          );
                        },
                      )),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: _slate,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: color,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  // SOS ORB
  // ════════════════════════════════════════════════════════════════

  Widget _buildSOSOrb(Size size, bool isSosActive, bool isProtected) {
    final double orbD = size.width * 0.54;
    return Center(
      child: GestureDetector(
        onTap: isSosActive ? _cancelSOS : _triggerSOS,
        onLongPress: isSosActive ? null : _triggerSOS,
        child: AnimatedBuilder(
          animation:
              Listenable.merge([_orbAnim, _pulseAnim, _waveAnim, _idleAnim]),
          builder: (_, __) {
            return SizedBox(
              width: orbD + 80,
              height: orbD + 80,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (isSosActive) ...[
                    _buildWaveRing(orbD * (1 + _waveAnim.value * 0.65),
                        (1 - _waveAnim.value) * 0.18, _crimson),
                    _buildWaveRing(orbD * (1 + _waveAnim.value * 0.42),
                        (1 - _waveAnim.value) * 0.25, _saffron),
                  ],
                  if (!isSosActive)
                    Container(
                      width: orbD + 28,
                      height: orbD + 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: (isProtected ? _forest : _saffron)
                              .withValues(alpha: _idleAnim.value * 0.18),
                          width: 1.5,
                        ),
                      ),
                    ),
                  Transform.rotate(
                    angle: _orbAnim.value * 2 * math.pi,
                    child: SizedBox(
                      width: orbD + 14,
                      height: orbD + 14,
                      child: CustomPaint(
                        painter: _DashedHalo(
                          color: isSosActive
                              ? _crimson.withValues(alpha: 0.5)
                              : isProtected
                                  ? _forest.withValues(alpha: 0.3)
                                  : _saffron.withValues(alpha: 0.22),
                          segments: 24,
                        ),
                      ),
                    ),
                  ),
                  Transform.scale(
                    scale: isSosActive
                        ? _pulseAnim.value
                        : _idleAnim.value * 0.98 + 0.02,
                    child: Container(
                      width: orbD,
                      height: orbD,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: isSosActive
                              ? [
                                  const Color(0xFFFF5252),
                                  const Color(0xFFE53935),
                                  const Color(0xFFB71C1C),
                                  const Color(0xFF8B0000),
                                ]
                              : isProtected
                                  ? [
                                      const Color(0xFF66BB6A),
                                      const Color(0xFF43A047),
                                      const Color(0xFF2E7D32),
                                      const Color(0xFF1B5E20),
                                    ]
                                  : [
                                      const Color(0xFFFFAB76),
                                      _saffron,
                                      const Color(0xFFE64A19),
                                      const Color(0xFFBF360C),
                                    ],
                          stops: const [0.0, 0.3, 0.65, 1.0],
                          center: const Alignment(-0.25, -0.35),
                          radius: 0.9,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (isSosActive
                                    ? _crimson
                                    : isProtected
                                        ? _mint
                                        : _saffron)
                                .withValues(alpha: isSosActive ? 0.55 : 0.38),
                            blurRadius: isSosActive ? 48 : 32,
                            spreadRadius: isSosActive ? 10 : 4,
                            offset: const Offset(0, 6),
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: _OrbContent(
                          sosActive: isSosActive, protected: isProtected),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildWaveRing(double d, double opacity, Color color) {
    return Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
            color: color.withValues(alpha: opacity.clamp(0.0, 1.0)), width: 2),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  // STATUS CARD
  // ════════════════════════════════════════════════════════════════

  Widget _buildStatusCard({
    required bool isSosActive,
    required bool isProtected,
    required bool isRecording,
    required String statusH,
    required String statusE,
  }) {
    final Color accent = isSosActive
        ? _crimson
        : isProtected
            ? _forest
            : _saffron;
    final Color bg = isSosActive
        ? const Color(0xFFFFF0F0)
        : isProtected
            ? const Color(0xFFF0FFF1)
            : _card;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.2), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: accent.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 4)),
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _idleAnim,
            builder: (_, __) => Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent,
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(
                        alpha: isSosActive ? 0.7 : _idleAnim.value * 0.5),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(statusH,
                      key: ValueKey(statusH),
                      style: TextStyle(
                          color: accent,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2)),
                ),
                const SizedBox(height: 2),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(statusE,
                      key: ValueKey(statusE),
                      style: const TextStyle(color: _slate, fontSize: 12)),
                ),
              ],
            ),
          ),
          if (isSosActive) const _Badge(label: 'LIVE', color: _crimson),
          if (isRecording && !isSosActive)
            const _Badge(label: 'REC', color: _saffron),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  // PROTECTION ROW
  // ════════════════════════════════════════════════════════════════

  Widget _buildProtectionRow(bool isProtected) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        onTap: _toggleProtection,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          decoration: BoxDecoration(
            color: isProtected ? _forest.withValues(alpha: 0.06) : _card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: isProtected ? _forest.withValues(alpha: 0.3) : _divider,
                width: 1.5),
            boxShadow: [
              BoxShadow(
                color: (isProtected ? _forest : Colors.black)
                    .withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isProtected
                      ? _forest.withValues(alpha: 0.12)
                      : _saffron.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  isProtected
                      ? Icons.hearing_rounded
                      : Icons.hearing_disabled_rounded,
                  color: isProtected ? _mint : _saffron,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isProtected ? 'सुरक्षा सक्रिय है' : 'सुरक्षा शुरू करें',
                      style: TextStyle(
                        color: isProtected ? _forest : _ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      isProtected
                          ? 'Tap to stop protection'
                          : 'Tap to start protection mode',
                      style: const TextStyle(color: _slate, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              _IOSToggle(active: isProtected, activeColor: _mint),
            ],
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  // BOTTOM ROW
  // ════════════════════════════════════════════════════════════════

  Widget _buildBottomRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          const Expanded(
            child: _InfoChip(
              icon: Icons.location_on_rounded,
              label: 'GPS सक्रिय',
              sub: 'Location tracking',
              color: _saffron,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              onTap: () async {
                await Navigator.push(
                    context,
                    _pageRoute(
                        ContactsScreen(contactService: widget.contactService)));
                if (mounted) setState(() {});
              },
              child: _InfoChip(
                icon: Icons.people_rounded,
                label: '${widget.contactService.contacts.length} संपर्क',
                sub: widget.contactService.contacts.isEmpty
                    ? 'Add contacts →'
                    : 'SMS recipients',
                color:
                    widget.contactService.contacts.isEmpty ? _crimson : _forest,
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: _InfoChip(
              icon: Icons.mic_rounded,
              label: '10 मिनट',
              sub: 'Auto-recording',
              color: _slate,
            ),
          ),
        ],
      ),
    );
  }

  PageRoute _pageRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) => SlideTransition(
        position: Tween(begin: const Offset(1.0, 0.0), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: child,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ORB CONTENT
// ═══════════════════════════════════════════════════════════════════

class _OrbContent extends StatelessWidget {
  final bool sosActive;
  final bool protected;
  const _OrbContent({required this.sosActive, required this.protected});

  @override
  Widget build(BuildContext context) {
    if (sosActive) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.15),
            ),
            child:
                const Icon(Icons.stop_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(height: 8),
          const Text('STOP',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 5)),
          const Text('रोकें',
              style: TextStyle(color: Colors.white70, fontSize: 13)),
        ],
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.18),
          ),
          child:
              const Icon(Icons.shield_rounded, color: Colors.white, size: 28),
        ),
        const SizedBox(height: 8),
        const Text('KAVACH',
            style: TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w900,
                letterSpacing: 5)),
        const SizedBox(height: 2),
        Text('कवच',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 14,
              letterSpacing: 3,
              fontWeight: FontWeight.w400,
            )),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text('PRESS IN EMERGENCY',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 8,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              )),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// SMALL WIDGETS
// ═══════════════════════════════════════════════════════════════════

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 1),
      ),
      child: Text('● $label',
          style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5)),
    );
  }
}

class _IOSToggle extends StatelessWidget {
  final bool active;
  final Color activeColor;
  const _IOSToggle({required this.active, required this.activeColor});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 50,
      height: 28,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: active ? activeColor : const Color(0xFFDDD8D0),
        boxShadow: [
          if (active)
            BoxShadow(
                color: activeColor.withValues(alpha: 0.35),
                blurRadius: 8,
                offset: const Offset(0, 2)),
        ],
      ),
      child: Stack(
        children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            left: active ? 24 : 2,
            top: 2,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 4,
                      offset: const Offset(0, 1)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final Color color;
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.sub,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDE8E0), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(label,
              style: TextStyle(
                color: color == const Color(0xFF6B6880)
                    ? const Color(0xFF1C1B20)
                    : color,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              )),
          const SizedBox(height: 1),
          Text(sub,
              style: const TextStyle(color: Color(0xFF6B6880), fontSize: 9.5)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// PAINTERS
// ═══════════════════════════════════════════════════════════════════

class _TopCurve extends StatelessWidget {
  final Color color;
  final double height;
  const _TopCurve({required this.color, required this.height});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      height: height,
      child: CustomPaint(
        painter: _TopCurvePainter(color: color),
        size: Size(double.infinity, height),
      ),
    );
  }
}

class _TopCurvePainter extends CustomPainter {
  final Color color;
  _TopCurvePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          color.withValues(alpha: 0.95),
          color.withValues(alpha: 0.75),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.72)
      ..cubicTo(size.width * 0.75, size.height * 1.05, size.width * 0.25,
          size.height * 1.05, 0, size.height * 0.72)
      ..close();
    canvas.drawPath(path, paint);

    final shimmer = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.18),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width * 0.6, size.height * 0.4));
    canvas.drawPath(path, shimmer);
  }

  @override
  bool shouldRepaint(_TopCurvePainter old) => old.color != color;
}

class _DashedHalo extends CustomPainter {
  final Color color;
  final int segments;
  const _DashedHalo({required this.color, required this.segments});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 1.5;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final arcLen = (2 * math.pi) / segments;
    for (int i = 0; i < segments; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        i * arcLen,
        arcLen * 0.55,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedHalo old) => old.color != color;
}
