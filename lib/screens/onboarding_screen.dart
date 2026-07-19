import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/kavach_theme.dart';

/// Premium onboarding screen for first-time users
///
/// Features:
/// - 4 beautiful slides with animations
/// - Smooth page transitions
/// - Interactive elements
/// - Skip functionality
/// - Progress indicator

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onComplete;

  const OnboardingScreen({super.key, required this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_OnboardingItem> _items = [
    _OnboardingItem(
      icon: Icons.shield_rounded,
      iconColor: KavachTheme.saffron,
      backgroundColor: KavachTheme.saffron,
      title: 'Welcome to Kavach',
      subtitle: 'कवच में आपका स्वागत है',
      description:
          'Your personal AI-powered safety guardian that protects you 24/7',
      features: [
        _Feature(icon: Icons.mic_rounded, text: 'AI Voice Detection'),
        _Feature(icon: Icons.location_on_rounded, text: 'Live GPS Tracking'),
        _Feature(icon: Icons.sms_rounded, text: 'Instant SMS Alerts'),
      ],
    ),
    _OnboardingItem(
      icon: Icons.record_voice_over_rounded,
      iconColor: KavachTheme.mint,
      backgroundColor: KavachTheme.forest,
      title: 'Voice Detection',
      subtitle: 'AI सुनकर आपकी रक्षा करता है',
      description:
          'Say "bachao", "help", "madad" or any distress word - Kavach listens and responds',
      features: [
        _Feature(icon: Icons.hearing_rounded, text: 'Continuous Listening'),
        _Feature(icon: Icons.psychology_rounded, text: 'AI Verification'),
        _Feature(icon: Icons.language_rounded, text: 'Hindi & English'),
      ],
    ),
    _OnboardingItem(
      icon: Icons.warning_amber_rounded,
      iconColor: Colors.orange,
      backgroundColor: KavachTheme.crimson,
      title: 'Emergency Response',
      subtitle: 'तुरंत मदद के लिए तैयार',
      description:
          'When triggered, Kavach sends SMS with your location, plays siren, and records evidence',
      features: [
        _Feature(icon: Icons.sms_rounded, text: 'Alert 5 Contacts'),
        _Feature(icon: Icons.volume_up_rounded, text: 'Loud Siren'),
        _Feature(icon: Icons.mic_rounded, text: '10-min Recording'),
      ],
    ),
    _OnboardingItem(
      icon: Icons.rocket_launch_rounded,
      iconColor: Colors.white,
      backgroundColor: KavachTheme.saffronDark,
      title: 'Ready to Start?',
      subtitle: 'शुरू करने के लिए तैयार?',
      description:
          'Add your emergency contacts and enable protection to stay safe',
      features: [
        _Feature(icon: Icons.person_add_rounded, text: 'Add 5 Contacts'),
        _Feature(icon: Icons.check_circle_rounded, text: 'Grant Permissions'),
        _Feature(icon: Icons.play_arrow_rounded, text: 'Activate Protection'),
      ],
      isLast: true,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    HapticFeedback.lightImpact();
    if (_currentPage < _items.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    } else {
      HapticFeedback.mediumImpact();
      widget.onComplete();
    }
  }

  void _skip() {
    HapticFeedback.lightImpact();
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    final currentItem = _items[_currentPage];
    
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              currentItem.backgroundColor,
              currentItem.backgroundColor.withValues(alpha: 0.7),
              KavachTheme.cream,
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top bar with skip button
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.shield_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'KAVACH',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 3,
                          ),
                        ),
                      ],
                    ),
                    if (!currentItem.isLast)
                      TextButton(
                        onPressed: _skip,
                        child: const Text(
                          'Skip',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Content
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _items.length,
                  onPageChanged: (index) {
                    HapticFeedback.selectionClick();
                    setState(() => _currentPage = index);
                  },
                  itemBuilder: (context, index) => _buildPage(_items[index]),
                ),
              ),

              // Bottom navigation
              _buildBottomNav(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPage(_OnboardingItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icon
          TweenAnimationBuilder<double>(
            key: ValueKey(item.title),
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 800),
            curve: Curves.elasticOut,
            builder: (context, value, child) => Transform.scale(
              scale: value,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.4),
                      blurRadius: 40,
                      spreadRadius: 10,
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Icon(
                  item.icon,
                  size: 72,
                  color: item.iconColor,
                ),
              ),
            ),
          ),

          const SizedBox(height: 40),

          // Title
          TweenAnimationBuilder<double>(
            key: ValueKey('${item.title}_text'),
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 600),
            builder: (context, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 20 * (1 - value)),
                child: Column(
                  children: [
                    Text(
                      item.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                        shadows: [
                          Shadow(
                            color: Colors.black26,
                            offset: Offset(0, 2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.subtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      item.description,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 15,
                        height: 1.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 40),

          // Feature list
          ...item.features.asMap().entries.map((entry) {
            final index = entry.key;
            final feature = entry.value;
            
            return TweenAnimationBuilder<double>(
              key: ValueKey('${item.title}_feature_$index'),
              tween: Tween(begin: 0.0, end: 1.0),
              duration: Duration(milliseconds: 500 + (index * 100)),
              builder: (context, value, child) => Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(30 * (1 - value), 0),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            feature.icon,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Text(
                          feature.text,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Column(
        children: [
          // Page indicator
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_items.length, (index) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: index == _currentPage ? 32 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: index == _currentPage
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
          
          const SizedBox(height: 24),

          // Action button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _nextPage,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: _items[_currentPage].backgroundColor,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 8,
                shadowColor: Colors.black.withValues(alpha: 0.3),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _currentPage < _items.length - 1
                        ? 'Continue'
                        : 'Get Started',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _currentPage < _items.length - 1
                        ? Icons.arrow_forward_rounded
                        : Icons.check_rounded,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingItem {
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final String title;
  final String subtitle;
  final String description;
  final List<_Feature> features;
  final bool isLast;

  _OnboardingItem({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.features,
    this.isLast = false,
  });
}

class _Feature {
  final IconData icon;
  final String text;

  _Feature({required this.icon, required this.text});
}
