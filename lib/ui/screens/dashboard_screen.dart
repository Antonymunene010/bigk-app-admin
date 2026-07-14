import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../data/mock_admin_data.dart';
import '../../services/admin_api.dart';
import '../../services/localization_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/breakpoints.dart';
import '../widgets/recent_events_list.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.metrics,
    required this.recentEvents,
    required this.operationalStats,
    this.onViewAllTransactions,
  });

  final List<AdminMetric> metrics;
  final List<RecentLedgerEvent> recentEvents;
  final List<OperationalStat> operationalStats;
  final VoidCallback? onViewAllTransactions;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final padding = context.pagePadding;
    final isWide = width > 1000;
    final isMobile = context.isMobile;
    
    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stats Cards — wrap on narrow screens
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth < 280
                  ? 1
                  : constraints.maxWidth < 900
                      ? 2
                      : metrics.length.clamp(1, 4);
              final gap = 16.0;
              final cardWidth =
                  (constraints.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: metrics
                    .map(
                      (metric) => SizedBox(
                        width: cardWidth,
                        child: _EnhancedStatCard(metric: metric),
                      ),
                    )
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 24),
          
          // Charts Row
          if (isWide)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 2,
                    child: _TransactionChart(),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: _DistributionChart(),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                _TransactionChart(),
                const SizedBox(height: 20),
                _DistributionChart(),
              ],
            ),
          
          const SizedBox(height: 24),
          
          // Treasury Overview
          _TreasuryOverviewSection(),
          
          const SizedBox(height: 24),
          
          // Treasury Actions
          _SectionHeader(
            title: context.tr('treasury_actions'),
            icon: Icons.account_balance_wallet_outlined,
          ),
          const SizedBox(height: 16),
          if (isMobile)
            Column(
              children: [
                _ActionCard(
                  icon: Icons.add_circle_outline,
                  title: context.tr('mint_tokens'),
                  description: context.tr('mint_description'),
                  color: const Color(0xFF10B981),
                  onTap: () => _showMintBurnDialog(context, destroy: false),
                ),
                const SizedBox(height: 12),
                _ActionCard(
                  icon: Icons.remove_circle_outline,
                  title: context.tr('burn_tokens'),
                  description: context.tr('burn_description'),
                  color: const Color(0xFFEF4444),
                  onTap: () => _showMintBurnDialog(context, destroy: true),
                ),
                const SizedBox(height: 12),
                _ActionCard(
                  icon: Icons.card_giftcard_outlined,
                  title: context.tr('reward'),
                  description: context.tr('add_task_description'),
                  color: const Color(0xFFF59E0B),
                  onTap: () => _showRewardDialog(context),
                ),
              ],
            )
          else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _ActionCard(
                      icon: Icons.add_circle_outline,
                      title: context.tr('mint_tokens'),
                      description: context.tr('mint_description'),
                      color: const Color(0xFF10B981),
                      onTap: () => _showMintBurnDialog(context, destroy: false),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _ActionCard(
                      icon: Icons.remove_circle_outline,
                      title: context.tr('burn_tokens'),
                      description: context.tr('burn_description'),
                      color: const Color(0xFFEF4444),
                      onTap: () => _showMintBurnDialog(context, destroy: true),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _ActionCard(
                      icon: Icons.card_giftcard_outlined,
                      title: context.tr('reward'),
                      description: context.tr('add_task_description'),
                      color: const Color(0xFFF59E0B),
                      onTap: () => _showRewardDialog(context),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 32),
          
          // Operational Analytics
          isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionHeader(
                      title: context.tr('operational_analytics'),
                      icon: Icons.analytics_outlined,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _ExportButton(
                            label: context.tr('export'),
                            icon: Icons.table_chart_outlined,
                            onTap: () => _exportReport(context, 'daily_csv'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ExportButton(
                            label: context.tr('export'),
                            icon: Icons.file_download_outlined,
                            isPrimary: true,
                            onTap: () => _exportReport(context, 'weekly_xlsx'),
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              : Row(
                  children: [
                    _SectionHeader(
                      title: context.tr('operational_analytics'),
                      icon: Icons.analytics_outlined,
                    ),
                    const Spacer(),
                    _ExportButton(
                      label: context.tr('export'),
                      icon: Icons.table_chart_outlined,
                      onTap: () => _exportReport(context, 'daily_csv'),
                    ),
                    const SizedBox(width: 12),
                    _ExportButton(
                      label: context.tr('export'),
                      icon: Icons.file_download_outlined,
                      isPrimary: true,
                      onTap: () => _exportReport(context, 'weekly_xlsx'),
                    ),
                  ],
                ),
          const SizedBox(height: 16),
          _OperationalStatsTable(stats: operationalStats),
          const SizedBox(height: 32),
          
          // Recent Activity
          Row(
            children: [
              _SectionHeader(
                title: context.tr('recent_ledger_activity'),
                icon: Icons.history_outlined,
              ),
              const Spacer(),
              if (onViewAllTransactions != null)
                IconButton(
                  icon: const Icon(Icons.arrow_forward_rounded, color: Color(0xFF3B82F6)),
                  onPressed: onViewAllTransactions,
                  tooltip: 'View All',
                ),
            ],
          ),
          const SizedBox(height: 16),
          RecentEventsList(events: recentEvents.take(5).toList()),
        ],
      ),
    );
  }

  static void _showMintBurnDialog(BuildContext context, {required bool destroy}) {
    showDialog(
      context: context,
      builder: (dialogContext) => _MintBurnDialog(destroy: destroy),
    );
  }

  static void _showRewardDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => const _ManualRewardDialog(),
    );
  }

  static void _exportReport(BuildContext context, String type) {
    final messenger = ScaffoldMessenger.of(context);
    final label = type == 'daily_csv' ? context.tr('daily_csv') : context.tr('weekly_excel');
    messenger.showSnackBar(SnackBar(content: Text(context.tr('report_queued').replaceAll('{label}', label))));
  }
}

// Enhanced stat card with gradient and better styling
class _EnhancedStatCard extends StatelessWidget {
  const _EnhancedStatCard({required this.metric});

  final AdminMetric metric;

  // Keep original vibrant colors for stat cards
  Color get _color {
    switch (metric.label.toLowerCase()) {
      case 'circulating supply':
        return const Color(0xFF3B82F6);
      case 'total transactions':
        return const Color(0xFF10B981);
      case 'total volume':
        return const Color(0xFFF59E0B);
      case 'pending payments':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF6366F1);
    }
  }

  IconData get _icon {
    switch (metric.label.toLowerCase()) {
      case 'circulating supply':
        return Icons.account_balance_outlined;
      case 'total transactions':
        return Icons.swap_horiz_rounded;
      case 'total volume':
        return Icons.trending_up_rounded;
      case 'pending payments':
        return Icons.pending_actions_rounded;
      default:
        return Icons.analytics_outlined;
    }
  }

  // Convert label to translation key
  String _translationKey() {
    switch (metric.label.toLowerCase()) {
      case 'circulating supply':
        return 'circulating_supply';
      case 'total transactions':
        return 'total_transactions';
      case 'total volume':
        return 'total_volume';
      case 'pending payments':
        return 'pending_payments';
      default:
        return metric.label;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isMobile = MediaQuery.of(context).size.width < 700;
    // Stat cards always use their vibrant color scheme with white text
    return Container(
      padding: EdgeInsets.all(isMobile ? 12 : 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _color,
            _color.withValues(alpha: 0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _color.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(isMobile ? 8 : 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_icon, color: Colors.white, size: isMobile ? 18 : 22),
              ),
              const Spacer(),
              if (metric.delta != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${metric.delta! >= 0 ? '+' : ''}${metric.delta!.toStringAsFixed(1)}%',
                    style: TextStyle(
                      color: metric.delta! >= 0 ? const Color(0xFFBBF7D0) : const Color(0xFFFECACA),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            context.tr(_translationKey()),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: isMobile ? 11 : 13,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _translationKey() == 'pending_payments' 
                  ? '${metric.value} ${context.tr('intents')}' 
                  : metric.value,
              style: TextStyle(
                fontSize: isMobile ? 22 : 28,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Transaction volume chart
class _TransactionChart extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AdminColors.lightTextPrimary;
    final borderColor = isDark ? Colors.white.withValues(alpha: 0.05) : AdminColors.lightBorder;
    final gridColor = isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFE2E8F0);
    
    final bool isMobile = MediaQuery.of(context).size.width < 600;
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('transaction_volume'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _ChartPeriodSelector(),
                  ],
                )
              : Row(
                  children: [
                    Text(
                      context.tr('transaction_volume'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                    const Spacer(),
                    _ChartPeriodSelector(),
                  ],
                ),
          const SizedBox(height: 24),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 2000,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: gridColor,
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 50,
                      getTitlesWidget: (value, meta) => Text(
                        '${(value / 1000).toStringAsFixed(0)}K',
                        style: TextStyle(
                          color: isDark ? Colors.white.withValues(alpha: 0.4) : AdminColors.lightTextSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                        if (value.toInt() < days.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              days[value.toInt()],
                              style: TextStyle(
                                color: isDark ? Colors.white.withValues(alpha: 0.4) : AdminColors.lightTextSecondary,
                                fontSize: 11,
                              ),
                            ),
                          );
                        }
                        return const SizedBox();
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: const [
                      FlSpot(0, 1200),
                      FlSpot(1, 1800),
                      FlSpot(2, 1400),
                      FlSpot(3, 2200),
                      FlSpot(4, 1900),
                      FlSpot(5, 2800),
                      FlSpot(6, 2400),
                    ],
                    isCurved: true,
                    color: const Color(0xFFF59E0B),
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0xFFF59E0B).withValues(alpha: 0.3),
                          const Color(0xFFF59E0B).withValues(alpha: 0.0),
                        ],
                      ),
                    ),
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

// Distribution pie chart - showing actual token distribution
class _DistributionChart extends StatefulWidget {
  @override
  State<_DistributionChart> createState() => _DistributionChartState();
}

class _DistributionChartState extends State<_DistributionChart> {
  double _circulatingSupply = 0;
  double _totalBurned = 0;
  double _totalMinted = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final data = await AdminApi.instance.fetchTreasurySupply();
      if (mounted) {
        setState(() {
          _circulatingSupply = (data?['circulating_supply'] ?? 0).toDouble();
          _totalBurned = (data?['total_burned'] ?? 0).toDouble();
          _totalMinted = (data?['total_minted'] ?? 0).toDouble();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Calculate percentages for the pie chart
    final total = _circulatingSupply + _totalBurned;
    final double circulatingPercent = total > 0 ? (_circulatingSupply / total * 100).toDouble() : 50.0;
    final double burnedPercent = total > 0 ? (_totalBurned / total * 100).toDouble() : 50.0;
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('token_distribution'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const SizedBox(
              height: 120,
              child: Center(child: CircularProgressIndicator()),
            )
          else
            Row(
              children: [
                // Pie Chart
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 120,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 30,
                        sections: [
                          PieChartSectionData(
                            value: circulatingPercent,
                            title: '${circulatingPercent.toStringAsFixed(0)}%',
                            color: const Color(0xFF3B82F6),
                            radius: 40,
                            titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white),
                          ),
                          PieChartSectionData(
                            value: burnedPercent,
                            title: '${burnedPercent.toStringAsFixed(0)}%',
                            color: const Color(0xFFEF4444),
                            radius: 40,
                            titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // Legend
                Expanded(
                  flex: 2,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _LegendItem(color: const Color(0xFF3B82F6), label: '${context.tr('circulating')} (${_formatK(_circulatingSupply)})', isDark: isDark),
                      const SizedBox(height: 8),
                      _LegendItem(color: const Color(0xFFEF4444), label: '${context.tr('burned')} (${_formatK(_totalBurned)})', isDark: isDark),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  String _formatK(double value) {
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return value.toStringAsFixed(0);
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label, this.isDark = true});

  final Color color;
  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: isDark ? Colors.white.withValues(alpha: 0.7) : const Color(0xFF6B7280),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartPeriodSelector extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PeriodChip(label: '7D', isSelected: true),
          _PeriodChip(label: '30D', isSelected: false),
          _PeriodChip(label: '90D', isSelected: false),
        ],
      ),
    );
  }
}

class _PeriodChip extends StatelessWidget {
  const _PeriodChip({required this.label, required this.isSelected});

  final String label;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFFF59E0B) : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : (isDark ? Colors.white54 : AdminColors.lightTextSecondary),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: const Color(0xFFF59E0B), size: 20),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ExportButton extends StatelessWidget {
  const _ExportButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isPrimary = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isPrimary) {
      return ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFF59E0B),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      );
    }
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: isDark ? Colors.white70 : AdminColors.lightTextPrimary,
        side: BorderSide(color: isDark ? Colors.white24 : AdminColors.lightBorder),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AdminColors.lightTextPrimary;
    final secondaryColor = isDark ? Colors.white.withValues(alpha: 0.6) : AdminColors.lightTextSecondary;
    
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Theme.of(context).cardColor,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: TextStyle(
                color: secondaryColor,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OperationalStatsTable extends StatelessWidget {
  const _OperationalStatsTable({required this.stats});

  final List<OperationalStat> stats;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AdminColors.lightTextPrimary;
    final secondaryColor = isDark ? Colors.white70 : AdminColors.lightTextSecondary;
    final dividerColor = isDark ? Colors.white12 : AdminColors.lightBorder;
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(context.tr('metric'), style: TextStyle(fontWeight: FontWeight.w600, color: textColor)),
              ),
              const SizedBox(width: 16),
              Expanded(child: Text(context.tr('daily'), style: TextStyle(color: secondaryColor))),
              const SizedBox(width: 16),
              Expanded(child: Text(context.tr('weekly'), style: TextStyle(color: secondaryColor))),
            ],
          ),
          const SizedBox(height: 8),
          Divider(color: dividerColor),
          for (final stat in stats) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(context.tr(stat.label.toLowerCase().replaceAll(' ', '_')), style: TextStyle(fontWeight: FontWeight.w500, color: textColor)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(child: Text(stat.dailyValue, style: TextStyle(color: secondaryColor))),
                  const SizedBox(width: 16),
                  Expanded(child: Text(stat.weeklyValue, style: TextStyle(color: secondaryColor))),
                ],
              ),
            ),
            Divider(color: dividerColor.withValues(alpha: 0.5), height: 1),
          ],
        ],
      ),
    );
  }
}

// Mint/Burn Dialog with wallet selection
class _MintBurnDialog extends StatefulWidget {
  const _MintBurnDialog({required this.destroy});

  final bool destroy;

  @override
  State<_MintBurnDialog> createState() => _MintBurnDialogState();
}

class _MintBurnDialogState extends State<_MintBurnDialog> {
  final _amountController = TextEditingController();
  final _referenceController = TextEditingController();
  List<AdminUserSummary>? _wallets;
  AdminUserSummary? _selectedWallet;
  bool _loading = false;
  bool _loadingWallets = true;

  @override
  void initState() {
    super.initState();
    _loadWallets();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    super.dispose();
  }

  Future<void> _loadWallets() async {
    try {
      final wallets = await AdminApi.instance.fetchUsers();
      setState(() {
        _wallets = wallets;
        _loadingWallets = false;
      });
    } catch (e) {
      setState(() => _loadingWallets = false);
    }
  }

  Future<void> _submit() async {
    if (_selectedWallet == null || _amountController.text.isEmpty) return;

    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      if (widget.destroy) {
        await AdminApi.instance.burnCoins(
          walletId: int.parse(_selectedWallet!.id),
          amount: amount,
          reference: _referenceController.text.isEmpty ? null : _referenceController.text,
        );
      } else {
        await AdminApi.instance.mintCoins(
          walletId: int.parse(_selectedWallet!.id),
          amount: amount,
          reference: _referenceController.text.isEmpty ? null : _referenceController.text,
        );
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${amount.toStringAsFixed(0)} KCC Coins ${widget.destroy ? 'burned from' : 'minted to'} ${_selectedWallet!.handle}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = widget.destroy ? AdminColors.danger : AdminColors.success;

    return Dialog(
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.95,
        constraints: const BoxConstraints(maxWidth: 450),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
                  child: Icon(
                    widget.destroy ? Icons.remove_circle_outline : Icons.add_circle_outline,
                    color: color,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.destroy ? 'Burn Coins' : 'Mint Coins',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : const Color(0xFF1F2937),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              widget.destroy
                  ? 'Remove coins from a wallet to reduce supply'
                  : 'Issue new coins to a wallet from treasury',
              style: TextStyle(color: isDark ? Colors.white70 : const Color(0xFF6B7280), fontSize: 13),
            ),
            const SizedBox(height: 24),
            // Wallet selector
            Text('Select Wallet', style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? Colors.white : const Color(0xFF1F2937))),
            const SizedBox(height: 8),
            if (_loadingWallets)
              const Center(child: CircularProgressIndicator())
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<AdminUserSummary>(
                    isExpanded: true,
                    value: _selectedWallet,
                    hint: const Text('Choose a wallet'),
                    items: _wallets?.map((w) => DropdownMenuItem(
                      value: w,
                      child: Text('${w.name} (${w.handle}) - ${w.balance}'),
                    )).toList(),
                    onChanged: (v) => setState(() => _selectedWallet = v),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Amount (KCC)',
                prefixIcon: Icon(Icons.monetization_on_outlined),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _referenceController,
              decoration: const InputDecoration(
                labelText: 'Reference / Reason (optional)',
                prefixIcon: Icon(Icons.note_outlined),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _loading ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _loading || _selectedWallet == null ? null : _submit,
                  style: ElevatedButton.styleFrom(backgroundColor: color),
                  child: _loading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(widget.destroy ? 'Burn Coins' : 'Mint Coins'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Manual Reward Dialog
class _ManualRewardDialog extends StatefulWidget {
  const _ManualRewardDialog();

  @override
  State<_ManualRewardDialog> createState() => _ManualRewardDialogState();
}

class _ManualRewardDialogState extends State<_ManualRewardDialog> {
  final _handleController = TextEditingController();
  final _amountController = TextEditingController(text: '50');
  final _reasonController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _handleController.dispose();
    _amountController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_handleController.text.isEmpty || _amountController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all required fields'), backgroundColor: Colors.red),
      );
      return;
    }

    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      await AdminApi.instance.issueManualReward(
        handle: _handleController.text,
        amount: amount,
        reason: _reasonController.text.isEmpty ? null : _reasonController.text,
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${amount.toStringAsFixed(0)} KCC Coins reward sent to ${_handleController.text}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.95,
        constraints: const BoxConstraints(maxWidth: 450),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AdminColors.warning.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.card_giftcard_outlined, color: AdminColors.warning),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Issue Manual Reward',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : const Color(0xFF1F2937),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Send a reward to a user outside of automated tasks',
              style: TextStyle(color: isDark ? Colors.white70 : const Color(0xFF6B7280), fontSize: 13),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _handleController,
              decoration: const InputDecoration(
                labelText: 'Wallet Handle *',
                hintText: '@username',
                prefixIcon: Icon(Icons.alternate_email),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Amount (KCC) *',
                prefixIcon: Icon(Icons.monetization_on_outlined),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason / Note (optional)',
                prefixIcon: Icon(Icons.note_outlined),
                hintText: 'e.g., Customer support compensation',
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _loading ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Send Reward'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Treasury Overview Section - displays supply stats, economics, and period-based metrics
class _TreasuryOverviewSection extends StatefulWidget {
  const _TreasuryOverviewSection();

  @override
  State<_TreasuryOverviewSection> createState() => _TreasuryOverviewSectionState();
}

class _TreasuryOverviewSectionState extends State<_TreasuryOverviewSection> {
  Map<String, dynamic>? _supplyStats;
  Map<String, dynamic>? _economics;
  Map<String, dynamic>? _inflationReport;
  int _selectedPeriod = 30;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        AdminApi.instance.fetchTreasurySupply(),
        AdminApi.instance.fetchTreasuryEconomics(),
        AdminApi.instance.fetchInflationReport(days: _selectedPeriod),
      ]);
      
      if (mounted) {
        setState(() {
          _supplyStats = results[0];
          _economics = results[1];
          _inflationReport = results[2];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _changePeriod(int days) {
    if (_selectedPeriod == days) return;
    setState(() => _selectedPeriod = days);
    _loadData();
  }

  Future<void> _recalculate() async {
    try {
      await AdminApi.instance.recalculateTreasury();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Treasury recalculated'), backgroundColor: Colors.green),
      );
      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  String _formatNumber(dynamic value) {
    if (value == null) return '0';
    final n = value is num ? value.toDouble() : double.tryParse(value.toString()) ?? 0.0;
    if (n >= 1000000) {
      return '${(n / 1000000).toStringAsFixed(2)}M';
    } else if (n >= 1000) {
      return '${(n / 1000).toStringAsFixed(1)}K';
    }
    return n.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMobile = MediaQuery.of(context).size.width < 700;
    
    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with period selector and recalculate button
          isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionHeader(
                      title: context.tr('treasury_overview'),
                      icon: Icons.pie_chart_outline,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              _PeriodButton(label: '24H', days: 1, selected: _selectedPeriod == 1, onTap: () => _changePeriod(1)),
                              _PeriodButton(label: '7D', days: 7, selected: _selectedPeriod == 7, onTap: () => _changePeriod(7)),
                              _PeriodButton(label: '30D', days: 30, selected: _selectedPeriod == 30, onTap: () => _changePeriod(30)),
                              _PeriodButton(label: '90D', days: 90, selected: _selectedPeriod == 90, onTap: () => _changePeriod(90)),
                            ],
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _recalculate,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: Text(context.tr('recalculate')),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF3B82F6),
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              : Row(
                  children: [
                    _SectionHeader(
                      title: context.tr('treasury_overview'),
                      icon: Icons.pie_chart_outline,
                    ),
                    const Spacer(),
                    // Period selector
                    Container(
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          _PeriodButton(label: '24H', days: 1, selected: _selectedPeriod == 1, onTap: () => _changePeriod(1)),
                          _PeriodButton(label: '7D', days: 7, selected: _selectedPeriod == 7, onTap: () => _changePeriod(7)),
                          _PeriodButton(label: '30D', days: 30, selected: _selectedPeriod == 30, onTap: () => _changePeriod(30)),
                          _PeriodButton(label: '90D', days: 90, selected: _selectedPeriod == 90, onTap: () => _changePeriod(90)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    TextButton.icon(
                      onPressed: _recalculate,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: Text(context.tr('recalculate')),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF3B82F6),
                      ),
                    ),
                  ],
                ),
          const SizedBox(height: 16),
          
          if (_isLoading)
            const Center(child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            ))
          else if (_error != null)
            Center(child: Text('Error loading treasury data', style: TextStyle(color: Colors.red[400])))
          else ...[
            // Supply Stats Row
            isMobile
                ? Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: _TreasuryStatCard(
                            title: context.tr('circulating_supply'),
                            value: _formatNumber(_supplyStats?['circulating_supply']),
                            icon: Icons.account_balance,
                            color: const Color(0xFF3B82F6),
                            isDark: isDark,
                          )),
                          const SizedBox(width: 12),
                          Expanded(child: _TreasuryStatCard(
                            title: context.tr('total_minted'),
                            value: _formatNumber(_supplyStats?['total_minted']),
                            icon: Icons.add_circle_outline,
                            color: const Color(0xFF10B981),
                            isDark: isDark,
                          )),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _TreasuryStatCard(
                            title: context.tr('total_burned'),
                            value: _formatNumber(_supplyStats?['total_burned']),
                            icon: Icons.remove_circle_outline,
                            color: const Color(0xFFEF4444),
                            isDark: isDark,
                          )),
                          const SizedBox(width: 12),
                          Expanded(child: _TreasuryStatCard(
                            title: context.tr('total_rewards'),
                            value: _formatNumber(_supplyStats?['total_rewards_issued']),
                            icon: Icons.card_giftcard,
                            color: const Color(0xFFF59E0B),
                            isDark: isDark,
                          )),
                        ],
                      ),
                    ],
                  )
                : IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _TreasuryStatCard(
                          title: context.tr('circulating_supply'),
                          value: _formatNumber(_supplyStats?['circulating_supply']),
                          icon: Icons.account_balance,
                          color: const Color(0xFF3B82F6),
                          isDark: isDark,
                        )),
                        const SizedBox(width: 12),
                        Expanded(child: _TreasuryStatCard(
                          title: context.tr('total_minted'),
                          value: _formatNumber(_supplyStats?['total_minted']),
                          icon: Icons.add_circle_outline,
                          color: const Color(0xFF10B981),
                          isDark: isDark,
                        )),
                        const SizedBox(width: 12),
                        Expanded(child: _TreasuryStatCard(
                          title: context.tr('total_burned'),
                          value: _formatNumber(_supplyStats?['total_burned']),
                          icon: Icons.remove_circle_outline,
                          color: const Color(0xFFEF4444),
                          isDark: isDark,
                        )),
                        const SizedBox(width: 12),
                        Expanded(child: _TreasuryStatCard(
                          title: context.tr('total_rewards'),
                          value: _formatNumber(_supplyStats?['total_rewards_issued']),
                          icon: Icons.card_giftcard,
                          color: const Color(0xFFF59E0B),
                          isDark: isDark,
                        )),
                      ],
                    ),
                  ),
            const SizedBox(height: 16),
            
            
            // Period Stats Panel
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(_selectedPeriod == 1 ? 'last_day' : 'last_days').replaceAll('{days}', _selectedPeriod.toString()),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.grey[800],
                    ),
                  ),
                  const SizedBox(height: 16),
                  isMobile
                      ? Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _PeriodStatItem(
                                    label: context.tr('period_minted'),
                                    value: '+${_formatNumber(_inflationReport?['summary']?['total_minted'] ?? 0)}',
                                    color: const Color(0xFF10B981),
                                    isDark: isDark,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _PeriodStatItem(
                                    label: context.tr('period_burned'),
                                    value: '-${_formatNumber(_inflationReport?['summary']?['total_burned'] ?? 0)}',
                                    color: const Color(0xFFEF4444),
                                    isDark: isDark,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _PeriodStatItem(
                                    label: context.tr('net_change'),
                                    value: _formatNumber(_inflationReport?['summary']?['net_change'] ?? 0),
                                    color: (_inflationReport?['summary']?['net_change'] ?? 0) >= 0 
                                        ? const Color(0xFF10B981) 
                                        : const Color(0xFFEF4444),
                                    isDark: isDark,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        )
                      : IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _PeriodStatItem(
                                label: context.tr('period_minted'),
                                value: '+${_formatNumber(_inflationReport?['summary']?['total_minted'] ?? 0)}',
                                color: const Color(0xFF10B981),
                                isDark: isDark,
                              )),
                              const SizedBox(width: 16),
                              Expanded(child: _PeriodStatItem(
                                label: context.tr('period_burned'),
                                value: '-${_formatNumber(_inflationReport?['summary']?['total_burned'] ?? 0)}',
                                color: const Color(0xFFEF4444),
                                isDark: isDark,
                              )),
                              const SizedBox(width: 16),
                              Expanded(child: _PeriodStatItem(
                                label: context.tr('net_change'),
                                value: _formatNumber(_inflationReport?['summary']?['net_change'] ?? 0),
                                color: (_inflationReport?['summary']?['net_change'] ?? 0) >= 0 
                                    ? const Color(0xFF10B981) 
                                    : const Color(0xFFEF4444),
                                isDark: isDark,
                              )),
                            ],
                          ),
                        ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PeriodButton extends StatelessWidget {
  const _PeriodButton({
    required this.label,
    required this.days,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int days;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF3B82F6) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : Colors.grey[600],
          ),
        ),
      ),
    );
  }
}

class _TreasuryStatCard extends StatelessWidget {
  const _TreasuryStatCard({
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
    final bool isMobile = MediaQuery.of(context).size.width < 700;
    return Container(
      padding: EdgeInsets.all(isMobile ? 12 : 16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white60 : Colors.grey[600],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            )
          : Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white60 : Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        value,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _PeriodMetric extends StatelessWidget {
  const _PeriodMetric({
    required this.label,
    required this.value,
    required this.color,
    required this.isDark,
  });

  final String label;
  final String value;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white60 : Colors.grey[600],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _EconomicsRow extends StatelessWidget {
  const _EconomicsRow({
    required this.label,
    required this.value,
    required this.isDark,
  });

  final String label;
  final String value;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: isDark ? Colors.white60 : Colors.grey[600],
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : Colors.grey[800],
          ),
        ),
      ],
    );
  }
}

class _PeriodStatItem extends StatelessWidget {
  const _PeriodStatItem({
    required this.label,
    required this.value,
    required this.color,
    required this.isDark,
  });

  final String label;
  final String value;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final bool isMobile = MediaQuery.of(context).size.width < 700;
    return Container(
      padding: EdgeInsets.all(isMobile ? 12 : 16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isMobile ? 11 : 12,
              color: isDark ? Colors.white60 : Colors.grey[600],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: isMobile ? 18 : 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
