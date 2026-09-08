import 'package:flutter/material.dart';
import 'package:universal_html/html.dart' show AnchorElement, Blob, Url;

import '../../services/admin_api.dart';
import '../../services/admin_auth_service.dart';
import '../../services/api_client.dart';
import '../../services/localization_service.dart';
import '../../theme/app_theme.dart';
import '../widgets/admin_buttons.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  List<AdminUserSummary>? _users;
  bool _loading = true;
  final TextEditingController _searchController = TextEditingController();
  String _stateFilter = 'all';
  String _sortBy = 'name';
  AdminUserSummary? _selectedUser;
  AdminUserDetail? _selectedDetail;
  bool _detailLoading = false;
  final Map<String, AdminUserDetail> _detailCache = {};
  final Set<String> _selectedIds = {};
  bool _selectMode = false;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() => _loading = true);
    try {
      final users = await AdminApi.instance.fetchUsers();
      setState(() {
        _users = users;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('failed_load_users').replaceAll('{error}', e.toString())), backgroundColor: Colors.red),
        );
      }
    }
  }

  List<AdminUserSummary> get _filteredUsers {
    if (_users == null) return [];
    var filtered = _users!.where((user) {
      // Search filter
      final query = _searchController.text.toLowerCase();
      if (query.isNotEmpty) {
        if (!user.name.toLowerCase().contains(query) &&
            !user.handle.toLowerCase().contains(query)) {
          return false;
        }
      }
      // State filter
      if (_stateFilter != 'all' && user.state.toLowerCase() != _stateFilter.toLowerCase()) {
        return false;
      }
      return true;
    }).toList();

    // Sort
    filtered.sort((a, b) {
      switch (_sortBy) {
        case 'name':
          return a.name.compareTo(b.name);
        case 'handle':
          return a.handle.compareTo(b.handle);
        case 'balance':
          final aBalance = double.tryParse(a.balance.replaceAll(RegExp(r'[^\d.]'), '')) ?? 0;
          final bBalance = double.tryParse(b.balance.replaceAll(RegExp(r'[^\d.]'), '')) ?? 0;
          return bBalance.compareTo(aBalance);
        default:
          return 0;
      }
    });

    return filtered;
  }

  void _updateUserState(String userId, String newState) {
    if (_users == null) return;
    setState(() {
      _users = _users!
          .map((user) => user.id == userId
              ? AdminUserSummary(
                  id: user.id,
                  name: user.name,
                  handle: user.handle,
                  balance: user.balance,
                  state: newState,
                  email: user.email,
                )
              : user)
          .toList();
    });
  }

  void _openUserDetail(AdminUserSummary summary) {
    if (_selectedUser?.id == summary.id) {
      setState(() {
        _selectedUser = null;
        _selectedDetail = null;
        _detailLoading = false;
      });
      return;
    }

    setState(() {
      _selectedUser = summary;
      _selectedDetail = _detailCache[summary.id];
      _detailLoading = !_detailCache.containsKey(summary.id);
    });

    if (_detailCache.containsKey(summary.id)) return;

    AdminApi.instance.fetchUserDetail(summary.id).then((detail) {
      if (!mounted) return;
      _detailCache[summary.id] = detail;
      if (_selectedUser?.id == summary.id) {
        setState(() {
          _selectedDetail = detail;
          _detailLoading = false;
        });
      }
    });
  }

  void _showEditUserDialog(AdminUserSummary user, AdminUserDetail? detail) {
    showDialog(
      context: context,
      builder: (context) => _EditUserDialog(
        user: user,
        detail: detail,
        onSaved: () {
          _detailCache.remove(user.id);
          _loadUsers();
        },
      ),
    );
  }

  void _showAssignRoleDialog(AdminUserSummary user) {
    showDialog(
      context: context,
      builder: (context) => _AssignRoleDialog(
        user: user,
        onSaved: () {
          _detailCache.remove(user.id);
          _loadUsers();
        },
      ),
    );
  }

  void _showResetPasswordDialog(AdminUserSummary user) {
    final passwordController = TextEditingController();
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Direct Password Override'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reset password for ${user.name} (${user.email ?? user.handle}).'),
              const SizedBox(height: 16),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'New Password',
                  prefixIcon: Icon(Icons.lock_reset),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      final pwd = passwordController.text.trim();
                      if (pwd.length < 8) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Password must be at least 8 characters'), backgroundColor: Colors.red),
                        );
                        return;
                      }
                      setDialogState(() => isSaving = true);
                      try {
                        await AdminApi.instance.resetUserPassword(user.id, pwd);
                        if (mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Password updated successfully'), backgroundColor: Colors.green),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed to reset password: $e'), backgroundColor: Colors.red),
                          );
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Update Password'),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleUserSelection(String userId) {
    setState(() {
      if (_selectedIds.contains(userId)) {
        _selectedIds.remove(userId);
      } else {
        _selectedIds.add(userId);
      }
    });
  }

  void _selectAll() {
    setState(() {
      if (_selectedIds.length == _filteredUsers.length) {
        _selectedIds.clear();
      } else {
        _selectedIds.addAll(_filteredUsers.map((u) => u.id));
      }
    });
  }

  Future<void> _bulkFreezeUsers() async {
    final count = _selectedIds.length;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('freeze_users')),
        content: Text(context.tr('freeze_users_confirm').replaceAll('{count}', count.toString())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: Text(context.tr('freeze')),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    for (final id in _selectedIds) {
      try {
        await AdminApi.instance.updateUser(id, {'state': 'frozen'});
        _updateUserState(id, 'Frozen');
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to freeze some users.'), backgroundColor: Colors.red));
        }
      }
    }
    setState(() {
      _selectedIds.clear();
      _selectMode = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('bulk_frozen').replaceAll('{count}', count.toString())), backgroundColor: Colors.orange),
      );
    }
  }

  Future<void> _bulkUnfreezeUsers() async {
    final count = _selectedIds.length;
    for (final id in _selectedIds) {
      try {
        await AdminApi.instance.updateUser(id, {'state': 'active'});
        _updateUserState(id, 'Active');
      } catch (e) {
         if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to unfreeze some users.'), backgroundColor: Colors.red));
        }
      }
    }
    setState(() {
      _selectedIds.clear();
      _selectMode = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('bulk_activated').replaceAll('{count}', count.toString())), backgroundColor: Colors.green),
      );
    }
  }

  void _exportUsersCsv() {
    final users = _filteredUsers;
    if (users.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No users to export')),
      );
      return;
    }

    // Build CSV content
    final buffer = StringBuffer();
    buffer.writeln('ID,Name,Handle,Balance,State');
    for (final user in users) {
      final escapedName = user.name.replaceAll(',', ' ');
      buffer.writeln('${user.id},$escapedName,@${user.handle},${user.balance},${user.state}');
    }

    // Trigger download via web API
    _downloadCsv('users_export_${DateTime.now().millisecondsSinceEpoch}.csv', buffer.toString());

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Exported ${users.length} users'), backgroundColor: Colors.green),
    );
  }

  void _downloadCsv(String filename, String content) {
    // Web download using dart:html / universal_html
    // ignore: avoid_dynamic_calls
    final blob = Blob([content], 'text/csv');
    final url = Url.createObjectUrlFromBlob(blob);
    AnchorElement(href: url)
      ..setAttribute('download', filename)
      ..click();
    Url.revokeObjectUrl(url);
  }

  Widget _buildStatsRow(List<AdminUserSummary> users, bool isDark, Color textColor, Color secondaryColor) {
    final totalUsers = _users?.length ?? 0;
    final activeUsers = _users?.where((u) => u.state.toLowerCase() == 'active').length ?? 0;
    final pendingUsers = _users?.where((u) => u.state.toLowerCase() == 'pending_accept').length ?? 0;
    final frozenUsers = _users?.where((u) => u.state.toLowerCase() == 'frozen').length ?? 0;
    
    final bool isMobile = MediaQuery.of(context).size.width < 900;

    final cards = [
      _StatCard(
        icon: Icons.people,
        label: context.tr('total_users'),
        value: totalUsers.toString(),
        color: AdminColors.accentEnd,
        isDark: isDark,
      ),
      _StatCard(
        icon: Icons.check_circle,
        label: context.tr('active'),
        value: activeUsers.toString(),
        color: Colors.green,
        isDark: isDark,
      ),
      _StatCard(
        icon: Icons.hourglass_empty,
        label: context.tr('pending_status'),
        value: pendingUsers.toString(),
        color: Colors.purple,
        isDark: isDark,
      ),
      _StatCard(
        icon: Icons.pause_circle,
        label: context.tr('frozen'),
        value: frozenUsers.toString(),
        color: Colors.orange,
        isDark: isDark,
      ),
    ];

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: AdminSecondaryButton(
                  onPressed: () => _exportUsersCsv(),
                  icon: Icons.download_outlined,
                  label: context.tr('export'),
                ),
              ),
              if (AdminAuthService().currentSession?.canEditUsers ?? false) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: AdminPrimaryButton(
                    onPressed: () => _showInviteUserDialog(),
                    icon: Icons.person_add_outlined,
                    label: context.tr('invite_user'),
                  ),
                ),
              ],
            ],
          ),
        ],
      );
    }

    return Row(
      children: [
        ...cards.expand((card) => [card, const SizedBox(width: 16)]).toList()..removeLast(),
        const Spacer(),
        AdminSecondaryButton(
          onPressed: () => _exportUsersCsv(),
          icon: Icons.download_outlined,
          label: context.tr('export'),
        ),
        if (AdminAuthService().currentSession?.canEditUsers ?? false) ...[
          const SizedBox(width: 12),
          AdminPrimaryButton(
            onPressed: () => _showInviteUserDialog(),
            icon: Icons.person_add_outlined,
            label: context.tr('invite_user'),
          ),
        ],
      ],
    );
  }

  void _showInviteUserDialog() {
    final emailController = TextEditingController();
    final nameController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Invite New User'),
        content: Container(
          width: MediaQuery.of(context).size.width * 0.95,
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Send an invitation email for the user to create their account.',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'Email Address *',
                  hintText: 'user@example.com',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Display Name (Optional)',
                  hintText: 'John Doe',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              final email = emailController.text.trim();
              if (email.isEmpty || !email.contains('@')) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a valid email'), backgroundColor: Colors.red),
                );
                return;
              }
              Navigator.pop(ctx);
              try {
                await AdminApi.instance.inviteUser(
                  email: email,
                  displayName: nameController.text.trim().isEmpty ? null : nameController.text.trim(),
                );
                _loadUsers();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Invitation sent to $email'), backgroundColor: Colors.green),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to send invitation: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            icon: const Icon(Icons.send),
            label: const Text('Send Invitation'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteUser(AdminUserSummary user) async {
    final reasonController = TextEditingController();
    bool hardDelete = false;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          content: Container(
            width: MediaQuery.of(context).size.width * 0.95,
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Choose how you want to remove the account for ${user.name}.'),
                const SizedBox(height: 16),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment<bool>(
                      value: false,
                      icon: Icon(Icons.lock_outline),
                      label: Text('Soft delete'),
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      icon: Icon(Icons.delete_forever),
                      label: Text('Permanent delete'),
                    ),
                  ],
                  selected: {hardDelete},
                  onSelectionChanged: (selection) {
                    setDialogState(() => hardDelete = selection.first);
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  hardDelete
                      ? 'Permanently remove the wallet and linked KCC ID identity while keeping anonymized transaction audit data.'
                      : 'Deactivate the account, revoke access, and preserve records for audit purposes.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (hardDelete ? Colors.red : Colors.orange).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        hardDelete ? Icons.delete_forever : Icons.warning_amber,
                        color: hardDelete ? Colors.red : Colors.orange,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          hardDelete
                              ? 'This action is permanent. The user will lose access completely and the linked KCC ID account will be removed.'
                              : 'The account will be professionally deactivated. Access is revoked immediately, while records required for audit and compliance are retained.',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: reasonController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Reason (optional)',
                    hintText: 'Add an internal reason for this action',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, {
                'hardDelete': hardDelete,
                'reason': reasonController.text,
              }),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: Text(hardDelete ? 'Permanently Delete' : 'Deactivate Account'),
            ),
          ],
        ),
      ),
    );

    reasonController.dispose();

    if (result == null) return;

    final selectedHardDelete = result['hardDelete'] == true;
    final reason = (result['reason'] as String?)?.trim();

    try {
      await AdminApi.instance.deleteUserAccount(
        user.id,
        hardDelete: selectedHardDelete,
        reason: reason,
      );
      _loadUsers();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              selectedHardDelete
                  ? 'Account for ${user.name} permanently deleted'
                  : 'Account for ${user.name} deactivated successfully',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _cancelInvitation(AdminUserSummary user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Invitation'),
        content: Text(
          'Cancel the invitation for ${user.name} (${user.email ?? user.handle})?\n\nThis will remove the pending account and the invitation email will no longer work.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Cancel Invitation'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await AdminApi.instance.cancelUserInvitation(user.id);
      _loadUsers();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Invitation for ${user.name} cancelled'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to cancel invitation: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Widget _buildBulkActionsBar(bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AdminColors.accentEnd.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Checkbox(
            value: _selectedIds.length == _filteredUsers.length && _filteredUsers.isNotEmpty,
            onChanged: (_) => _selectAll(),
            activeColor: AdminColors.accentEnd,
          ),
          Text(
            context.tr('selected_count').replaceAll('{count}', _selectedIds.length.toString()),
            style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black87),
          ),
          const SizedBox(width: AdminButtonConstants.spacing),
          AdminSecondaryButton(
            onPressed: _bulkFreezeUsers,
            icon: Icons.lock,
            label: context.tr('freeze'),
            foregroundColor: Colors.orange,
          ),
          const SizedBox(width: AdminButtonConstants.spacing),
          AdminSecondaryButton(
            onPressed: _bulkUnfreezeUsers,
            icon: Icons.lock_open,
            label: context.tr('activate'),
            foregroundColor: Colors.green,
          ),
          const Spacer(),
          TextButton(
            onPressed: () => setState(() {
              _selectedIds.clear();
              _selectMode = false;
            }),
            child: Text(context.tr('cancel')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AdminColors.lightTextPrimary;
    final secondaryColor = isDark ? Colors.white70 : AdminColors.lightTextSecondary;
    final bool isMobile = MediaQuery.of(context).size.width < 900;
    
    if (_loading && _users == null) {
      return const Center(child: CircularProgressIndicator());
    }
    
    final users = _filteredUsers;
    
    return Padding(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width < 600 ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stats row
          _buildStatsRow(users, isDark, textColor, secondaryColor),
          const SizedBox(height: 20),
          
          // Bulk actions bar (when in select mode)
          if (_selectMode && _selectedIds.isNotEmpty)
            _buildBulkActionsBar(isDark),
          
          // Header with filters
          isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AdminIconButton(
                          icon: _selectMode ? Icons.check_box : Icons.check_box_outline_blank,
                          onPressed: () => setState(() {
                            _selectMode = !_selectMode;
                            if (!_selectMode) _selectedIds.clear();
                          }),
                          tooltip: _selectMode ? 'Exit select mode' : 'Select users',
                        ),
                        const SizedBox(width: 8),
                        AdminIconButton(
                          icon: Icons.refresh_outlined,
                          onPressed: _loadUsers,
                          tooltip: 'Refresh',
                        ),
                        const Spacer(),
                        AdminFilterDropdown<String>(
                          value: _stateFilter,
                          items: [
                            DropdownMenuItem(value: 'all', child: Text(context.tr('all_status'))),
                            DropdownMenuItem(value: 'active', child: Text(context.tr('active'))),
                            DropdownMenuItem(value: 'pending_accept', child: Text(context.tr('pending_accept'))),
                            DropdownMenuItem(value: 'frozen', child: Text(context.tr('frozen'))),
                          ],
                          onChanged: (v) => setState(() => _stateFilter = v ?? 'all'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: AdminFilterDropdown<String>(
                            value: _sortBy,
                            items: [
                              DropdownMenuItem(value: 'name', child: Text(context.tr('sort_by_name'))),
                              DropdownMenuItem(value: 'handle', child: Text(context.tr('sort_by_handle'))),
                              DropdownMenuItem(value: 'balance', child: Text(context.tr('sort_by_balance'))),
                            ],
                            onChanged: (v) => setState(() => _sortBy = v ?? 'name'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    AdminSearchField(
                      controller: _searchController,
                      hintText: '${context.tr('search_users')}...',
                      onChanged: (_) => setState(() {}),
                      width: double.infinity,
                    ),
                  ],
                )
              : Row(
                  children: [
                    // Select mode toggle
                    AdminIconButton(
                      icon: _selectMode ? Icons.check_box : Icons.check_box_outline_blank,
                      onPressed: () => setState(() {
                        _selectMode = !_selectMode;
                        if (!_selectMode) _selectedIds.clear();
                      }),
                      tooltip: _selectMode ? 'Exit select mode' : 'Select users',
                    ),
                    const SizedBox(width: AdminButtonConstants.spacing),
                    AdminIconButton(
                      icon: Icons.refresh_outlined,
                      onPressed: _loadUsers,
                      tooltip: 'Refresh',
                    ),
                    const SizedBox(width: 16),
                    // State filter
                    AdminFilterDropdown<String>(
                      value: _stateFilter,
                      items: [
                        DropdownMenuItem(value: 'all', child: Text(context.tr('all_status'))),
                        DropdownMenuItem(value: 'active', child: Text(context.tr('active'))),
                        DropdownMenuItem(value: 'pending_accept', child: Text(context.tr('pending_accept'))),
                        DropdownMenuItem(value: 'frozen', child: Text(context.tr('frozen'))),
                      ],
                      onChanged: (v) => setState(() => _stateFilter = v ?? 'all'),
                    ),
                    const SizedBox(width: 12),
                    // Sort by
                    AdminFilterDropdown<String>(
                      value: _sortBy,
                      items: [
                        DropdownMenuItem(value: 'name', child: Text(context.tr('sort_by_name'))),
                        DropdownMenuItem(value: 'handle', child: Text(context.tr('sort_by_handle'))),
                        DropdownMenuItem(value: 'balance', child: Text(context.tr('sort_by_balance'))),
                      ],
                      onChanged: (v) => setState(() => _sortBy = v ?? 'name'),
                    ),
                    const Spacer(),
                    // Search
                    AdminSearchField(
                      controller: _searchController,
                      hintText: '${context.tr('search_users')}...',
                      onChanged: (_) => setState(() {}),
                      width: 250,
                    ),
                  ],
                ),
          const SizedBox(height: 8),
          Text(
            context.tr('users_found').replaceAll('{count}', users.length.toString()),
            style: TextStyle(color: secondaryColor, fontSize: 13),
          ),
          const SizedBox(height: 16),
          
          // Table Layout with horizontal scroll on mobile
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                const double minTableWidth = 900;
                final double tableWidth = constraints.maxWidth < minTableWidth ? minTableWidth : constraints.maxWidth;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: tableWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Table header
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white.withValues(alpha: 0.03) : const Color(0xFFF9FAFB),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                          ),
                          child: Row(
                            children: [
                              if (_selectMode) const SizedBox(width: 48),
                              Expanded(flex: 2, child: Text(context.tr('user_management'), style: TextStyle(fontWeight: FontWeight.w600, color: secondaryColor, fontSize: 12))),
                              Expanded(flex: 2, child: Text(context.tr('handle'), style: TextStyle(fontWeight: FontWeight.w600, color: secondaryColor, fontSize: 12))),
                              Expanded(flex: 2, child: Text(context.tr('email'), style: TextStyle(fontWeight: FontWeight.w600, color: secondaryColor, fontSize: 12))),
                              Expanded(flex: 1, child: Text(context.tr('balance'), style: TextStyle(fontWeight: FontWeight.w600, color: secondaryColor, fontSize: 12))),
                              Expanded(flex: 1, child: Text('Role', style: TextStyle(fontWeight: FontWeight.w600, color: secondaryColor, fontSize: 12))),
                              Expanded(flex: 1, child: Text(context.tr('status'), style: TextStyle(fontWeight: FontWeight.w600, color: secondaryColor, fontSize: 12))),
                              SizedBox(width: 220, child: Text(context.tr('actions'), style: TextStyle(fontWeight: FontWeight.w600, color: const Color(0xFF6B7280), fontSize: 12))),
                            ],
                          ),
                        ),
                        // Table body
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                            ),
                            child: users.isEmpty
                                ? Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.people_outline, size: 48, color: secondaryColor),
                                        const SizedBox(height: 12),
                                        Text(context.tr('no_users_found'), style: TextStyle(color: secondaryColor)),
                                      ],
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: users.length,
                                    separatorBuilder: (_, _) => Divider(height: 1, color: isDark ? Colors.white10 : AdminColors.lightBorder),
                                    itemBuilder: (context, index) {
                                      final user = users[index];
                                      final isActive = user.state.toLowerCase() == 'active';
                                      final isPending = user.state.toLowerCase() == 'pending_accept';
                                      final isSelected = _selectedUser?.id == user.id;
                                      
                                      return Column(
                                        children: [
                                          InkWell(
                                            onTap: () => _selectMode ? _toggleUserSelection(user.id) : _openUserDetail(user),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                                              color: isSelected 
                                                  ? (isDark ? Colors.orange.withValues(alpha: 0.1) : const Color(0xFFFFF7ED))
                                                  : _selectedIds.contains(user.id)
                                                      ? (isDark ? AdminColors.accentEnd.withValues(alpha: 0.1) : const Color(0xFFF0FDF4))
                                                      : null,
                                              child: Row(
                                                children: [
                                                  if (_selectMode)
                                                    Padding(
                                                      padding: const EdgeInsets.only(right: 12),
                                                      child: Checkbox(
                                                        value: _selectedIds.contains(user.id),
                                                        onChanged: (_) => _toggleUserSelection(user.id),
                                                        activeColor: AdminColors.accentEnd,
                                                      ),
                                                    ),
                                                   Expanded(
                                                     flex: 2,
                                                     child: Row(
                                                       children: [
                                                         CircleAvatar(
                                                           radius: 18,
                                                           backgroundColor: AdminColors.accentEnd.withValues(alpha: 0.15),
                                                           child: Text(
                                                             user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                                                             style: const TextStyle(color: AdminColors.accentEnd, fontWeight: FontWeight.w600),
                                                           ),
                                                         ),
                                                         const SizedBox(width: 12),
                                                         Expanded(
                                                           child: Text(
                                                             user.name,
                                                             style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
                                                             overflow: TextOverflow.ellipsis,
                                                           ),
                                                         ),
                                                       ],
                                                     ),
                                                   ),
                                                   Expanded(
                                                     flex: 2,
                                                     child: Text(user.handle, style: TextStyle(color: secondaryColor)),
                                                   ),
                                                   Expanded(
                                                     flex: 2,
                                                     child: Text(
                                                       user.email ?? '-',
                                                       style: TextStyle(color: secondaryColor),
                                                       overflow: TextOverflow.ellipsis,
                                                     ),
                                                   ),
                                                   Expanded(
                                                     flex: 1,
                                                     child: Text(
                                                       user.balance,
                                                       style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
                                                     ),
                                                   ),
                                                   Expanded(
                                                     flex: 1,
                                                     child: Container(
                                                       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                       decoration: BoxDecoration(
                                                         color: (user.isAdmin ? AdminColors.accentEnd : Colors.blueGrey).withValues(alpha: 0.12),
                                                         borderRadius: BorderRadius.circular(20),
                                                       ),
                                                       child: Text(
                                                         user.roleDisplay,
                                                         style: TextStyle(
                                                           color: user.isAdmin ? AdminColors.accentEnd : Colors.blueGrey,
                                                           fontWeight: FontWeight.w600,
                                                           fontSize: 12,
                                                         ),
                                                         overflow: TextOverflow.ellipsis,
                                                         textAlign: TextAlign.center,
                                                       ),
                                                     ),
                                                   ),
                                                   Expanded(
                                                     flex: 1,
                                                     child: Container(
                                                       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                       decoration: BoxDecoration(
                                                         color: (isPending ? Colors.purple : isActive ? Colors.green : Colors.orange).withValues(alpha: 0.12),
                                                         borderRadius: BorderRadius.circular(20),
                                                       ),
                                                       child: Text(
                                                         isPending ? context.tr('pending_accept') : user.state,
                                                         style: TextStyle(
                                                           color: isPending ? Colors.purple : isActive ? Colors.green : Colors.orange,
                                                           fontWeight: FontWeight.w600,
                                                           fontSize: 12,
                                                         ),
                                                         textAlign: TextAlign.center,
                                                       ),
                                                     ),
                                                   ),
                                                  SizedBox(
                                                    width: 220,
                                                    child: Row(
                                                      mainAxisAlignment: MainAxisAlignment.end,
                                                      children: [
                                                        if (!isPending) ...[
                                                          if (AdminAuthService().currentSession?.canEditUsers ?? false)
                                                            IconButton(
                                                              icon: Icon(Icons.edit_outlined, size: 18, color: secondaryColor),
                                                              onPressed: () => _showEditUserDialog(user, _detailCache[user.id]),
                                                              tooltip: 'Edit User',
                                                            ),
                                                          if (AdminAuthService().currentSession?.canManageAdmins ?? false)
                                                            IconButton(
                                                              icon: const Icon(Icons.admin_panel_settings_outlined, size: 18, color: AdminColors.accentEnd),
                                                              onPressed: () => _showAssignRoleDialog(user),
                                                              tooltip: 'Assign Role',
                                                            ),
                                                          if (AdminAuthService().currentSession?.canEditUsers ?? false)
                                                            IconButton(
                                                              icon: const Icon(Icons.lock_reset, size: 18, color: Colors.amber),
                                                              onPressed: () => _showResetPasswordDialog(user),
                                                              tooltip: 'Reset Password',
                                                            ),
                                                        ],
                                                        if (AdminAuthService().currentSession?.canSuspendUsers ?? false) ...[
                                                          if (isPending)
                                                            IconButton(
                                                              icon: const Icon(Icons.cancel_outlined, size: 18, color: Colors.orange),
                                                              onPressed: () => _cancelInvitation(user),
                                                              tooltip: 'Cancel Invitation',
                                                            )
                                                          else
                                                            IconButton(
                                                              icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                                                              onPressed: () => _deleteUser(user),
                                                              tooltip: 'Delete User',
                                                            ),
                                                        ],
                                                        Icon(
                                                          isSelected ? Icons.expand_less : Icons.expand_more,
                                                          color: secondaryColor,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          AnimatedSwitcher(
                                            duration: const Duration(milliseconds: 250),
                                            child: isSelected
                                                ? _InlineUserDetail(
                                                    key: ValueKey('detail-${user.id}'),
                                                    user: user,
                                                    detail: _selectedDetail,
                                                    loading: _detailLoading && _selectedDetail == null,
                                                    onToggleState: () async {
                                                      final isActive = user.state.toLowerCase() == 'active';
                                                      final newState = isActive ? 'frozen' : 'active';
                                                      final messenger = ScaffoldMessenger.of(context);
                                                      try {
                                                        await AdminApi.instance.updateUser(user.id, {'state': newState});
                                                        if (mounted) _updateUserState(user.id, isActive ? 'Frozen' : 'Active');
                                                      } catch (e) {
                                                        if (mounted) messenger.showSnackBar(SnackBar(content: Text('Failed to update state: $e'), backgroundColor: Colors.red));
                                                      }
                                                    },
                                                    onEdit: () => _showEditUserDialog(user, _selectedDetail),
                                                  )
                                                : const SizedBox.shrink(),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                          ),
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
  }
}

class _InlineUserDetail extends StatelessWidget {
  const _InlineUserDetail({
    super.key,
    required this.user,
    required this.detail,
    required this.loading,
    required this.onToggleState,
    required this.onEdit,
  });

  final AdminUserSummary user;
  final AdminUserDetail? detail;
  final bool loading;
  final VoidCallback onToggleState;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AdminColors.lightTextPrimary;
    final secondaryColor = isDark ? Colors.white70 : AdminColors.lightTextSecondary;
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.02) : const Color(0xFFF8FAFC),
        border: Border(
          bottom: BorderSide(color: isDark ? Colors.white10 : AdminColors.lightBorder),
        ),
      ),
      child: loading
          ? const SizedBox(height: 160, child: Center(child: CircularProgressIndicator()))
          : detail == null
              ? SizedBox(height: 160, child: Center(child: Text(context.tr('unable_load_details'), style: TextStyle(color: secondaryColor))))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: AdminColors.accentEnd.withValues(alpha: 0.15),
                          child: Icon(Icons.person, color: AdminColors.accentEnd),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(detail!.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: textColor)),
                              const SizedBox(height: 4),
                              Text(detail!.handle, style: TextStyle(color: secondaryColor)),
                              if (user.email != null && user.email!.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Icon(Icons.email_outlined, size: 14, color: secondaryColor),
                                    const SizedBox(width: 4),
                                    Text(user.email!, style: TextStyle(color: secondaryColor, fontSize: 13)),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        if (user.email != null && user.email!.isNotEmpty)
                          _InfoPill(label: context.tr('email'), value: user.email!, isDark: isDark),
                        _InfoPill(label: 'Role', value: user.roleDisplay, isDark: isDark),
                        _InfoPill(label: context.tr('balance'), value: detail!.balance, isDark: isDark),
                        _InfoPill(
                          label: context.tr('joined'),
                          value: '${detail!.joinedAt.year}-${detail!.joinedAt.month.toString().padLeft(2, '0')}-${detail!.joinedAt.day.toString().padLeft(2, '0')}',
                          isDark: isDark,
                        ),
                        _InfoPill(label: context.tr('lifetime_volume'), value: detail!.totalVolume, isDark: isDark),
                        _InfoPill(label: context.tr('last_active'), value: detail!.lastActive, isDark: isDark),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if ((AdminAuthService().currentSession?.canSuspendUsers ?? false) ||
                        (AdminAuthService().currentSession?.canEditUsers ?? false))
                      Row(
                        children: [
                          if (AdminAuthService().currentSession?.canSuspendUsers ?? false)
                            Builder(
                              builder: (context) {
                                final isActive = user.state.toLowerCase() == 'active';
                                return ElevatedButton.icon(
                                  onPressed: onToggleState,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isActive 
                                        ? Colors.orange.withValues(alpha: 0.15)
                                        : Colors.green.withValues(alpha: 0.15),
                                    foregroundColor: isActive 
                                        ? Colors.orange
                                        : Colors.green,
                                    elevation: 0,
                                  ),
                                  icon: Icon(isActive ? Icons.lock : Icons.lock_open),
                                  label: Text(isActive ? context.tr('freeze_account') : context.tr('unfreeze_account')),
                                );
                              },
                            ),
                          if ((AdminAuthService().currentSession?.canSuspendUsers ?? false) &&
                              (AdminAuthService().currentSession?.canEditUsers ?? false))
                            const SizedBox(width: 12),
                          if (AdminAuthService().currentSession?.canEditUsers ?? false)
                            OutlinedButton.icon(
                              onPressed: onEdit,
                              icon: const Icon(Icons.edit_outlined),
                              label: Text(context.tr('edit_user')),
                            ),
                        ],
                      ),
                    const SizedBox(height: 20),
                    Text(context.tr('recent_activity'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor)),
                    const SizedBox(height: 12),
                    if (detail!.recentActivity.isEmpty)
                      Text(context.tr('no_recent_activity'), style: TextStyle(color: secondaryColor, fontSize: 13))
                    else
                      ...detail!.recentActivity.take(5).map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: (entry.credit ? Colors.green : Colors.red).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  entry.credit ? Icons.call_received : Icons.call_made,
                                  size: 16,
                                  color: entry.credit ? Colors.green : Colors.red,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(entry.label, style: TextStyle(fontWeight: FontWeight.w500, color: textColor, fontSize: 13)),
                                    Text(entry.relativeTime, style: TextStyle(color: secondaryColor, fontSize: 11)),
                                  ],
                                ),
                              ),
                              Text(
                                entry.amount,
                                style: TextStyle(
                                  color: entry.credit ? Colors.green : Colors.red,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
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

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.label, required this.value, this.isDark = true});

  final String label;
  final String value;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF1F5F9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: TextStyle(color: isDark ? Colors.white70 : AdminColors.lightTextSecondary, fontSize: 12)),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? Colors.white : AdminColors.lightTextPrimary)),
        ],
      ),
    );
  }
}

class _EditUserDialog extends StatefulWidget {
  const _EditUserDialog({
    required this.user,
    required this.detail,
    required this.onSaved,
  });

  final AdminUserSummary user;
  final AdminUserDetail? detail;
  final VoidCallback onSaved;

  @override
  State<_EditUserDialog> createState() => _EditUserDialogState();
}

class _EditUserDialogState extends State<_EditUserDialog> {
  late TextEditingController _nameController;
  late TextEditingController _passwordController;
  bool _loading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.detail?.name ?? widget.user.name);
    _passwordController = TextEditingController();
    _passwordController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Compute password strength: 0–4 based on criteria met.
  int _passwordStrength(String pw) {
    if (pw.isEmpty) return 0;
    int score = 0;
    if (pw.length >= 8) score++;
    if (pw.contains(RegExp(r'[A-Z]'))) score++;
    if (pw.contains(RegExp(r'[0-9]'))) score++;
    if (pw.contains(RegExp(r'[!@#\$%\^&\*\?\+\-_]'))) score++;
    return score;
  }

  String _strengthLabel(int score) {
    switch (score) {
      case 0: return '';
      case 1: return 'Weak';
      case 2: return 'Fair';
      case 3: return 'Good';
      default: return 'Strong';
    }
  }

  Color _strengthColor(int score) {
    switch (score) {
      case 1: return Colors.red;
      case 2: return Colors.orange;
      case 3: return Colors.amber.shade700;
      default: return Colors.green;
    }
  }

  Future<void> _save() async {
    setState(() => _loading = true);
    try {
      // Build update data (display_name only — password is handled separately)
      final Map<String, dynamic> data = {};
      if (_nameController.text.isNotEmpty && _nameController.text != widget.user.name) {
        data['display_name'] = _nameController.text;
      }

      final hasPassword = _passwordController.text.isNotEmpty;

      if (data.isEmpty && !hasPassword) {
        Navigator.pop(context);
        return;
      }

      // Update display name if changed
      if (data.isNotEmpty) {
        await AdminApi.instance.updateUser(widget.user.id, data);
      }

      // Reset password via dedicated endpoint (updates both wallet + KCC ID)
      if (hasPassword) {
        await AdminApi.instance.resetUserPassword(widget.user.id, _passwordController.text);
      }

      widget.onSaved();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User updated successfully'), backgroundColor: Colors.green),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: e.statusCode == 422 ? Colors.orange : Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update user: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pw = _passwordController.text;
    final strength = _passwordStrength(pw);
    
    return Dialog(
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.95,
        constraints: const BoxConstraints(maxWidth: 400),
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
                    color: AdminColors.accentEnd.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.edit, color: AdminColors.accentEnd),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Edit User', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: isDark ? Colors.white : const Color(0xFF1F2937))),
                      Text(widget.user.handle, style: TextStyle(color: isDark ? Colors.white70 : const Color(0xFF6B7280), fontSize: 13)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Display Name',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              // Opt out of autofill — this is an admin-reset field, not a login form
              autofillHints: const [],
              decoration: InputDecoration(
                labelText: 'New Password (leave empty to keep current)',
                prefixIcon: const Icon(Icons.lock_outline),
                helperText: 'Only fill this if you need to reset the password',
                suffixIcon: IconButton(
                  icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                ),
              ),
            ),
            // Password strength indicator
            if (pw.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: strength / 4.0,
                        minHeight: 6,
                        backgroundColor: isDark ? Colors.white12 : Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation<Color>(_strengthColor(strength)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _strengthLabel(strength),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _strengthColor(strength),
                    ),
                  ),
                ],
              ),
            ],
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
                  onPressed: _loading ? null : _save,
                  child: _loading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Save Changes'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.isDark,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final bool isMobile = MediaQuery.of(context).size.width < 900;
    return Container(
      padding: EdgeInsets.all(isMobile ? 12 : 16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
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
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white60 : AdminColors.lightTextSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white60 : AdminColors.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _AssignRoleDialog extends StatefulWidget {
  const _AssignRoleDialog({
    required this.user,
    required this.onSaved,
  });

  final AdminUserSummary user;
  final VoidCallback onSaved;

  @override
  State<_AssignRoleDialog> createState() => _AssignRoleDialogState();
}

class _AssignRoleDialogState extends State<_AssignRoleDialog> {
  late String _selectedRole;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.user.role.isNotEmpty ? widget.user.role : 'super_admin';
  }

  Future<void> _save() async {
    setState(() => _loading = true);
    try {
      await AdminApi.instance.assignUserRole(
        widget.user.id,
        _selectedRole,
        isAdmin: _selectedRole != 'user',
      );
      widget.onSaved();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User role updated successfully'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update role: $e'), backgroundColor: Colors.red),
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
        constraints: const BoxConstraints(maxWidth: 400),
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
                    color: AdminColors.accentEnd.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.admin_panel_settings, color: AdminColors.accentEnd),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Assign User Role', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: isDark ? Colors.white : const Color(0xFF1F2937))),
                      Text(widget.user.name, style: TextStyle(color: isDark ? Colors.white70 : const Color(0xFF6B7280), fontSize: 13)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              value: _selectedRole,
              decoration: const InputDecoration(
                labelText: 'Role',
                prefixIcon: Icon(Icons.security),
              ),
              items: const [
                DropdownMenuItem(value: 'product_owner', child: Text('Product Owner')),
                DropdownMenuItem(value: 'super_admin', child: Text('Super Admin')),
                DropdownMenuItem(value: 'finance_admin', child: Text('Finance Administrator')),
                DropdownMenuItem(value: 'ops_admin', child: Text('Operations Administrator')),
                DropdownMenuItem(value: 'customer_support', child: Text('Customer Support')),
                DropdownMenuItem(value: 'rewards_manager', child: Text('Rewards Manager')),
                DropdownMenuItem(value: 'compliance_reviewer', child: Text('Compliance & Risk Reviewer')),
                DropdownMenuItem(value: 'technical_admin', child: Text('Technical Administrator')),
                DropdownMenuItem(value: 'auditor', child: Text('Auditor')),
                DropdownMenuItem(value: 'user', child: Text('Standard User')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _selectedRole = val);
              },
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
                  onPressed: _loading ? null : _save,
                  child: _loading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Save Role'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
