import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/admin_api.dart';
import '../../services/localization_service.dart';
import '../../theme/app_theme.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String? _typeFilter;
  final searchController = TextEditingController();
  final userIdEmailController = TextEditingController();
  final minAmountController = TextEditingController();
  final maxAmountController = TextEditingController();
  DateTimeRange? _dateRange;
  bool _showAdvancedFilters = false;
  Timer? _debounce;

  @override
  void dispose() {
    searchController.dispose();
    userIdEmailController.dispose();
    minAmountController.dispose();
    maxAmountController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      setState(() {});
    });
  }

  void _clearDateRange() {
    setState(() {
      _dateRange = null;
    });
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _dateRange,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: const Color(0xFFF59E0B),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _dateRange) {
      setState(() {
        _dateRange = picked;
      });
    }
  }

  Color _typeColor(String type) {
    switch (type) {
      case 'mint':
        return const Color(0xFF10B981); // Green for purchases
      case 'spend':
      case 'redemption':
        return const Color(0xFFEF4444); // Red for spending
      case 'reward':
        return const Color(0xFFF59E0B); // Orange for rewards
      case 'transfer':
        return const Color(0xFF3B82F6); // Blue for transfers
      default:
        return const Color(0xFF6B7280);
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'mint':
        return Icons.add_card_rounded;
      case 'spend':
      case 'redemption':
        return Icons.shopping_bag_rounded;
      case 'reward':
        return Icons.emoji_events_rounded;
      case 'transfer':
        return Icons.swap_horiz_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }

  String _formatRelativeTime(DateTime timestamp) {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inMinutes < 1) return context.tr('just_now');
    if (diff.inMinutes < 60) return '${diff.inMinutes}${context.tr('m_ago')}';
    if (diff.inHours < 24) return '${diff.inHours}${context.tr('h_ago')}';
    if (diff.inDays < 7) return '${diff.inDays}${context.tr('d_ago')}';
    return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isMobile = MediaQuery.of(context).size.width < 600;
    return Container(
      color: isDark ? AdminColors.darkBackground : AdminColors.lightBackground,
      child: FutureBuilder<List<AdminTransactionSummary>>(
        future: AdminApi.instance.fetchTransactions(
          search: searchController.text,
          type: _typeFilter,
          fromDate: _dateRange != null ? DateFormat('yyyy-MM-dd').format(_dateRange!.start) : null,
          toDate: _dateRange != null ? DateFormat('yyyy-MM-dd').format(_dateRange!.end) : null,
          userIdEmail: userIdEmailController.text,
          minAmount: double.tryParse(minAmountController.text),
          maxAmount: double.tryParse(maxAmountController.text),
        ),
        builder: (context, snapshot) {
          // Show loading indicator while waiting
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          // Handle error state
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(
                    'Failed to load transactions',
                    style: TextStyle(
                      color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    snapshot.error.toString(),
                    style: TextStyle(
                      color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => setState(() {}),
                    icon: const Icon(Icons.refresh),
                    label: Text(context.tr('retry')),
                  ),
                ],
              ),
            );
          }
          
          // Get data (may be empty list)
          final transactions = snapshot.data ?? [];
          return Padding(
            padding: EdgeInsets.all(MediaQuery.of(context).size.width < 600 ? 16 : 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                isMobile
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              ChoiceChip(
                                label: Text(context.tr('all')),
                                selected: _typeFilter == null,
                                onSelected: (_) => setState(() => _typeFilter = null),
                              ),
                              for (final type in ['mint', 'spend', 'reward'])
                                ChoiceChip(
                                  label: Text(context.tr('tx_type_$type')),
                                  selected: _typeFilter == type,
                                  onSelected: (_) => setState(() => _typeFilter = type),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: ElevatedButton.icon(
                              onPressed: _showManualTransactionDialog,
                              icon: const Icon(Icons.add),
                              label: Text(context.tr('transactions')),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFF59E0B),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              ChoiceChip(
                                label: Text(context.tr('all')),
                                selected: _typeFilter == null,
                                onSelected: (_) => setState(() => _typeFilter = null),
                              ),
                              for (final type in ['mint', 'spend', 'reward'])
                                ChoiceChip(
                                  label: Text(context.tr('tx_type_$type')),
                                  selected: _typeFilter == type,
                                  onSelected: (_) => setState(() => _typeFilter = type),
                                ),
                            ],
                          ),
                          const Spacer(),
                          ElevatedButton.icon(
                            onPressed: _showManualTransactionDialog,
                            icon: const Icon(Icons.add),
                            label: Text(context.tr('transactions')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF59E0B),
                            ),
                          ),
                        ],
                      ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: searchController,
                        onChanged: _onSearchChanged,
                        decoration: InputDecoration(
                          hintText: '${context.tr('search')} ${context.tr('transactions').toLowerCase()}...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    searchController.clear();
                                    setState(() {});
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    TextButton.icon(
                      onPressed: _selectDateRange,
                      icon: const Icon(Icons.date_range, color: Color(0xFFF59E0B)),
                      label: Text(
                        _dateRange == null
                            ? context.tr('date_range')
                            : '${DateFormat('MM/dd').format(_dateRange!.start)} - ${DateFormat('MM/dd').format(_dateRange!.end)}',
                        style: const TextStyle(color: Color(0xFFF59E0B)),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: const Color(0xFFF59E0B).withValues(alpha: 0.5)),
                        ),
                      ),
                    ),
                    if (_dateRange != null) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.clear, color: Colors.redAccent),
                        onPressed: _clearDateRange,
                        tooltip: 'Clear Date Filter',
                      ),
                    ],
                    const SizedBox(width: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: _showAdvancedFilters
                            ? const Color(0xFFF59E0B).withValues(alpha: 0.15)
                            : (isDark ? Colors.white10 : const Color(0xFFF1F5F9)),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _showAdvancedFilters
                              ? const Color(0xFFF59E0B)
                              : Colors.transparent,
                        ),
                      ),
                      child: IconButton(
                        icon: Icon(
                          _showAdvancedFilters ? Icons.tune : Icons.tune_outlined,
                          color: _showAdvancedFilters ? const Color(0xFFF59E0B) : (isDark ? Colors.white70 : AdminColors.lightTextSecondary),
                        ),
                        onPressed: () {
                          setState(() {
                            _showAdvancedFilters = !_showAdvancedFilters;
                          });
                        },
                        tooltip: context.tr('advanced_filters'),
                      ),
                    ),
                  ],
                ),
                if (_showAdvancedFilters) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AdminColors.cardSurface : AdminColors.lightCardSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isDark ? Colors.white10 : AdminTheme.cardBorderColor(context),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.filter_list_rounded, color: Color(0xFFF59E0B), size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  context.tr('advanced_filters'),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                                  ),
                                ),
                              ],
                            ),
                            if (userIdEmailController.text.isNotEmpty ||
                                minAmountController.text.isNotEmpty ||
                                maxAmountController.text.isNotEmpty)
                              TextButton.icon(
                                onPressed: () {
                                  setState(() {
                                    userIdEmailController.clear();
                                    minAmountController.clear();
                                    maxAmountController.clear();
                                  });
                                },
                                icon: const Icon(Icons.clear_all, size: 16),
                                label: Text(context.tr('clear_filters')),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  foregroundColor: Colors.redAccent,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (isMobile)
                          Column(
                            children: [
                              TextField(
                                controller: userIdEmailController,
                                onChanged: _onSearchChanged,
                                decoration: InputDecoration(
                                  labelText: context.tr('user_id_email'),
                                  hintText: 'Enter ID or Email...',
                                  prefixIcon: const Icon(Icons.person_outline),
                                  suffixIcon: userIdEmailController.text.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear),
                                          onPressed: () {
                                            userIdEmailController.clear();
                                            setState(() {});
                                          },
                                        )
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: minAmountController,
                                      onChanged: _onSearchChanged,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      decoration: InputDecoration(
                                        labelText: context.tr('min_amount'),
                                        hintText: '0.00',
                                        prefixIcon: const Icon(Icons.arrow_downward),
                                        suffixIcon: minAmountController.text.isNotEmpty
                                            ? IconButton(
                                                icon: const Icon(Icons.clear),
                                                onPressed: () {
                                                  minAmountController.clear();
                                                  setState(() {});
                                                },
                                              )
                                            : null,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      controller: maxAmountController,
                                      onChanged: _onSearchChanged,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      decoration: InputDecoration(
                                        labelText: context.tr('max_amount'),
                                        hintText: 'Any',
                                        prefixIcon: const Icon(Icons.arrow_upward),
                                        suffixIcon: maxAmountController.text.isNotEmpty
                                            ? IconButton(
                                                icon: const Icon(Icons.clear),
                                                onPressed: () {
                                                  maxAmountController.clear();
                                                  setState(() {});
                                                },
                                              )
                                            : null,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          )
                        else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: userIdEmailController,
                                  onChanged: _onSearchChanged,
                                  decoration: InputDecoration(
                                    labelText: context.tr('user_id_email'),
                                    hintText: 'Enter ID or Email...',
                                    prefixIcon: const Icon(Icons.person_outline),
                                    suffixIcon: userIdEmailController.text.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(Icons.clear),
                                            onPressed: () {
                                              userIdEmailController.clear();
                                              setState(() {});
                                            },
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: minAmountController,
                                  onChanged: _onSearchChanged,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  decoration: InputDecoration(
                                    labelText: context.tr('min_amount'),
                                    hintText: '0.00',
                                    prefixIcon: const Icon(Icons.arrow_downward),
                                    suffixIcon: minAmountController.text.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(Icons.clear),
                                            onPressed: () {
                                              minAmountController.clear();
                                              setState(() {});
                                            },
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: maxAmountController,
                                  onChanged: _onSearchChanged,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  decoration: InputDecoration(
                                    labelText: context.tr('max_amount'),
                                    hintText: 'Any',
                                    prefixIcon: const Icon(Icons.arrow_upward),
                                    suffixIcon: maxAmountController.text.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(Icons.clear),
                                            onPressed: () {
                                              maxAmountController.clear();
                                              setState(() {});
                                            },
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Expanded(
                  child: transactions.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.receipt_long_outlined,
                                size: 64,
                                color: isDark ? Colors.white24 : Colors.black12,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                context.tr('no_transactions_found'),
                                style: TextStyle(
                                  color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          itemCount: transactions.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final tx = transactions[index];
                            final color = _typeColor(tx.type);
                            final icon = _typeIcon(tx.type);
                            return InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => _showDetails(tx),
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: isDark ? AdminColors.cardSurface : AdminColors.lightCardSurface,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      height: 48,
                                      width: 48,
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Icon(icon, color: color, size: 24),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            tx.description,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 15,
                                              color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: color.withValues(alpha: 0.1),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  tx.channel,
                                                  style: TextStyle(
                                                    color: color,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                tx.counterparty,
                                                style: TextStyle(
                                                  color: isDark ? Colors.white60 : AdminColors.lightTextSecondary,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${tx.amount} K∘',
                                          style: TextStyle(
                                            color: color,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 16,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _formatRelativeTime(tx.timestamp),
                                          style: TextStyle(
                                            color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showDetails(AdminTransactionSummary tx) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(tx.id, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  Chip(label: Text(tx.status)),
                ],
              ),
              const SizedBox(height: 12),
              _detailRow(context.tr('counterparty'), tx.counterparty),
              _detailRow(context.tr('channel'), tx.channel),
              _detailRow(context.tr('reference'), tx.reference),
              _detailRow(context.tr('amount'), tx.amount),
              _detailRow(context.tr('timestamp'), tx.timestamp.toString()),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _showReverseTransactionDialog(tx),
                    icon: const Icon(Icons.undo, size: 18, color: Colors.orange),
                    label: Text(context.tr('reverse'), style: const TextStyle(color: Colors.orange)),
                  ),
                  TextButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.download_outlined),
                    label: Text(context.tr('export_receipt')),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showManualTransactionDialog() {
    final walletController = TextEditingController();
    final amountController = TextEditingController();
    final referenceController = TextEditingController();
    String type = 'reward';
    bool loading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.add_card, color: Color(0xFFF59E0B)),
              ),
              const SizedBox(width: 12),
              Text(context.tr('create_manual_transaction')),
            ],
          ),
          content: Container(
            width: MediaQuery.of(context).size.width * 0.95,
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: type,
                  decoration: InputDecoration(labelText: context.tr('transaction_type')),
                  items: [
                    DropdownMenuItem(value: 'reward', child: Text(context.tr('reward_mint'))),
                    DropdownMenuItem(value: 'debit', child: Text(context.tr('debit_take'))),
                  ],
                  onChanged: (v) => setDialogState(() => type = v ?? 'reward'),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: walletController,
                  decoration: InputDecoration(
                    labelText: context.tr('wallet_id_or_handle'),
                    hintText: context.tr('wallet_id_hint'),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: amountController,
                  decoration: InputDecoration(
                    labelText: context.tr('amount_kcc'),
                    prefixIcon: const Icon(Icons.monetization_on_outlined),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: referenceController,
                  decoration: InputDecoration(
                    labelText: context.tr('reference_reason'),
                    hintText: context.tr('reference_hint'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: loading ? null : () => Navigator.pop(context),
              child: Text(context.tr('cancel')),
            ),
            ElevatedButton.icon(
              onPressed: loading
                  ? null
                  : () async {
                      if (walletController.text.isEmpty ||
                          amountController.text.isEmpty ||
                          referenceController.text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(context.tr('fill_required_fields'))),
                        );
                        return;
                      }
                      setDialogState(() => loading = true);
                      try {
                        await AdminApi.instance.createManualTransaction(
                          walletIdentifier: walletController.text,
                          amount: double.parse(amountController.text),
                          type: type,
                          reference: referenceController.text,
                        );
                        if (context.mounted) Navigator.pop(context);
                        if (mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(content: Text(context.tr('transaction_created_success')), backgroundColor: Colors.green),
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
              icon: loading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.check),
              label: Text(context.tr('create')),
            ),
          ],
        ),
      ),
    );
  }

  void _showReverseTransactionDialog(AdminTransactionSummary tx) {
    final reasonController = TextEditingController();
    bool loading = false;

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
                child: const Icon(Icons.undo, color: Colors.orange),
              ),
              const SizedBox(width: 12),
              Text(context.tr('reverse_transaction')),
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
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          context.tr('reverse_transaction_warning').replaceAll('{amount}', tx.amount),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text('${context.tr('transaction_id_label')}: ${tx.id}', style: const TextStyle(fontWeight: FontWeight.w500)),
                Text(context.tr('counterparty') + ': ${tx.counterparty}'),
                Text(context.tr('original_amount') + ': ${tx.amount}'),
                const SizedBox(height: 16),
                TextField(
                  controller: reasonController,
                  decoration: InputDecoration(
                    labelText: context.tr('reason_reversal'),
                    hintText: context.tr('reason_reversal_hint'),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: loading ? null : () => Navigator.pop(context),
              child: Text(context.tr('cancel')),
            ),
            ElevatedButton.icon(
              onPressed: loading
                  ? null
                  : () async {
                      if (reasonController.text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(context.tr('provide_reason'))),
                        );
                        return;
                      }
                      setDialogState(() => loading = true);
                      try {
                        await AdminApi.instance.reverseTransaction(
                          tx.id,
                          reason: reasonController.text,
                        );
                        if (context.mounted) Navigator.pop(context);
                        if (Navigator.of(this.context).canPop()) Navigator.pop(this.context);
                        if (mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(content: Text(context.tr('transaction_reversed_success')), backgroundColor: Colors.green),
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
                  : const Icon(Icons.undo),
              label: Text(context.tr('reverse_transaction')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 130, child: Text(label, style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.white54 : AdminColors.lightTextSecondary))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
