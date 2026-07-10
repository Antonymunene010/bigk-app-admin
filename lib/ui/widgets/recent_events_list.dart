import 'package:flutter/material.dart';

import '../../data/mock_admin_data.dart';
import '../../theme/app_theme.dart';

class RecentEventsList extends StatelessWidget {
  const RecentEventsList({super.key, required this.events});

  final List<RecentLedgerEvent> events;

  Color _badgeColor(String type) {
    switch (type) {
      case 'mint':
        return const Color(0xFF10B981);
      case 'spend':
        return const Color(0xFFEF4444);
      case 'reward':
        return const Color(0xFFF59E0B);
      case 'adjustment':
      default:
        return const Color(0xFF3B82F6);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondaryColor = isDark ? Colors.white70 : AdminColors.lightTextSecondary;
    final dividerColor = isDark ? Colors.white.withValues(alpha: 0.05) : AdminColors.lightBorder;
    
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.transparent : AdminColors.lightBorder),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: events.length,
        separatorBuilder: (context, index) => Divider(height: 1, color: dividerColor),
        itemBuilder: (context, index) {
          final event = events[index];
          final badgeColor = _badgeColor(event.type);
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: badgeColor.withValues(alpha: 0.15),
              child: Icon(Icons.bolt, color: badgeColor),
            ),
            title: Text(event.title),
            subtitle: Text(
              event.subtitle,
              style: theme.textTheme.bodySmall?.copyWith(color: secondaryColor),
            ),
            trailing: Text(
              event.amount,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: event.amount.startsWith('-') ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                fontWeight: FontWeight.w600,
              ),
            ),
          );
        },
      ),
    );
  }
}
