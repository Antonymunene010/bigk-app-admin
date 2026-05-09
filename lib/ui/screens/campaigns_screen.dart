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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        AdminApi.instance.fetchCampaigns(),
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

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
          Expanded(
            child: campaigns.isEmpty
                ? const Center(child: Text('No campaigns yet. Create a seasonal campaign to get started.'))
                : ListView.separated(
                    itemCount: campaigns.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final campaign = campaigns[index];
                      final color = _statusColor(campaign.status);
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
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(color: color.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(12)),
                                  child: Icon(Icons.campaign, color: color),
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
                                Chip(label: Text(campaign.status), backgroundColor: color.withValues(alpha: 0.14), labelStyle: TextStyle(color: color)),
                                IconButton(onPressed: () => _showCampaignDialog(campaign), icon: const Icon(Icons.edit_outlined)),
                                IconButton(onPressed: () => _deleteCampaign(campaign), icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              children: [
                                _InfoChip(icon: Icons.category_outlined, label: campaign.type.replaceAll('_', ' ')),
                                _InfoChip(icon: Icons.task_alt, label: '${campaign.tasksCount} missions'),
                                if (campaign.startsAt != null) _InfoChip(icon: Icons.play_arrow, label: 'Starts ${DateFormat('MMM d').format(campaign.startsAt!)}'),
                                if (campaign.endsAt != null) _InfoChip(icon: Icons.flag_outlined, label: 'Ends ${DateFormat('MMM d').format(campaign.endsAt!)}'),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Text('Missions', style: TextStyle(fontWeight: FontWeight.w700, color: isDark ? Colors.white : AdminColors.lightTextPrimary)),
                                const Spacer(),
                                TextButton.icon(onPressed: () => _attachTask(campaign), icon: const Icon(Icons.add), label: const Text('Attach Mission')),
                              ],
                            ),
                            if (campaign.tasks.isEmpty)
                              Text('No missions attached yet.', style: TextStyle(color: isDark ? Colors.white54 : AdminColors.lightTextSecondary))
                            else
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: campaign.tasks.map((task) {
                                  return InputChip(
                                    label: Text(task.title),
                                    avatar: const Icon(Icons.task_alt, size: 16),
                                    onDeleted: () => _detachTask(campaign, task),
                                  );
                                }).toList(),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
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

class _CampaignDialog extends StatefulWidget {
  const _CampaignDialog({this.campaign});

  final CampaignSummary? campaign;

  @override
  State<_CampaignDialog> createState() => _CampaignDialogState();
}

class _CampaignDialogState extends State<_CampaignDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _subtitleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _ctaLabelController;
  late final TextEditingController _ctaRouteController;
  String _type = 'seasonal';
  String _status = 'draft';
  DateTime? _startsAt;
  DateTime? _endsAt;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final campaign = widget.campaign;
    _titleController = TextEditingController(text: campaign?.title ?? '');
    _subtitleController = TextEditingController(text: campaign?.subtitle ?? '');
    _descriptionController = TextEditingController(text: campaign?.description ?? '');
    _ctaLabelController = TextEditingController(text: campaign?.ctaLabel ?? 'Explore & Earn');
    _ctaRouteController = TextEditingController(text: campaign?.ctaRoute ?? '/rewards');
    _type = campaign?.type ?? 'seasonal';
    _status = campaign?.status.toLowerCase() ?? 'draft';
    _startsAt = campaign?.startsAt;
    _endsAt = campaign?.endsAt;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _descriptionController.dispose();
    _ctaLabelController.dispose();
    _ctaRouteController.dispose();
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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final body = {
        'title': _titleController.text.trim(),
        'subtitle': _subtitleController.text.trim().isEmpty ? null : _subtitleController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
        'type': _type,
        'status': _status,
        'cta_label': _ctaLabelController.text.trim().isEmpty ? null : _ctaLabelController.text.trim(),
        'cta_route': _ctaRouteController.text.trim().isEmpty ? null : _ctaRouteController.text.trim(),
        'starts_at': _startsAt?.toIso8601String(),
        'ends_at': _endsAt?.toIso8601String(),
        'banner_gradient': const ['#2563EB', '#14B8A6'],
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

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 620,
        constraints: const BoxConstraints(maxHeight: 720),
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
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      TextFormField(controller: _titleController, decoration: const InputDecoration(labelText: 'Title'), validator: (value) => value?.trim().isEmpty == true ? 'Required' : null),
                      const SizedBox(height: 12),
                      TextField(controller: _subtitleController, decoration: const InputDecoration(labelText: 'Subtitle')),
                      const SizedBox(height: 12),
                      TextField(controller: _descriptionController, decoration: const InputDecoration(labelText: 'Description'), maxLines: 3),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _type,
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
                              value: _status,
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
                          Expanded(child: TextField(controller: _ctaLabelController, decoration: const InputDecoration(labelText: 'CTA Label'))),
                          const SizedBox(width: 12),
                          Expanded(child: TextField(controller: _ctaRouteController, decoration: const InputDecoration(labelText: 'CTA Route'))),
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
