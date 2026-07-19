import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/kavach_theme.dart';

/// Fake Call Screen - Simulates an incoming call
///
/// PURPOSE: Helps user escape awkward or dangerous situations
/// by pretending to receive an important call.
///
/// FEATURES:
/// - Realistic incoming call UI
/// - Configurable delay (5, 15, 30, 60 seconds)
/// - Vibration and ring sound simulation
/// - Answer/Decline buttons
/// - Fake conversation timer

class FakeCallScreen extends StatefulWidget {
  const FakeCallScreen({super.key});

  @override
  State<FakeCallScreen> createState() => _FakeCallScreenState();
}

class _FakeCallScreenState extends State<FakeCallScreen>
    with TickerProviderStateMixin {
  bool _showConfig = true;
  bool _isRinging = false;
  bool _isCallActive = false;
  int _selectedDelay = 5;
  String _callerName = 'Mom';
  String _callerNumber = '+91 98765 43210';
  Timer? _delayTimer;
  Timer? _callTimer;
  int _callSeconds = 0;

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  final List<Map<String, dynamic>> _presetCallers = [
    {'name': 'Mom', 'number': '+91 98765 43210', 'icon': Icons.family_restroom},
    {'name': 'Dad', 'number': '+91 98765 43211', 'icon': Icons.man},
    {'name': 'Boss', 'number': '+91 98765 43212', 'icon': Icons.work},
    {'name': 'Best Friend', 'number': '+91 98765 43213', 'icon': Icons.people},
    {'name': 'Emergency', 'number': '112', 'icon': Icons.local_hospital},
    {'name': 'Police', 'number': '100', 'icon': Icons.local_police},
  ];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _callTimer?.cancel();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _startFakeCall() {
    setState(() => _showConfig = false);
    HapticFeedback.mediumImpact();

    _delayTimer = Timer(Duration(seconds: _selectedDelay), () {
      if (mounted) {
        setState(() => _isRinging = true);
        _pulseCtrl.repeat(reverse: true);
        _startVibration();
      }
    });
  }

  void _startVibration() async {
    for (int i = 0; i < 10; i++) {
      if (!_isRinging || !mounted) break;
      HapticFeedback.heavyImpact();
      await Future.delayed(const Duration(milliseconds: 500));
      HapticFeedback.mediumImpact();
      await Future.delayed(const Duration(seconds: 1));
    }
  }

  void _answerCall() {
    HapticFeedback.mediumImpact();
    _pulseCtrl.stop();
    setState(() {
      _isRinging = false;
      _isCallActive = true;
    });
    
    _callTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _callSeconds++);
      }
    });
  }

  void _endCall() {
    HapticFeedback.lightImpact();
    _pulseCtrl.stop();
    _delayTimer?.cancel();
    _callTimer?.cancel();
    if (mounted) {
      Navigator.pop(context);
    }
  }

  String _formatCallDuration() {
    final minutes = _callSeconds ~/ 60;
    final seconds = _callSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (_showConfig) {
      return _buildConfigScreen();
    } else if (_isRinging) {
      return _buildIncomingCallScreen();
    } else if (_isCallActive) {
      return _buildActiveCallScreen();
    } else {
      return _buildWaitingScreen();
    }
  }

  Widget _buildConfigScreen() {
    return Scaffold(
      backgroundColor: KavachTheme.cream,
      appBar: AppBar(
        backgroundColor: KavachTheme.cream,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: KavachTheme.divider, width: 1.5),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: KavachTheme.ink,
              size: 16,
            ),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Fake Call',
              style: TextStyle(
                color: KavachTheme.ink,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              'Escape situations safely',
              style: TextStyle(
                color: KavachTheme.slate,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Info banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  KavachTheme.saffron.withValues(alpha: 0.1),
                  KavachTheme.coral.withValues(alpha: 0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: KavachTheme.saffron.withValues(alpha: 0.3),
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: KavachTheme.saffron.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.lightbulb_rounded,
                    color: KavachTheme.saffron,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'How it works',
                        style: TextStyle(
                          color: KavachTheme.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Configure caller & timer, then keep phone visible. Fake call arrives after selected time.',
                        style: TextStyle(
                          color: KavachTheme.slate,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Select caller
          const Text(
            'CHOOSE CALLER',
            style: TextStyle(
              color: KavachTheme.ink,
              fontSize: 13,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _presetCallers.map((caller) {
              final isSelected = _callerName == caller['name'];
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _callerName = caller['name'];
                    _callerNumber = caller['number'];
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? KavachTheme.saffron
                        : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? KavachTheme.saffron
                          : KavachTheme.divider,
                      width: 1.5,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: KavachTheme.saffron.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        caller['icon'],
                        color: isSelected ? Colors.white : KavachTheme.saffron,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        caller['name'],
                        style: TextStyle(
                          color: isSelected ? Colors.white : KavachTheme.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          
          const SizedBox(height: 24),
          
          // Select delay
          const Text(
            'CALL DELAY',
            style: TextStyle(
              color: KavachTheme.ink,
              fontSize: 13,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [5, 15, 30, 60].map((seconds) {
              final isSelected = _selectedDelay == seconds;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedDelay = seconds);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? KavachTheme.mint
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? KavachTheme.mint
                              : KavachTheme.divider,
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '$seconds',
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : KavachTheme.ink,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            'sec',
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white.withValues(alpha: 0.8)
                                  : KavachTheme.slate,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          
          const SizedBox(height: 40),
          
          // Start button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _startFakeCall,
              style: ElevatedButton.styleFrom(
                backgroundColor: KavachTheme.mint,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 8,
                shadowColor: KavachTheme.mint.withValues(alpha: 0.4),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.play_arrow_rounded, size: 24),
                  SizedBox(width: 8),
                  Text(
                    'Start Fake Call',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWaitingScreen() {
    return Scaffold(
      backgroundColor: KavachTheme.cream,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: KavachTheme.mint.withValues(alpha: 0.15),
              ),
              child: const Icon(
                Icons.hourglass_top_rounded,
                color: KavachTheme.mint,
                size: 60,
              ),
            ),
            const SizedBox(height: 30),
            const Text(
              'Fake call incoming in...',
              style: TextStyle(
                color: KavachTheme.ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${_selectedDelay} seconds',
              style: const TextStyle(
                color: KavachTheme.mint,
                fontSize: 48,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 40),
            OutlinedButton(
              onPressed: _endCall,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: KavachTheme.slate,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIncomingCallScreen() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1A1A2E),
              Color(0xFF0F0F1E),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 60),
              
              // Incoming label
              Text(
                'Incoming call...',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              
              const SizedBox(height: 40),
              
              // Caller avatar with pulsing effect
              AnimatedBuilder(
                animation: _pulseAnim,
                builder: (context, child) => Transform.scale(
                  scale: _pulseAnim.value,
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF4A9EFF),
                          Color(0xFF2E7BE0),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF4A9EFF).withValues(alpha: 0.5),
                          blurRadius: 40,
                          spreadRadius: 10,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        _callerName[0].toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 56,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 32),
              
              // Caller name
              Text(
                _callerName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _callerNumber,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              
              const Spacer(),
              
              // Action buttons
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 60,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _callActionButton(
                      icon: Icons.call_end_rounded,
                      color: Colors.red,
                      onTap: _endCall,
                      label: 'Decline',
                    ),
                    _callActionButton(
                      icon: Icons.call_rounded,
                      color: Colors.green,
                      onTap: _answerCall,
                      label: 'Accept',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveCallScreen() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1A2E1A),
              Color(0xFF0F1E0F),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 60),
              
              // Call duration
              Text(
                _formatCallDuration(),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1,
                ),
              ),
              
              const SizedBox(height: 40),
              
              // Caller avatar
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4A9EFF), Color(0xFF2E7BE0)],
                  ),
                ),
                child: Center(
                  child: Text(
                    _callerName[0].toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 56,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              Text(
                _callerName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
              
              const Spacer(),
              
              // Control buttons
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _controlButton(Icons.mic_off_rounded, 'Mute'),
                    _controlButton(Icons.dialpad_rounded, 'Keypad'),
                    _controlButton(Icons.volume_up_rounded, 'Speaker'),
                  ],
                ),
              ),
              
              const SizedBox(height: 40),
              
              // End call button
              GestureDetector(
                onTap: _endCall,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.red,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.withValues(alpha: 0.5),
                        blurRadius: 20,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.call_end_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 60),
            ],
          ),
        ),
      ),
    );
  }

  Widget _callActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    required String label,
  }) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.5),
                  blurRadius: 20,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 36),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _controlButton(IconData icon, String label) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.15),
          ),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
