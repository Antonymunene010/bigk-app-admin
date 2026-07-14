import 'package:flutter/material.dart';
import '../../services/admin_api.dart';
import '../../services/localization_service.dart';
import '../../theme/app_theme.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});
  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  List<AchievementSummary>? _data;
  bool _loading = true;
  int? _expandedId;
  bool _selectionMode = false;
  final Set<int> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _data = await AdminApi.instance.fetchAchievements();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('error_loading_achievements').replaceAll('{error}', e.toString())), backgroundColor: Colors.red),
        );
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Color _rarityColor(String r) => switch (r) {
        'legendary' => const Color(0xFFFFD700),
        'epic' => const Color(0xFF9B59B6),
        'rare' => const Color(0xFF3498DB),
        _ => const Color(0xFF95A5A6),
      };

  Future<void> _toggleStatus(AchievementSummary a) async {
    try {
      final u = await AdminApi.instance.toggleAchievementStatus(a.id);
      setState(() => _data = _data?.map((x) => x.id == u.id ? u : x).toList());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.tr('error_occurred')}: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _deleteAchievement(AchievementSummary a) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('delete_achievement')),
        content: Text(context.tr('delete_achievement_confirm').replaceAll('{name}', a.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.tr('cancel'))),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await AdminApi.instance.deleteAchievement(a.id);
      setState(() => _data = _data?.where((x) => x.id != a.id).toList());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('achievement_deleted')), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.tr('error_occurred')}: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _bulkActivate() async {
    if (_selectedIds.isEmpty) return;
    try {
      for (final id in _selectedIds) {
        final achievement = _data?.firstWhere((a) => a.id == id);
        if (achievement != null && !achievement.isActive) {
          await AdminApi.instance.toggleAchievementStatus(id);
        }
      }
      await _load();
      setState(() {
        _selectedIds.clear();
        _selectionMode = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('achievements_activated')), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.tr('error_occurred')}: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _bulkDeactivate() async {
    if (_selectedIds.isEmpty) return;
    try {
      for (final id in _selectedIds) {
        final achievement = _data?.firstWhere((a) => a.id == id);
        if (achievement != null && achievement.isActive) {
          await AdminApi.instance.toggleAchievementStatus(id);
        }
      }
      await _load();
      setState(() {
        _selectedIds.clear();
        _selectionMode = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('achievements_deactivated')), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.tr('error_occurred')}: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _bulkDelete() async {
    if (_selectedIds.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Selected Achievements'),
        content: Text('Are you sure you want to delete ${_selectedIds.length} achievements? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.tr('cancel'))),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      for (final id in _selectedIds) {
        await AdminApi.instance.deleteAchievement(id);
      }
      setState(() {
        _data = _data?.where((x) => !_selectedIds.contains(x.id)).toList();
        _selectedIds.clear();
        _selectionMode = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('achievement_deleted')), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.tr('error_occurred')}: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _toggleSelection(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _selectAll() {
    setState(() {
      if (_selectedIds.length == _data?.length) {
        _selectedIds.clear();
      } else {
        _selectedIds.addAll(_data?.map((a) => a.id) ?? []);
      }
    });
  }

  Future<void> _showEditDialog(AchievementSummary a) async {
    final xpController = TextEditingController(text: a.xpReward.toString());
    final nameController = TextEditingController(text: a.name);
    final descController = TextEditingController(text: a.description);

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${context.tr('edit_achievement')}: ${a.name}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(labelText: context.tr('name')),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                decoration: InputDecoration(labelText: context.tr('description')),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: xpController,
                decoration: InputDecoration(
                  labelText: context.tr('xp_reward'),
                  helperText: context.tr('xp_reward_helper'),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, {
              'name': nameController.text,
              'description': descController.text,
              'xp_reward': int.tryParse(xpController.text) ?? a.xpReward,
            }),
            child: Text(context.tr('save_changes')),
          ),
        ],
      ),
    );

    if (result != null) {
      try {
        final updated = await AdminApi.instance.updateAchievement(a.id, result);
        setState(() => _data = _data?.map((x) => x.id == updated.id ? updated : x).toList());
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.tr('achievement_updated')), backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${context.tr('error_occurred')}: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AdminColors.lightTextPrimary;
    final secondaryColor = isDark ? Colors.white54 : AdminColors.lightTextSecondary;
    final bool isMobile = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      backgroundColor: isDark ? AdminColors.darkBackground : AdminColors.lightBackground,
      floatingActionButton: _selectionMode ? null : FloatingActionButton.extended(
        onPressed: _showCreateDialog,
        backgroundColor: AdminColors.primaryBlue,
        icon: const Icon(Icons.add),
        label: Text(context.tr('add_achievement')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _data == null || _data!.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.emoji_events_outlined, size: 64, color: secondaryColor),
                      const SizedBox(height: 16),
                      Text(context.tr('no_achievements_found'), style: TextStyle(color: secondaryColor)),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh),
                        label: Text(context.tr('refresh')),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    // Bulk operations header
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: isDark ? AdminColors.cardSurface : AdminColors.lightCardSurface,
                        border: Border(
                          bottom: BorderSide(color: isDark ? Colors.white10 : AdminColors.lightBorder),
                        ),
                      ),
                      child: isMobile
                          ? Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                TextButton.icon(
                                  onPressed: () => setState(() {
                                    _selectionMode = !_selectionMode;
                                    if (!_selectionMode) _selectedIds.clear();
                                  }),
                                  icon: Icon(_selectionMode ? Icons.close : Icons.checklist, size: 20),
                                  label: Text(_selectionMode ? context.tr('cancel') : 'Select'),
                                ),
                                if (_selectionMode) ...[
                                  TextButton.icon(
                                    onPressed: _selectAll,
                                    icon: Icon(
                                      _selectedIds.length == _data!.length
                                          ? Icons.check_box
                                          : Icons.check_box_outline_blank,
                                      size: 20,
                                    ),
                                    label: Text(_selectedIds.length == _data!.length ? context.tr('deselect_all') : context.tr('select_all')),
                                  ),
                                  Text(context.tr('selected_count').replaceAll('{count}', _selectedIds.length.toString()), style: TextStyle(color: secondaryColor)),
                                  ElevatedButton.icon(
                                    onPressed: _selectedIds.isEmpty ? null : _bulkActivate,
                                    icon: const Icon(Icons.play_arrow, size: 18),
                                    label: Text(context.tr('activate')),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _selectedIds.isEmpty ? null : _bulkDeactivate,
                                    icon: const Icon(Icons.pause, size: 18),
                                    label: Text(context.tr('deactivate')),
                                  ),
                                  ElevatedButton.icon(
                                    onPressed: _selectedIds.isEmpty ? null : _bulkDelete,
                                    icon: const Icon(Icons.delete_outline, size: 18),
                                    label: Text(context.tr('delete')),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red,
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ] else ...[
                                  const SizedBox(width: 8),
                                  Text('${_data!.length} ${context.tr('achievements').toLowerCase()}', style: TextStyle(color: secondaryColor)),
                                ],
                              ],
                            )
                          : Row(
                              children: [
                                // Selection mode toggle
                                TextButton.icon(
                                  onPressed: () => setState(() {
                                    _selectionMode = !_selectionMode;
                                    if (!_selectionMode) _selectedIds.clear();
                                  }),
                                  icon: Icon(_selectionMode ? Icons.close : Icons.checklist, size: 20),
                                  label: Text(_selectionMode ? context.tr('cancel') : 'Select'),
                                ),
                                if (_selectionMode) ...[
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    onPressed: _selectAll,
                                    icon: Icon(
                                      _selectedIds.length == _data!.length
                                          ? Icons.check_box
                                          : Icons.check_box_outline_blank,
                                      size: 20,
                                    ),
                                    label: Text(_selectedIds.length == _data!.length ? context.tr('deselect_all') : context.tr('select_all')),
                                  ),
                                  const Spacer(),
                                  Text(context.tr('selected_count').replaceAll('{count}', _selectedIds.length.toString()), style: TextStyle(color: secondaryColor)),
                                  const SizedBox(width: 16),
                                  ElevatedButton.icon(
                                    onPressed: _selectedIds.isEmpty ? null : _bulkActivate,
                                    icon: const Icon(Icons.play_arrow, size: 18),
                                    label: Text(context.tr('activate')),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    onPressed: _selectedIds.isEmpty ? null : _bulkDeactivate,
                                    icon: const Icon(Icons.pause, size: 18),
                                    label: Text(context.tr('deactivate')),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton.icon(
                                    onPressed: _selectedIds.isEmpty ? null : _bulkDelete,
                                    icon: const Icon(Icons.delete_outline, size: 18),
                                    label: Text(context.tr('delete')),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red,
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ] else ...[
                                  const Spacer(),
                                  Text('${_data!.length} ${context.tr('achievements').toLowerCase()}', style: TextStyle(color: secondaryColor)),
                                ],
                              ],
                            ),
                    ),
                    // Achievement list
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _data!.length,
                          itemBuilder: (_, i) {
                            final a = _data![i];
                            final isExpanded = _expandedId == a.id;
                            final isSelected = _selectedIds.contains(a.id);

                            return Card(
                              color: isDark ? AdminColors.cardSurface : AdminColors.lightCardSurface,
                              margin: const EdgeInsets.only(bottom: 12),
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                children: [
                                  // Header (always visible)
                            InkWell(
                              onTap: _selectionMode 
                                  ? () => _toggleSelection(a.id)
                                  : () => setState(() => _expandedId = isExpanded ? null : a.id),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    // Checkbox for selection mode
                                    if (_selectionMode) ...[
                                      Checkbox(
                                        value: isSelected,
                                        onChanged: (_) => _toggleSelection(a.id),
                                        activeColor: AdminColors.primaryBlue,
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                    CircleAvatar(
                                      backgroundColor: _rarityColor(a.rarity),
                                      child: const Icon(Icons.emoji_events, color: Colors.white, size: 20),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(a.name, style: TextStyle(
                                            color: textColor,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          )),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${a.category} • ${a.xpReward} XP • ${a.completedCount} ${context.tr('completed_count')}',
                                            style: TextStyle(color: secondaryColor, fontSize: 13),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: a.isActive
                                            ? AdminColors.success.withValues(alpha: 0.15)
                                            : AdminColors.warning.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Text(
                                        a.isActive ? context.tr('active') : context.tr('paused'),
                                        style: TextStyle(
                                          color: a.isActive ? AdminColors.success : AdminColors.warning,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Switch(
                                      value: a.isActive,
                                      activeTrackColor: AdminColors.accentTeal,
                                      onChanged: (_) => _toggleStatus(a),
                                    ),
                                    Icon(
                                      isExpanded ? Icons.expand_less : Icons.expand_more,
                                      color: secondaryColor,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // Expanded content - using AnimatedSize instead of AnimatedCrossFade
                            AnimatedSize(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeInOut,
                              child: isExpanded 
                                ? Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.white.withValues(alpha: 0.02)
                                          : const Color(0xFFF8FAFC),
                                      border: Border(
                                        top: BorderSide(color: isDark ? Colors.white10 : AdminColors.lightBorder),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 16),
                                        // Description
                                        Text(context.tr('description'), style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: textColor,
                                          fontSize: 14,
                                        )),
                                        const SizedBox(height: 8),
                                        Text(
                                          a.description.isNotEmpty ? a.description : context.tr('no_description'),
                                          style: TextStyle(color: secondaryColor),
                                        ),
                                        const SizedBox(height: 20),

                                        // Stats row - XP only (no coin reward)
                                        Wrap(
                                          spacing: 16,
                                          runSpacing: 12,
                                          children: [
                                            _StatChip(label: context.tr('xp_reward'), value: '${a.xpReward}', isDark: isDark),
                                            _StatChip(label: context.tr('completed_count'), value: '${a.completedCount}', isDark: isDark),
                                            _StatChip(label: context.tr('category'), value: a.category, isDark: isDark),
                                          ],
                                        ),
                                        const SizedBox(height: 20),

                                        // Criteria info
                                        if (a.criteria != null) ...[
                                          Text(context.tr('criteria'), style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: textColor,
                                            fontSize: 14,
                                          )),
                                          const SizedBox(height: 8),
                                          Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.grey.shade100,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              '${context.tr('type')}: ${a.criteria!['type'] ?? context.tr('unknown')}, ${context.tr('target')}: ${a.criteria!['target'] ?? 'N/A'}',
                                              style: TextStyle(color: secondaryColor, fontFamily: 'monospace'),
                                            ),
                                          ),
                                          const SizedBox(height: 20),
                                        ],

                                        // Action buttons
                                        Row(
                                          children: [
                                            ElevatedButton.icon(
                                              onPressed: () => _showEditDialog(a),
                                              icon: const Icon(Icons.edit, size: 18),
                                              label: Text(context.tr('edit_achievement')),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: AdminColors.primaryBlue,
                                                foregroundColor: Colors.white,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            OutlinedButton.icon(
                                              onPressed: () => _toggleStatus(a),
                                              icon: Icon(a.isActive ? Icons.pause : Icons.play_arrow, size: 18),
                                              label: Text(a.isActive ? context.tr('pause') : context.tr('activate')),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: a.isActive ? AdminColors.warning : AdminColors.success,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            OutlinedButton.icon(
                                              onPressed: () => _deleteAchievement(a),
                                              icon: const Icon(Icons.delete_outline, size: 18),
                                              label: Text(context.tr('delete')),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: Colors.red,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  )
                                : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
    );
  }

  Future<void> _showCreateDialog() async {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    final xpController = TextEditingController(text: '50');
    String category = 'social';
    String criteriaType = 'count';
    final targetController = TextEditingController(text: '1');
    
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AdminColors.lightTextPrimary;
    final bgColor = isDark ? AdminColors.cardSurface : AdminColors.lightCardSurface;
    
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: bgColor,
          title: Text(context.tr('create_achievement'), style: TextStyle(color: textColor)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  style: TextStyle(color: textColor),
                  decoration: InputDecoration(
                    labelText: context.tr('name'),
                    labelStyle: TextStyle(color: textColor.withValues(alpha: 0.7)),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descController,
                  style: TextStyle(color: textColor),
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: context.tr('description'),
                    labelStyle: TextStyle(color: textColor.withValues(alpha: 0.7)),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: xpController,
                  style: TextStyle(color: textColor),
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: context.tr('xp_reward'),
                    labelStyle: TextStyle(color: textColor.withValues(alpha: 0.7)),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: category,
                  dropdownColor: bgColor,
                  style: TextStyle(color: textColor),
                  decoration: InputDecoration(
                    labelText: context.tr('category'),
                    labelStyle: TextStyle(color: textColor.withValues(alpha: 0.7)),
                    border: const OutlineInputBorder(),
                  ),
                  items: ['social', 'transactions', 'spending', 'milestones', 'engagement']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setDialogState(() => category = v!),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: criteriaType,
                        dropdownColor: bgColor,
                        style: TextStyle(color: textColor),
                        decoration: InputDecoration(
                          labelText: context.tr('criteria_type'),
                          labelStyle: TextStyle(color: textColor.withValues(alpha: 0.7)),
                          border: const OutlineInputBorder(),
                        ),
                        items: ['count', 'amount', 'streak']
                            .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (v) => setDialogState(() => criteriaType = v!),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextField(
                        controller: targetController,
                        style: TextStyle(color: textColor),
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: context.tr('target'),
                          labelStyle: TextStyle(color: textColor.withValues(alpha: 0.7)),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.tr('cancel')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: AdminColors.primaryBlue),
              child: Text(context.tr('create')),
            ),
          ],
        ),
      ),
    );
    
    if (result == true && nameController.text.isNotEmpty) {
      try {
        await AdminApi.instance.createAchievement({
          'name': nameController.text,
          'description': descController.text,
          'xp_reward': int.tryParse(xpController.text) ?? 50,
          'category': category,
          'criteria': {
            'type': criteriaType,
            'target': int.tryParse(targetController.text) ?? 1,
          },
        });
        _load();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.tr('achievement_created')), backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${context.tr('error_occurred')}: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value, required this.isDark});

  final String label;
  final String value;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
        
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(
            color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
            fontSize: 11,
          )),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(
            color: isDark ? Colors.white : AdminColors.lightTextPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          )),
        ],
      ),
    );
  }
}
