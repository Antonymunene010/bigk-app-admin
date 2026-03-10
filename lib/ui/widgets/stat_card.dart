import 'package:flutter/material.dart';

import '../../data/mock_admin_data.dart';
import '../../theme/app_theme.dart';

class StatCard extends StatelessWidget {
  const StatCard({super.key, required this.metric});

  final AdminMetric metric;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: AdminColors.cardSurface,
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            metric.label,
            style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          Text(
            metric.value,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (metric.delta != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  metric.delta!.sign >= 0 ? Icons.trending_up : Icons.trending_down,
                  size: 18,
                  color: metric.delta!.sign >= 0 ? Colors.greenAccent : Colors.redAccent,
                ),
                const SizedBox(width: 4),
                Text(
                  '${metric.delta! > 0 ? '+' : ''}${metric.delta!.toStringAsFixed(1)}%',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: metric.delta!.sign >= 0 ? Colors.greenAccent : Colors.redAccent,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
