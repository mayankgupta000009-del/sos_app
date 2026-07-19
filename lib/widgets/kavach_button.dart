import 'package:flutter/material.dart';

/// Enhanced KavachButton with premium animations and effects
/// 
/// Upgrades:
/// - Advanced gradient animations
/// - Micro-interactions on press
/// - Better shadow effects
/// - Smooth state transitions
/// - Premium visual feedback

class KavachButton extends StatefulWidget {
  final bool isActive;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  
  const KavachButton({
    super.key,
    required this.isActive,
    this.onTap,
    this.onLongPress,
  });

  @override
  State<KavachButton> createState() => _KavachButtonState();
}

class _KavachButtonState extends State<KavachButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _breatheController;
  late Animation<double> _breatheAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _breatheController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat(reverse: true);

    _breatheAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(
        parent: _breatheController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _breatheController.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    setState(() => _isPressed = true);
  }

  void _onTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
    widget.onTap?.call();
  }

  void _onTapCancel() {
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onLongPress: widget.onLongPress,
      child: AnimatedBuilder(
        animation: _breatheAnimation,
        builder: (context, child) {
          final scale = _isPressed 
              ? 0.92 
              : (widget.isActive ? 1.0 : _breatheAnimation.value);
          
          return Transform.scale(
            scale: scale,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              width: 195,
              height: 195,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: widget.isActive
                      ? [
                          const Color(0xFFFF1744),
                          const Color(0xFFD32F2F),
                          const Color(0xFFB71C1C),
                        ]
                      : [
                          const Color(0xFFFF6B2B),
                          const Color(0xFFFF5722),
                          const Color(0xFFE64A19),
                        ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  stops: const [0.0, 0.5, 1.0],
                ),
                boxShadow: [
                  BoxShadow(
                    color: (widget.isActive 
                            ? const Color(0xFFFF1744) 
                            : const Color(0xFFFF6B2B))
                        .withValues(alpha: _isPressed ? 0.6 : 0.45),
                    blurRadius: _isPressed ? 30 : 40,
                    spreadRadius: _isPressed ? 5 : 8,
                    offset: Offset(0, _isPressed ? 4 : 6),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: _isPressed ? 0.25 : 0.2),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: _buildContent(),
            ),
          );
        },
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Icon with glow effect
        Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.3),
                blurRadius: 12,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Icon(
            widget.isActive ? Icons.stop_rounded : Icons.shield_rounded,
            color: Colors.white,
            size: 32,
          ),
        ),
        const SizedBox(height: 12),
        
        // English text with better typography
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            widget.isActive ? 'STOP' : 'KAVACH',
            key: ValueKey(widget.isActive),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: 5,
              shadows: [
                Shadow(
                  color: Colors.black26,
                  offset: Offset(0, 2),
                  blurRadius: 4,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        
        // Hindi text with subtle styling
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            widget.isActive ? 'रोकें' : 'कवच',
            key: ValueKey('${widget.isActive}_hindi'),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 15,
              letterSpacing: 2.5,
              fontWeight: FontWeight.w600,
              shadows: const [
                Shadow(
                  color: Colors.black26,
                  offset: Offset(0, 1),
                  blurRadius: 3,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
