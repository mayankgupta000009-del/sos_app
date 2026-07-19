import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/kavach_theme.dart';
import '../services/settings_service.dart';

/// Premium Settings Screen with customization options
///
/// Features:
/// - Countdown duration adjustment
/// - Recording time control
/// - Siren settings
/// - Feature toggles
/// - Custom emergency message
/// - Emergency service number
/// - Test mode

class SettingsScreen extends StatefulWidget {
  final SettingsService settingsService;
  final VoidCallback? onTestSOS;
  final VoidCallback? onOpenHistory;
  final VoidCallback? onOpenSafetyTips;
  final VoidCallback? onOpenFakeCall;

  const SettingsScreen({
    super.key,
    required this.settingsService,
    this.onTestSOS,
    this.onOpenHistory,
    this.onOpenSafetyTips,
    this.onOpenFakeCall,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late KavachSettings _settings;
  final TextEditingController _messageCtrl = TextEditingController();
  final TextEditingController _emergencyCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _settings = widget.settingsService.settings;
    _messageCtrl.text = _settings.customMessage;
    _emergencyCtrl.text = _settings.emergencyServiceNumber;
  }

  @override
  void dispose() {
    _messageCtrl.dispose();
    _emergencyCtrl.dispose();
    super.dispose();
  }

  Future<void> _updateSettings(KavachSettings newSettings) async {
    HapticFeedback.selectionClick();
    setState(() => _settings = newSettings);
    await widget.settingsService.saveSettings(newSettings);
  }

  void _showResetDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Reset Settings?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'This will reset all settings to their default values. Emergency contacts will not be affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: KavachTheme.crimson,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () async {
              await widget.settingsService.resetToDefaults();
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              setState(() => _settings = widget.settingsService.settings);
              _messageCtrl.text = _settings.customMessage;
              _emergencyCtrl.text = _settings.emergencyServiceNumber;
              _showSuccessSnack('Settings reset to defaults');
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  void _showSuccessSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Text(msg),
          ],
        ),
        backgroundColor: KavachTheme.mint,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KavachTheme.cream,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const SizedBox(height: 20),
                
                // Quick Actions
                _buildSectionTitle('Quick Actions', Icons.flash_on_rounded),
                _buildQuickActions(),
                
                const SizedBox(height: 24),
                
                // SOS Configuration
                _buildSectionTitle('SOS Configuration', Icons.tune_rounded),
                _buildSliderCard(
                  title: 'Countdown Timer',
                  subtitle: 'Time before SOS triggers',
                  value: _settings.countdownSeconds.toDouble(),
                  min: 1,
                  max: 10,
                  divisions: 9,
                  suffix: 'seconds',
                  icon: Icons.timer_rounded,
                  onChanged: (v) => _updateSettings(
                    _settings.copyWith(countdownSeconds: v.toInt()),
                  ),
                ),
                _buildSliderCard(
                  title: 'Recording Duration',
                  subtitle: 'Length of audio evidence',
                  value: _settings.recordingMinutes.toDouble(),
                  min: 5,
                  max: 30,
                  divisions: 5,
                  suffix: 'minutes',
                  icon: Icons.mic_rounded,
                  onChanged: (v) => _updateSettings(
                    _settings.copyWith(recordingMinutes: v.toInt()),
                  ),
                ),
                _buildSliderCard(
                  title: 'Siren Play Count',
                  subtitle: 'Number of siren repetitions',
                  value: _settings.sirenPlayCount.toDouble(),
                  min: 1,
                  max: 10,
                  divisions: 9,
                  suffix: 'times',
                  icon: Icons.volume_up_rounded,
                  onChanged: (v) => _updateSettings(
                    _settings.copyWith(sirenPlayCount: v.toInt()),
                  ),
                ),
                _buildSliderCard(
                  title: 'Keyword Threshold',
                  subtitle: 'Keyword repeats to trigger instant SOS',
                  value: _settings.repeatThreshold.toDouble(),
                  min: 2,
                  max: 5,
                  divisions: 3,
                  suffix: 'times',
                  icon: Icons.repeat_rounded,
                  onChanged: (v) => _updateSettings(
                    _settings.copyWith(repeatThreshold: v.toInt()),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Feature Toggles
                _buildSectionTitle('Features', Icons.toggle_on_rounded),
                _buildToggleCard(
                  title: 'AI Verification',
                  subtitle: 'Use AI to verify distress',
                  icon: Icons.psychology_rounded,
                  color: KavachTheme.forest,
                  value: _settings.aiVerificationEnabled,
                  onChanged: (v) => _updateSettings(
                    _settings.copyWith(aiVerificationEnabled: v),
                  ),
                ),
                _buildToggleCard(
                  title: 'Siren Alert',
                  subtitle: 'Play alarm during SOS',
                  icon: Icons.volume_up_rounded,
                  color: KavachTheme.saffron,
                  value: _settings.sirenEnabled,
                  onChanged: (v) => _updateSettings(
                    _settings.copyWith(sirenEnabled: v),
                  ),
                ),
                _buildToggleCard(
                  title: 'Audio Recording',
                  subtitle: 'Record evidence during SOS',
                  icon: Icons.mic_rounded,
                  color: KavachTheme.crimson,
                  value: _settings.recordingEnabled,
                  onChanged: (v) => _updateSettings(
                    _settings.copyWith(recordingEnabled: v),
                  ),
                ),
                _buildToggleCard(
                  title: 'Screen Lock',
                  subtitle: 'Lock screen during SOS',
                  icon: Icons.lock_rounded,
                  color: Colors.blue,
                  value: _settings.screenLockEnabled,
                  onChanged: (v) => _updateSettings(
                    _settings.copyWith(screenLockEnabled: v),
                  ),
                ),
                _buildToggleCard(
                  title: 'Haptic Feedback',
                  subtitle: 'Vibration on interactions',
                  icon: Icons.vibration_rounded,
                  color: Colors.purple,
                  value: _settings.hapticFeedbackEnabled,
                  onChanged: (v) => _updateSettings(
                    _settings.copyWith(hapticFeedbackEnabled: v),
                  ),
                ),
                _buildToggleCard(
                  title: 'Notifications',
                  subtitle: 'Show status notifications',
                  icon: Icons.notifications_rounded,
                  color: Colors.orange,
                  value: _settings.notificationsEnabled,
                  onChanged: (v) => _updateSettings(
                    _settings.copyWith(notificationsEnabled: v),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Emergency Details
                _buildSectionTitle('Emergency Details', Icons.info_rounded),
                _buildInputCard(
                  title: 'Emergency Number',
                  subtitle: 'Default: 112 (India)',
                  icon: Icons.phone_rounded,
                  controller: _emergencyCtrl,
                  keyboardType: TextInputType.phone,
                  onChanged: (v) => _updateSettings(
                    _settings.copyWith(emergencyServiceNumber: v),
                  ),
                ),
                _buildInputCard(
                  title: 'Custom SOS Message',
                  subtitle: 'Optional additional message',
                  icon: Icons.message_rounded,
                  controller: _messageCtrl,
                  maxLines: 3,
                  onChanged: (v) => _updateSettings(
                    _settings.copyWith(customMessage: v),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // About & Reset
                _buildSectionTitle('About', Icons.info_outline_rounded),
                _buildActionCard(
                  title: 'App Version',
                  subtitle: 'Kavach v2.0.0',
                  icon: Icons.info_rounded,
                  color: Colors.grey,
                ),
                _buildActionCard(
                  title: 'Reset Settings',
                  subtitle: 'Restore default configuration',
                  icon: Icons.restore_rounded,
                  color: KavachTheme.crimson,
                  onTap: _showResetDialog,
                ),
                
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
            'Settings',
            style: TextStyle(
              color: KavachTheme.ink,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            'Customize your protection',
            style: TextStyle(
              color: KavachTheme.slate,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 8),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: KavachTheme.saffron.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: KavachTheme.saffron, size: 18),
          ),
          const SizedBox(width: 10),
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              color: KavachTheme.ink,
              fontSize: 13,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _quickActionButton(
            icon: Icons.play_circle_rounded,
            label: 'Test SOS',
            color: KavachTheme.mint,
            onTap: widget.onTestSOS,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _quickActionButton(
            icon: Icons.phone_in_talk_rounded,
            label: 'Fake Call',
            color: KavachTheme.saffron,
            onTap: widget.onOpenFakeCall,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _quickActionButton(
            icon: Icons.history_rounded,
            label: 'History',
            color: Colors.blue,
            onTap: widget.onOpenHistory,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _quickActionButton(
            icon: Icons.tips_and_updates_rounded,
            label: 'Tips',
            color: Colors.purple,
            onTap: widget.onOpenSafetyTips,
          ),
        ),
      ],
    );
  }

  Widget _quickActionButton({
    required IconData icon,
    required String label,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap != null
            ? () {
                HapticFeedback.lightImpact();
                onTap();
              }
            : null,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: color.withValues(alpha: 0.2),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSliderCard({
    required String title,
    required String subtitle,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String suffix,
    required IconData icon,
    required ValueChanged<double> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: KavachTheme.divider, width: 1.5),
        boxShadow: KavachTheme.shadowSmall,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: KavachTheme.saffron.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: KavachTheme.saffron, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: KavachTheme.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: KavachTheme.slate,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: KavachTheme.saffron.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${value.toInt()} $suffix',
                  style: const TextStyle(
                    color: KavachTheme.saffron,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: KavachTheme.saffron,
              inactiveTrackColor: KavachTheme.saffron.withValues(alpha: 0.15),
              thumbColor: KavachTheme.saffron,
              overlayColor: KavachTheme.saffron.withValues(alpha: 0.15),
              trackHeight: 6,
            ),
            child: Slider(
              value: value,
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: KavachTheme.divider, width: 1.5),
        boxShadow: KavachTheme.shadowSmall,
      ),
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
                    color: KavachTheme.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: KavachTheme.slate,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: color,
            activeTrackColor: color.withValues(alpha: 0.35),
          ),
        ],
      ),
    );
  }

  Widget _buildInputCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required TextEditingController controller,
    TextInputType? keyboardType,
    int maxLines = 1,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: KavachTheme.divider, width: 1.5),
        boxShadow: KavachTheme.shadowSmall,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: KavachTheme.saffron.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: KavachTheme.saffron, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: KavachTheme.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: KavachTheme.slate,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            maxLines: maxLines,
            onChanged: onChanged,
            decoration: InputDecoration(
              filled: true,
              fillColor: KavachTheme.cream,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: KavachTheme.divider,
                  width: 1.5,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: KavachTheme.divider,
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: KavachTheme.saffron,
                  width: 2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: KavachTheme.divider, width: 1.5),
            boxShadow: KavachTheme.shadowSmall,
          ),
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
                        color: KavachTheme.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: KavachTheme.slate,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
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
}
