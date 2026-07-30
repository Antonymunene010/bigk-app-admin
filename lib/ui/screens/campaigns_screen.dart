import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/admin_api.dart';
import '../../theme/app_theme.dart';
import '../widgets/admin_buttons.dart';

class CampaignsScreen extends StatefulWidget {
  const CampaignsScreen({super.key});

  @override
  State<CampaignsScreen> createState() => _CampaignsScreenState();
}

class _CampaignsScreenState extends State<CampaignsScreen> {
  List<CampaignSummary>? _campaigns;
  List<RewardTaskSummary> _tasks = const [];
  bool _loading = true;
  final TextEditingController _searchController = TextEditingController();
  String _statusFilter = 'all';
  String _typeFilter = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }


  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        AdminApi.instance.fetchCampaigns(
          search: _searchController.text,
          status: _statusFilter,
          type: _typeFilter,
        ),
        AdminApi.instance.fetchRewardTasks(),
      ]);
      setState(() {
        _campaigns = results[0] as List<CampaignSummary>;
        _tasks = results[1] as List<RewardTaskSummary>;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load campaigns: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'live':
        return Colors.greenAccent;
      case 'scheduled':
        return Colors.blueAccent;
      case 'paused':
        return Colors.orangeAccent;
      case 'ended':
      case 'archived':
        return Colors.grey;
      default:
        return Colors.blueGrey;
    }
  }

  Future<void> _showCampaignDialog([CampaignSummary? campaign]) async {
    final result = await showDialog<CampaignSummary>(
      context: context,
      builder: (context) => _CampaignDialog(campaign: campaign),
    );
    if (result == null) return;
    setState(() {
      if (campaign == null) {
        _campaigns = [result, ...?_campaigns];
      } else {
        _campaigns = _campaigns!.map((item) => item.id == result.id ? result : item).toList();
      }
    });
  }

  Future<void> _attachTask(CampaignSummary campaign) async {
    final available = _tasks.where((task) => !campaign.tasks.any((attached) => attached.id == task.id)).toList();
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No available tasks to attach')));
      return;
    }

    final selected = await showDialog<RewardTaskSummary>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Attach Mission'),
        children: available.map((task) {
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(context, task),
            child: ListTile(
              leading: const Icon(Icons.task_alt),
              title: Text(task.title),
              subtitle: Text('${task.taskTypeLabel} • ${task.reward}'),
            ),
          );
        }).toList(),
      ),
    );

    if (selected == null) return;
    final updated = await AdminApi.instance.attachTaskToCampaign(campaign.id, selected.id);
    setState(() => _campaigns = _campaigns!.map((item) => item.id == updated.id ? updated : item).toList());
  }

  Future<void> _detachTask(CampaignSummary campaign, RewardTaskSummary task) async {
    final updated = await AdminApi.instance.detachTaskFromCampaign(campaign.id, task.id);
    setState(() => _campaigns = _campaigns!.map((item) => item.id == updated.id ? updated : item).toList());
  }

  Future<void> _previewAudience(CampaignSummary campaign) async {
    final data = await AdminApi.instance.previewCampaignAudience(campaign.id);
    if (!mounted) return;
    final sample = (data['sample_wallets'] as List<dynamic>? ?? []);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Audience Preview'),
        content: Container(
          width: MediaQuery.of(context).size.width * 0.95,
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${data['eligible_count'] ?? 0} eligible wallets'),
              const SizedBox(height: 12),
              ...sample.map((item) {
                final wallet = Map<String, dynamic>.from(item as Map);
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(wallet['display_name']?.toString() ?? wallet['handle']?.toString() ?? 'Wallet #${wallet['id']}'),
                  subtitle: Text(wallet['email']?.toString() ?? wallet['handle']?.toString() ?? ''),
                );
              }),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
      ),
    );
  }

  Future<void> _notifyAudience(CampaignSummary campaign) async {
    // Fetch preview data first
    Map<String, dynamic> previewData = {};
    try {
      previewData = await AdminApi.instance.previewCampaignAudience(campaign.id);
    } catch (e) {
      debugPrint('Preview failed: $e');
    }
    final eligibleCount = previewData['eligible_count'] ?? 0;
    final sampleWallets = (previewData['sample_wallets'] as List<dynamic>? ?? []);

    if (!mounted) return;
    var inbox = true;
    var email = campaign.targeting['notification_channels'] is List
        ? (campaign.targeting['notification_channels'] as List).contains('email')
        : false;
    final channels = await showDialog<List<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Notify Campaign Audience'),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$eligibleCount eligible wallets', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 8),
                if (sampleWallets.isNotEmpty) ...[
                  Text('Sample recipients:', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                  const SizedBox(height: 4),
                  ...sampleWallets.take(5).map((item) {
                    final wallet = Map<String, dynamic>.from(item as Map);
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.person_outline, size: 20),
                      title: Text(wallet['display_name']?.toString() ?? wallet['handle']?.toString() ?? 'Wallet #${wallet['id']}'),
                      subtitle: Text(wallet['email']?.toString() ?? wallet['handle']?.toString() ?? ''),
                    );
                  }),
                ],
                const Divider(height: 24),
                CheckboxListTile(value: inbox, onChanged: (v) => setDialogState(() => inbox = v ?? true), title: const Text('Wallet inbox')),
                CheckboxListTile(value: email, onChanged: (v) => setDialogState(() => email = v ?? false), title: const Text('Email')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: (!inbox && !email) ? null : () => Navigator.pop(context, [if (inbox) 'inbox', if (email) 'email']),
              child: const Text('Send'),
            ),
          ],
        ),
      ),
    );
    if (channels == null || channels.isEmpty) return;
    final result = await AdminApi.instance.notifyCampaignAudience(campaign.id, channels);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Notified audience: inbox ${result['inbox'] ?? 0}, email ${result['email'] ?? 0}')));
  }

  Future<void> _changeCampaignStatus(CampaignSummary campaign, String status) async {
    if (campaign.status.toLowerCase() == status) return;
    try {
      final updated = await AdminApi.instance.updateCampaign(campaign.id, {'status': status});
      setState(() => _campaigns = _campaigns!.map((item) => item.id == updated.id ? updated : item).toList());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${updated.title} is now ${updated.status}')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to update status: $e'), backgroundColor: Colors.red));
    }
  }

  Future<void> _deleteCampaign(CampaignSummary campaign) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Campaign'),
        content: Text('Delete "${campaign.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    await AdminApi.instance.deleteCampaign(campaign.id);
    setState(() => _campaigns = _campaigns!.where((item) => item.id != campaign.id).toList());
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final campaigns = _campaigns ?? const [];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isMobile = MediaQuery.of(context).size.width < 750;

    return Padding(
      padding: EdgeInsets.all(isMobile ? 12 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top action bar
          Row(
            children: [
              AdminPrimaryButton(
                onPressed: () => _showCampaignDialog(),
                icon: Icons.campaign_outlined,
                label: 'Create Campaign',
              ),
              const SizedBox(width: 12),
              AdminIconButton(icon: Icons.refresh, onPressed: _load, tooltip: 'Refresh'),
              const Spacer(),
              Text('${campaigns.length} campaigns', style: TextStyle(color: isDark ? Colors.white70 : AdminColors.lightTextSecondary)),
            ],
          ),
          const SizedBox(height: 16),
          // Search and filter bar
          isMobile
              ? Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search campaigns...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(icon: const Icon(Icons.clear), onPressed: () { _searchController.clear(); _load(); })
                            : null,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onSubmitted: (_) => _load(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _statusFilter,
                            decoration: const InputDecoration(labelText: 'Status', border: OutlineInputBorder()),
                            items: const [
                              DropdownMenuItem(value: 'all', child: Text('All statuses')),
                              DropdownMenuItem(value: 'draft', child: Text('Draft')),
                              DropdownMenuItem(value: 'scheduled', child: Text('Scheduled')),
                              DropdownMenuItem(value: 'live', child: Text('Live')),
                              DropdownMenuItem(value: 'paused', child: Text('Paused')),
                              DropdownMenuItem(value: 'ended', child: Text('Ended')),
                              DropdownMenuItem(value: 'archived', child: Text('Archived')),
                            ],
                            onChanged: (value) {
                              setState(() => _statusFilter = value ?? 'all');
                              _load();
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _typeFilter,
                            decoration: const InputDecoration(labelText: 'Type', border: OutlineInputBorder()),
                            items: const [
                              DropdownMenuItem(value: 'all', child: Text('All types')),
                              DropdownMenuItem(value: 'seasonal', child: Text('Seasonal')),
                              DropdownMenuItem(value: 'feature_exploration', child: Text('Feature Exploration')),
                              DropdownMenuItem(value: 'retention', child: Text('Retention')),
                              DropdownMenuItem(value: 'referral', child: Text('Referral')),
                              DropdownMenuItem(value: 'mall_boost', child: Text('Mall Boost')),
                            ],
                            onChanged: (value) {
                              setState(() => _typeFilter = value ?? 'all');
                              _load();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search campaigns...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(icon: const Icon(Icons.clear), onPressed: () { _searchController.clear(); _load(); })
                              : null,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onSubmitted: (_) => _load(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 140,
                      child: DropdownButtonFormField<String>(
                        initialValue: _statusFilter,
                        decoration: const InputDecoration(labelText: 'Status', border: OutlineInputBorder()),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All statuses')),
                          DropdownMenuItem(value: 'draft', child: Text('Draft')),
                          DropdownMenuItem(value: 'scheduled', child: Text('Scheduled')),
                          DropdownMenuItem(value: 'live', child: Text('Live')),
                          DropdownMenuItem(value: 'paused', child: Text('Paused')),
                          DropdownMenuItem(value: 'ended', child: Text('Ended')),
                          DropdownMenuItem(value: 'archived', child: Text('Archived')),
                        ],
                        onChanged: (value) {
                          setState(() => _statusFilter = value ?? 'all');
                          _load();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 160,
                      child: DropdownButtonFormField<String>(
                        initialValue: _typeFilter,
                        decoration: const InputDecoration(labelText: 'Type', border: OutlineInputBorder()),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All types')),
                          DropdownMenuItem(value: 'seasonal', child: Text('Seasonal')),
                          DropdownMenuItem(value: 'feature_exploration', child: Text('Feature Exploration')),
                          DropdownMenuItem(value: 'retention', child: Text('Retention')),
                          DropdownMenuItem(value: 'referral', child: Text('Referral')),
                          DropdownMenuItem(value: 'mall_boost', child: Text('Mall Boost')),
                        ],
                        onChanged: (value) {
                          setState(() => _typeFilter = value ?? 'all');
                          _load();
                        },
                      ),
                    ),
                  ],
                ),
          const SizedBox(height: 16),
          // Campaign list
          Expanded(
            child: campaigns.isEmpty
                ? const Center(child: Text('No campaigns found. Adjust filters or create a new campaign.'))
                : ListView.separated(
                    itemCount: campaigns.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      return _CampaignCard(
                        campaign: campaigns[index],
                        statusColor: _statusColor(campaigns[index].status),
                        isDark: isDark,
                        onStatusChange: _changeCampaignStatus,
                        onEdit: _showCampaignDialog,
                        onPreview: _previewAudience,
                        onNotify: _notifyAudience,
                        onDelete: _deleteCampaign,
                        onAttachTask: _attachTask,
                        onDetachTask: _detachTask,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

String _capitalize(String text) {
  if (text.trim().isEmpty) return text;
  return text.replaceAll('_', ' ').split(' ').map((word) {
    if (word.isEmpty) return word;
    return word[0].toUpperCase() + word.substring(1).toLowerCase();
  }).join(' ');
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 15),
      label: Text(label),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _StatusDropdown extends StatelessWidget {
  const _StatusDropdown({
    required this.status,
    required this.color,
    required this.onChanged,
  });

  final String status;
  final Color color;
  final ValueChanged<String> onChanged;

  static const _statuses = ['draft', 'scheduled', 'live', 'paused', 'ended', 'archived'];

  @override
  Widget build(BuildContext context) {
    final value = status.toLowerCase();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _statuses.contains(value) ? value : 'draft',
          icon: Icon(Icons.keyboard_arrow_down, color: color, size: 18),
          borderRadius: BorderRadius.circular(14),
          style: TextStyle(color: color, fontWeight: FontWeight.w700),
          dropdownColor: Theme.of(context).cardColor,
          items: _statuses
              .map((item) => DropdownMenuItem(
                    value: item,
                    child: Text(item[0].toUpperCase() + item.substring(1)),
                  ))
              .toList(),
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
        ),
      ),
    );
  }
}

class _CampaignCard extends StatelessWidget {
  const _CampaignCard({
    required this.campaign,
    required this.statusColor,
    required this.isDark,
    required this.onStatusChange,
    required this.onEdit,
    required this.onPreview,
    required this.onNotify,
    required this.onDelete,
    required this.onAttachTask,
    required this.onDetachTask,
  });

  final CampaignSummary campaign;
  final Color statusColor;
  final bool isDark;
  final void Function(CampaignSummary, String) onStatusChange;
  final void Function(CampaignSummary) onEdit;
  final void Function(CampaignSummary) onPreview;
  final void Function(CampaignSummary) onNotify;
  final void Function(CampaignSummary) onDelete;
  final void Function(CampaignSummary) onAttachTask;
  final void Function(CampaignSummary, RewardTaskSummary) onDetachTask;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isDark ? Colors.white10 : AdminColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row: icon + title + status dropdown + actions
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.campaign, color: statusColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(campaign.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                    if (campaign.subtitle?.isNotEmpty == true)
                      Text(campaign.subtitle!, style: TextStyle(color: isDark ? Colors.white60 : AdminColors.lightTextSecondary)),
                  ],
                ),
              ),
              _StatusDropdown(
                status: campaign.status,
                color: statusColor,
                onChanged: (status) => onStatusChange(campaign, status),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Info chips row
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _InfoChip(icon: Icons.category_outlined, label: _capitalize(campaign.type)),
              _InfoChip(icon: Icons.task_alt, label: '${campaign.tasksCount} missions'),
              if (campaign.startsAt != null) _InfoChip(icon: Icons.play_arrow, label: 'Starts ${DateFormat('MMM d').format(campaign.startsAt!)}'),
              if (campaign.endsAt != null) _InfoChip(icon: Icons.flag_outlined, label: 'Ends ${DateFormat('MMM d').format(campaign.endsAt!)}'),
              if ((campaign.targeting['eligible_count'] ?? 0) > 0)
                _InfoChip(icon: Icons.people_outline, label: '${campaign.targeting['eligible_count']} eligible'),
            ],
          ),
          const SizedBox(height: 12),
          // Action buttons row
          Row(
            children: [
              TextButton.icon(onPressed: () => onEdit(campaign), icon: const Icon(Icons.edit_outlined, size: 18), label: const Text('Edit')),
              TextButton.icon(onPressed: () => onPreview(campaign), icon: const Icon(Icons.groups_outlined, size: 18), label: const Text('Preview')),
              TextButton.icon(onPressed: () => onNotify(campaign), icon: const Icon(Icons.mark_email_unread_outlined, size: 18), label: const Text('Notify')),
              const Spacer(),
              IconButton(onPressed: () => onAttachTask(campaign), icon: const Icon(Icons.add_link_outlined), tooltip: 'Attach mission'),
              IconButton(onPressed: () => onDelete(campaign), icon: const Icon(Icons.delete_outline, color: Colors.redAccent), tooltip: 'Delete'),
            ],
          ),
          // Missions
          if (campaign.tasks.isNotEmpty) ...[
            const Divider(height: 24),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: campaign.tasks.map((task) {
                return InputChip(
                  label: Text(task.title),
                  avatar: const Icon(Icons.task_alt, size: 16),
                  onDeleted: () => onDetachTask(campaign, task),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _UserPicker extends StatefulWidget {
  const _UserPicker({required this.selectedUsers, required this.onChanged});

  final List<Map<String, dynamic>> selectedUsers;
  final ValueChanged<List<Map<String, dynamic>>> onChanged;

  @override
  State<_UserPicker> createState() => _UserPickerState();
}

class _UserPickerState extends State<_UserPicker> {
  final TextEditingController _searchController = TextEditingController();
  List<AdminUserSummary> _searchResults = [];
  bool _searching = false;
  Timer? _debounce;

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _performSearch(query));
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _searchResults = []);
      return;
    }
    setState(() => _searching = true);
    try {
      final results = await AdminApi.instance.fetchUsers(search: query.trim());
      setState(() {
        _searchResults = results.where((u) => !widget.selectedUsers.any((s) => s['id'].toString() == u.id)).toList();
        _searching = false;
      });
    } catch (e) {
      setState(() => _searching = false);
    }
  }

  void _addUser(AdminUserSummary user) {
    final updated = [...widget.selectedUsers, {
      'id': user.id,
      'handle': user.handle,
      'email': user.email,
      'name': user.name,
    }];
    widget.onChanged(updated);
    _searchController.clear();
    setState(() => _searchResults = []);
  }

  void _removeUser(int index) {
    final updated = [...widget.selectedUsers];
    updated.removeAt(index);
    widget.onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            labelText: 'Search users by handle or email',
            suffixIcon: _searching ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : null,
          ),
          onChanged: _onSearchChanged,
        ),
        if (_searchResults.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            constraints: const BoxConstraints(maxHeight: 200),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _searchResults.length,
              itemBuilder: (context, index) {
                final user = _searchResults[index];
                return ListTile(
                  dense: true,
                  title: Text(user.name),
                  subtitle: Text('${user.handle}  ${user.email ?? ''}'),
                  onTap: () => _addUser(user),
                );
              },
            ),
          ),
        const SizedBox(height: 8),
        if (widget.selectedUsers.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.selectedUsers.asMap().entries.map((entry) {
              final user = entry.value;
              return Chip(
                avatar: const Icon(Icons.person, size: 16),
                label: Text(user['handle']?.toString() ?? user['id']?.toString() ?? 'User'),
                deleteIcon: const Icon(Icons.close, size: 16),
                onDeleted: () => _removeUser(entry.key),
              );
            }).toList(),
          ),
        if (widget.selectedUsers.isEmpty)
          Text('No specific users selected.', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
      ],
    );
  }
}

class _CampaignDialog extends StatefulWidget {
  const _CampaignDialog({this.campaign});

  final CampaignSummary? campaign;

  @override
  State<_CampaignDialog> createState() => _CampaignDialogState();
}

class _CampaignDialogState extends State<_CampaignDialog> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late final TabController _tabController;
  late final TextEditingController _titleController;
  late final TextEditingController _subtitleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _emailSubjectController;
  late final TextEditingController _emailBodyController;
  late final TextEditingController _ctaLabelController;
  late final TextEditingController _ctaRouteController;
  late final TextEditingController _newUserDaysController;
  late final TextEditingController _minMallPurchasesController;
  late final TextEditingController _maxMallPurchasesController;
  late final TextEditingController _mallPurchaseDaysController;
  late final TextEditingController _minTransactionsController;
  late final TextEditingController _maxTransactionsController;
  late final TextEditingController _transactionDaysController;
  late final TextEditingController _minAgeController;
  late final TextEditingController _maxAgeController;
  late final TextEditingController _minBalanceController;
  late final TextEditingController _maxBalanceController;
  String _audience = 'all';
  bool _notifyInbox = true;
  bool _notifyEmail = false;
  String _type = 'seasonal';
  String _status = 'draft';
  DateTime? _startsAt;
  DateTime? _endsAt;
  bool _loading = false;
  List<Map<String, dynamic>> _selectedUsers = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    final campaign = widget.campaign;
    _titleController = TextEditingController(text: campaign?.title ?? '');
    _subtitleController = TextEditingController(text: campaign?.subtitle ?? '');
    _descriptionController = TextEditingController(text: campaign?.description ?? '');
    _emailSubjectController = TextEditingController(text: campaign?.emailSubject ?? '');
    _emailBodyController = TextEditingController(text: campaign?.emailBody ?? '');
    _ctaLabelController = TextEditingController(text: campaign?.ctaLabel ?? 'Explore & Earn');
    _ctaRouteController = TextEditingController(text: campaign?.ctaRoute ?? '/rewards');
    final targeting = campaign?.targeting ?? const <String, dynamic>{};
    _audience = targeting['audience']?.toString() ?? 'all';
    _notifyInbox = targeting['notification_channels'] is List ? (targeting['notification_channels'] as List).contains('inbox') : true;
    _notifyEmail = targeting['notification_channels'] is List ? (targeting['notification_channels'] as List).contains('email') : false;
    _newUserDaysController = TextEditingController(text: targeting['new_user_days']?.toString() ?? '30');
    _minMallPurchasesController = TextEditingController(text: targeting['min_mall_purchases']?.toString() ?? '');
    _maxMallPurchasesController = TextEditingController(text: targeting['max_mall_purchases']?.toString() ?? '');
    _mallPurchaseDaysController = TextEditingController(text: targeting['mall_purchase_days']?.toString() ?? '');
    _minTransactionsController = TextEditingController(text: targeting['min_transactions']?.toString() ?? '');
    _maxTransactionsController = TextEditingController(text: targeting['max_transactions']?.toString() ?? '');
    _transactionDaysController = TextEditingController(text: targeting['transaction_days']?.toString() ?? '');
    _minAgeController = TextEditingController(text: targeting['min_age']?.toString() ?? '');
    _maxAgeController = TextEditingController(text: targeting['max_age']?.toString() ?? '');
    _minBalanceController = TextEditingController(text: targeting['min_balance']?.toString() ?? '');
    _maxBalanceController = TextEditingController(text: targeting['max_balance']?.toString() ?? '');
    _type = campaign?.type ?? 'seasonal';
    _status = campaign?.status.toLowerCase() ?? 'draft';
    _startsAt = campaign?.startsAt;
    _endsAt = campaign?.endsAt;
    final resolved = targeting['resolved_users'];
    if (resolved is List) {
      _selectedUsers = resolved.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    } else if (targeting['wallet_ids'] is List) {
      _selectedUsers = (targeting['wallet_ids'] as List).map((id) => {
        'id': id.toString(),
        'handle': 'Wallet #$id',
        'email': null,
        'name': 'Wallet #$id',
      }).toList();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleController.dispose();
    _subtitleController.dispose();
    _descriptionController.dispose();
    _emailSubjectController.dispose();
    _emailBodyController.dispose();
    _ctaLabelController.dispose();
    _ctaRouteController.dispose();
    _newUserDaysController.dispose();
    _minMallPurchasesController.dispose();
    _maxMallPurchasesController.dispose();
    _mallPurchaseDaysController.dispose();
    _minTransactionsController.dispose();
    _maxTransactionsController.dispose();
    _transactionDaysController.dispose();
    _minAgeController.dispose();
    _maxAgeController.dispose();
    _minBalanceController.dispose();
    _maxBalanceController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: isStart ? _startsAt ?? DateTime.now() : _endsAt ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (selected == null) return;
    setState(() {
      if (isStart) {
        _startsAt = selected;
      } else {
        _endsAt = selected;
      }
    });
  }

  int? _parseInt(TextEditingController controller) => controller.text.trim().isEmpty ? null : int.tryParse(controller.text.trim());

  double? _parseDouble(TextEditingController controller) => controller.text.trim().isEmpty ? null : double.tryParse(controller.text.trim());

  Map<String, dynamic> _buildTargeting() {
    final walletIds = _selectedUsers.map((u) => int.tryParse(u['id']?.toString() ?? '')).whereType<int>().toList();
    return {
      'audience': _audience,
      if (walletIds.isNotEmpty) 'wallet_ids': walletIds,
      'resolved_users': _selectedUsers,
      if (_audience == 'new_users') 'new_user_days': _parseInt(_newUserDaysController) ?? 30,
      if (_parseInt(_minMallPurchasesController) != null) 'min_mall_purchases': _parseInt(_minMallPurchasesController),
      if (_parseInt(_maxMallPurchasesController) != null) 'max_mall_purchases': _parseInt(_maxMallPurchasesController),
      if (_parseInt(_mallPurchaseDaysController) != null) 'mall_purchase_days': _parseInt(_mallPurchaseDaysController),
      if (_parseInt(_minTransactionsController) != null) 'min_transactions': _parseInt(_minTransactionsController),
      if (_parseInt(_maxTransactionsController) != null) 'max_transactions': _parseInt(_maxTransactionsController),
      if (_parseInt(_transactionDaysController) != null) 'transaction_days': _parseInt(_transactionDaysController),
      if (_parseInt(_minAgeController) != null) 'min_age': _parseInt(_minAgeController),
      if (_parseInt(_maxAgeController) != null) 'max_age': _parseInt(_maxAgeController),
      if (_parseDouble(_minBalanceController) != null) 'min_balance': _parseDouble(_minBalanceController),
      if (_parseDouble(_maxBalanceController) != null) 'max_balance': _parseDouble(_maxBalanceController),
      'notification_channels': [if (_notifyInbox) 'inbox', if (_notifyEmail) 'email'],
    };
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final body = {
        'title': _titleController.text.trim(),
        'subtitle': _subtitleController.text.trim().isEmpty ? null : _subtitleController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
        'email_subject': _emailSubjectController.text.trim().isEmpty ? null : _emailSubjectController.text.trim(),
        'email_body': _emailBodyController.text.trim().isEmpty ? null : _emailBodyController.text.trim(),
        'type': _type,
        'status': _status,
        'cta_label': _ctaLabelController.text.trim().isEmpty ? null : _ctaLabelController.text.trim(),
        'cta_route': _ctaRouteController.text.trim().isEmpty ? null : _ctaRouteController.text.trim(),
        'starts_at': _startsAt?.toIso8601String(),
        'ends_at': _endsAt?.toIso8601String(),
        'banner_gradient': const ['#2563EB', '#14B8A6'],
        'targeting': _buildTargeting(),
      };
      final result = widget.campaign == null
          ? await AdminApi.instance.createCampaign(body)
          : await AdminApi.instance.updateCampaign(widget.campaign!.id, body);
      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save campaign: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _buildBasicTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          TextFormField(controller: _titleController, decoration: const InputDecoration(labelText: 'Title', hintText: 'e.g., Summer Rewards Fiesta'), validator: (value) => value?.trim().isEmpty == true ? 'Required' : null),
          const SizedBox(height: 12),
          TextField(controller: _subtitleController, decoration: const InputDecoration(labelText: 'Subtitle', hintText: 'e.g., Shop on K-Mall for the first time and unlock bonus rewards')),
          const SizedBox(height: 12),
          TextField(controller: _descriptionController, decoration: const InputDecoration(labelText: 'Description', hintText: 'e.g., Discover products from K-Mall merchants, complete your first purchase, and earn a limited-time BigK reward.'), maxLines: 3),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: const [
                    DropdownMenuItem(value: 'seasonal', child: Text('Seasonal')),
                    DropdownMenuItem(value: 'feature_exploration', child: Text('Feature Exploration')),
                    DropdownMenuItem(value: 'retention', child: Text('Retention')),
                    DropdownMenuItem(value: 'referral', child: Text('Referral')),
                    DropdownMenuItem(value: 'mall_boost', child: Text('Mall Boost')),
                  ],
                  onChanged: (value) => setState(() => _type = value ?? 'seasonal'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'draft', child: Text('Draft')),
                    DropdownMenuItem(value: 'scheduled', child: Text('Scheduled')),
                    DropdownMenuItem(value: 'live', child: Text('Live')),
                    DropdownMenuItem(value: 'paused', child: Text('Paused')),
                    DropdownMenuItem(value: 'ended', child: Text('Ended')),
                    DropdownMenuItem(value: 'archived', child: Text('Archived')),
                  ],
                  onChanged: (value) => setState(() => _status = value ?? 'draft'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: TextField(controller: _ctaLabelController, decoration: const InputDecoration(labelText: 'CTA Label', hintText: 'e.g., Shop and earn'))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _ctaRouteController, decoration: const InputDecoration(labelText: 'CTA Route', hintText: 'e.g., /mall'))),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: OutlinedButton.icon(onPressed: () => _pickDate(true), icon: const Icon(Icons.calendar_today), label: Text(_startsAt == null ? 'Start date' : DateFormat('MMM d, y').format(_startsAt!)))),
              const SizedBox(width: 12),
              Expanded(child: OutlinedButton.icon(onPressed: () => _pickDate(false), icon: const Icon(Icons.event), label: Text(_endsAt == null ? 'End date' : DateFormat('MMM d, y').format(_endsAt!)))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTargetingTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _audience,
            decoration: const InputDecoration(labelText: 'Audience'),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('All eligible users')),
              DropdownMenuItem(value: 'new_users', child: Text('New users')),
              DropdownMenuItem(value: 'specific_wallets', child: Text('Specific users')),
            ],
            onChanged: (value) => setState(() => _audience = value ?? 'all'),
          ),
          const SizedBox(height: 16),
          if (_audience == 'new_users') TextField(controller: _newUserDaysController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'New user window in days', hintText: 'e.g., 30')),
          if (_audience == 'specific_wallets') ...[
            _UserPicker(
              selectedUsers: _selectedUsers,
              onChanged: (users) => setState(() => _selectedUsers = users),
            ),
            const SizedBox(height: 16),
          ],
          const Divider(),
          const SizedBox(height: 12),
          Text('Criteria', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: _minMallPurchasesController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Min mall purchases', hintText: 'e.g., 1'))),
            const SizedBox(width: 12),
            Expanded(child: TextField(controller: _maxMallPurchasesController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Max mall purchases', hintText: 'e.g., 5'))),
          ]),
          const SizedBox(height: 12),
          TextField(controller: _mallPurchaseDaysController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Mall purchase history days, optional', hintText: 'e.g., 90')),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: _minTransactionsController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Min transactions', hintText: 'e.g., 5'))),
            const SizedBox(width: 12),
            Expanded(child: TextField(controller: _maxTransactionsController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Max transactions', hintText: 'e.g., 100'))),
          ]),
          const SizedBox(height: 12),
          TextField(controller: _transactionDaysController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Transaction history days, optional', hintText: 'e.g., 30')),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: _minAgeController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Min age', hintText: 'e.g., 18'))),
            const SizedBox(width: 12),
            Expanded(child: TextField(controller: _maxAgeController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Max age', hintText: 'e.g., 65'))),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: _minBalanceController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Min wallet balance', hintText: 'e.g., 100'))),
            const SizedBox(width: 12),
            Expanded(child: TextField(controller: _maxBalanceController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Max wallet balance', hintText: 'e.g., 10000'))),
          ]),
        ],
      ),
    );
  }

  Widget _buildNotificationsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Notification channels', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          CheckboxListTile(value: _notifyInbox, onChanged: (value) => setState(() => _notifyInbox = value ?? true), title: const Text('Wallet inbox')),
          CheckboxListTile(value: _notifyEmail, onChanged: (value) => setState(() => _notifyEmail = value ?? false), title: const Text('Email')),
          const SizedBox(height: 24),
          Text('Email content (optional)', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _emailSubjectController,
            decoration: const InputDecoration(
              labelText: 'Email subject',
              hintText: 'e.g., Unlock Summer Rewards Inside!',
              helperText: 'Leave empty to use the campaign title',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emailBodyController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Email body',
              hintText: 'e.g., Shop on K-Mall for the first time and get exclusive cashback...',
              helperText: 'Leave empty to use the campaign subtitle',
            ),
          ),
          const SizedBox(height: 16),
          Text('Users will receive campaign announcements through the selected channels once the campaign goes live.', style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final maxModalHeight = screenHeight * 0.7 < 570.0 ? screenHeight * 0.7 : 570.0;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.95,
        constraints: BoxConstraints(maxWidth: 640, maxHeight: maxModalHeight),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.campaign_outlined),
                title: Text(widget.campaign == null ? 'Create Campaign' : 'Edit Campaign'),
                trailing: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
              ),
              TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(text: 'Basic Info'),
                  Tab(text: 'Targeting'),
                  Tab(text: 'Notifications'),
                ],
              ),
              Flexible(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildBasicTab(),
                    _buildTargetingTab(),
                    _buildNotificationsTab(),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(onPressed: _loading ? null : () => Navigator.pop(context), child: const Text('Cancel')),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: _loading ? null : _save,
                      icon: _loading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save),
                      label: const Text('Save Campaign'),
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
