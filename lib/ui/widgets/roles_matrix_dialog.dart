import 'package:flutter/material.dart';
import '../../services/admin_api.dart';
import '../../theme/app_theme.dart';

class RolesMatrixDialog extends StatefulWidget {
  const RolesMatrixDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => const RolesMatrixDialog(),
    );
  }

  @override
  State<RolesMatrixDialog> createState() => _RolesMatrixDialogState();
}

class _RolesMatrixDialogState extends State<RolesMatrixDialog> {
  final AdminApi _api = AdminApi.instance;

  bool _loading = true;
  String? _error;
  bool _canCustomize = false;
  List<Map<String, dynamic>> _roles = [];
  List<Map<String, dynamic>> _categories = [];

  String? _selectedRoleKey;
  bool _isEditing = false;
  bool _isSaving = false;
  Set<String> _draftPermissions = {};

  @override
  void initState() {
    super.initState();
    _loadMatrix();
  }

  Future<void> _loadMatrix() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await _api.fetchRolesMatrix();
      final rolesList = (data['roles'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [];
      final catList = (data['permission_categories'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [];

      final canCustomize = data['can_customize'] == true;

      setState(() {
        _canCustomize = canCustomize;
        _roles = rolesList;
        _categories = catList;
        _loading = false;
        if (rolesList.isNotEmpty) {
          if (_selectedRoleKey == null ||
              !rolesList.any((r) => r['key'] == _selectedRoleKey)) {
            _selectRole(rolesList.first['key'] as String);
          } else {
            _selectRole(_selectedRoleKey!);
          }
        }
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _selectRole(String roleKey) {
    final role = _roles.firstWhere(
      (r) => r['key'] == roleKey,
      orElse: () => <String, dynamic>{},
    );
    final perms = (role['permissions'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toSet() ??
        {};

    setState(() {
      _selectedRoleKey = roleKey;
      _draftPermissions = Set<String>.from(perms);
      _isEditing = false;
    });
  }

  Future<void> _savePermissions() async {
    if (_selectedRoleKey == null) return;
    setState(() => _isSaving = true);

    try {
      await _api.updateRolePermissions(
        _selectedRoleKey!,
        _draftPermissions.toList(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Role permissions updated successfully.'),
            backgroundColor: AdminColors.success,
          ),
        );
      }

      await _loadMatrix();
      setState(() {
        _isSaving = false;
        _isEditing = false;
      });
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save permissions: $e'),
            backgroundColor: AdminColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _resetPermissions() async {
    if (_selectedRoleKey == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Permissions?'),
        content: const Text(
          'This will restore this role to default platform capabilities.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AdminColors.danger),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isSaving = true);
    try {
      await _api.resetRolePermissions(_selectedRoleKey!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Role restored to platform defaults.'),
            backgroundColor: AdminColors.success,
          ),
        );
      }
      await _loadMatrix();
      setState(() {
        _isSaving = false;
        _isEditing = false;
      });
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to reset role: $e'),
            backgroundColor: AdminColors.danger,
          ),
        );
      }
    }
  }

  IconData _resolveCategoryIcon(String? iconName) {
    switch (iconName) {
      case 'account_balance_wallet':
        return Icons.account_balance_wallet_outlined;
      case 'manage_accounts':
        return Icons.manage_accounts_outlined;
      case 'receipt_long':
        return Icons.receipt_long_outlined;
      case 'card_giftcard':
        return Icons.card_giftcard_outlined;
      case 'security':
        return Icons.security;
      case 'admin_panel_settings':
        return Icons.admin_panel_settings_outlined;
      case 'tune':
        return Icons.tune;
      default:
        return Icons.folder_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.of(context).size;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: isDark ? AdminColors.cardSurface : AdminColors.lightCardSurface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 820,
          maxHeight: size.height * 0.88,
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: isDark ? Colors.white10 : AdminColors.lightBorder,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AdminColors.primaryBlue.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.shield_outlined,
                      color: AdminColors.primaryBlue,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Roles & Permissions Matrix',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Review privileges assigned to each role. Customize permissions for your platform.',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.white60 : AdminColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: 'Close',
                  ),
                ],
              ),
            ),

            // Body
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.error_outline, color: AdminColors.danger, size: 40),
                                const SizedBox(height: 12),
                                Text(
                                  'Failed to load roles matrix',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(_error!, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                const SizedBox(height: 16),
                                FilledButton.icon(
                                  onPressed: _loadMatrix,
                                  icon: const Icon(Icons.refresh, size: 16),
                                  label: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : _buildMatrixContent(isDark),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: isDark ? Colors.white10 : AdminColors.lightBorder,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_canCustomize && _isEditing)
                    TextButton.icon(
                      onPressed: _isSaving ? null : _resetPermissions,
                      icon: const Icon(Icons.restore, size: 16, color: AdminColors.danger),
                      label: const Text(
                        'Reset to Default',
                        style: TextStyle(color: AdminColors.danger),
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                  Row(
                    children: [
                      if (_canCustomize && _isEditing) ...[
                        OutlinedButton(
                          onPressed: _isSaving
                              ? null
                              : () {
                                  if (_selectedRoleKey != null) {
                                    _selectRole(_selectedRoleKey!);
                                  }
                                },
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: _isSaving ? null : _savePermissions,
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.check, size: 16),
                          label: const Text('Save Changes'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AdminColors.primaryBlue,
                          ),
                        ),
                      ] else ...[
                        FilledButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: FilledButton.styleFrom(
                            backgroundColor: AdminColors.primaryBlue,
                          ),
                          child: const Text('Done'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMatrixContent(bool isDark) {
    final selectedRole = _roles.firstWhere(
      (r) => r['key'] == _selectedRoleKey,
      orElse: () => <String, dynamic>{},
    );

    final roleName = selectedRole['name']?.toString() ?? _selectedRoleKey ?? '';
    final roleDesc = selectedRole['description']?.toString() ?? '';
    final isCustomized = selectedRole['is_customized'] == true;

    int totalCaps = 0;
    for (final cat in _categories) {
      final perms = (cat['permissions'] as List<dynamic>?) ?? [];
      totalCaps += perms.length;
    }

    final activeCaps = _draftPermissions.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Role selection chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _roles.map((role) {
                final key = role['key'] as String;
                final name = role['name']?.toString() ?? key;
                final isSelected = key == _selectedRoleKey;
                final isCustom = role['is_customized'] == true;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(name),
                        if (isCustom) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: AdminColors.warning.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Custom',
                              style: TextStyle(fontSize: 10, color: AdminColors.warning, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ],
                    ),
                    selected: isSelected,
                    selectedColor: AdminColors.primaryBlue.withValues(alpha: 0.2),
                    side: BorderSide(
                      color: isSelected ? AdminColors.primaryBlue : (isDark ? Colors.white12 : AdminColors.lightBorder),
                    ),
                    onSelected: (val) {
                      if (val) _selectRole(key);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),

          // Role Description & Controls Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.grey.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? Colors.white10 : AdminColors.lightBorder,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            roleName,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AdminColors.primaryBlue.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '$activeCaps of $totalCaps capabilities',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AdminColors.primaryBlue,
                              ),
                            ),
                          ),
                          if (isCustomized) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AdminColors.warning.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Customized by Admin',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AdminColors.warning,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        roleDesc,
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark ? Colors.white60 : AdminColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_canCustomize) ...[
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _isEditing = !_isEditing;
                      });
                    },
                    icon: Icon(
                      _isEditing ? Icons.check_circle_outline : Icons.edit_outlined,
                      size: 16,
                    ),
                    label: Text(_isEditing ? 'Editing Mode' : 'Customize Role'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _isEditing ? AdminColors.primaryBlue : null,
                      side: BorderSide(
                        color: _isEditing ? AdminColors.primaryBlue : (isDark ? Colors.white24 : Colors.grey.shade400),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Categories & Permissions
          ..._categories.map((cat) {
            final catTitle = cat['category']?.toString() ?? '';
            final catIcon = _resolveCategoryIcon(cat['icon']?.toString());
            final perms = (cat['permissions'] as List<dynamic>?)
                    ?.map((p) => Map<String, dynamic>.from(p as Map))
                    .toList() ??
                [];

            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.02) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? Colors.white10 : AdminColors.lightBorder,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category Header
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.grey.withValues(alpha: 0.04),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(catIcon, size: 18, color: AdminColors.primaryBlue),
                        const SizedBox(width: 10),
                        Text(
                          catTitle,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Permission Checkboxes
                  ...perms.map((perm) {
                    final key = perm['key']?.toString() ?? '';
                    final label = perm['label']?.toString() ?? key;
                    final desc = perm['description']?.toString() ?? '';
                    final isChecked = _draftPermissions.contains(key);

                    return InkWell(
                      onTap: _isEditing
                          ? () {
                              setState(() {
                                if (isChecked) {
                                  _draftPermissions.remove(key);
                                } else {
                                  _draftPermissions.add(key);
                                }
                              });
                            }
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: Checkbox(
                                value: isChecked,
                                activeColor: AdminColors.primaryBlue,
                                onChanged: _isEditing
                                    ? (val) {
                                        setState(() {
                                          if (val == true) {
                                            _draftPermissions.add(key);
                                          } else {
                                            _draftPermissions.remove(key);
                                          }
                                        });
                                      }
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        label,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: isChecked
                                              ? (isDark ? Colors.white : Colors.black)
                                              : (isDark ? Colors.white38 : Colors.black38),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          key,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontFamily: 'monospace',
                                            color: isDark ? Colors.white54 : Colors.grey.shade700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    desc,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isChecked
                                          ? (isDark ? Colors.white70 : Colors.black54)
                                          : (isDark ? Colors.white24 : Colors.black26),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
