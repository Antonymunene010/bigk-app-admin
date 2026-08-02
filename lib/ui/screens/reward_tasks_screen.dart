import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/admin_api.dart';
import '../../services/localization_service.dart';
import '../../theme/app_theme.dart';
import '../widgets/admin_buttons.dart';
import 'task_submissions_screen.dart';

String _taskTypeDisplayName(BuildContext context, String taskType) {
  switch (taskType) {
    case 'daily_checkin':
      return context.tr('daily_checkin');
    case 'referral':
      return context.tr('referral');
    case 'first_purchase':
      return context.tr('first_purchase');
    case 'first_transfer':
      return context.tr('first_transfer');
    case 'mall_purchase_amount':
      return context.tr('mall_purchase_amount');
    default:
      return context.tr('manual_task');
  }
}

String _taskTypeDefaultDescription(BuildContext context, String taskType) {
  switch (taskType) {
    case 'daily_checkin':
      return context.tr('desc_daily_checkin');
    case 'referral':
      return context.tr('desc_referral');
    case 'first_purchase':
      return context.tr('desc_first_purchase');
    case 'first_transfer':
      return context.tr('desc_first_transfer');
    case 'mall_purchase_amount':
      return context.tr('desc_mall_purchase_amount');
    default:
      return '';
  }
}

class RewardTasksScreen extends StatefulWidget {
  const RewardTasksScreen({super.key});

  @override
  State<RewardTasksScreen> createState() => _RewardTasksScreenState();
}

class _RewardTasksScreenState extends State<RewardTasksScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<RewardTaskSummary>? _tasks;
  bool _loading = true;
  RewardTaskSummary? _selectedTask;
  String _typeFilter = 'all';
  String _statusFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    setState(() => _loading = true);
    try {
      final data = await AdminApi.instance.fetchRewardTasks();
      setState(() {
        _tasks = List.of(data);
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('failed_load_tasks').replaceAll('{error}', e.toString())), backgroundColor: Colors.red),
        );
      }
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'live':
      case 'published':
        return Colors.greenAccent;
      case 'paused':
        return Colors.orangeAccent;
      case 'archived':
        return Colors.grey;
      default:
        return Colors.blueGrey;
    }
  }

  IconData _taskTypeIcon(String taskType) {
    switch (taskType) {
      case 'daily_checkin': return Icons.calendar_today;
      case 'referral': return Icons.people_outline;
      case 'first_purchase': return Icons.shopping_bag_outlined;
      case 'first_transfer': return Icons.send_outlined;
      case 'mall_purchase_amount': return Icons.storefront_outlined;
      default: return Icons.task_alt;
    }
  }

  void _showCreateTaskDialog() {
    showDialog(
      context: context,
      builder: (context) => _CreateTaskDialog(
        onCreated: (task) {
          setState(() => _tasks = [task, ...?_tasks]);
        },
      ),
    );
  }

  void _showEditTaskDialog(RewardTaskSummary task) {
    showDialog(
      context: context,
      builder: (context) => _EditTaskDialog(
        task: task,
        onUpdated: (updated) {
          setState(() {
            _tasks = _tasks!.map((t) => t.id == updated.id ? updated : t).toList();
            if (_selectedTask?.id == updated.id) _selectedTask = updated;
          });
        },
      ),
    );
  }

  void _toggleTask(RewardTaskSummary task) {
    setState(() {
      _selectedTask = _selectedTask?.id == task.id ? null : task;
    });
  }

  Future<void> _updateTaskStatus(RewardTaskSummary task, String status) async {
    try {
      final updated = await AdminApi.instance.updateTask(task.id, {'status': status});
      setState(() {
        _tasks = _tasks!.map((t) => t.id == task.id ? updated : t).toList();
        if (_selectedTask?.id == task.id) _selectedTask = updated;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('task_status_updated').replaceAll('{status}', status == 'live' ? context.tr('live') : status)), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.tr('failed_to_update_task')}: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _confirmDeleteTask(RewardTaskSummary task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('delete_task')),
        content: Text(context.tr('delete_task_confirm').replaceAll('{title}', task.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await AdminApi.instance.deleteTask(task.id);
        setState(() {
          _tasks = _tasks!.where((t) => t.id != task.id).toList();
          if (_selectedTask?.id == task.id) _selectedTask = null;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.tr('task_deleted_success')), backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${context.tr('failed_to_delete_task')}: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _cloneTask(RewardTaskSummary task) async {
    final titleController = TextEditingController(text: '${task.title} (Copy)');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.copy, color: Colors.blue),
            ),
            const SizedBox(width: 12),
            Text(context.tr('clone_task')),
          ],
        ),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('clone_task_title').replaceAll('{title}', task.title)),
              const SizedBox(height: 16),
              TextField(
                controller: titleController,
                decoration: InputDecoration(
                  labelText: context.tr('new_task_title'),
                  hintText: context.tr('enter_cloned_title'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('cancel')),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.copy),
            label: Text(context.tr('clone_task')),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final cloned = await AdminApi.instance.cloneTask(task.id, newTitle: titleController.text);
        setState(() {
          _tasks = [cloned, ...?_tasks];
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.tr('task_cloned_success').replaceAll('{title}', cloned.title)), backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${context.tr('failed_to_clone_task')}: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  void _showTaskCompletionsDialog(RewardTaskSummary task) {
    showDialog(
      context: context,
      builder: (context) => _TaskCompletionsDialog(task: task),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor = isDark ? Colors.white70 : const Color(0xFF6B7280);
    
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final query = _searchController.text.toLowerCase();
    final tasks = _tasks!.where((task) {
      // Search filter
      if (query.isNotEmpty) {
        if (!task.title.toLowerCase().contains(query) &&
            !task.status.toLowerCase().contains(query) &&
            !task.taskTypeLabel.toLowerCase().contains(query)) {
          return false;
        }
      }
      // Type filter
      if (_typeFilter != 'all' && task.taskType != _typeFilter) {
        return false;
      }
      // Status filter
      if (_statusFilter != 'all' && task.status.toLowerCase() != _statusFilter.toLowerCase()) {
        return false;
      }
      return true;
    }).toList();

    final bool isMobile = MediaQuery.of(context).size.width < 900;

    return Padding(
      padding: EdgeInsets.all(isMobile ? 12 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: AdminPrimaryButton(
                            onPressed: _showCreateTaskDialog,
                            icon: Icons.add,
                            label: context.tr('add_task'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: AdminPrimaryButton(
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (context) => Dialog(
                                  backgroundColor: Theme.of(context).cardColor,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                  child: Container(
                                    width: MediaQuery.of(context).size.width * 0.95,
                                    constraints: const BoxConstraints(maxWidth: 900),
                                    height: MediaQuery.of(context).size.height * 0.85,
                                    child: const TaskSubmissionsScreen(),
                                  ),
                                ),
                              );
                            },
                            icon: Icons.pending_actions,
                            label: context.tr('pending_submissions'),
                            backgroundColor: Colors.orange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        AdminIconButton(
                          icon: Icons.refresh_outlined,
                          onPressed: _loadTasks,
                          tooltip: context.tr('refresh'),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: AdminFilterDropdown<String>(
                            value: _typeFilter,
                            items: [
                              DropdownMenuItem(value: 'all', child: Text(context.tr('all_types'))),
                              DropdownMenuItem(value: 'daily_checkin', child: Text(context.tr('daily_checkin'))),
                              DropdownMenuItem(value: 'referral', child: Text(context.tr('referral'))),
                              DropdownMenuItem(value: 'first_purchase', child: Text(context.tr('first_purchase'))),
                              DropdownMenuItem(value: 'first_transfer', child: Text(context.tr('first_transfer'))),
                              DropdownMenuItem(value: 'mall_purchase_amount', child: Text(context.tr('mall_purchase_amount'))),
                              DropdownMenuItem(value: 'manual', child: Text(context.tr('manual_task'))),
                            ],
                            onChanged: (v) => setState(() => _typeFilter = v ?? 'all'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: AdminFilterDropdown<String>(
                            value: _statusFilter,
                            items: [
                              DropdownMenuItem(value: 'all', child: Text(context.tr('all_status'))),
                              DropdownMenuItem(value: 'live', child: Text(context.tr('live'))),
                              DropdownMenuItem(value: 'draft', child: Text(context.tr('draft'))),
                              DropdownMenuItem(value: 'paused', child: Text(context.tr('paused'))),
                              DropdownMenuItem(value: 'archived', child: Text(context.tr('archived'))),
                            ],
                            onChanged: (v) => setState(() => _statusFilter = v ?? 'all'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: AdminSearchField(
                            controller: _searchController,
                            hintText: '${context.tr('search')} ${context.tr('tasks').toLowerCase()}...',
                            onChanged: (_) => setState(() {}),
                            width: 150,
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              : Row(
                  children: [
                    AdminPrimaryButton(
                      onPressed: _showCreateTaskDialog,
                      icon: Icons.add,
                      label: context.tr('add_task'),
                    ),
                    const SizedBox(width: AdminButtonConstants.spacing),
                    AdminPrimaryButton(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => Dialog(
                            backgroundColor: Theme.of(context).cardColor,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            child: Container(
                              width: MediaQuery.of(context).size.width * 0.95,
                              constraints: const BoxConstraints(maxWidth: 900),
                              height: MediaQuery.of(context).size.height * 0.85,
                              child: const TaskSubmissionsScreen(),
                            ),
                          ),
                        );
                      },
                      icon: Icons.pending_actions,
                      label: context.tr('pending_submissions'),
                      backgroundColor: Colors.orange,
                    ),
                    const SizedBox(width: AdminButtonConstants.spacing),
                    AdminIconButton(
                      icon: Icons.refresh_outlined,
                      onPressed: _loadTasks,
                      tooltip: context.tr('refresh'),
                    ),
                    const SizedBox(width: 16),
                    // Type filter
                    AdminFilterDropdown<String>(
                      value: _typeFilter,
                      items: [
                        DropdownMenuItem(value: 'all', child: Text(context.tr('all_types'))),
                        DropdownMenuItem(value: 'daily_checkin', child: Text(context.tr('daily_checkin'))),
                        DropdownMenuItem(value: 'referral', child: Text(context.tr('referral'))),
                        DropdownMenuItem(value: 'first_purchase', child: Text(context.tr('first_purchase'))),
                        DropdownMenuItem(value: 'first_transfer', child: Text(context.tr('first_transfer'))),
                        DropdownMenuItem(value: 'mall_purchase_amount', child: Text(context.tr('mall_purchase_amount'))),
                        DropdownMenuItem(value: 'manual', child: Text(context.tr('manual_task'))),
                      ],
                      onChanged: (v) => setState(() => _typeFilter = v ?? 'all'),
                    ),
                    const SizedBox(width: 12),
                    // Status filter
                    AdminFilterDropdown<String>(
                      value: _statusFilter,
                      items: [
                        DropdownMenuItem(value: 'all', child: Text(context.tr('all_status'))),
                        DropdownMenuItem(value: 'live', child: Text(context.tr('live'))),
                        DropdownMenuItem(value: 'draft', child: Text(context.tr('draft'))),
                        DropdownMenuItem(value: 'paused', child: Text(context.tr('paused'))),
                        DropdownMenuItem(value: 'archived', child: Text(context.tr('archived'))),
                      ],
                      onChanged: (v) => setState(() => _statusFilter = v ?? 'all'),
                    ),
                    const Spacer(),
                    AdminSearchField(
                      controller: _searchController,
                      hintText: '${context.tr('search')} ${context.tr('tasks').toLowerCase()}...',
                      onChanged: (_) => setState(() {}),
                      width: 250,
                    ),
                  ],
                ),
          const SizedBox(height: 8),
          Text(
            context.tr('tasks_found').replaceAll('{count}', tasks.length.toString()),
            style: TextStyle(color: secondaryColor, fontSize: 13),
          ),
          const SizedBox(height: 12),
          if (tasks.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.task_alt, size: 64, color: isDark ? Colors.white24 : AdminColors.lightBorder),
                    const SizedBox(height: 16),
                    Text(context.tr('no_tasks_found'), style: TextStyle(color: secondaryColor, fontSize: 16)),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _showCreateTaskDialog,
                      icon: const Icon(Icons.add),
                      label: Text(context.tr('create_first_task')),
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView.separated(
                itemCount: tasks.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final task = tasks[index];
                  final statusColor = _statusColor(task.status);
                  final isSelected = _selectedTask?.id == task.id;
                  return Column(
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => _toggleTask(task),
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(18),
                            border: isSelected 
                                ? Border.all(color: Colors.orangeAccent, width: 2) 
                                : Border.all(color: isDark ? Colors.transparent : AdminColors.lightBorder),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.orange.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(_taskTypeIcon(task.taskType), color: Colors.orange),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      task.title,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? Colors.white : const Color(0xFF1F2937),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: Colors.orange.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            task.taskTypeLabel,
                                            style: const TextStyle(color: Colors.orange, fontSize: 11, fontWeight: FontWeight.w500),
                                          ),
                                        ),
                                        Text(
                                          task.reward,
                                          style: TextStyle(
                                            color: isDark ? Colors.white70 : const Color(0xFF6B7280),
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        if (task.maxClaimsPerUser > 1)
                                          Text(
                                            context.tr('x_per_user').replaceAll('{count}', task.maxClaimsPerUser.toString()),
                                            style: TextStyle(
                                              color: isDark ? Colors.white54 : const Color(0xFF9CA3AF),
                                              fontSize: 12,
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
                                  Chip(
                                    label: Text(task.status),
                                    backgroundColor: statusColor.withValues(alpha: 0.15),
                                    labelStyle: TextStyle(color: statusColor, fontWeight: FontWeight.w600, fontSize: 12),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(context.tr('claimed_count').replaceAll('{count}', task.claimedCount.toString()), style: TextStyle(color: secondaryColor, fontSize: 12)),
                                ],
                              ),
                              const SizedBox(width: 8),
                              Icon(isSelected ? Icons.expand_less : Icons.expand_more, color: secondaryColor),
                            ],
                          ),
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: isSelected
                            ? _TaskDetailCard(
                                key: ValueKey('task-${task.id}'),
                                task: task,
                                onEdit: () => _showEditTaskDialog(task),
                                onPublish: () => _updateTaskStatus(task, 'live'),
                                onPause: () => _updateTaskStatus(task, 'paused'),
                                onArchive: () => _updateTaskStatus(task, 'archived'),
                                onDelete: () => _confirmDeleteTask(task),
                                onClone: () => _cloneTask(task),
                                onViewClaims: () => _showTaskCompletionsDialog(task),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _CreateTaskDialog extends StatefulWidget {
  const _CreateTaskDialog({required this.onCreated});

  final void Function(RewardTaskSummary) onCreated;

  @override
  State<_CreateTaskDialog> createState() => _CreateTaskDialogState();
}

class _CreateTaskDialogState extends State<_CreateTaskDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _rewardController = TextEditingController(text: '10');
  final _maxClaimsController = TextEditingController(text: '1');
  final _totalBudgetController = TextEditingController();
  final _minAmountController = TextEditingController();

  String _taskType = 'daily_checkin';
  String _status = 'draft';
  DateTime? _startsAt;
  DateTime? _endsAt;
  bool _loading = false;
  bool _hideAfterClaim = false;
  bool _showEligibility = false;

  // Eligibility criteria controllers
  final _accountAgeDaysController = TextEditingController();
  final _transactionVolumeController = TextEditingController();
  final _transactionCountController = TextEditingController();
  final _friendsCountController = TextEditingController();
  final _ordersCountController = TextEditingController();
  final _ordersTotalController = TextEditingController();
  final _referralsCountController = TextEditingController();
  final _xpMinController = TextEditingController();
  DateTime? _joinedAfter;
  DateTime? _joinedBefore;

  List<(String, String, String, IconData)>? _taskTypes;
  bool _didSeedDefaults = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Initialize _taskTypes here because context.tr() requires context to be ready
    _taskTypes ??= [
      ('daily_checkin', context.tr('daily_checkin'), context.tr('desc_daily_checkin'), Icons.calendar_today),
      ('referral', context.tr('referral'), context.tr('desc_referral'), Icons.people_outline),
      ('first_purchase', context.tr('first_purchase'), context.tr('desc_first_purchase'), Icons.shopping_bag_outlined),
      ('first_transfer', context.tr('first_transfer'), context.tr('desc_first_transfer'), Icons.send_outlined),
      ('mall_purchase_amount', context.tr('mall_purchase_amount'), context.tr('desc_mall_purchase_amount'), Icons.storefront_outlined),
      ('manual', context.tr('manual_task'), context.tr('desc_manual'), Icons.task_alt),
    ];

    if (!_didSeedDefaults) {
      _applyTaskTypeDefaults(force: true);
      _didSeedDefaults = true;
    }
  }

  bool get _isManualTask => _taskType == 'manual';

  void _applyTaskTypeDefaults({bool force = false}) {
    if (_isManualTask) {
      if (force) {
        _titleController.clear();
        _descriptionController.clear();
      }
      return;
    }

    final defaultTitle = _taskTypeDisplayName(context, _taskType);
    final defaultDescription = _taskTypeDefaultDescription(context, _taskType);

    if (force || _titleController.text.trim().isEmpty || !_isManualTask) {
      _titleController.text = defaultTitle;
    }

    if (force || _descriptionController.text.trim().isEmpty || !_isManualTask) {
      _descriptionController.text = defaultDescription;
    }
  }

  void _handleTaskTypeChanged(String taskType) {
    setState(() {
      _taskType = taskType;
      _applyTaskTypeDefaults(force: true);
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _rewardController.dispose();
    _maxClaimsController.dispose();
    _totalBudgetController.dispose();
    _minAmountController.dispose();
    _accountAgeDaysController.dispose();
    _transactionVolumeController.dispose();
    _transactionCountController.dispose();
    _friendsCountController.dispose();
    _ordersCountController.dispose();
    _ordersTotalController.dispose();
    _referralsCountController.dispose();
    _xpMinController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      Map<String, dynamic>? criteria;
      if (_taskType == 'mall_purchase_amount' && _minAmountController.text.isNotEmpty) {
        criteria = {'min_amount': double.tryParse(_minAmountController.text) ?? 0};
      }

      // Build eligibility criteria
      final eligibility = <String, dynamic>{};
      if (_accountAgeDaysController.text.isNotEmpty) {
        eligibility['account_age_days'] = int.tryParse(_accountAgeDaysController.text);
      }
      if (_transactionVolumeController.text.isNotEmpty) {
        eligibility['transaction_volume_min'] = double.tryParse(_transactionVolumeController.text);
      }
      if (_transactionCountController.text.isNotEmpty) {
        eligibility['transaction_count_min'] = int.tryParse(_transactionCountController.text);
      }
      if (_friendsCountController.text.isNotEmpty) {
        eligibility['friends_count_min'] = int.tryParse(_friendsCountController.text);
      }
      if (_ordersCountController.text.isNotEmpty) {
        eligibility['orders_count_min'] = int.tryParse(_ordersCountController.text);
      }
      if (_ordersTotalController.text.isNotEmpty) {
        eligibility['orders_total_min'] = double.tryParse(_ordersTotalController.text);
      }
      if (_referralsCountController.text.isNotEmpty) {
        eligibility['referrals_count_min'] = int.tryParse(_referralsCountController.text);
      }
      if (_xpMinController.text.isNotEmpty) {
        eligibility['xp_min'] = int.tryParse(_xpMinController.text);
      }
      if (_joinedAfter != null) {
        eligibility['joined_after'] = _joinedAfter!.toIso8601String();
      }
      if (_joinedBefore != null) {
        eligibility['joined_before'] = _joinedBefore!.toIso8601String();
      }

      if (eligibility.isNotEmpty) {
        criteria = {...?criteria, 'eligibility': eligibility};
      }

      final task = await AdminApi.instance.createTask(
        title: _titleController.text,
        taskType: _taskType,
        description: _descriptionController.text.isEmpty ? null : _descriptionController.text,
        rewardAmount: double.tryParse(_rewardController.text) ?? 10,
        maxClaimsPerUser: int.tryParse(_maxClaimsController.text) ?? 1,
        totalBudget: _totalBudgetController.text.isEmpty ? null : int.tryParse(_totalBudgetController.text),
        status: _status,
        criteria: criteria,
        startsAt: _startsAt,
        endsAt: _endsAt,
        hideAfterClaim: _hideAfterClaim,
      );

      widget.onCreated(task);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.tr('failed_to_create_task')}: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDate(bool isStart) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null) {
      setState(() {
        if (isStart) {
          _startsAt = date;
        } else {
          _endsAt = date;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.95,
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.add_task, color: Color(0xFFF59E0B)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(context.tr('create_new_task'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Task Type Selection
                      Text(context.tr('task_type'), style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _taskTypes!.map((type) {
                          final isSelected = _taskType == type.$1;
                          return InkWell(
                            onTap: () => _handleTaskTypeChanged(type.$1),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              width: 170,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: isSelected ? Colors.orange : Colors.white24,
                                  width: isSelected ? 2 : 1,
                                ),
                                borderRadius: BorderRadius.circular(8),
                                color: isSelected ? Colors.orange.withValues(alpha: 0.1) : null,
                              ),
                              child: Row(
                                children: [
                                  Icon(type.$4, size: 20, color: isSelected ? Colors.orange : Colors.white54),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      type.$2,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                        color: isSelected ? Colors.orange : null,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _taskTypes!.firstWhere((t) => t.$1 == _taskType).$3,
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                      const SizedBox(height: 20),

                      // Title
                      TextFormField(
                        controller: _titleController,
                        readOnly: !_isManualTask,
                        decoration: InputDecoration(
                          labelText: context.tr('task_title'),
                          hintText: _isManualTask ? context.tr('title_hint') : null,
                        ),
                        validator: (v) => v?.isEmpty == true ? context.tr('title_required') : null,
                      ),
                      const SizedBox(height: 16),

                      // Description
                      TextFormField(
                        controller: _descriptionController,
                        readOnly: !_isManualTask,
                        decoration: InputDecoration(
                          labelText: context.tr('task_description'),
                          hintText: _isManualTask ? context.tr('description_hint') : null,
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),

                      // Reward and Claims
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _rewardController,
                              decoration: InputDecoration(
                                labelText: context.tr('reward_amount_kcc'),
                                prefixIcon: const Icon(Icons.monetization_on_outlined),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (v) {
                                if (v?.isEmpty == true) return context.tr('required');
                                if (double.tryParse(v!) == null) return context.tr('invalid_number');
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _maxClaimsController,
                              decoration: InputDecoration(
                                labelText: context.tr('max_claims_user'),
                                prefixIcon: const Icon(Icons.repeat_outlined),
                                helperText: _taskType == 'daily_checkin' ? context.tr('per_day') : context.tr('total'),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Hide after claim
                      CheckboxListTile(
                        value: _hideAfterClaim,
                        onChanged: (v) => setState(() => _hideAfterClaim = v ?? false),
                        title: Text(context.tr('hide_after_claim')),
                        subtitle: Text(context.tr('hide_after_claim_desc')),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                      const SizedBox(height: 16),

                      // Budget
                      TextFormField(
                        controller: _totalBudgetController,
                        decoration: InputDecoration(
                          labelText: context.tr('total_budget'),
                          hintText: context.tr('budget_hint'),
                          helperText: context.tr('budget_desc'),
                        ),
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 16),

                      // Criteria for mall_purchase_amount
                      if (_taskType == 'mall_purchase_amount') ...[
                        TextFormField(
                          controller: _minAmountController,
                          decoration: InputDecoration(
                            labelText: context.tr('min_purchase_amount'),
                            hintText: context.tr('amount_hint'),
                          ),
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Target Audience / Eligibility Criteria
                      ExpansionTile(
                        initiallyExpanded: _showEligibility,
                        onExpansionChanged: (v) => setState(() => _showEligibility = v),
                        title: Row(
                          children: [
                            Icon(Icons.people_outline, color: Colors.purple, size: 20),
                            const SizedBox(width: 8),
                            Text(context.tr('target_audience'), style: const TextStyle(fontWeight: FontWeight.w600)),
                          ],
                        ),
                        subtitle: Text(context.tr('optional_eligibility'), style: const TextStyle(fontSize: 12)),
                        tilePadding: EdgeInsets.zero,
                        children: [
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _accountAgeDaysController,
                                  decoration: const InputDecoration(
                                    labelText: 'Account Age (days)',
                                    hintText: 'e.g. 7',
                                    prefixIcon: Icon(Icons.timer_outlined, size: 20),
                                  ),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: _transactionVolumeController,
                                  decoration: const InputDecoration(
                                    labelText: 'Min Transaction Volume (KCC)',
                                    hintText: 'e.g. 500',
                                    prefixIcon: Icon(Icons.trending_up, size: 20),
                                  ),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _ordersCountController,
                                  decoration: const InputDecoration(
                                    labelText: 'Min Orders',
                                    hintText: 'e.g. 3',
                                    prefixIcon: Icon(Icons.shopping_bag_outlined, size: 20),
                                  ),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: _friendsCountController,
                                  decoration: const InputDecoration(
                                    labelText: 'Min Friends',
                                    hintText: 'e.g. 5',
                                    prefixIcon: Icon(Icons.people, size: 20),
                                  ),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _referralsCountController,
                                  decoration: const InputDecoration(
                                    labelText: 'Min Referrals',
                                    hintText: 'e.g. 2',
                                    prefixIcon: Icon(Icons.share, size: 20),
                                  ),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: _xpMinController,
                                  decoration: const InputDecoration(
                                    labelText: 'Min XP',
                                    hintText: 'e.g. 100',
                                    prefixIcon: Icon(Icons.star_outline, size: 20),
                                  ),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Duration
                      Text(context.tr('duration'), style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickDate(true),
                              icon: const Icon(Icons.calendar_today, size: 18),
                              label: Text(_startsAt != null
                                  ? context.tr('starts_at').replaceAll('{date}', DateFormat('MMM d, y').format(_startsAt!))
                                  : context.tr('start_date_optional')),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickDate(false),
                              icon: const Icon(Icons.event, size: 18),
                              label: Text(_endsAt != null
                                  ? 'Ends: ${DateFormat('MMM d, y').format(_endsAt!)}'
                                  : 'End Date (optional)'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Status
                      DropdownButtonFormField<String>(
                        value: _status,
                        decoration: const InputDecoration(labelText: 'Initial Status'),
                        items: [
                          DropdownMenuItem(value: 'draft', child: Text(context.tr('draft'))),
                          DropdownMenuItem(value: 'live', child: Text(context.tr('live_published'))),
                          DropdownMenuItem(value: 'paused', child: Text(context.tr('paused'))),
                        ],
                        onChanged: (v) => setState(() => _status = v ?? 'draft'),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Colors.white12)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _loading ? null : () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: _loading ? null : _create,
                      icon: _loading
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.check),
                      label: Text(context.tr('create_task')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskDetailCard extends StatelessWidget {
  const _TaskDetailCard({
    required this.task,
    required this.onEdit,
    required this.onPublish,
    required this.onPause,
    required this.onArchive,
    required this.onDelete,
    required this.onClone,
    required this.onViewClaims,
    super.key,
  });

  final RewardTaskSummary task;
  final VoidCallback onEdit;
  final VoidCallback onPublish;
  final VoidCallback onPause;
  final VoidCallback onArchive;
  final VoidCallback onDelete;
  final VoidCallback onClone;
  final VoidCallback onViewClaims;

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM d, y');
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(task.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    if (task.description != null) ...[
                      const SizedBox(height: 4),
                      Text(task.description!, style: const TextStyle(color: Colors.white70)),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  task.reward,
                  style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.w600, fontSize: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 24,
            runSpacing: 8,
            children: [
              _DetailItem(label: 'Type', value: task.taskTypeLabel),
              _DetailItem(label: 'Max Claims/User', value: '${task.maxClaimsPerUser}'),
              _DetailItem(label: 'Total Claimed', value: '${task.claimedCount}'),
              if (task.totalBudget != null)
                _DetailItem(label: 'Budget', value: '${task.claimedCount}/${task.totalBudget}'),
              if (task.startsAt != null)
                _DetailItem(label: 'Starts', value: dateFormat.format(task.startsAt!)),
              if (task.endsAt != null)
                _DetailItem(label: 'Ends', value: dateFormat.format(task.endsAt!)),
            ],
          ),
          const SizedBox(height: 20),
          // Action buttons row
          Row(
            children: [
              // Primary actions
              Expanded(
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    if (task.status.toLowerCase() != 'live')
                      ElevatedButton.icon(
                        onPressed: onPublish,
                        icon: const Icon(Icons.play_circle_outline, color: Colors.white),
                        label: Text(context.tr('publish'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                      ),
                    if (task.status.toLowerCase() == 'live')
                      OutlinedButton.icon(
                        onPressed: onPause,
                        icon: const Icon(Icons.pause_circle_outline),
                        label: Text(context.tr('pause')),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                      ),
                    if (task.status.toLowerCase() != 'archived')
                      OutlinedButton.icon(
                        onPressed: onArchive,
                        icon: const Icon(Icons.archive_outlined),
                        label: Text(context.tr('archive')),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                      ),
                  ],
                ),
              ),
              // Edit button
              Container(
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  
                ),
                child: IconButton(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, color: Colors.orange),
                  tooltip: 'Edit Task',
                  padding: const EdgeInsets.all(12),
                ),
              ),
              // View Claims button
              Container(
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: Colors.purple.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  onPressed: onViewClaims,
                  icon: const Icon(Icons.people_outline, color: Colors.purple),
                  tooltip: 'View Claims',
                  padding: const EdgeInsets.all(12),
                ),
              ),
              // Clone button
              Container(
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  onPressed: onClone,
                  icon: const Icon(Icons.copy_outlined, color: Colors.blue),
                  tooltip: 'Clone Task',
                  padding: const EdgeInsets.all(12),
                ),
              ),
              // Delete button in its own card
              Container(
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  
                ),
                child: IconButton(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  tooltip: 'Delete Task',
                  padding: const EdgeInsets.all(12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailItem extends StatelessWidget {
  const _DetailItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _EditTaskDialog extends StatefulWidget {
  const _EditTaskDialog({required this.task, required this.onUpdated});

  final RewardTaskSummary task;
  final void Function(RewardTaskSummary) onUpdated;

  @override
  State<_EditTaskDialog> createState() => _EditTaskDialogState();
}

class _EditTaskDialogState extends State<_EditTaskDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _rewardController;
  late TextEditingController _maxClaimsController;
  late TextEditingController _totalBudgetController;
  late TextEditingController _minAmountController;

  late String _status;
  DateTime? _startsAt;
  DateTime? _endsAt;
  bool _loading = false;
  bool _hideAfterClaim = false;
  bool _didInitialize = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInitialize) {
      return;
    }

    final defaultTitle = widget.task.isAutomatic
        ? _taskTypeDisplayName(context, widget.task.taskType)
        : widget.task.title;
    final defaultDescription = widget.task.isAutomatic
        ? _taskTypeDefaultDescription(context, widget.task.taskType)
        : (widget.task.description ?? '');
    _titleController = TextEditingController(text: defaultTitle);
    _descriptionController = TextEditingController(text: defaultDescription);
    _rewardController = TextEditingController(text: widget.task.rewardAmount.toStringAsFixed(0));
    _maxClaimsController = TextEditingController(text: widget.task.maxClaimsPerUser.toString());
    _totalBudgetController = TextEditingController(text: widget.task.totalBudget?.toString() ?? '');
    _minAmountController = TextEditingController(
      text: widget.task.criteria?['min_amount']?.toString() ?? '',
    );
    _status = widget.task.status.toLowerCase();
    _startsAt = widget.task.startsAt;
    _endsAt = widget.task.endsAt;
    _hideAfterClaim = widget.task.hideAfterClaim;
    _didInitialize = true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _rewardController.dispose();
    _maxClaimsController.dispose();
    _totalBudgetController.dispose();
    _minAmountController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      Map<String, dynamic>? criteria;
      if (widget.task.taskType == 'mall_purchase_amount' && _minAmountController.text.isNotEmpty) {
        criteria = {'min_amount': double.tryParse(_minAmountController.text) ?? 0};
      }

      final data = {
        'title': _titleController.text,
        'description': _descriptionController.text.isEmpty ? null : _descriptionController.text,
        'reward_amount': double.tryParse(_rewardController.text) ?? 10,
        'max_claims_per_user': int.tryParse(_maxClaimsController.text) ?? 1,
        'total_budget': _totalBudgetController.text.isEmpty ? null : int.tryParse(_totalBudgetController.text),
        'status': _status,
        'hide_after_claim': _hideAfterClaim,
        'starts_at': _startsAt?.toIso8601String(),
        'ends_at': _endsAt?.toIso8601String(),
        if (criteria != null) 'criteria': criteria,
      };

      final updated = await AdminApi.instance.updateTask(widget.task.id, data);
      widget.onUpdated(updated);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update task: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDate(bool isStart) async {
    final date = await showDatePicker(
      context: context,
      initialDate: isStart ? _startsAt ?? DateTime.now() : _endsAt ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null) {
      setState(() {
        if (isStart) {
          _startsAt = date;
        } else {
          _endsAt = date;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM d, y');
    return Dialog(
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.95,
        constraints: const BoxConstraints(maxWidth: 550, maxHeight: 600),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.edit, color: Colors.orange),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.tr('edit_task_title'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                          Text(widget.task.taskTypeLabel, style: TextStyle(color: Colors.white54, fontSize: 13)),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      TextFormField(
                        controller: _titleController,
                        readOnly: widget.task.isAutomatic,
                        decoration: const InputDecoration(
                          labelText: 'Task Title *',
                          hintText: 'Enter task title',
                        ),
                        validator: (v) => v?.isEmpty == true ? 'Title is required' : null,
                      ),
                      const SizedBox(height: 16),

                      // Description
                      TextFormField(
                        controller: _descriptionController,
                        readOnly: widget.task.isAutomatic,
                        decoration: const InputDecoration(
                          labelText: 'Task Description',
                          hintText: 'Explain what users need to do...',
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),

                      // Reward and Claims
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _rewardController,
                              decoration: InputDecoration(
                                labelText: '${context.tr('reward_amount_kcc')} *',
                                prefixIcon: const Icon(Icons.monetization_on_outlined),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (v) {
                                if (v?.isEmpty == true) return 'Required';
                                if (double.tryParse(v!) == null) return 'Invalid number';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _maxClaimsController,
                              decoration: InputDecoration(
                                labelText: context.tr('max_claims_user'),
                                prefixIcon: const Icon(Icons.repeat_outlined),
                                helperText: widget.task.taskType == 'daily_checkin' ? 'Per day' : 'Total',
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Hide after claim
                      CheckboxListTile(
                        value: _hideAfterClaim,
                        onChanged: (v) => setState(() => _hideAfterClaim = v ?? false),
                        title: Text(context.tr('hide_after_claim')),
                        subtitle: Text(context.tr('hide_after_claim_desc')),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                      const SizedBox(height: 16),

                      // Budget
                      TextFormField(
                        controller: _totalBudgetController,
                        decoration: const InputDecoration(
                          labelText: 'Total Budget (optional)',
                          hintText: 'Leave empty for unlimited',
                          helperText: 'Maximum total claims across all users',
                        ),
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 16),

                      // Criteria for mall_purchase_amount
                      if (widget.task.taskType == 'mall_purchase_amount') ...[
                        TextFormField(
                          controller: _minAmountController,
                          decoration: const InputDecoration(
                            labelText: 'Minimum Purchase Amount (KCC)',
                            hintText: 'e.g., 100',
                          ),
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Duration
                      Text(context.tr('duration'), style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickDate(true),
                              icon: const Icon(Icons.calendar_today, size: 18),
                              label: Text(_startsAt != null
                                  ? 'Starts: ${dateFormat.format(_startsAt!)}'
                                  : 'Start Date'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickDate(false),
                              icon: const Icon(Icons.event, size: 18),
                              label: Text(_endsAt != null
                                  ? 'Ends: ${dateFormat.format(_endsAt!)}'
                                  : 'End Date'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Status
                      DropdownButtonFormField<String>(
                        value: _status,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: [
                          DropdownMenuItem(value: 'draft', child: Text(context.tr('draft'))),
                          DropdownMenuItem(value: 'live', child: Text(context.tr('live_published'))),
                          DropdownMenuItem(value: 'paused', child: Text(context.tr('paused'))),
                          DropdownMenuItem(value: 'archived', child: Text(context.tr('archived'))),
                        ],
                        onChanged: (v) => setState(() => _status = v ?? 'draft'),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Colors.white12)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _loading ? null : () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: _loading ? null : _save,
                      icon: _loading
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.check),
                      label: Text(context.tr('save_changes')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dialog to show all users who claimed a specific task
class _TaskCompletionsDialog extends StatefulWidget {
  const _TaskCompletionsDialog({required this.task});

  final RewardTaskSummary task;

  @override
  State<_TaskCompletionsDialog> createState() => _TaskCompletionsDialogState();
}

class _TaskCompletionsDialogState extends State<_TaskCompletionsDialog> {
  List<TaskCompletionEntry>? _completions;
  bool _loading = true;
  String? _error;
  String _sortOrder = 'latest'; // 'latest' or 'earliest'

  @override
  void initState() {
    super.initState();
    _loadCompletions();
  }

  Future<void> _loadCompletions() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final completions = await AdminApi.instance.fetchTaskCompletions(widget.task.id);
      if (mounted) {
        setState(() {
          _completions = completions;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dateFormat = DateFormat('MMM d, y · h:mm a');

    return Dialog(
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: 700,
        constraints: const BoxConstraints(maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.purple.withValues(alpha: 0.1),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.purple.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.people, color: Colors.purple),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Task Claims',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                        ),
                        Text(
                          widget.task.title,
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? Colors.white54 : Colors.black54,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${widget.task.claimedCount} claims',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.purple,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Sort filter chips
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white10 : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildSortChip('Latest', 'latest', isDark),
                        const SizedBox(width: 4),
                        _buildSortChip('Earliest', 'earliest', isDark),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            // Content
            Flexible(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: 48,
                                color: isDark ? Colors.red[300] : Colors.red,
                              ),
                              const SizedBox(height: 12),
                              Text('${context.tr('error')}: $_error'),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: _loadCompletions,
                                icon: const Icon(Icons.refresh),
                                label: Text(context.tr('retry')),
                              ),
                            ],
                          ),
                        )
                      : _completions == null || _completions!.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.inbox_outlined,
                                    size: 64,
                                    color: isDark ? Colors.white24 : Colors.black26,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No claims yet',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: isDark ? Colors.white54 : Colors.black54,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Users who claim this task will appear here',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: isDark ? Colors.white38 : Colors.black38,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Builder(builder: (context) {
                              // Sort completions based on _sortOrder
                              final sorted = List<TaskCompletionEntry>.from(_completions!);
                              if (_sortOrder == 'latest') {
                                sorted.sort((a, b) => b.completedAt.compareTo(a.completedAt));
                              } else {
                                sorted.sort((a, b) => a.completedAt.compareTo(b.completedAt));
                              }
                              return GridView.builder(
                                padding: const EdgeInsets.all(20),
                                itemCount: sorted.length,
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  childAspectRatio: 2.5,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                ),
                                itemBuilder: (context, index) {
                                  final completion = sorted[index];
                                  return Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade50,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isDark ? Colors.white12 : Colors.grey.shade200,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 20,
                                          backgroundColor: Colors.purple.withValues(alpha: 0.15),
                                          child: Text(
                                            completion.walletName.isNotEmpty
                                                ? completion.walletName[0].toUpperCase()
                                                : '?',
                                            style: const TextStyle(
                                              color: Colors.purple,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                completion.walletName,
                                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              Text(
                                                completion.walletHandle,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: isDark ? Colors.white54 : Colors.black54,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                        Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              '+${completion.rewardAmount.toStringAsFixed(0)} KCC',
                                              style: const TextStyle(
                                                color: Colors.green,
                                                fontWeight: FontWeight.w600,
                                                fontSize: 12,
                                              ),
                                            ),
                                            Text(
                                              dateFormat.format(completion.completedAt),
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: isDark ? Colors.white38 : Colors.black38,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              );
                            }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSortChip(String label, String value, bool isDark) {
    final isSelected = _sortOrder == value;
    return GestureDetector(
      onTap: () => setState(() => _sortOrder = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? Colors.purple : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black54),
          ),
        ),
      ),
    );
  }
}
