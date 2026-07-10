import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/admin_api.dart';
import '../../services/localization_service.dart';
import '../../theme/app_theme.dart';

class TaskAnalyticsScreen extends StatefulWidget {
  const TaskAnalyticsScreen({super.key});

  @override
  State<TaskAnalyticsScreen> createState() => _TaskAnalyticsScreenState();
}

class _TaskAnalyticsScreenState extends State<TaskAnalyticsScreen> {
  bool _loading = true;
  Map<String, dynamic>? _stats;
  List<RewardTaskSummary>? _tasks;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final tasks = await AdminApi.instance.fetchRewardTasks();
      
      // Calculate analytics from tasks
      final activeTasks = tasks.where((t) => t.status.toLowerCase() == 'live').length;
      final draftTasks = tasks.where((t) => t.status.toLowerCase() == 'draft').length;
      final pausedTasks = tasks.where((t) => t.status.toLowerCase() == 'paused').length;
      final archivedTasks = tasks.where((t) => t.status.toLowerCase() == 'archived').length;
      final totalClaims = tasks.fold<int>(0, (sum, t) => sum + t.claimedCount);
      final totalRewardsDistributed = tasks.fold<double>(
        0, 
        (sum, t) => sum + (t.claimedCount * t.rewardAmount),
      );
      
      // Group by task type
      final Map<String, int> claimsByType = {};
      for (final task in tasks) {
        final type = task.taskTypeLabel;
        claimsByType[type] = (claimsByType[type] ?? 0) + task.claimedCount;
      }

      setState(() {
        _tasks = tasks;
        _stats = {
          'total_tasks': tasks.length,
          'active_tasks': activeTasks,
          'draft_tasks': draftTasks,
          'paused_tasks': pausedTasks,
          'archived_tasks': archivedTasks,
          'total_claims': totalClaims,
          'total_rewards': totalRewardsDistributed,
          'claims_by_type': claimsByType,
        };
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load analytics: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AdminColors.lightTextPrimary;
    final secondaryColor = isDark ? Colors.white54 : AdminColors.lightTextSecondary;
    final bool isMobile = MediaQuery.of(context).size.width < 700;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_stats == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 64, color: secondaryColor),
            const SizedBox(height: 16),
            Text('Failed to load analytics', style: TextStyle(color: secondaryColor)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final claimsByType = _stats!['claims_by_type'] as Map<String, int>;
    final topTasks = (_tasks ?? [])
        .where((t) => t.claimedCount > 0)
        .toList()
      ..sort((a, b) => b.claimedCount.compareTo(a.claimedCount));

    return Scaffold(
      backgroundColor: isDark ? AdminColors.darkBackground : AdminColors.lightBackground,
      appBar: AppBar(
        title: Text(context.tr('task_analytics')),
        backgroundColor: isDark ? AdminColors.darkBackground : AdminColors.lightBackground,
        actions: [
          IconButton(
            onPressed: _loadData,
            icon: const Icon(Icons.refresh),
            tooltip: context.tr('refresh'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Stats cards row
              isMobile
                  ? Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _StatCard(
                                title: context.tr('total_tasks'),
                                value: '${_stats!['total_tasks']}',
                                icon: Icons.task_alt,
                                color: AdminColors.primaryBlue,
                                isDark: isDark,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _StatCard(
                                title: context.tr('active_tasks'),
                                value: '${_stats!['active_tasks']}',
                                icon: Icons.play_circle_outline,
                                color: Colors.greenAccent,
                                isDark: isDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _StatCard(
                                title: context.tr('total_claims'),
                                value: '${_stats!['total_claims']}',
                                icon: Icons.check_circle_outline,
                                color: Colors.orangeAccent,
                                isDark: isDark,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _StatCard(
                                title: context.tr('rewards_distributed'),
                                value: '${(_stats!['total_rewards'] as double).toStringAsFixed(0)} KCC Coins',
                                icon: Icons.monetization_on_outlined,
                                color: AdminColors.accentTeal,
                                isDark: isDark,
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            title: context.tr('total_tasks'),
                            value: '${_stats!['total_tasks']}',
                            icon: Icons.task_alt,
                            color: AdminColors.primaryBlue,
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _StatCard(
                            title: context.tr('active_tasks'),
                            value: '${_stats!['active_tasks']}',
                            icon: Icons.play_circle_outline,
                            color: Colors.greenAccent,
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _StatCard(
                            title: context.tr('total_claims'),
                            value: '${_stats!['total_claims']}',
                            icon: Icons.check_circle_outline,
                            color: Colors.orangeAccent,
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _StatCard(
                            title: context.tr('rewards_distributed'),
                            value: '${(_stats!['total_rewards'] as double).toStringAsFixed(0)} KCC Coins',
                            icon: Icons.monetization_on_outlined,
                            color: AdminColors.accentTeal,
                            isDark: isDark,
                          ),
                        ),
                      ],
                    ),
              const SizedBox(height: 24),

              // Status breakdown
              isMobile
                  ? Column(
                      children: [
                        // Status distribution
                        Card(
                          color: isDark ? AdminColors.cardSurface : AdminColors.lightCardSurface,
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(context.tr('task_status_distribution'), 
                                  style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                                const SizedBox(height: 20),
                                _StatusBar(
                                  label: context.tr('live'),
                                  count: _stats!['active_tasks'],
                                  total: _stats!['total_tasks'],
                                  color: Colors.greenAccent,
                                ),
                                const SizedBox(height: 12),
                                _StatusBar(
                                  label: context.tr('draft'),
                                  count: _stats!['draft_tasks'],
                                  total: _stats!['total_tasks'],
                                  color: Colors.blueGrey,
                                ),
                                const SizedBox(height: 12),
                                _StatusBar(
                                  label: context.tr('paused'),
                                  count: _stats!['paused_tasks'],
                                  total: _stats!['total_tasks'],
                                  color: Colors.orangeAccent,
                                ),
                                const SizedBox(height: 12),
                                _StatusBar(
                                  label: context.tr('archived'),
                                  count: _stats!['archived_tasks'],
                                  total: _stats!['total_tasks'],
                                  color: Colors.grey,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Claims by type
                        Card(
                          color: isDark ? AdminColors.cardSurface : AdminColors.lightCardSurface,
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(context.tr('claims_by_type'), 
                                  style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                                const SizedBox(height: 20),
                                if (claimsByType.isEmpty)
                                  Text(context.tr('no_data'), style: TextStyle(color: secondaryColor))
                                else
                                  ...claimsByType.entries.map((entry) {
                                    final total = claimsByType.values.fold<int>(0, (a, b) => a + b);
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: _StatusBar(
                                        label: entry.key,
                                        count: entry.value,
                                        total: total,
                                        color: _getTypeColor(entry.key),
                                      ),
                                    );
                                  }),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Status distribution
                        Expanded(
                          child: Card(
                            color: isDark ? AdminColors.cardSurface : AdminColors.lightCardSurface,
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(context.tr('task_status_distribution'), 
                                    style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                                  const SizedBox(height: 20),
                                  _StatusBar(
                                    label: context.tr('live'),
                                    count: _stats!['active_tasks'],
                                    total: _stats!['total_tasks'],
                                    color: Colors.greenAccent,
                                  ),
                                  const SizedBox(height: 12),
                                  _StatusBar(
                                    label: context.tr('draft'),
                                    count: _stats!['draft_tasks'],
                                    total: _stats!['total_tasks'],
                                    color: Colors.blueGrey,
                                  ),
                                  const SizedBox(height: 12),
                                  _StatusBar(
                                    label: context.tr('paused'),
                                    count: _stats!['paused_tasks'],
                                    total: _stats!['total_tasks'],
                                    color: Colors.orangeAccent,
                                  ),
                                  const SizedBox(height: 12),
                                  _StatusBar(
                                    label: context.tr('archived'),
                                    count: _stats!['archived_tasks'],
                                    total: _stats!['total_tasks'],
                                    color: Colors.grey,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),

                        // Claims by type
                        Expanded(
                          child: Card(
                            color: isDark ? AdminColors.cardSurface : AdminColors.lightCardSurface,
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(context.tr('claims_by_type'), 
                                    style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                                  const SizedBox(height: 20),
                                  if (claimsByType.isEmpty)
                                    Text(context.tr('no_data'), style: TextStyle(color: secondaryColor))
                                  else
                                    ...claimsByType.entries.map((entry) {
                                      final total = claimsByType.values.fold<int>(0, (a, b) => a + b);
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: _StatusBar(
                                          label: entry.key,
                                          count: entry.value,
                                          total: total,
                                          color: _getTypeColor(entry.key),
                                        ),
                                      );
                                    }),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
              const SizedBox(height: 24),

              // Top performing tasks
              Card(
                color: isDark ? AdminColors.cardSurface : AdminColors.lightCardSurface,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('top_performing_tasks'), 
                        style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                      const SizedBox(height: 16),
                      if (topTasks.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Center(
                            child: Text(context.tr('no_data'), 
                              style: TextStyle(color: secondaryColor)),
                          ),
                        )
                      else
                        ...topTasks.take(10).map((task) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: _getTypeColor(task.taskTypeLabel).withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Center(
                                  child: Text(
                                    '${topTasks.indexOf(task) + 1}',
                                    style: TextStyle(
                                      color: _getTypeColor(task.taskTypeLabel),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(task.title, 
                                      style: TextStyle(fontWeight: FontWeight.w600, color: textColor)),
                                    Text(task.taskTypeLabel, 
                                      style: TextStyle(fontSize: 12, color: secondaryColor)),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('${task.claimedCount} claims', 
                                    style: TextStyle(fontWeight: FontWeight.w600, color: textColor)),
                                  Text('${(task.claimedCount * task.rewardAmount).toStringAsFixed(0)} KCC Coins', 
                                    style: TextStyle(fontSize: 12, color: AdminColors.accentTeal)),
                                ],
                              ),
                            ],
                          ),
                        )),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'Daily Check-in': return Colors.blue;
      case 'Referral': return Colors.purple;
      case 'First Purchase': return Colors.green;
      case 'First Transfer': return Colors.teal;
      case 'Mall Purchase': return Colors.orange;
      default: return Colors.grey;
    }
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.isDark,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: isDark ? AdminColors.cardSurface : AdminColors.lightCardSurface,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 16),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({
    required this.label,
    required this.count,
    required this.total,
    required this.color,
  });

  final String label;
  final int count;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final percentage = total > 0 ? count / total : 0.0;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(
              color: isDark ? Colors.white70 : AdminColors.lightTextSecondary,
            )),
            Text('$count (${(percentage * 100).toStringAsFixed(0)}%)', 
              style: TextStyle(fontWeight: FontWeight.w600, color: color)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: percentage,
            backgroundColor: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }
}
