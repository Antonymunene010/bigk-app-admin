import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/admin_api.dart';
import '../../theme/app_theme.dart';

class SupportSubmissionsScreen extends StatefulWidget {
  const SupportSubmissionsScreen({super.key});

  @override
  State<SupportSubmissionsScreen> createState() =>
      _SupportSubmissionsScreenState();
}

class _SupportSubmissionsScreenState extends State<SupportSubmissionsScreen> {
  List<Map<String, dynamic>> _submissions = [];
  Map<String, dynamic>? _stats;
  bool _isLoading = true;
  String _statusFilter = 'all';
  String _typeFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        AdminApi.instance.fetchSupportSubmissions(
          status: _statusFilter,
          type: _typeFilter,
        ),
        AdminApi.instance.getSupportSubmissionStats(),
      ]);
      if (mounted) {
        setState(() {
          _submissions = results[0] as List<Map<String, dynamic>>;
          _stats = results[1] as Map<String, dynamic>;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateStatus(int id, String status) async {
    await AdminApi.instance.updateSupportSubmissionStatus(id, status);
    await _loadData();
  }

  Future<void> _deleteSubmission(Map<String, dynamic> item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete feedback?'),
        content: const Text(
          'This feedback submission will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await AdminApi.instance.deleteSupportSubmission(item['id'] as int);
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? AdminColors.darkBackground
          : AdminColors.lightBackground,
      body: Column(
        children: [
          _buildHeader(isDark),
          if (_stats != null) _buildStats(isDark),
          _buildFilters(isDark),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _buildSubmissionsList(isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          const Icon(
            Icons.forum_outlined,
            size: 28,
            color: AdminColors.primaryBlue,
          ),
          const SizedBox(width: 12),
          Text(
            'Support & Feedback',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : AdminColors.lightTextPrimary,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: _loadData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
    );
  }

  Widget _buildStats(bool isDark) {
    final bool isMobile = MediaQuery.of(context).size.width < 700;

    final cardTotal = _statCard('Total', _stats!['total'] ?? 0, AdminColors.primaryBlue, isDark);
    final cardNew = _statCard('New', _stats!['new'] ?? 0, Colors.orange, isDark);
    final cardReviewing = _statCard('Reviewing', _stats!['reviewing'] ?? 0, Colors.blue, isDark);
    final cardResolved = _statCard('Resolved', _stats!['resolved'] ?? 0, Colors.green, isDark);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: isMobile
          ? Column(
              children: [
                Row(
                  children: [
                    cardTotal,
                    const SizedBox(width: 16),
                    cardNew,
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    cardReviewing,
                    const SizedBox(width: 16),
                    cardResolved,
                  ],
                ),
              ],
            )
          : Row(
              children: [
                cardTotal,
                const SizedBox(width: 16),
                cardNew,
                const SizedBox(width: 16),
                cardReviewing,
                const SizedBox(width: 16),
                cardResolved,
              ],
            ),
    );
  }

  Widget _statCard(String label, dynamic value, Color color, bool isDark) {
    return Expanded(
      child: Card(
        color: isDark ? AdminColors.cardSurface : Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: isDark
                      ? Colors.white70
                      : AdminColors.lightTextSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$value',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilters(bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          _filterDropdown(
            value: _statusFilter,
            items: const {
              'all': 'All statuses',
              'new': 'New',
              'reviewing': 'Reviewing',
              'resolved': 'Resolved',
            },
            onChanged: (value) {
              setState(() => _statusFilter = value);
              _loadData();
            },
          ),
          const SizedBox(width: 12),
          _filterDropdown(
            value: _typeFilter,
            items: const {
              'all': 'All types',
              'feedback': 'Feedback',
              'support': 'Support',
              'bug': 'Bug',
              'idea': 'Idea',
            },
            onChanged: (value) {
              setState(() => _typeFilter = value);
              _loadData();
            },
          ),
        ],
      ),
    );
  }

  Widget _filterDropdown({
    required String value,
    required Map<String, String> items,
    required ValueChanged<String> onChanged,
  }) {
    return DropdownButton<String>(
      value: value,
      items: items.entries
          .map(
            (entry) =>
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
          )
          .toList(),
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  }

  Widget _buildSubmissionsList(bool isDark) {
    if (_submissions.isEmpty) {
      return Center(
        child: Text(
          'No feedback submissions found.',
          style: TextStyle(
            color: isDark ? Colors.white70 : AdminColors.lightTextSecondary,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      itemCount: _submissions.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) =>
          _submissionCard(_submissions[index], isDark),
    );
  }

  Widget _submissionCard(Map<String, dynamic> item, bool isDark) {
    final wallet = item['wallet'] as Map<String, dynamic>?;
    final createdAt = DateTime.tryParse(item['created_at']?.toString() ?? '');
    final status = item['status']?.toString() ?? 'new';
    final rating = item['rating'];

    return Card(
      color: isDark ? AdminColors.cardSurface : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _chip(
                            _typeLabel(item['type']?.toString()),
                            _typeColor(item['type']?.toString()),
                          ),
                          _chip(status, _statusColor(status)),
                          if (rating != null)
                            _chip('$rating ★', Colors.amber.shade700),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        item['subject']?.toString() ?? 'Feedback',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? Colors.white
                              : AdminColors.lightTextPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Delete feedback',
                      onPressed: () => _deleteSubmission(item),
                      icon: const Icon(Icons.delete_outline),
                      color: Colors.redAccent,
                    ),
                    const SizedBox(width: 8),
                    DropdownButton<String>(
                      value: status,
                      items: const [
                        DropdownMenuItem(value: 'new', child: Text('New')),
                        DropdownMenuItem(
                          value: 'reviewing',
                          child: Text('Reviewing'),
                        ),
                        DropdownMenuItem(
                          value: 'resolved',
                          child: Text('Resolved'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null)
                          _updateStatus(item['id'] as int, value);
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              item['message']?.toString() ?? '',
              style: TextStyle(
                color: isDark ? Colors.white70 : AdminColors.lightTextSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _meta(
                  Icons.person_outline,
                  wallet?['display_name']?.toString() ??
                      wallet?['handle']?.toString() ??
                      'Unknown user',
                  isDark,
                ),
                _meta(
                  Icons.email_outlined,
                  item['contact_email']?.toString() ??
                      wallet?['email']?.toString() ??
                      'No email',
                  isDark,
                ),
                if (createdAt != null)
                  _meta(
                    Icons.schedule,
                    DateFormat('MMM d, y • HH:mm').format(createdAt),
                    isDark,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text, bool isDark) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 16,
          color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
          ),
        ),
      ],
    );
  }

  Color _statusColor(String status) {
    return switch (status) {
      'resolved' => Colors.green,
      'reviewing' => AdminColors.primaryBlue,
      _ => Colors.orange,
    };
  }

  String _typeLabel(String? type) {
    return switch (type) {
      'support' => 'Support',
      'bug' => 'Bug',
      'idea' => 'Idea',
      _ => 'Feedback',
    };
  }

  Color _typeColor(String? type) {
    return switch (type) {
      'support' => Colors.indigo,
      'bug' => Colors.redAccent,
      'idea' => Colors.purple,
      _ => AdminColors.primaryBlue,
    };
  }
}
