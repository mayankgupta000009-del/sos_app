import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/kavach_theme.dart';
import '../services/sos_history_service.dart';

/// Premium SOS History Screen
///
/// Displays timeline of past SOS events with:
/// - Beautiful timeline layout
/// - Statistics dashboard
/// - Filter options
/// - Delete functionality
/// - Detailed event view

class SOSHistoryScreen extends StatefulWidget {
  final SOSHistoryService historyService;

  const SOSHistoryScreen({super.key, required this.historyService});

  @override
  State<SOSHistoryScreen> createState() => _SOSHistoryScreenState();
}

class _SOSHistoryScreenState extends State<SOSHistoryScreen> {
  String _filter = 'all'; // 'all', 'automatic', 'manual'

  List<SOSEvent> get _filteredEvents {
    final events = widget.historyService.events;
    switch (_filter) {
      case 'automatic':
        return events.where((e) => e.wasAutomatic).toList();
      case 'manual':
        return events.where((e) => !e.wasAutomatic).toList();
      default:
        return events;
    }
  }

  @override
  Widget build(BuildContext context) {
    final events = _filteredEvents;
    
    return Scaffold(
      backgroundColor: KavachTheme.cream,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildStatsCards(),
                const SizedBox(height: 20),
                _buildFilterChips(),
                const SizedBox(height: 16),
                
                if (events.isEmpty)
                  _buildEmptyState()
                else
                  ..._buildTimelineEvents(events),
                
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
            'SOS History',
            style: TextStyle(
              color: KavachTheme.ink,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            'Past emergency events',
            style: TextStyle(color: KavachTheme.slate, fontSize: 12),
          ),
        ],
      ),
      actions: [
        if (widget.historyService.events.isNotEmpty)
          IconButton(
            icon: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: KavachTheme.crimson.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: KavachTheme.crimson,
                size: 20,
              ),
            ),
            onPressed: _showClearDialog,
          ),
        const SizedBox(width: 12),
      ],
    );
  }

  Widget _buildStatsCards() {
    final total = widget.historyService.totalEvents;
    final automatic = widget.historyService.automaticEvents;
    final manual = widget.historyService.manualEvents;

    return Row(
      children: [
        Expanded(
          child: _statCard(
            label: 'TOTAL EVENTS',
            value: '$total',
            icon: Icons.timeline_rounded,
            color: KavachTheme.saffron,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            label: 'AUTO SOS',
            value: '$automatic',
            icon: Icons.autorenew_rounded,
            color: KavachTheme.mint,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            label: 'MANUAL SOS',
            value: '$manual',
            icon: Icons.touch_app_rounded,
            color: Colors.blue,
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: KavachTheme.slate,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return Row(
      children: [
        _filterChip('All', 'all'),
        const SizedBox(width: 8),
        _filterChip('Auto', 'automatic'),
        const SizedBox(width: 8),
        _filterChip('Manual', 'manual'),
      ],
    );
  }

  Widget _filterChip(String label, String value) {
    final isSelected = _filter == value;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _filter = value);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? KavachTheme.saffron : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? KavachTheme.saffron
                : KavachTheme.divider,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : KavachTheme.ink,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: KavachTheme.saffron.withValues(alpha: 0.1),
              border: Border.all(
                color: KavachTheme.saffron.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
            child: Icon(
              Icons.history_toggle_off_rounded,
              size: 56,
              color: KavachTheme.saffron.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'No SOS Events',
            style: TextStyle(
              color: KavachTheme.ink,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Your SOS history will appear here',
            style: TextStyle(
              color: KavachTheme.slate,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildTimelineEvents(List<SOSEvent> events) {
    return List.generate(events.length, (index) {
      final event = events[index];
      final isLast = index == events.length - 1;
      return _timelineItem(event, isLast);
    });
  }

  Widget _timelineItem(SOSEvent event, bool isLast) {
    final color = event.wasAutomatic ? KavachTheme.mint : Colors.blue;
    
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline indicator
          Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.4),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: KavachTheme.divider,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),
          
          // Event card
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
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
                  // Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              event.wasAutomatic
                                  ? Icons.autorenew_rounded
                                  : Icons.touch_app_rounded,
                              color: color,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              event.wasAutomatic ? 'AUTO' : 'MANUAL',
                              style: TextStyle(
                                color: color,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        event.formattedTime,
                        style: const TextStyle(
                          color: KavachTheme.slate,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  
                  // Date
                  Text(
                    event.formattedDate,
                    style: const TextStyle(
                      color: KavachTheme.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  
                  // Trigger reason
                  if (event.triggerReason != null)
                    Text(
                      'Trigger: ${event.triggerReason}',
                      style: const TextStyle(
                        color: KavachTheme.slate,
                        fontSize: 12,
                      ),
                    ),
                  
                  const SizedBox(height: 12),
                  
                  // Info row
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _infoBadge(
                        Icons.people_rounded,
                        '${event.contactsNotified} contacts',
                        KavachTheme.saffron,
                      ),
                      _infoBadge(
                        Icons.timer_rounded,
                        event.formattedDuration,
                        Colors.purple,
                      ),
                      if (event.wasSuccessful)
                        _infoBadge(
                          Icons.check_circle_rounded,
                          'Success',
                          KavachTheme.mint,
                        ),
                    ],
                  ),
                  
                  if (event.mapsLink != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: KavachTheme.cream,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            color: KavachTheme.saffron,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              event.mapsLink!,
                              style: const TextStyle(
                                color: Colors.blue,
                                fontSize: 11,
                                decoration: TextDecoration.underline,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoBadge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  void _showClearDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Clear All History?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'This will permanently delete all SOS event records. This action cannot be undone.',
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
              await widget.historyService.clearAll();
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              setState(() {});
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }
}
