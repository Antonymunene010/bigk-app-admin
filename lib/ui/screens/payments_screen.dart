import 'package:flutter/material.dart';

import '../../services/admin_api.dart';
import '../../services/localization_service.dart';
import '../../theme/app_theme.dart';
import '../widgets/admin_buttons.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _statusFilter;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Color _stateColor(String state) {
    switch (state.toLowerCase()) {
      case 'succeeded':
      case 'settled':
      case 'completed':
        return const Color(0xFF10B981);
      case 'pending':
      case 'processing':
        return const Color(0xFFF59E0B);
      case 'failed':
      case 'cancelled':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF6B7280);
    }
  }

  IconData _channelIcon(String channel) {
    switch (channel.toLowerCase()) {
      case 'stripe':
        return Icons.credit_card_rounded;
      case 'duitnow':
        return Icons.qr_code_rounded;
      case 'manual':
        return Icons.edit_rounded;
      default:
        return Icons.payment_rounded;
    }
  }

  String _formatRelativeTime(DateTime timestamp) {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inMinutes < 1) return context.tr('just_now');
    if (diff.inMinutes < 60) return context.tr('min_ago').replaceAll('{m}', diff.inMinutes.toString());
    if (diff.inHours < 24) return context.tr('hr_ago').replaceAll('{h}', diff.inHours.toString());
    if (diff.inDays < 7) return context.tr('day_ago').replaceAll('{d}', diff.inDays.toString());
    return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<PaymentIntentSummary>>(
      future: AdminApi.instance.fetchPaymentIntents(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final allIntents = snapshot.data!;
        
        // Calculate stats
        final totalAmount = allIntents.fold<double>(0, (sum, i) {
          final amt = double.tryParse(i.amount.replaceAll(RegExp(r'[^\d.]'), '')) ?? 0;
          return sum + amt;
        });
        final succeededCount = allIntents.where((i) => 
            i.state.toLowerCase() == 'succeeded' || i.state.toLowerCase() == 'settled').length;
        final pendingCount = allIntents.where((i) => 
            i.state.toLowerCase() == 'pending' || i.state.toLowerCase() == 'processing').length;
        final failedCount = allIntents.where((i) => 
            i.state.toLowerCase() == 'failed' || i.state.toLowerCase() == 'cancelled').length;
        
        // Filter intents
        final intents = _statusFilter == null 
            ? allIntents 
            : allIntents.where((i) => i.state.toLowerCase() == _statusFilter).toList();

        final bool isMobile = MediaQuery.of(context).size.width < 700;
        final bool isMobileCard = MediaQuery.of(context).size.width < 600;

        return Column(
          children: [
            // Header with stats
            Container(
              padding: EdgeInsets.all(MediaQuery.of(context).size.width < 600 ? 16 : 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Action buttons
                  isMobile
                      ? Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            AdminPrimaryButton(
                              onPressed: () {},
                              icon: Icons.sync_rounded,
                              label: context.tr('force_reconcile'),
                            ),
                            AdminSecondaryButton(
                              onPressed: () {},
                              icon: Icons.download_rounded,
                              label: context.tr('export_report'),
                            ),
                            _StatChip(
                              label: context.tr('total'),
                              value: '${totalAmount.toStringAsFixed(0)} KCC',
                              color: Colors.white,
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            AdminPrimaryButton(
                              onPressed: () {},
                              icon: Icons.sync_rounded,
                              label: context.tr('force_reconcile'),
                            ),
                            const SizedBox(width: AdminButtonConstants.spacing),
                            AdminSecondaryButton(
                              onPressed: () {},
                              icon: Icons.download_rounded,
                              label: context.tr('export_report'),
                            ),
                            const Spacer(),
                            // Stats chips
                            _StatChip(
                              label: context.tr('total'),
                              value: '${totalAmount.toStringAsFixed(0)} KCC',
                              color: Colors.white,
                            ),
                          ],
                        ),
                  const SizedBox(height: 24),
                  
                  // Stats cards
                  isMobile
                      ? Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _StatsCard(
                                    title: context.tr('succeeded'),
                                    count: succeededCount,
                                    icon: Icons.check_circle_rounded,
                                    color: const Color(0xFF10B981),
                                    isSelected: _statusFilter == 'succeeded',
                                    onTap: () => setState(() => 
                                        _statusFilter = _statusFilter == 'succeeded' ? null : 'succeeded'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _StatsCard(
                                    title: context.tr('pending_status'),
                                    count: pendingCount,
                                    icon: Icons.schedule_rounded,
                                    color: const Color(0xFFF59E0B),
                                    isSelected: _statusFilter == 'pending',
                                    onTap: () => setState(() => 
                                        _statusFilter = _statusFilter == 'pending' ? null : 'pending'),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _StatsCard(
                                    title: context.tr('failed'),
                                    count: failedCount,
                                    icon: Icons.error_rounded,
                                    color: const Color(0xFFEF4444),
                                    isSelected: _statusFilter == 'failed',
                                    onTap: () => setState(() => 
                                        _statusFilter = _statusFilter == 'failed' ? null : 'failed'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(
                              child: _StatsCard(
                                title: context.tr('succeeded'),
                                count: succeededCount,
                                icon: Icons.check_circle_rounded,
                                color: const Color(0xFF10B981),
                                isSelected: _statusFilter == 'succeeded',
                                onTap: () => setState(() => 
                                    _statusFilter = _statusFilter == 'succeeded' ? null : 'succeeded'),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _StatsCard(
                                title: context.tr('pending_status'),
                                count: pendingCount,
                                icon: Icons.schedule_rounded,
                                color: const Color(0xFFF59E0B),
                                isSelected: _statusFilter == 'pending',
                                onTap: () => setState(() => 
                                    _statusFilter = _statusFilter == 'pending' ? null : 'pending'),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _StatsCard(
                                title: context.tr('failed'),
                                count: failedCount,
                                icon: Icons.error_rounded,
                                color: const Color(0xFFEF4444),
                                isSelected: _statusFilter == 'failed',
                                onTap: () => setState(() => 
                                    _statusFilter = _statusFilter == 'failed' ? null : 'failed'),
                              ),
                            ),
                          ],
                        ),
                ],
              ),
            ),
            
            // Payments list
            Expanded(
              child: intents.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.payment_rounded,
                            size: 64,
                            color: Theme.of(context).brightness == Brightness.dark 
                                ? Colors.white.withValues(alpha: 0.2) 
                                : AdminColors.lightBorder,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _statusFilter != null 
                                ? context.tr('no_payments_status').replaceAll('{status}', _statusFilter!)
                                : context.tr('no_payments'),
                            style: TextStyle(
                              color: Theme.of(context).brightness == Brightness.dark 
                                  ? Colors.white54 
                                  : AdminColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      itemCount: intents.length,
                      itemBuilder: (context, index) {
                        final intent = intents[index];
                        return _PaymentCard(
                          intent: intent,
                          stateColor: _stateColor(intent.state),
                          channelIcon: _channelIcon(intent.channel),
                          relativeTime: _formatRelativeTime(intent.updatedAt),
                          onTap: () => _showPaymentDetails(intent),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  void _showPaymentDetails(PaymentIntentSummary intent) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final color = _stateColor(intent.state);
        return SingleChildScrollView(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: 24 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(_channelIcon(intent.channel), color: color, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('payment_channel').replaceAll('{channel}', intent.channel),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            intent.state,
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    intent.amount,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Divider(color: Theme.of(context).brightness == Brightness.dark ? Colors.white12 : AdminColors.lightBorder),
              const SizedBox(height: 16),
              // User info
              if (intent.userName != null || intent.userHandle != null) ...[
                _DetailRow(label: context.tr('user'), value: intent.userName ?? 'Unknown'),
                if (intent.userHandle != null)
                  _DetailRow(label: 'Handle', value: '@${intent.userHandle}'),
              ],
              _DetailRow(label: 'Intent ID', value: intent.id),
              _DetailRow(label: 'Channel', value: intent.channel),
              _DetailRow(label: 'Status', value: intent.state),
              _DetailRow(label: 'Amount', value: intent.amount),
              _DetailRow(
                label: 'Last Updated',
                value: '${intent.updatedAt.day}/${intent.updatedAt.month}/${intent.updatedAt.year} '
                    '${intent.updatedAt.hour.toString().padLeft(2, '0')}:'
                    '${intent.updatedAt.minute.toString().padLeft(2, '0')}',
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Builder(
                      builder: (ctx) {
                        final isDark = Theme.of(ctx).brightness == Brightness.dark;
                        return OutlinedButton.icon(
                          onPressed: () {},
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Retry'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: isDark ? Colors.white70 : AdminColors.lightTextPrimary,
                            side: BorderSide(color: isDark ? Colors.white24 : AdminColors.lightBorder),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.receipt_long_rounded),
                      label: const Text('View Receipt'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF3B82F6),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
              // Cancel option for pending payments
              if (intent.state.toLowerCase() == 'pending' || intent.state.toLowerCase() == 'processing') ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.pop(context);
                      try {
                        await AdminApi.instance.cancelPaymentIntent(intent.id);
                        if (mounted) {
                          setState(() {}); // Trigger rebuild to refresh data
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Payment cancelled and deleted'), backgroundColor: Colors.green),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed to cancel: $e'), backgroundColor: Colors.red),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.cancel_outlined, color: Colors.red),
                    label: const Text('Cancel Payment', style: TextStyle(color: Colors.red)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
              // Refund option for succeeded payments
              if (intent.state.toLowerCase() == 'succeeded' || intent.state.toLowerCase() == 'settled') ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _showRefundDialog(intent);
                    },
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: const Text('Issue Refund'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _showRefundDialog(PaymentIntentSummary intent) {
    final amountController = TextEditingController();
    final reasonController = TextEditingController();
    bool fullRefund = true;
    bool loading = false;

    // Parse original amount
    final originalAmount = double.tryParse(
      intent.amount.replaceAll(RegExp(r'[^\\d.]'), ''),
    ) ?? 0;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.receipt_long_outlined, color: Colors.orange),
              ),
              const SizedBox(width: 12),
              const Text('Issue Refund'),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.blue),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Original payment: ${intent.amount}',
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  value: fullRefund,
                  onChanged: (v) => setDialogState(() => fullRefund = v ?? true),
                  title: const Text('Full Refund'),
                  subtitle: Text('Refund ${intent.amount}'),
                  contentPadding: EdgeInsets.zero,
                ),
                if (!fullRefund) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: amountController,
                    decoration: InputDecoration(
                      labelText: 'Partial Amount (\$)',
                      hintText: 'Max: \$${originalAmount.toStringAsFixed(2)}',
                      prefixIcon: const Icon(Icons.monetization_on_outlined),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ],
                const SizedBox(height: 16),
                TextField(
                  controller: reasonController,
                  decoration: const InputDecoration(
                    labelText: 'Reason for Refund *',
                    hintText: 'e.g., Customer request, Order not fulfilled',
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: loading ? null : () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              onPressed: loading
                  ? null
                  : () async {
                      if (reasonController.text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please provide a reason')),
                        );
                        return;
                      }
                      
                      final refundAmount = fullRefund
                          ? originalAmount
                          : (double.tryParse(amountController.text) ?? 0);
                      
                      if (refundAmount <= 0 || refundAmount > originalAmount) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Invalid amount. Max: ${originalAmount.toStringAsFixed(2)}')),
                        );
                        return;
                      }
                      
                      setDialogState(() => loading = true);
                      try {
                        await AdminApi.instance.processRefund(
                          paymentIntentId: intent.id,
                          amount: refundAmount,
                          reason: reasonController.text,
                        );
                        if (context.mounted) Navigator.pop(context);
                        if (mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text('Refund of \$${refundAmount.toStringAsFixed(2)} processed'),
                              backgroundColor: Colors.green,
                            ),
                          );
                          setState(() {}); // Refresh list
                        }
                      } catch (e) {
                        setDialogState(() => loading = false);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              icon: loading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.check),
              label: const Text('Process Refund'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(color: color.withValues(alpha: 0.7), fontSize: 13),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _StatsCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isMobile = MediaQuery.of(context).size.width < 700;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.all(isMobile ? 12 : 20),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.15) : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(icon, color: color, size: 18),
                      ),
                      const Spacer(),
                      Text(
                        count.toString(),
                        style: TextStyle(
                          color: color,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Builder(
                    builder: (ctx) {
                      final isDark = Theme.of(ctx).brightness == Brightness.dark;
                      return Text(
                        title,
                        style: TextStyle(
                          color: isDark ? Colors.white.withValues(alpha: 0.7) : AdminColors.lightTextSecondary,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      );
                    },
                  ),
                ],
              )
            : Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: color, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Builder(
                          builder: (ctx) {
                            final isDark = Theme.of(ctx).brightness == Brightness.dark;
                            return Text(
                              title,
                              style: TextStyle(
                                color: isDark ? Colors.white.withValues(alpha: 0.7) : AdminColors.lightTextSecondary,
                                fontSize: 13,
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 4),
                        Text(
                          count.toString(),
                          style: TextStyle(
                            color: color,
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  final PaymentIntentSummary intent;
  final Color stateColor;
  final IconData channelIcon;
  final String relativeTime;
  final VoidCallback onTap;

  const _PaymentCard({
    required this.intent,
    required this.stateColor,
    required this.channelIcon,
    required this.relativeTime,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isMobileCard = MediaQuery.of(context).size.width < 600;

    String cleanAmount(String rawAmount, bool short) {
      String cleaned = rawAmount.replaceAll('KCC Coins', short ? 'KCC' : 'KCC Coins');
      final regExp = RegExp(r'([-+]?\d+\.?\d*)');
      cleaned = cleaned.replaceAllMapped(regExp, (match) {
        final val = double.tryParse(match[1]!) ?? 0.0;
        String formatted = val.toStringAsFixed(4);
        if (formatted.contains('.')) {
          formatted = formatted.replaceAll(RegExp(r'0+$'), '');
          if (formatted.endsWith('.')) {
            formatted = formatted.substring(0, formatted.length - 1);
          }
        }
        return formatted;
      });
      return cleaned;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor = isDark ? Colors.white.withValues(alpha: 0.5) : AdminColors.lightTextSecondary;

    final Widget channelIconWidget = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: stateColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(channelIcon, color: stateColor, size: 24),
    );

    final Widget stateBadgeWidget = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: stateColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        intent.state,
        style: TextStyle(
          color: stateColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    final Widget chevronWidget = Icon(
      Icons.chevron_right_rounded,
      color: isDark ? Colors.white.withValues(alpha: 0.3) : AdminColors.lightBorder,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: isMobileCard
              ? Row(
                  children: [
                    channelIconWidget,
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                intent.channel,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                cleanAmount(intent.amount, true),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              stateBadgeWidget,
                              const Spacer(),
                              Text(
                                relativeTime,
                                style: TextStyle(
                                  color: secondaryColor,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          if (intent.userName != null || intent.userHandle != null)
                            Row(
                              children: [
                                Icon(Icons.person_outline, size: 14, color: isDark ? Colors.white.withValues(alpha: 0.5) : AdminColors.lightTextSecondary),
                                const SizedBox(width: 4),
                                Text(
                                  intent.userName ?? intent.userHandle ?? 'Unknown',
                                  style: TextStyle(
                                    color: isDark ? Colors.white.withValues(alpha: 0.7) : AdminColors.lightTextSecondary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    chevronWidget,
                  ],
                )
              : Row(
                  children: [
                    channelIconWidget,
                    const SizedBox(width: 16),
                    
                    // Details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                intent.channel,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(width: 8),
                              stateBadgeWidget,
                            ],
                          ),
                          const SizedBox(height: 6),
                          // User info
                          if (intent.userName != null || intent.userHandle != null)
                            Row(
                              children: [
                                Icon(Icons.person_outline, size: 14, color: isDark ? Colors.white.withValues(alpha: 0.5) : AdminColors.lightTextSecondary),
                                const SizedBox(width: 4),
                                Text(
                                  intent.userName ?? intent.userHandle ?? 'Unknown',
                                  style: TextStyle(
                                    color: isDark ? Colors.white.withValues(alpha: 0.7) : AdminColors.lightTextSecondary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                if (intent.userHandle != null) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    '@${intent.userHandle}',
                                    style: TextStyle(
                                      color: isDark ? Colors.white.withValues(alpha: 0.4) : AdminColors.lightTextSecondary.withValues(alpha: 0.7),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            )
                          else
                            Text(
                              intent.id,
                              style: TextStyle(
                                color: secondaryColor,
                                fontSize: 12,
                                fontFamily: 'monospace',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    
                    // Amount and time
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          cleanAmount(intent.amount, false),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          relativeTime,
                          style: TextStyle(
                            color: secondaryColor,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(width: 8),
                    chevronWidget,
                  ],
                ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.white.withValues(alpha: 0.5) : AdminColors.lightTextSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
