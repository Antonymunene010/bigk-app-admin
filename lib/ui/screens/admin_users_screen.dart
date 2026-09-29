import 'dart:math';

import 'package:flutter/material.dart';

import '../../services/admin_api.dart';
import '../../services/admin_auth_service.dart';
import '../../theme/app_theme.dart';
import '../widgets/admin_buttons.dart';
import '../widgets/roles_matrix_dialog.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  List<AdminUserSummary>? _adminUsers;
  bool _loading = true;
  final TextEditingController _searchController = TextEditingController();
  String _roleFilter = 'all';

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
      final users = await AdminApi.instance.fetchUsers(isAdmin: true);
      setState(() {
        _adminUsers = users;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load admin users: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  List<AdminUserSummary> get _filteredUsers {
    if (_adminUsers == null) return [];
    return _adminUsers!.where((user) {
      final query = _searchController.text.trim().toLowerCase();
      if (query.isNotEmpty) {
        final matchesName = user.name.toLowerCase().contains(query);
        final matchesHandle = user.handle.toLowerCase().contains(query);
        final matchesEmail = (user.email ?? '').toLowerCase().contains(query);
        if (!matchesName && !matchesHandle && !matchesEmail) {
          return false;
        }
      }

      if (_roleFilter != 'all') {
        if (user.role != _roleFilter) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  void _showAddAdminDialog() {
    showDialog(
      context: context,
      builder: (context) => _AddAdminDialog(
        onCreated: _loadUsers,
      ),
    );
  }

  void _showAssignRoleDialog(AdminUserSummary user) {
    showDialog(
      context: context,
      builder: (context) => _AdminAssignRoleDialog(
        user: user,
        onSaved: _loadUsers,
      ),
    );
  }

  void _showResetPasswordDialog(AdminUserSummary user) {
    final passwordController = TextEditingController();
    bool isSaving = false;
    bool obscure = true;
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    String generateRandomPassword() {
      const chars = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789!@#%*';
      final rnd = Random.secure();
      return List.generate(12, (_) => chars[rnd.nextInt(chars.length)]).join();
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Reset Admin Password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reset password for ${user.name} (${user.email ?? user.handle}).'),
              const SizedBox(height: 16),
              TextField(
                controller: passwordController,
                obscureText: obscure,
                decoration: InputDecoration(
                  labelText: 'New Password',
                  helperText: 'An email will be sent informing the administrator of their new credentials.',
                  prefixIcon: const Icon(Icons.lock_reset),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Generate Random Password',
                        icon: const Icon(Icons.auto_awesome, size: 20),
                        onPressed: () {
                          setDialogState(() {
                            passwordController.text = generateRandomPassword();
                            obscure = false;
                          });
                        },
                      ),
                      IconButton(
                        icon: Icon(obscure ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setDialogState(() => obscure = !obscure),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      final newPw = passwordController.text.trim();
                      if (newPw.length < 8) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text('Password must be at least 8 characters long'),
                            backgroundColor: Colors.orange,
                          ),
                        );
                        return;
                      }
                      setDialogState(() => isSaving = true);
                      try {
                        await AdminApi.instance.resetUserPassword(user.id, newPw);
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                        scaffoldMessenger.showSnackBar(
                          SnackBar(
                            content: Text('Password updated for ${user.name}'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text('Failed to reset password: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save Password'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditAdminDialog(AdminUserSummary user) {
    final nameController = TextEditingController(text: user.name);
    bool isSaving = false;
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Edit Admin User'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Display Name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      final newName = nameController.text.trim();
                      if (newName.isEmpty) return;
                      setDialogState(() => isSaving = true);
                      try {
                        await AdminApi.instance.updateUser(user.id, {'display_name': newName});
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                        _loadUsers();
                        scaffoldMessenger.showSnackBar(
                          const SnackBar(
                            content: Text('Admin user updated'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text('Failed to update: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmRevokeAdmin(AdminUserSummary user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Revoke Admin Access'),
        content: Text('Are you sure you want to revoke admin access for ${user.name}? They will no longer be able to log in to the admin portal.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Revoke Access'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await AdminApi.instance.revokeAdminUser(user.id);
        _loadUsers();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Admin access revoked successfully.'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to revoke admin access: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _confirmDeleteAdmin(AdminUserSummary user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Admin User'),
        content: Text('Are you sure you want to delete ${user.name}? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await AdminApi.instance.deleteAdminUser(user.id);
        _loadUsers();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Admin user deleted successfully.'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete admin user: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Widget _buildActionsMenu(AdminUserSummary user) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, size: 20),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'role',
          child: Row(
            children: [
              Icon(Icons.security, size: 18, color: AdminColors.primaryBlue),
              SizedBox(width: 8),
              Text('Change Admin Role'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'password',
          child: Row(
            children: [
              Icon(Icons.lock_reset, size: 18),
              SizedBox(width: 8),
              Text('Set Password'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit, size: 18),
              SizedBox(width: 8),
              Text('Edit Details'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'revoke',
          child: Row(
            children: [
              Icon(Icons.block, size: 18, color: Colors.orange),
              SizedBox(width: 8),
              Text('Revoke Access', style: TextStyle(color: Colors.orange)),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_outline, size: 18, color: Colors.red),
              SizedBox(width: 8),
              Text('Delete', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
      ],
      onSelected: (value) {
        if (value == 'role') {
          _showAssignRoleDialog(user);
        } else if (value == 'password') {
          _showResetPasswordDialog(user);
        } else if (value == 'edit') {
          _showEditAdminDialog(user);
        } else if (value == 'revoke') {
          _confirmRevokeAdmin(user);
        } else if (value == 'delete') {
          _confirmDeleteAdmin(user);
        }
      },
    );
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'product_owner':
        return Colors.purple;
      case 'super_admin':
        return Colors.red;
      case 'finance_admin':
        return Colors.blue;
      case 'ops_admin':
        return Colors.teal;
      case 'customer_support':
        return Colors.amber.shade800;
      case 'rewards_manager':
        return Colors.orange;
      case 'compliance_reviewer':
        return Colors.indigo;
      case 'technical_admin':
        return Colors.cyan.shade800;
      case 'auditor':
        return Colors.grey.shade700;
      default:
        return AdminColors.accentEnd;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isMobile = MediaQuery.of(context).size.width < 900;
    final users = _filteredUsers;

    final totalAdmins = _adminUsers?.length ?? 0;
    final superAdmins = _adminUsers?.where((u) => u.role == 'super_admin').length ?? 0;
    final opsAdmins = _adminUsers?.where((u) => u.role != 'super_admin' && u.isAdmin).length ?? 0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: EdgeInsets.all(isMobile ? 16 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            if (!isMobile)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Access Control',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF1F2937),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Manage platform administrators, role authorizations, and credentials.',
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? Colors.white60 : const Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),
                  AdminSecondaryButton(
                    onPressed: () => RolesMatrixDialog.show(context),
                    icon: Icons.shield_outlined,
                    label: 'Roles & Permissions',
                  ),
                  const SizedBox(width: 12),
                  AdminPrimaryButton(
                    onPressed: _showAddAdminDialog,
                    icon: Icons.add,
                    label: 'Create User',
                  ),
                ],
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Access Control',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF1F2937),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Manage platform administrators, role authorizations, and credentials.',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.white60 : const Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      AdminSecondaryButton(
                        onPressed: () => RolesMatrixDialog.show(context),
                        icon: Icons.shield_outlined,
                        label: 'Roles & Permissions',
                      ),
                      AdminPrimaryButton(
                        onPressed: _showAddAdminDialog,
                        icon: Icons.add,
                        label: 'Create User',
                      ),
                    ],
                  ),
                ],
              ),
            const SizedBox(height: 24),

            // Stat Cards
            if (isMobile)
              Column(
                children: [
                  _buildMetricCard(
                    title: 'Total Admins',
                    value: totalAdmins.toString(),
                    icon: Icons.admin_panel_settings,
                    color: AdminColors.accentEnd,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 12),
                  _buildMetricCard(
                    title: 'Super Admins',
                    value: superAdmins.toString(),
                    icon: Icons.security,
                    color: Colors.red,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 12),
                  _buildMetricCard(
                    title: 'Specialized Roles',
                    value: opsAdmins.toString(),
                    icon: Icons.badge_outlined,
                    color: Colors.blue,
                    isDark: isDark,
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      title: 'Total Admins',
                      value: totalAdmins.toString(),
                      icon: Icons.admin_panel_settings,
                      color: AdminColors.accentEnd,
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildMetricCard(
                      title: 'Super Admins',
                      value: superAdmins.toString(),
                      icon: Icons.security,
                      color: Colors.red,
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildMetricCard(
                      title: 'Specialized Roles',
                      value: opsAdmins.toString(),
                      icon: Icons.badge_outlined,
                      color: Colors.blue,
                      isDark: isDark,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 24),

            // Controls: Search & Filter
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search by name, handle, or email...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF3F4F6),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  DropdownButton<String>(
                    value: _roleFilter,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('All Roles')),
                      DropdownMenuItem(value: 'product_owner', child: Text('Product Owner')),
                      DropdownMenuItem(value: 'super_admin', child: Text('Super Admin')),
                      DropdownMenuItem(value: 'finance_admin', child: Text('Finance Admin')),
                      DropdownMenuItem(value: 'ops_admin', child: Text('Operations Admin')),
                      DropdownMenuItem(value: 'customer_support', child: Text('Customer Support')),
                      DropdownMenuItem(value: 'rewards_manager', child: Text('Rewards Manager')),
                      DropdownMenuItem(value: 'compliance_reviewer', child: Text('Compliance Reviewer')),
                      DropdownMenuItem(value: 'technical_admin', child: Text('Technical Admin')),
                      DropdownMenuItem(value: 'auditor', child: Text('Auditor')),
                      DropdownMenuItem(value: 'wallet_admin', child: Text('Wallet Admin')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _roleFilter = val);
                    },
                  ),
                  const SizedBox(width: 16),
                  IconButton(
                    onPressed: _loadUsers,
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Refresh list',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Table / List
            if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(48),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (users.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(48),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.02) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Icon(Icons.person_off_outlined, size: 48, color: isDark ? Colors.white38 : Colors.grey),
                    const SizedBox(height: 12),
                    Text(
                      'No admin users found',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white70 : const Color(0xFF374151),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Try adjusting your search query or role filter.',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.white38 : const Color(0xFF9CA3AF),
                      ),
                    ),
                  ],
                ),
              )
            else if (isMobile)
              Column(
                children: users.map((user) {
                  final roleColor = _getRoleColor(user.role);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: roleColor.withValues(alpha: 0.15),
                              child: Text(
                                user.name.isNotEmpty ? user.name[0].toUpperCase() : 'A',
                                style: TextStyle(
                                  color: roleColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.name,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    user.email ?? user.handle,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: isDark ? Colors.white60 : const Color(0xFF6B7280),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            _buildActionsMenu(user),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: roleColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: roleColor.withValues(alpha: 0.3)),
                              ),
                              child: Text(
                                user.roleDisplay,
                                style: TextStyle(
                                  color: roleColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: (user.state == 'active' ? Colors.green : Colors.orange).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                user.state.toUpperCase(),
                                style: TextStyle(
                                  color: user.state == 'active' ? Colors.green : Colors.orange,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '@${user.handle}',
                                style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }).toList(),
              )
            else
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      const double minTableWidth = 800;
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
                                  border: Border(
                                    bottom: BorderSide(
                                      color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        'User',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: isDark ? Colors.white70 : const Color(0xFF6B7280),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        'Email',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: isDark ? Colors.white70 : const Color(0xFF6B7280),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        'Role',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: isDark ? Colors.white70 : const Color(0xFF6B7280),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        'Status',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: isDark ? Colors.white70 : const Color(0xFF6B7280),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 60,
                                      child: Text(
                                        'Actions',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: isDark ? Colors.white70 : const Color(0xFF6B7280),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Table rows
                              ...users.asMap().entries.map((entry) {
                                final index = entry.key;
                                final user = entry.value;
                                final roleColor = _getRoleColor(user.role);
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                  decoration: BoxDecoration(
                                    border: index < users.length - 1
                                        ? Border(
                                            bottom: BorderSide(
                                              color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04),
                                            ),
                                          )
                                        : null,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            CircleAvatar(
                                              radius: 16,
                                              backgroundColor: roleColor.withValues(alpha: 0.15),
                                              child: Text(
                                                user.name.isNotEmpty ? user.name[0].toUpperCase() : 'A',
                                                style: TextStyle(
                                                  color: roleColor,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    user.name,
                                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                  Text(
                                                    user.handle,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: isDark ? Colors.white60 : const Color(0xFF6B7280),
                                                    ),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          user.email ?? '—',
                                          style: const TextStyle(fontSize: 13),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: roleColor.withValues(alpha: 0.12),
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: roleColor.withValues(alpha: 0.3)),
                                            ),
                                            child: Text(
                                              user.roleDisplay,
                                              style: TextStyle(
                                                color: roleColor,
                                                fontWeight: FontWeight.w600,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: (user.state == 'active' ? Colors.green : Colors.orange).withValues(alpha: 0.15),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              user.state.toUpperCase(),
                                              style: TextStyle(
                                                color: user.state == 'active' ? Colors.green : Colors.orange,
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 60,
                                        child: Center(
                                          child: _buildActionsMenu(user),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Row(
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white60 : AdminColors.lightTextSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AddAdminDialog extends StatefulWidget {
  const _AddAdminDialog({required this.onCreated});

  final VoidCallback onCreated;

  @override
  State<_AddAdminDialog> createState() => _AddAdminDialogState();
}

class _AddAdminDialogState extends State<_AddAdminDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _handleController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  String _selectedRole = 'ops_admin';
  bool _obscurePassword = true;
  bool _loading = false;

  String _generateRandomPassword() {
    const chars = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789!@#%*';
    final rnd = Random.secure();
    return List.generate(12, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _handleController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      final payload = {
        'display_name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'role': _selectedRole,
        'password': _passwordController.text.trim(),
        if (_handleController.text.trim().isNotEmpty) 'handle': _handleController.text.trim(),
        if (_phoneController.text.trim().isNotEmpty) 'phone': _phoneController.text.trim(),
      };

      await AdminApi.instance.createAdminUser(payload);
      widget.onCreated();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Admin user created successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create admin user: $e'),
            backgroundColor: Colors.red,
          ),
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
        constraints: const BoxConstraints(maxWidth: 480),
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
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
                    child: const Icon(Icons.person_add, color: AdminColors.accentEnd),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Create User',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : const Color(0xFF1F2937),
                          ),
                        ),
                        Text(
                          'Create a platform user account',
                          style: TextStyle(
                            color: isDark ? Colors.white70 : const Color(0xFF6B7280),
                            fontSize: 13,
                          ),
                        ),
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
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Display Name *',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Name is required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email Address *',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Email is required';
                  if (!val.contains('@')) return 'Enter a valid email';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedRole,
                decoration: const InputDecoration(
                  labelText: 'Admin Role *',
                  prefixIcon: Icon(Icons.security),
                ),
                items: [
                  if (AdminAuthService().currentSession?.isSuperAdmin ?? false) ...[
                    const DropdownMenuItem(value: 'platform_owner', child: Text('Platform Owner')),
                    const DropdownMenuItem(value: 'super_admin', child: Text('Super Admin')),
                  ],
                  const DropdownMenuItem(value: 'platform_admin', child: Text('Platform Administrator')),
                  const DropdownMenuItem(value: 'product_owner', child: Text('Product Owner')),
                  const DropdownMenuItem(value: 'finance_admin', child: Text('Finance Administrator')),
                  const DropdownMenuItem(value: 'ops_admin', child: Text('Operations Administrator')),
                  const DropdownMenuItem(value: 'customer_support', child: Text('Customer Support')),
                  const DropdownMenuItem(value: 'rewards_manager', child: Text('Rewards Manager')),
                  const DropdownMenuItem(value: 'compliance_reviewer', child: Text('Compliance Reviewer')),
                  const DropdownMenuItem(value: 'technical_admin', child: Text('Technical Administrator')),
                  const DropdownMenuItem(value: 'auditor', child: Text('Auditor')),
                  const DropdownMenuItem(value: 'wallet_admin', child: Text('Wallet Administrator')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _selectedRole = val);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _handleController,
                      decoration: const InputDecoration(
                        labelText: 'Handle (Optional)',
                        prefixIcon: Icon(Icons.alternate_email),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _phoneController,
                      decoration: const InputDecoration(
                        labelText: 'Phone (Optional)',
                        prefixIcon: Icon(Icons.phone),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Initial Password *',
                  helperText: 'A welcome email with login credentials will be sent to this user.',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Generate Random Password',
                        icon: const Icon(Icons.auto_awesome, size: 20),
                        onPressed: () {
                          setState(() {
                            _passwordController.text = _generateRandomPassword();
                            _obscurePassword = false;
                          });
                        },
                      ),
                      IconButton(
                        icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ],
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Password is required';
                  if (val.trim().length < 8) return 'Password must be at least 8 characters';
                  return null;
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
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Create User'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminAssignRoleDialog extends StatefulWidget {
  const _AdminAssignRoleDialog({
    required this.user,
    required this.onSaved,
  });

  final AdminUserSummary user;
  final VoidCallback onSaved;

  @override
  State<_AdminAssignRoleDialog> createState() => _AdminAssignRoleDialogState();
}

class _AdminAssignRoleDialogState extends State<_AdminAssignRoleDialog> {
  late String _selectedRole;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.user.role.isNotEmpty && widget.user.role != 'user' ? widget.user.role : 'ops_admin';
  }

  Future<void> _save() async {
    setState(() => _loading = true);
    try {
      await AdminApi.instance.assignUserRole(
        widget.user.id,
        _selectedRole,
        isAdmin: true,
      );
      widget.onSaved();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Admin role updated successfully'), backgroundColor: Colors.green),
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
                  child: const Icon(Icons.security, color: AdminColors.accentEnd),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Change Admin Role',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : const Color(0xFF1F2937),
                        ),
                      ),
                      Text(
                        widget.user.name,
                        style: TextStyle(
                          color: isDark ? Colors.white70 : const Color(0xFF6B7280),
                          fontSize: 13,
                        ),
                      ),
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
              initialValue: _selectedRole,
              decoration: const InputDecoration(
                labelText: 'Role',
                prefixIcon: Icon(Icons.security),
              ),
              items: [
                if (AdminAuthService().currentSession?.isSuperAdmin ?? false) ...[
                  const DropdownMenuItem(value: 'platform_owner', child: Text('Platform Owner')),
                  const DropdownMenuItem(value: 'super_admin', child: Text('Super Admin')),
                ],
                const DropdownMenuItem(value: 'platform_admin', child: Text('Platform Administrator')),
                const DropdownMenuItem(value: 'product_owner', child: Text('Product Owner')),
                const DropdownMenuItem(value: 'finance_admin', child: Text('Finance Administrator')),
                const DropdownMenuItem(value: 'ops_admin', child: Text('Operations Administrator')),
                const DropdownMenuItem(value: 'customer_support', child: Text('Customer Support')),
                const DropdownMenuItem(value: 'rewards_manager', child: Text('Rewards Manager')),
                const DropdownMenuItem(value: 'compliance_reviewer', child: Text('Compliance Reviewer')),
                const DropdownMenuItem(value: 'technical_admin', child: Text('Technical Administrator')),
                const DropdownMenuItem(value: 'auditor', child: Text('Auditor')),
                const DropdownMenuItem(value: 'wallet_admin', child: Text('Wallet Administrator')),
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
