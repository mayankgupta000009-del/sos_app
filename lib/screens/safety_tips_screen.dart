import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/kavach_theme.dart';

/// Premium Safety Tips Screen with educational content
///
/// Features:
/// - Categorized safety tips
/// - Interactive cards
/// - Beautiful illustrations
/// - Expandable sections
/// - Emergency helpline numbers

class SafetyTipsScreen extends StatefulWidget {
  const SafetyTipsScreen({super.key});

  @override
  State<SafetyTipsScreen> createState() => _SafetyTipsScreenState();
}

class _SafetyTipsScreenState extends State<SafetyTipsScreen> {
  int? _expandedIndex;

  final List<_TipCategory> _categories = [
    _TipCategory(
      title: 'When Walking Alone',
      subtitle: 'Stay safe on the streets',
      icon: Icons.directions_walk_rounded,
      color: KavachTheme.saffron,
      tips: [
        _Tip('Stay in well-lit areas',
            'Walk on streets with good lighting. Avoid dark alleys and isolated shortcuts.'),
        _Tip('Trust your instincts',
            'If something feels wrong, cross the street or enter a shop. Your gut is often right.'),
        _Tip('Keep phone accessible',
            'Have Kavach ready. Say "help" or "bachao" three times to trigger instant SOS.'),
        _Tip('Share your location',
            'Send your live location to a trusted person when walking alone at night.'),
        _Tip('Avoid distractions',
            'Keep earphone volume low and stay aware of your surroundings.'),
      ],
    ),
    _TipCategory(
      title: 'In Public Transport',
      subtitle: 'Buses, trains, autos, cabs',
      icon: Icons.directions_bus_rounded,
      color: KavachTheme.forest,
      tips: [
        _Tip('Verify cab details',
            'Match driver photo, name, and vehicle number before boarding.'),
        _Tip('Share ride details',
            'Send trip details to family. Enable "Share ride" in cab apps.'),
        _Tip('Sit near driver in buses',
            'In sparse buses, sit near the driver or exit for quick escape.'),
        _Tip('Note the route',
            'Watch the route being taken. Alert if it deviates unexpectedly.'),
        _Tip('Keep window seat aware',
            'In autos/rickshaws, keep an eye on surroundings.'),
      ],
    ),
    _TipCategory(
      title: 'At Home Alone',
      subtitle: 'Personal home safety',
      icon: Icons.home_rounded,
      color: Colors.blue,
      tips: [
        _Tip('Lock all doors',
            'Even during day, keep main door locked. Use chain lock at night.'),
        _Tip('Verify visitors',
            'Never open door without confirming identity. Use peephole/camera.'),
        _Tip('Don\'t announce being alone',
            'Avoid posting on social media when alone at home for extended periods.'),
        _Tip('Emergency contacts ready',
            'Keep neighbor, family, police numbers on speed dial.'),
        _Tip('Keep phone charged',
            'Always maintain 50%+ battery. Have a power bank ready.'),
      ],
    ),
    _TipCategory(
      title: 'Digital Safety',
      subtitle: 'Online and social media',
      icon: Icons.shield_rounded,
      color: Colors.purple,
      tips: [
        _Tip('Don\'t share location publicly',
            'Turn off location tagging on social media posts.'),
        _Tip('Beware of oversharing',
            'Don\'t post daily routines, home details, or travel plans publicly.'),
        _Tip('Verify online strangers',
            'Never meet online contacts alone. Meet in public places first.'),
        _Tip('Strong passwords',
            'Use unique passwords with symbols. Enable 2FA where possible.'),
        _Tip('Report cyberstalking',
            'Save evidence and report to cybercrime.gov.in immediately.'),
      ],
    ),
    _TipCategory(
      title: 'In Emergencies',
      subtitle: 'Quick response guide',
      icon: Icons.warning_rounded,
      color: KavachTheme.crimson,
      tips: [
        _Tip('Trigger Kavach SOS',
            'Long-press SOS button or say distress keywords repeatedly.'),
        _Tip('Attract attention',
            'Scream, shout, create noise. Draw attention to yourself.'),
        _Tip('Run to public places',
            'Head to shops, restaurants, or crowded areas immediately.'),
        _Tip('Call 112',
            'India\'s single emergency number for police, fire, ambulance.'),
        _Tip('Don\'t fight back if outnumbered',
            'Your life > possessions. Give up items if physically threatened.'),
      ],
    ),
  ];

  final List<_Helpline> _helplines = [
    _Helpline(
        'Emergency', '112', Icons.local_hospital_rounded, KavachTheme.crimson),
    _Helpline('Police', '100', Icons.local_police_rounded, Colors.blue),
    _Helpline('Women Helpline', '1091', Icons.woman_rounded, Colors.pink),
    _Helpline('Ambulance', '108', Icons.medical_services_rounded, Colors.red),
    _Helpline(
        'Fire', '101', Icons.local_fire_department_rounded, Colors.orange),
    _Helpline('Cyber Crime', '1930', Icons.computer_rounded, Colors.purple),
    _Helpline('Child Helpline', '1098', Icons.child_care_rounded, Colors.green),
    _Helpline('Domestic Violence', '181', Icons.family_restroom_rounded,
        KavachTheme.saffron),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KavachTheme.cream,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildHeroBanner(),
                const SizedBox(height: 24),
                _buildSectionTitle('Emergency Helplines', Icons.phone_rounded),
                const SizedBox(height: 12),
                _buildHelplineGrid(),
                const SizedBox(height: 32),
                _buildSectionTitle(
                    'Safety Tips', Icons.tips_and_updates_rounded),
                const SizedBox(height: 12),
                ..._categories.asMap().entries.map((entry) {
                  return _buildCategoryCard(entry.key, entry.value);
                }),
                const SizedBox(height: 24),
                _buildFooterCard(),
                const SizedBox(height: 40),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      pinned: true,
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
            'Safety Tips',
            style: TextStyle(
              color: KavachTheme.ink,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            'Stay safe, stay informed',
            style: TextStyle(color: KavachTheme.slate, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            KavachTheme.saffron,
            KavachTheme.saffronDark,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: KavachTheme.saffron.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.shield_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Safety Matters',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Learn how to stay safe in different situations',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: KavachTheme.saffron.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: KavachTheme.saffron, size: 20),
        ),
        const SizedBox(width: 12),
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            color: KavachTheme.ink,
            fontSize: 14,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildHelplineGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _helplines.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.95,
      ),
      itemBuilder: (context, index) => _helplineCard(_helplines[index]),
    );
  }

  Widget _helplineCard(_Helpline helpline) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          HapticFeedback.mediumImpact();
          _showCallDialog(helpline);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: helpline.color.withValues(alpha: 0.2),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: helpline.color.withValues(alpha: 0.06),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: helpline.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(helpline.icon, color: helpline.color, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      helpline.name,
                      style: const TextStyle(
                        color: KavachTheme.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      helpline.number,
                      style: TextStyle(
                        color: helpline.color,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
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

  void _showCallDialog(_Helpline helpline) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: helpline.color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(helpline.icon, color: helpline.color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                helpline.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text(
              helpline.number,
              style: TextStyle(
                color: helpline.color,
                fontSize: 42,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'This is an emergency helpline. Only call in real emergencies.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: KavachTheme.slate,
                fontSize: 13,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.phone_rounded, size: 18),
            label: const Text('Call'),
            style: ElevatedButton.styleFrom(
              backgroundColor: helpline.color,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final telUri = Uri(scheme: 'tel', path: helpline.number);
              try {
                final launched = await launchUrl(telUri);
                if (!launched && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content:
                          Text('Could not open dialer for ${helpline.number}'),
                      backgroundColor: helpline.color,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content:
                          Text('Could not open dialer for ${helpline.number}'),
                      backgroundColor: helpline.color,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(int index, _TipCategory category) {
    final isExpanded = _expandedIndex == index;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isExpanded
              ? category.color.withValues(alpha: 0.3)
              : KavachTheme.divider,
          width: 1.5,
        ),
        boxShadow: KavachTheme.shadowSmall,
      ),
      child: Column(
        children: [
          // Header
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                HapticFeedback.lightImpact();
                setState(() {
                  _expandedIndex = isExpanded ? null : index;
                });
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: category.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        category.icon,
                        color: category.color,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category.title,
                            style: const TextStyle(
                              color: KavachTheme.ink,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            category.subtitle,
                            style: const TextStyle(
                              color: KavachTheme.slate,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 300),
                      child: Icon(
                        Icons.expand_more_rounded,
                        color: category.color,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Expanded tips
          AnimatedCrossFade(
            firstChild: const SizedBox(),
            secondChild: Container(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                children: category.tips.asMap().entries.map((entry) {
                  return _tipItem(entry.key + 1, entry.value, category.color);
                }).toList(),
              ),
            ),
            crossFadeState: isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 300),
          ),
        ],
      ),
    );
  }

  Widget _tipItem(int number, _Tip tip, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$number',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tip.title,
                  style: const TextStyle(
                    color: KavachTheme.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tip.description,
                  style: const TextStyle(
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
    );
  }

  Widget _buildFooterCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: KavachTheme.mint.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: KavachTheme.mint.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.favorite_rounded,
              color: KavachTheme.mint,
              size: 32,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Stay Safe with Kavach',
            style: TextStyle(
              color: KavachTheme.ink,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Enable protection mode and add emergency contacts to be ready for any situation.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: KavachTheme.slate,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _TipCategory {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final List<_Tip> tips;

  _TipCategory({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.tips,
  });
}

class _Tip {
  final String title;
  final String description;

  _Tip(this.title, this.description);
}

class _Helpline {
  final String name;
  final String number;
  final IconData icon;
  final Color color;

  _Helpline(this.name, this.number, this.icon, this.color);
}
