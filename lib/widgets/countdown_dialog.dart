import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;

/// Enhanced CountdownDialog with premium animations and effects
///
/// Upgrades:
/// - Advanced circular progress with particles
/// - Ripple effects for urgency
/// - Color transitions based on time remaining
/// - Better haptic feedback patterns
/// - Smooth number transitions
/// - Emergency pulse effects

class CountdownDialog extends StatefulWidget {
  final VoidCallback onComplete;
  final VoidCallback onCancel;
  final int seconds;

  const CountdownDialog({
    super.key,
    required this.onComplete,
    required this.onCancel,
    this.seconds = 3,
  });

  @override
  State<CountdownDialog> createState() => _CountdownDialogState();
}

class _CountdownDialogState extends State<CountdownDialog>
    with TickerProviderStateMixin {
  late AnimationController _progressCtrl;
  late AnimationController _pulseCtrl;
  late AnimationController _shakeCtrl;
  late AnimationController _rippleCtrl;
  late AnimationController _particleCtrl;
  
  late Animation<double> _progressAnim;
  late Animation<double> _pulseAnim;
  late Animation<double> _shakeAnim;
  late Animation<double> _rippleAnim;

  int _currentSecond = 3;
  bool _isUrgent = false;

  @override
  void initState() {
    super.initState();
    _currentSecond = widget.seconds;

    // Main progress animation
    _progressCtrl = AnimationController(
      vsync: this,
      duration: Duration(seconds: widget.seconds),
    );
    _progressAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _progressCtrl, curve: Curves.linear),
    );

    // Pulse animation (intensifies as time runs out)
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    // Shake animation for urgency
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _shakeAnim = Tween<double>(begin: -8.0, end: 8.0).animate(
      CurvedAnimation(parent: _shakeCtrl, curve: Curves.elasticIn),
    );

    // Ripple effect
    _rippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    _rippleAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _rippleCtrl, curve: Curves.easeOut),
    );

    // Particle effect controller
    _particleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();

    // Start countdown
    _progressCtrl.forward();
    _startTicking();

    // Initial haptic
    HapticFeedback.heavyImpact();
  }

  void _startTicking() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;

      setState(() {
        _currentSecond--;
        _isUrgent = _currentSecond <= 1;
      });

      // Escalating haptic feedback
      if (_currentSecond == 2) {
        HapticFeedback.mediumImpact();
      } else if (_currentSecond == 1) {
        HapticFeedback.heavyImpact();
        // Speed up pulse for final second
        _pulseCtrl.duration = const Duration(milliseconds: 400);
      }

      // Shake effect
      _shakeCtrl.forward().then((_) => _shakeCtrl.reverse());

      if (_currentSecond <= 0) {
        HapticFeedback.heavyImpact();
        widget.onComplete();
        return false;
      }
      return true;
    });
  }

  @override
  void dispose() {
    _progressCtrl.dispose();
    _pulseCtrl.dispose();
    _shakeCtrl.dispose();
    _rippleCtrl.dispose();
    _particleCtrl.dispose();
    super.dispose();
  }

  Color _getDynamicColor() {
    if (_currentSecond <= 1) return const Color(0xFFFF1744);
    if (_currentSecond <= 2) return const Color(0xFFFF6B2B);
    return const Color(0xFFFFAB40);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.92),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onCancel();
        },
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.85),
                _getDynamicColor().withValues(alpha: 0.15),
                Colors.black.withValues(alpha: 0.85),
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
          child: Stack(
            children: [
              // Animated particles in background
              AnimatedBuilder(
                animation: _particleCtrl,
                builder: (context, child) {
                  return CustomPaint(
                    size: MediaQuery.of(context).size,
                    painter: _ParticlePainter(
                      progress: _particleCtrl.value,
                      color: _getDynamicColor(),
                      isUrgent: _isUrgent,
                    ),
                  );
                },
              ),

              // Main content
              SizedBox.expand(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Animated countdown circle
                    AnimatedBuilder(
                      animation: Listenable.merge([
                        _progressAnim,
                        _pulseAnim,
                        _shakeAnim,
                        _rippleAnim,
                      ]),
                      builder: (_, __) => Transform.translate(
                        offset: Offset(_shakeAnim.value, 0),
                        child: Transform.scale(
                          scale: _isUrgent ? _pulseAnim.value : 1.0,
                          child: _buildCountdownCircle(),
                        ),
                      ),
                    ),

                    const SizedBox(height: 48),

                    // Warning text with fade animation
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (child, animation) {
                        return FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(
                            scale: animation,
                            child: child,
                          ),
                        );
                      },
                      child: Text(
                        _getWarningText(),
                        key: ValueKey(_currentSecond),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: _isUrgent ? 26 : 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                          shadows: [
                            Shadow(
                              color: _getDynamicColor().withValues(alpha: 0.5),
                              blurRadius: 20,
                            ),
                            const Shadow(
                              color: Colors.black45,
                              offset: Offset(0, 2),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Hindi subtitle
                    Text(
                      'SOS $_currentSecond सेकंड में शुरू होगा',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),

                    const SizedBox(height: 56),

                    // Enhanced cancel button
                    _buildCancelButton(),

                    const SizedBox(height: 16),

                    // Hindi instruction
                    Text(
                      'रद्द करने के लिए कहीं भी टैप करें',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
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

  Widget _buildCountdownCircle() {
    return SizedBox(
      width: 240,
      height: 240,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer ripple rings
          ...List.generate(3, (index) {
            final delay = index * 0.33;
            final adjustedProgress = (_rippleAnim.value + delay) % 1.0;
            final opacity = (1 - adjustedProgress) * 0.3;
            final scale = 1 + (adjustedProgress * 0.4);

            return Transform.scale(
              scale: scale,
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _getDynamicColor().withValues(alpha: opacity),
                    width: 3,
                  ),
                ),
              ),
            );
          }),

          // Background circle
          Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.05),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
                width: 2,
              ),
            ),
          ),

          // Progress ring with gradient
          SizedBox(
            width: 240,
            height: 240,
            child: CustomPaint(
              painter: _GradientCircularProgressPainter(
                progress: _progressAnim.value,
                color: _getDynamicColor(),
                strokeWidth: 8,
              ),
            ),
          ),

          // Inner glow circle
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  _getDynamicColor().withValues(alpha: 0.2),
                  Colors.transparent,
                ],
                stops: const [0.0, 1.0],
              ),
            ),
          ),

          // Countdown number with scale animation
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) {
              return ScaleTransition(
                scale: Tween<double>(begin: 0.5, end: 1.0).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.elasticOut,
                  ),
                ),
                child: FadeTransition(
                  opacity: animation,
                  child: child,
                ),
              );
            },
            child: Text(
              '$_currentSecond',
              key: ValueKey(_currentSecond),
              style: TextStyle(
                color: _getDynamicColor(),
                fontSize: 96,
                fontWeight: FontWeight.w900,
                letterSpacing: -4,
                shadows: [
                  Shadow(
                    color: _getDynamicColor().withValues(alpha: 0.5),
                    blurRadius: 30,
                  ),
                  const Shadow(
                    color: Colors.black38,
                    offset: Offset(0, 4),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCancelButton() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.15),
            Colors.white.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(50),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.4),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.close_rounded,
            color: Colors.white.withValues(alpha: 0.95),
            size: 24,
          ),
          const SizedBox(width: 12),
          Text(
            'TAP ANYWHERE TO CANCEL',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.95),
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.5,
            ),
          ),
        ],
      ),
    );
  }

  String _getWarningText() {
    if (_currentSecond <= 1) return '🚨 TRIGGERING SOS NOW...';
    if (_currentSecond <= 2) return '⚠️ SOS ALERT IMMINENT';
    return '⚠️ SOS COUNTDOWN ACTIVE';
  }
}

// Custom painter for gradient circular progress
class _GradientCircularProgressPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  _GradientCircularProgressPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    
    final rect = Rect.fromCircle(center: center, radius: radius);
    
    // FIX: SweepGradient requires endAngle to be strictly greater than
    // startAngle. At the very first paint frame, `progress` can be
    // exactly 0.0 (before the countdown animation has advanced at
    // all), which makes endAngle == startAngle — a degenerate
    // zero-width sweep that Skia's underlying Gradient.sweep()
    // rejects with an assertion failure, crashing this CustomPaint.
    // Clamping to a tiny minimum keeps the sweep imperceptibly thin
    // instead of zero, which is visually identical but never invalid.
    final safeProgress = progress <= 0.0 ? 0.0001 : progress;

    final gradient = SweepGradient(
      startAngle: -math.pi / 2,
      endAngle: -math.pi / 2 + (2 * math.pi * safeProgress),
      colors: [
        color,
        color.withValues(alpha: 0.6),
        color,
      ],
      stops: const [0.0, 0.5, 1.0],
    );

    final paint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_GradientCircularProgressPainter oldDelegate) {
    return progress != oldDelegate.progress || color != oldDelegate.color;
  }
}

// Custom painter for floating particles
class _ParticlePainter extends CustomPainter {
  final double progress;
  final Color color;
  final bool isUrgent;

  _ParticlePainter({
    required this.progress,
    required this.color,
    required this.isUrgent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!isUrgent) return;

    const particleCount = 20;
    final paint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < particleCount; i++) {
      final angle = (2 * math.pi * i / particleCount) + (progress * 2 * math.pi);
      final distance = size.width * 0.3 * (0.5 + 0.5 * math.sin(progress * 2 * math.pi + i));
      
      final x = size.width / 2 + distance * math.cos(angle);
      final y = size.height / 2 + distance * math.sin(angle);
      
      final opacity = (0.3 + 0.3 * math.sin(progress * 4 * math.pi + i)) * 
                     (isUrgent ? 1.0 : 0.3);
      
      paint.color = color.withValues(alpha: opacity);
      canvas.drawCircle(Offset(x, y), 3, paint);
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter oldDelegate) => true;
}