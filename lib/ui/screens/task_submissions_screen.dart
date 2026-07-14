import 'package:flutter/material.dart';
import '../../config/api_config.dart';
import '../../services/admin_api.dart';
import '../../services/localization_service.dart';
import '../../theme/app_theme.dart';

class TaskSubmissionsScreen extends StatefulWidget {
  const TaskSubmissionsScreen({super.key});

  @override
  State<TaskSubmissionsScreen> createState() => _TaskSubmissionsScreenState();
}

class _TaskSubmissionsScreenState extends State<TaskSubmissionsScreen> {
  List<Map<String, dynamic>> _submissions = [];
  Map<String, dynamic>? _stats;
  bool _isLoading = true;
  String _statusFilter = 'pending';
  Set<int> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        AdminApi.instance.fetchTaskSubmissions(status: _statusFilter),
        AdminApi.instance.getTaskSubmissionStats(),
      ]);
      if (mounted) {
        setState(() {
          _submissions = results[0] as List<Map<String, dynamic>>;
          _stats = results[1] as Map<String, dynamic>;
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

    return Scaffold(
      backgroundColor: isDark ? AdminColors.darkBackground : AdminColors.lightBackground,
      body: Column(
        children: [
          _buildHeader(isDark),
          if (_stats != null) _buildStats(isDark),
          _buildFilters(isDark),
          if (_statusFilter == 'pending' && _selectedIds.isNotEmpty)
            _buildBulkActions(isDark),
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
    return Container(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          Icon(Icons.pending_actions, size: 28, color: AdminColors.primaryBlue),
          const SizedBox(width: 12),
          Text(
            context.tr('task_submissions'),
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
            tooltip: context.tr('refresh'),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(bool isDark) {
    final bool isMobile = MediaQuery.of(context).size.width < 600;
    final cards = [
      _statCard(context.tr('pending'), _stats!['pending'] ?? 0, Colors.orange, isDark),
      _statCard(context.tr('approved'), _stats!['approved'] ?? 0, Colors.green, isDark),
      _statCard(context.tr('rejected'), _stats!['rejected'] ?? 0, Colors.red, isDark),
      _statCard(context.tr('today'), _stats!['today'] ?? 0, AdminColors.primaryBlue, isDark),
    ];

    if (isMobile) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: cards[0]),
                const SizedBox(width: 12),
                Expanded(child: cards[1]),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: cards[2]),
                const SizedBox(width: 12),
                Expanded(child: cards[3]),
              ],
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: cards.expand((card) => [Expanded(child: card), const SizedBox(width: 16)]).toList()..removeLast(),
      ),
    );
  }

  Widget _statCard(String label, int value, Color color, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$value',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color),
            ),
            Text(label, style: TextStyle(color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters(bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'pending', label: Text(context.tr('pending'))),
              ButtonSegment(value: 'approved', label: Text(context.tr('approved'))),
              ButtonSegment(value: 'rejected', label: Text(context.tr('rejected'))),
              ButtonSegment(value: 'all', label: Text(context.tr('all'))),
            ],
            selected: {_statusFilter},
            onSelectionChanged: (v) {
              setState(() {
                _statusFilter = v.first;
                _selectedIds.clear();
              });
              _loadData();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBulkActions(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      color: AdminColors.primaryBlue.withOpacity(0.1),
      child: Row(
        children: [
          Text('${_selectedIds.length} ${context.tr('selected')}'), // Assuming 'selected' key exists or use interpolation
          const Spacer(),
          ElevatedButton.icon(
            onPressed: _bulkApprove,
            icon: const Icon(Icons.check_circle, size: 18),
            label: Text(context.tr('approve_all')),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () => setState(() => _selectedIds.clear()),
            child: Text(context.tr('clear_selection')),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmissionsList(bool isDark) {
    if (_submissions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, size: 64, color: isDark ? Colors.white24 : Colors.black12),
            const SizedBox(height: 16),
            Text(
              context.tr('no_data'),
              style: TextStyle(color: isDark ? Colors.white54 : AdminColors.lightTextSecondary),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      itemCount: _submissions.length,
      itemBuilder: (context, index) => _buildSubmissionCard(_submissions[index], isDark),
    );
  }

  Widget _buildSubmissionCard(Map<String, dynamic> submission, bool isDark) {
    final status = submission['status'] as String? ?? 'pending';
    final statusColor = status == 'approved' ? Colors.green
        : status == 'rejected' ? Colors.red
        : Colors.orange;
    final user = submission['user'] as Map<String, dynamic>?;
    final task = submission['task'] as Map<String, dynamic>?;
    final id = submission['id'] as int? ?? 0;
    final isSelected = _selectedIds.contains(id);

    final bool isMobile = MediaQuery.of(context).size.width < 600;

    final avatar = CircleAvatar(
      backgroundImage: user?['avatar_url'] != null
          ? NetworkImage(user!['avatar_url'] as String)
          : null,
      child: user?['avatar_url'] == null
          ? Text((user?['display_name'] as String?)?.substring(0, 1).toUpperCase() ?? '?')
          : null,
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          user?['display_name'] as String? ?? 'Unknown User',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : AdminColors.lightTextPrimary,
          ),
        ),
        Text(
          '@${user?['handle'] ?? 'unknown'}',
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          task?['title'] as String? ?? 'Unknown Task',
          style: TextStyle(
            fontSize: 13,
            color: AdminColors.primaryBlue,
          ),
        ),
      ],
    );

    final statusWidget = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status == 'approved'
            ? context.tr('approved').toUpperCase()
            : status == 'rejected' ? context.tr('rejected').toUpperCase()
            : context.tr('pending').toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: statusColor,
        ),
      ),
    );

    final rewardWidget = Text(
      '+${task?['reward_amount'] ?? 0} KCC Coins',
      style: TextStyle(
        fontWeight: FontWeight.w600,
        color: AdminColors.rewardsAccent,
      ),
    );

    if (isMobile) {
      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        color: isDark ? AdminColors.cardSurface : Colors.white,
        child: InkWell(
          onTap: () => _showSubmissionDetail(submission),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (status == 'pending') ...[
                      Checkbox(
                        value: isSelected,
                        onChanged: (v) {
                          setState(() {
                            if (v == true) {
                              _selectedIds.add(id);
                            } else {
                              _selectedIds.remove(id);
                            }
                          });
                        },
                      ),
                      const SizedBox(width: 4),
                    ],
                    avatar,
                    const SizedBox(width: 12),
                    Expanded(child: details),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    statusWidget,
                    rewardWidget,
                  ],
                ),
                if (submission['nudged_at'] != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.notifications_active, size: 12, color: Colors.amber),
                        SizedBox(width: 4),
                        Text(
                          'Nudged',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.amber),
                        ),
                      ],
                    ),
                  ),
                ],
                if (status == 'pending') ...[
                  const SizedBox(height: 8),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.cancel, color: Colors.red, size: 18),
                        label: Text(context.tr('reject'), style: const TextStyle(color: Colors.red)),
                        onPressed: () => _showRejectDialog(submission),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.check_circle, size: 18),
                        label: Text(context.tr('approve')),
                        onPressed: () => _approveSubmission(submission),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isDark ? AdminColors.cardSurface : Colors.white,
      child: InkWell(
        onTap: () => _showSubmissionDetail(submission),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              if (status == 'pending')
                Checkbox(
                  value: isSelected,
                  onChanged: (v) {
                    setState(() {
                      if (v == true) {
                        _selectedIds.add(id);
                      } else {
                        _selectedIds.remove(id);
                      }
                    });
                  },
                ),
              avatar,
              const SizedBox(width: 16),
              Expanded(child: details),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  statusWidget,
                  if (submission['nudged_at'] != null) ...[
                    const SizedBox(height: 4),
                    Tooltip(
                      message: 'User requested review',
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.amber.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.notifications_active, size: 12, color: Colors.amber),
                            SizedBox(width: 4),
                            Text(
                              'Nudged',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.amber),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  rewardWidget,
                ],
              ),
              if (status == 'pending') ...[
                const SizedBox(width: 16),
                IconButton(
                  icon: const Icon(Icons.check_circle, color: Colors.green),
                  onPressed: () => _approveSubmission(submission),
                  tooltip: context.tr('approve_payout'),
                ),
                IconButton(
                  icon: const Icon(Icons.cancel, color: Colors.red),
                  onPressed: () => _showRejectDialog(submission),
                  tooltip: context.tr('reject'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showSubmissionDetail(Map<String, dynamic> submission) {
    final user = submission['user'] as Map<String, dynamic>?;
    final task = submission['task'] as Map<String, dynamic>?;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('submission_details')),
        content: Container(
          width: MediaQuery.of(context).size.width * 0.95,
          constraints: const BoxConstraints(maxWidth: 500),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                _detailRow('User', user?['display_name'] ?? 'Unknown'),
                _detailRow('Handle', '@${user?['handle'] ?? 'unknown'}'),
                _detailRow('Task', task?['title'] ?? 'Unknown'),
                _detailRow('Reward', '+${task?['reward_amount'] ?? 0} KCC Coins'),
                const Divider(),
                if (submission['proof_text'] != null)
                  _detailRow(context.tr('proof_text'), submission['proof_text'] as String),
                if (submission['proof_url'] != null)
                  _detailRow(context.tr('proof_url'), submission['proof_url'] as String),
                if (submission['proof_image_url'] != null) ...[
                  Text('${context.tr('proof_image')}:', style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      _getFullImageUrl(submission['proof_image_url'] as String),
                      height: 200,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return const SizedBox(
                          height: 200,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      },
                      errorBuilder: (_, error, __) => Container(
                        height: 200,
                        color: Colors.grey[800],
                        child: const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.image_not_supported, size: 40, color: Colors.grey),
                              SizedBox(height: 8),
                              Text('Failed to load image', style: TextStyle(color: Colors.grey)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    _getFullImageUrl(submission['proof_image_url'] as String),
                    style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                  ),
                ],
                if (submission['reviewer_notes'] != null) ...[
                  const Divider(),
                  _detailRow(context.tr('reviewer_notes'), submission['reviewer_notes'] as String),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('close')),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          style: const TextStyle(fontSize: 14, color: Colors.black87), // Default style for light mode, context theme not directly available without passing context
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }

  /// Construct full image URL from relative path
  String _getFullImageUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    return '${ApiConfig.serverUrl}$path';
  }

  Future<void> _approveSubmission(Map<String, dynamic> submission) async {
    try {
      await AdminApi.instance.approveTaskSubmission(submission['id'] as int);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Submission approved'), backgroundColor: Colors.green),
      );
      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _showRejectDialog(Map<String, dynamic> submission) {
    final reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('reject_submission')),
        content: TextField(
          controller: reasonController,
          decoration: InputDecoration(
            labelText: context.tr('rejection_reason'),
            border: const OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              if (reasonController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please provide a reason'), backgroundColor: Colors.orange),
                );
                return;
              }
              try {
                await AdminApi.instance.rejectTaskSubmission(
                  submission['id'] as int,
                  reason: reasonController.text,
                );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Submission rejected'), backgroundColor: Colors.green),
                );
                _loadData();
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text(context.tr('reject')),
          ),
        ],
      ),
    );
  }

  Future<void> _bulkApprove() async {
    try {
      await AdminApi.instance.bulkApproveTaskSubmissions(_selectedIds.toList());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Approved ${_selectedIds.length} submissions'), backgroundColor: Colors.green),
      );
      setState(() => _selectedIds.clear());
      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }
}
