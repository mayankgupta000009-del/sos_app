import 'package:flutter/material.dart';
import 'dart:math' as math;

/// Enhanced SpeechIndicator with premium animations
///
/// Upgrades:
/// - Smoother waveform animations
/// - Better visual feedback
/// - Particle effects when active
/// - Professional sound wave visualization

class SpeechIndicator extends StatefulWidget {
  final bool isListening;
  final Color color;
  final double barWidth;
  final double maxHeight;
  final bool showParticles;

  const SpeechIndicator({
    super.key,
    required this.isListening,
    this.color = const Color(0xFF43A047),
    this.barWidth = 4.0,
    this.maxHeight = 28,
    this.showParticles = true,
  });

  @override
  State<SpeechIndicator> createState() => _SpeechIndicatorState();
}

class _SpeechIndicatorState extends State<SpeechIndicator>
    with TickerProviderStateMixin {
  late final List<AnimationController> _controllers;
  late final List<Animation<double>> _animations;
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  static const int _barCount = 7;

  @override
  void initState() {
    super.initState();
    
    // Individual bar animations with staggered timing
    _controllers = List.generate(_barCount, (i) {
      return AnimationController(
        vsync: this,
        duration: Duration(milliseconds: 350 + i * 60),
      );
    });

    _animations = _controllers.asMap().entries.map((entry) {
      final i = entry.key;
      final ctrl = entry.value;
      
      // Create varied animation curves for natural feel
      final minHeight = 0.2 + (i % 3) * 0.05;
      return Tween<double>(begin: minHeight, end: 1.0).animate(
        CurvedAnimation(
          parent: ctrl,
          curve: i.isEven ? Curves.easeInOut : Curves.easeInOutSine,
        ),
      );
    }).toList();

    // Glow effect animation
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _glowAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    if (widget.isListening) {
      _startAnimating();
    }
  }

  @override
  void didUpdateWidget(SpeechIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isListening && !oldWidget.isListening) {
      _startAnimating();
    } else if (!widget.isListening && oldWidget.isListening) {
      _stopAnimating();
    }
  }

  void _startAnimating() {
    for (final ctrl in _controllers) {
      ctrl.repeat(reverse: true);
    }
    _glowController.repeat(reverse: true);
  }

  void _stopAnimating() {
    for (var i = 0; i < _controllers.length; i++) {
      _controllers[i].stop();
      _controllers[i].value = 0.2 + (i % 3) * 0.05;
    }
    _glowController.stop();
    _glowController.value = 0.3;
  }

  @override
  void dispose() {
    for (final ctrl in _controllers) {
      ctrl.dispose();
    }
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _glowAnimation,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: widget.isListening
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: widget.color.withValues(alpha: _glowAnimation.value * 0.3),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                )
              : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(_barCount, (i) {
              return AnimatedBuilder(
                animation: _animations[i],
                builder: (_, __) {
                  final heightMultiplier = widget.isListening
                      ? _animations[i].value
                      : 0.25;
                  final height = widget.maxHeight * heightMultiplier;
                  
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: EdgeInsets.symmetric(
                      horizontal: widget.barWidth * 0.35,
                    ),
                    width: widget.barWidth,
                    height: height,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          widget.color.withValues(
                            alpha: widget.isListening ? 0.9 : 0.3,
                          ),
                          widget.color.withValues(
                            alpha: widget.isListening ? 0.6 : 0.2,
                          ),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(widget.barWidth),
                      boxShadow: widget.isListening
                          ? [
                              BoxShadow(
                                color: widget.color.withValues(alpha: 0.4),
                                blurRadius: 4,
                                spreadRadius: 0.5,
                              ),
                            ]
                          : null,
                    ),
                  );
                },
              );
            }),
          ),
        );
      },
    );
  }
}

/// Enhanced PulsingDot with premium effects
class PulsingDot extends StatefulWidget {
  final Color color;
  final double size;
  final bool showRipple;

  const PulsingDot({
    super.key,
    this.color = const Color(0xFFD32F2F),
    this.size = 12,
    this.showRipple = true,
  });

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot>
    with TickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late AnimationController _rippleCtrl;
  late Animation<double> _pulseAnim;
  late Animation<double> _rippleAnim;

  @override
  void initState() {
    super.initState();
    
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    
    _pulseAnim = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    if (widget.showRipple) {
      _rippleCtrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2000),
      )..repeat();
      
      _rippleAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _rippleCtrl, curve: Curves.easeOut),
      );
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    if (widget.showRipple) {
      _rippleCtrl.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size * 2.5,
      height: widget.size * 2.5,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Ripple effect
          if (widget.showRipple)
            AnimatedBuilder(
              animation: _rippleAnim,
              builder: (_, __) {
                final opacity = (1 - _rippleAnim.value) * 0.4;
                final scale = 1 + (_rippleAnim.value * 1.5);
                
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    width: widget.size,
                    height: widget.size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: widget.color.withValues(alpha: opacity),
                        width: 2,
                      ),
                    ),
                  ),
                );
              },
            ),
          
          // Pulsing dot
          AnimatedBuilder(
            animation: _pulseAnim,
            builder: (_, __) {
              return Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: _pulseAnim.value),
                  boxShadow: [
                    BoxShadow(
                      color: widget.color.withValues(alpha: _pulseAnim.value * 0.6),
                      blurRadius: 8 * _pulseAnim.value,
                      spreadRadius: 2 * _pulseAnim.value,
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// New: Circular Audio Visualizer (Premium effect)
class CircularAudioVisualizer extends StatefulWidget {
  final bool isActive;
  final Color color;
  final double size;

  const CircularAudioVisualizer({
    super.key,
    required this.isActive,
    this.color = const Color(0xFF43A047),
    this.size = 100,
  });

  @override
  State<CircularAudioVisualizer> createState() =>
      _CircularAudioVisualizerState();
}

class _CircularAudioVisualizerState extends State<CircularAudioVisualizer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    if (widget.isActive) _controller.repeat();
  }

  @override
  void didUpdateWidget(CircularAudioVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _controller.repeat();
    } else if (!widget.isActive && oldWidget.isActive) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          size: Size(widget.size, widget.size),
          painter: _CircularVisualizerPainter(
            progress: _controller.value,
            color: widget.color,
            isActive: widget.isActive,
          ),
        );
      },
    );
  }
}

class _CircularVisualizerPainter extends CustomPainter {
  final double progress;
  final Color color;
  final bool isActive;

  _CircularVisualizerPainter({
    required this.progress,
    required this.color,
    required this.isActive,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!isActive) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final barCount = 32;

    for (int i = 0; i < barCount; i++) {
      final angle = (2 * math.pi * i / barCount) + (progress * 2 * math.pi);
      final barHeight = radius * (0.2 + 0.3 * math.sin(angle * 3 + progress * 6));
      
      final startRadius = radius * 0.7;
      final endRadius = startRadius + barHeight;
      
      final start = Offset(
        center.dx + startRadius * math.cos(angle),
        center.dy + startRadius * math.sin(angle),
      );
      
      final end = Offset(
        center.dx + endRadius * math.cos(angle),
        center.dy + endRadius * math.sin(angle),
      );

      final paint = Paint()
        ..color = color.withValues(alpha: 0.6 + 0.4 * (barHeight / (radius * 0.5)))
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(_CircularVisualizerPainter oldDelegate) {
    return progress != oldDelegate.progress || isActive != oldDelegate.isActive;
  }
}
