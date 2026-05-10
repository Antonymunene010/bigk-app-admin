import 'package:flutter/material.dart';
import '../../services/admin_api.dart';
import '../../services/localization_service.dart';
import '../../theme/app_theme.dart';

/// Admin screen for managing app settings - All categories
class AppSettingsScreen extends StatefulWidget {
  const AppSettingsScreen({super.key});

  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<AppSettingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic> _settings = {};

  final Map<String, TextEditingController> _controllers = {};
  final Set<String> _modifiedKeys = {};
  bool _isSaving = false;

  // Tab configuration with category keys
  // Tab configuration with category keys
  static const _tabs = [
    ('app_settings_legal', Icons.description_outlined, 'legal'),
    ('app_settings_contact', Icons.contact_support_outlined, 'contact'),
    ('app_settings_xp', Icons.star_outlined, 'xp'),
    ('app_settings_limits', Icons.security_outlined, 'limits'),
    ('app_settings_faq', Icons.help_outline, 'faq'),
    ('app_settings_app', Icons.info_outlined, 'app'),
    ('app_settings_email', Icons.email_outlined, 'email'),
    ('app_settings_messages', Icons.message_outlined, 'messages'),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _loadSettings();
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadSettings() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final settings = await AdminApi.instance.fetchAppSettings();

      _controllers.clear();
      for (var category in settings.values) {
        if (category is List) {
          for (var rawSetting in category) {
            // Explicit type conversion for minified builds
            final setting = rawSetting is Map
                ? Map<String, dynamic>.from(rawSetting)
                : <String, dynamic>{};
            final key = setting['key']?.toString() ?? '';
            final value = setting['value']?.toString() ?? '';
            if (key.isNotEmpty) {
              _controllers[key] = TextEditingController(text: value);
            }
          }
        }
      }

      if (mounted) {
        setState(() {
          _settings = settings;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveSetting(String key) async {
    final value = _controllers[key]?.text ?? '';

    setState(() => _isSaving = true);

    try {
      await AdminApi.instance.updateAppSetting(key, value);
      _modifiedKeys.remove(key);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('setting_saved')),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${context.tr('failed_to_save')}: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? AdminColors.darkBackground
          : AdminColors.lightBackground,
      appBar: AppBar(
        title: Text(context.tr('app_settings')),
        backgroundColor: isDark ? AdminColors.cardSurface : Colors.white,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            for (final tab in _tabs)
              Tab(text: context.tr(tab.$1), icon: Icon(tab.$2, size: 20)),
          ],
          indicatorColor: AdminColors.primaryBlue,
          labelColor: AdminColors.primaryBlue,
          unselectedLabelColor: isDark
              ? Colors.white54
              : AdminColors.lightTextSecondary,
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _buildError(isDark)
          : TabBarView(
              controller: _tabController,
              children: [
                for (final tab in _tabs)
                  _buildCategoryTab(tab.$3, context.tr(tab.$1), isDark),
              ],
            ),
    );
  }

  Widget _buildError(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
          const SizedBox(height: 16),
          Text(
            context.tr('failed_to_load_settings'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : AdminColors.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _error ?? '',
            style: TextStyle(
              color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadSettings,
            child: Text(context.tr('retry')),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryTab(
    String categoryKey,
    String categoryName,
    bool isDark,
  ) {
    final rawCategorySettings = _settings[categoryKey];
    final List<Map<String, dynamic>> categorySettings = [];

    // Convert each setting to Map<String, dynamic> explicitly
    if (rawCategorySettings is List) {
      for (final item in rawCategorySettings) {
        if (item is Map) {
          categorySettings.add(Map<String, dynamic>.from(item));
        }
      }
    }

    if (categorySettings.isEmpty) {
      return Center(
        child: Text(
          context
              .tr('no_settings_found')
              .replaceAll('{category}', categoryName),
          style: TextStyle(
            color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
          ),
        ),
      );
    }

    // Special handling for FAQ (JSON editor)
    if (categoryKey == 'faq') {
      return _buildFaqTab(categorySettings, isDark);
    }

    // Special handling for Email templates (card-based)
    if (categoryKey == 'email') {
      return _buildEmailTab(categorySettings, isDark);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoCard(
            _getCategoryDescription(categoryKey),
            _getCategoryIcon(categoryKey),
            isDark,
          ),
          const SizedBox(height: 24),
          for (var setting in categorySettings)
            _buildSettingEditor(setting, isDark),
        ],
      ),
    );
  }

  String _getCategoryDescription(String key) {
    return switch (key) {
      'legal' => context.tr('desc_legal'),
      'contact' => context.tr('desc_contact'),
      'xp' => context.tr('desc_xp'),
      'limits' => context.tr('desc_limits'),
      'faq' => context.tr('desc_faq'),
      'app' => context.tr('desc_app'),
      'email' => context.tr('desc_email'),
      'messages' => context.tr('desc_messages'),
      _ => context.tr('desc_default'),
    };
  }

  IconData _getCategoryIcon(String key) {
    return switch (key) {
      'legal' => Icons.gavel,
      'contact' => Icons.support_agent,
      'xp' => Icons.emoji_events,
      'limits' => Icons.account_balance,
      'faq' => Icons.quiz,
      'app' => Icons.phone_android,
      'email' => Icons.mark_email_read,
      'messages' => Icons.chat_bubble_outline,
      _ => Icons.settings,
    };
  }

  Widget _buildInfoCard(String description, IconData icon, bool isDark) {
    return Card(
      color: isDark ? AdminColors.cardSurface : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AdminColors.primaryBlue.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AdminColors.primaryBlue, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                description,
                style: TextStyle(
                  color: isDark
                      ? Colors.white70
                      : AdminColors.lightTextSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingEditor(Map<String, dynamic> setting, bool isDark) {
    final key = setting['key'] as String;
    final label = setting['label'] as String;
    final type = setting['type'] as String;
    final isModified = _modifiedKeys.contains(key);

    // Special editor for message settings with highlight support
    if (key.startsWith('topup_success_')) {
      return _buildMessageEditor(key, label, isModified, isDark);
    }

    // Determine editor type based on setting type
    if (type == 'textarea') {
      return _buildLargeTextEditor(key, label, isModified, isDark);
    } else if (type == 'boolean') {
      return _buildBooleanEditor(key, label, isModified, isDark);
    } else {
      return _buildSmallEditor(key, label, type, isModified, isDark);
    }
  }

  /// Build a specialized editor for message settings with highlight button
  Widget _buildMessageEditor(
    String key,
    String label,
    bool isModified,
    bool isDark,
  ) {
    return Card(
      color: isDark ? AdminColors.cardSurface : Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.text_fields,
                      color: AdminColors.primaryBlue,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? Colors.white
                            : AdminColors.lightTextPrimary,
                      ),
                    ),
                  ],
                ),
                if (isModified) _buildSaveButton(key),
              ],
            ),
            const SizedBox(height: 12),
            // Formatting toolbar with highlight button
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isDark
                    ? AdminColors.darkBackground
                    : const Color(0xFFF0F2F5),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
                border: Border.all(
                  color: isDark ? Colors.white12 : Colors.grey.shade300,
                ),
              ),
              child: Row(
                children: [
                  Tooltip(
                    message: 'Highlight selected text',
                    child: InkWell(
                      onTap: () => _insertHighlight(key),
                      borderRadius: BorderRadius.circular(4),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.amber.shade600),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.format_color_text,
                              size: 16,
                              color: Colors.amber.shade700,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Highlight',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.amber.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Select text then click Highlight',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white38 : Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
            TextField(
              controller: _controllers[key],
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(8),
                  ),
                ),
                filled: true,
                fillColor: isDark
                    ? AdminColors.darkBackground
                    : const Color(0xFFF5F7FA),
                hintText: 'Enter message text...',
              ),
              onChanged: (_) => setState(() => _modifiedKeys.add(key)),
            ),
          ],
        ),
      ),
    );
  }

  /// Insert highlight placeholders around selected text
  void _insertHighlight(String key) {
    final controller = _controllers[key];
    if (controller == null) return;

    final text = controller.text;
    final selection = controller.selection;

    if (selection.isValid && selection.start != selection.end) {
      // Wrap selected text with highlight placeholders
      final selectedText = text.substring(selection.start, selection.end);
      final newText = text.replaceRange(
        selection.start,
        selection.end,
        '{{highlight}}$selectedText{{/highlight}}',
      );
      controller.text = newText;
      controller.selection = TextSelection.collapsed(
        offset: selection.start + 13 + selectedText.length + 14,
      );
    } else {
      // Insert placeholder with example text
      final cursorPos = selection.isValid ? selection.start : text.length;
      final newText =
          '${text.substring(0, cursorPos)}{{highlight}}text{{/highlight}}${text.substring(cursorPos)}';
      controller.text = newText;
      controller.selection = TextSelection(
        baseOffset: cursorPos + 13,
        extentOffset: cursorPos + 13 + 4,
      );
    }
    setState(() => _modifiedKeys.add(key));
  }

  Widget _buildLargeTextEditor(
    String key,
    String label,
    bool isModified,
    bool isDark,
  ) {
    return Card(
      color: isDark ? AdminColors.cardSurface : Colors.white,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                  ),
                ),
                if (isModified) _buildSaveButton(key),
              ],
            ),
            const SizedBox(height: 12),
            // Formatting toolbar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isDark
                    ? AdminColors.darkBackground
                    : const Color(0xFFF0F2F5),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
                border: Border.all(
                  color: isDark ? Colors.white12 : Colors.grey.shade300,
                ),
              ),
              child: Row(
                children: [
                  _buildFormatButton(
                    icon: Icons.format_bold,
                    tooltip: 'Bold (**text**)',
                    onPressed: () => _insertMarkdown(key, '**', '**'),
                    isDark: isDark,
                  ),
                  _buildFormatButton(
                    icon: Icons.format_italic,
                    tooltip: 'Italic (*text*)',
                    onPressed: () => _insertMarkdown(key, '*', '*'),
                    isDark: isDark,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 1,
                    height: 20,
                    color: isDark ? Colors.white24 : Colors.grey.shade300,
                  ),
                  const SizedBox(width: 8),
                  _buildFormatButton(
                    icon: Icons.format_list_bulleted,
                    tooltip: 'Bullet point',
                    onPressed: () => _insertBullet(key),
                    isDark: isDark,
                  ),
                  _buildFormatButton(
                    icon: Icons.format_list_numbered,
                    tooltip: 'Numbered list',
                    onPressed: () => _insertNumberedList(key),
                    isDark: isDark,
                  ),
                  const Spacer(),
                  Text(
                    'Markdown',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white38 : Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
            TextField(
              controller: _controllers[key],
              maxLines: key.contains('content') ? 12 : 4,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(8),
                  ),
                ),
                filled: true,
                fillColor: isDark
                    ? AdminColors.darkBackground
                    : const Color(0xFFF5F7FA),
              ),
              onChanged: (_) => setState(() => _modifiedKeys.add(key)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormatButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    required bool isDark,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            size: 18,
            color: isDark ? Colors.white70 : Colors.grey.shade700,
          ),
        ),
      ),
    );
  }

  void _insertMarkdown(String key, String prefix, String suffix) {
    final controller = _controllers[key];
    if (controller == null) return;

    final text = controller.text;
    final selection = controller.selection;

    if (selection.isValid && selection.start != selection.end) {
      // Wrap selected text
      final selectedText = text.substring(selection.start, selection.end);
      final newText = text.replaceRange(
        selection.start,
        selection.end,
        '$prefix$selectedText$suffix',
      );
      controller.text = newText;
      controller.selection = TextSelection.collapsed(
        offset:
            selection.start +
            prefix.length +
            selectedText.length +
            suffix.length,
      );
    } else {
      // Insert placeholder
      final cursorPos = selection.isValid ? selection.start : text.length;
      final newText =
          '${text.substring(0, cursorPos)}${prefix}text$suffix${text.substring(cursorPos)}';
      controller.text = newText;
      controller.selection = TextSelection(
        baseOffset: cursorPos + prefix.length,
        extentOffset: cursorPos + prefix.length + 4,
      );
    }
    setState(() => _modifiedKeys.add(key));
  }

  void _insertBullet(String key) {
    final controller = _controllers[key];
    if (controller == null) return;

    final text = controller.text;
    final cursorPos = controller.selection.isValid
        ? controller.selection.start
        : text.length;

    // Find start of current line
    int lineStart = cursorPos;
    while (lineStart > 0 && text[lineStart - 1] != '\n') {
      lineStart--;
    }

    final newText =
        '${text.substring(0, lineStart)}- ${text.substring(lineStart)}';
    controller.text = newText;
    controller.selection = TextSelection.collapsed(offset: lineStart + 2);
    setState(() => _modifiedKeys.add(key));
  }

  void _insertNumberedList(String key) {
    final controller = _controllers[key];
    if (controller == null) return;

    final text = controller.text;
    final cursorPos = controller.selection.isValid
        ? controller.selection.start
        : text.length;

    // Find start of current line
    int lineStart = cursorPos;
    while (lineStart > 0 && text[lineStart - 1] != '\n') {
      lineStart--;
    }

    final newText =
        '${text.substring(0, lineStart)}1. ${text.substring(lineStart)}';
    controller.text = newText;
    controller.selection = TextSelection.collapsed(offset: lineStart + 3);
    setState(() => _modifiedKeys.add(key));
  }

  Widget _buildSmallEditor(
    String key,
    String label,
    String type,
    bool isModified,
    bool isDark,
  ) {
    IconData? icon;
    TextInputType inputType = TextInputType.text;

    if (type == 'email') {
      icon = Icons.email;
      inputType = TextInputType.emailAddress;
    } else if (type == 'phone') {
      icon = Icons.phone;
      inputType = TextInputType.phone;
    } else if (type == 'number') {
      icon = Icons.numbers;
      inputType = TextInputType.number;
    }

    return Card(
      color: isDark ? AdminColors.cardSurface : Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: AdminColors.primaryBlue, size: 20),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: TextField(
                controller: _controllers[key],
                keyboardType: inputType,
                decoration: InputDecoration(
                  labelText: label,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onChanged: (_) => setState(() => _modifiedKeys.add(key)),
              ),
            ),
            if (isModified) ...[
              const SizedBox(width: 12),
              _buildSaveButton(key),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBooleanEditor(
    String key,
    String label,
    bool isModified,
    bool isDark,
  ) {
    final value = _controllers[key]?.text == 'true';

    return Card(
      color: isDark ? AdminColors.cardSurface : Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: SwitchListTile(
        title: Text(label),
        value: value,
        onChanged: (newValue) {
          setState(() {
            _controllers[key]?.text = newValue.toString();
            _modifiedKeys.add(key);
          });
        },
        secondary: isModified ? _buildSaveButton(key) : null,
      ),
    );
  }

  Widget _buildSaveButton(String key) {
    return ElevatedButton.icon(
      onPressed: _isSaving ? null : () => _saveSetting(key),
      icon: _isSaving
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.save, size: 16),
      label: Text(context.tr('save')),
      style: ElevatedButton.styleFrom(
        backgroundColor: AdminColors.primaryBlue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }

  Widget _buildFaqTab(List categorySettings, bool isDark) {
    // Find the FAQ content setting
    Map<String, dynamic>? faqSetting;
    for (final s in categorySettings) {
      if (s is Map && s['key'] == 'faq_content') {
        faqSetting = Map<String, dynamic>.from(s);
        break;
      }
    }

    if (faqSetting == null) {
      return Center(child: Text(context.tr('faq_not_found')));
    }

    final key = faqSetting['key'] as String;
    final isModified = _modifiedKeys.contains(key);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoCard(
            'Manage FAQ items displayed in the app. Edit the JSON array below.',
            Icons.quiz,
            isDark,
          ),
          const SizedBox(height: 16),
          Card(
            color: isDark ? AdminColors.cardSurface : Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'FAQ Content (JSON)',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: isDark
                              ? Colors.white
                              : AdminColors.lightTextPrimary,
                        ),
                      ),
                      if (isModified) _buildSaveButton(key),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Format: [{"question": "...", "answer": "..."}, ...]',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? Colors.white54
                          : AdminColors.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _controllers[key],
                    maxLines: 20,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      filled: true,
                      fillColor: isDark
                          ? AdminColors.darkBackground
                          : const Color(0xFFF5F7FA),
                    ),
                    onChanged: (_) => setState(() => _modifiedKeys.add(key)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build email templates tab with card-based layout
  Widget _buildEmailTab(List categorySettings, bool isDark) {
    // PlenorHub template prefixes — managed from PlenorHub admin, not here
    const plenorHubPrefixes = [
      'email_merchant_',
      'email_order_',
      'email_staff_',
    ];

    bool isPlenorHub(String key) {
      for (final prefix in plenorHubPrefixes) {
        if (key.startsWith(prefix)) return true;
      }
      return false;
    }

    // Group email settings by template type, excluding PlenorHub templates
    final Map<String, List<Map<String, dynamic>>> groupedTemplates = {};

    // Skip merchant-related templates entirely
    bool isMerchantTemplate(String key) {
      return key.contains('_merchant') || key.contains('_soft_merchant');
    }

    for (var setting in categorySettings) {
      final key = setting['key'] as String? ?? '';

      if (key.startsWith('email_campaign_')) continue;

      // Skip PlenorHub merchant/commerce templates
      if (isPlenorHub(key)) continue;

      // Skip merchant-specific templates (shouldn't be in BigK admin)
      if (isMerchantTemplate(key)) continue;

      // Extract template name from key (e.g., 'email_invite_subject' -> 'email_invite')
      // Known field suffixes that should be stripped to get the template name
      // Order matters: longer/more specific suffixes first!
      const knownSuffixes = [
        // Account deletion specific suffixes (must come before _body)
        '_soft_body', '_hard_body', '_soft_user_detail',
        // General suffixes
        '_button_text', '_salutation', '_outro',
        '_subject', '_intro', '_body', '_title', '_notice',
      ];
      String templateName = key;
      for (final suffix in knownSuffixes) {
        if (key.endsWith(suffix)) {
          templateName = key.substring(0, key.length - suffix.length);
          break;
        }
      }
      // Fallback: strip last segment
      if (templateName == key) {
        final parts = key.split('_');
        if (parts.length >= 3) {
          templateName = parts.sublist(0, parts.length - 1).join('_');
        }
      }

      // Normalize template names with redundant prefixes
      // e.g., 'email_email_footer' -> 'email_footer'
      if (templateName.startsWith('email_email_')) {
        templateName = 'email_${templateName.substring(12)}';
      }

      groupedTemplates.putIfAbsent(templateName, () => []);
      groupedTemplates[templateName]!.add(setting);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoCard(
            'Customize BigK user email templates.',
            Icons.email,
            isDark,
          ),
          const SizedBox(height: 24),
          // Campaign email preview card
          _buildCampaignPreviewCard(categorySettings, isDark),
          const SizedBox(height: 24),
          // Build a card for each email template group
          for (var entry in groupedTemplates.entries)
            _buildEmailTemplateCard(entry.key, entry.value, isDark),
        ],
      ),
    );
  }

  /// Build a single email template card with subject and body fields
  Widget _buildEmailTemplateCard(
    String templateName,
    List<Map<String, dynamic>> settings,
    bool isDark,
  ) {
    // Create a friendly title from template name
    final title = templateName
        .split('_')
        .map(
          (w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '',
        )
        .join(' ');

    // Get icon based on template type
    IconData icon = Icons.email_outlined;
    if (templateName.contains('order')) {
      icon = Icons.shopping_bag_outlined;
    } else if (templateName.contains('payment')) {
      icon = Icons.payment_outlined;
    } else if (templateName.contains('password')) {
      icon = Icons.lock_outline;
    } else if (templateName.contains('welcome')) {
      icon = Icons.waving_hand_outlined;
    } else if (templateName.contains('verification')) {
      icon = Icons.verified_user_outlined;
    } else if (templateName.contains('campaign')) {
      icon = Icons.campaign_outlined;
    }

    return Card(
      color: isDark ? AdminColors.cardSurface : Colors.white,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: isDark ? 0 : 1,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AdminColors.primaryBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AdminColors.primaryBlue, size: 24),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: isDark ? Colors.white : AdminColors.lightTextPrimary,
            ),
          ),
          subtitle: Text(
            '${settings.length} field${settings.length > 1 ? 's' : ''}',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(),
                  const SizedBox(height: 8),
                  for (var setting in settings)
                    _buildEmailFieldEditor(setting, isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build a single email field editor (subject or body)
  Widget _buildEmailFieldEditor(Map<String, dynamic> setting, bool isDark) {
    final key = setting['key'] as String? ?? '';
    final label = setting['label'] as String? ?? key;
    final isModified = _modifiedKeys.contains(key);

    // Determine if this is a subject field (single line) or body field (multi-line)
    final isSubject = key.contains('subject') || key.endsWith('_button_text');

    // Determine icon based on field type
    IconData fieldIcon;
    if (key.contains('subject')) {
      fieldIcon = Icons.subject;
    } else if (key.endsWith('_button_text')) {
      fieldIcon = Icons.smart_button_outlined;
    } else if (key.endsWith('_salutation')) {
      fieldIcon = Icons.draw_outlined;
    } else if (key.endsWith('_outro')) {
      fieldIcon = Icons.short_text;
    } else {
      fieldIcon = Icons.article_outlined;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    fieldIcon,
                    size: 16,
                    color: isDark
                        ? Colors.white54
                        : AdminColors.lightTextSecondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                      color: isDark
                          ? Colors.white70
                          : AdminColors.lightTextPrimary,
                    ),
                  ),
                ],
              ),
              if (isModified) _buildSaveButton(key),
            ],
          ),
          const SizedBox(height: 8),
          // Add formatting toolbar for body fields (not subjects)
          if (!isSubject)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isDark
                    ? AdminColors.darkBackground
                    : const Color(0xFFF0F2F5),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
                border: Border.all(
                  color: isDark ? Colors.white12 : Colors.grey.shade300,
                ),
              ),
              child: Row(
                children: [
                  _buildFormatButton(
                    icon: Icons.format_bold,
                    tooltip: 'Bold (**text**)',
                    onPressed: () => _insertMarkdown(key, '**', '**'),
                    isDark: isDark,
                  ),
                  _buildFormatButton(
                    icon: Icons.format_italic,
                    tooltip: 'Italic (*text*)',
                    onPressed: () => _insertMarkdown(key, '*', '*'),
                    isDark: isDark,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 1,
                    height: 20,
                    color: isDark ? Colors.white24 : Colors.grey.shade300,
                  ),
                  const SizedBox(width: 8),
                  _buildFormatButton(
                    icon: Icons.format_list_bulleted,
                    tooltip: 'Bullet point',
                    onPressed: () => _insertBullet(key),
                    isDark: isDark,
                  ),
                  _buildFormatButton(
                    icon: Icons.format_list_numbered,
                    tooltip: 'Numbered list',
                    onPressed: () => _insertNumberedList(key),
                    isDark: isDark,
                  ),
                  const Spacer(),
                  Text(
                    'Markdown',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white38 : Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
          TextField(
            controller: _controllers[key],
            maxLines: isSubject ? 1 : 6,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white : AdminColors.lightTextPrimary,
            ),
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: isSubject
                    ? BorderRadius.circular(8)
                    : const BorderRadius.vertical(bottom: Radius.circular(8)),
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: isSubject ? 12 : 16,
              ),
              filled: true,
              fillColor: isDark
                  ? AdminColors.darkBackground
                  : const Color(0xFFF5F7FA),
              hintText: isSubject
                  ? 'Enter subject line'
                  : 'Enter email body text',
              hintStyle: TextStyle(
                color: isDark ? Colors.white24 : Colors.black26,
              ),
            ),
            onChanged: (_) => setState(() => _modifiedKeys.add(key)),
          ),
        ],
      ),
    );
  }

  /// Build a preview card showing how campaign emails will look
  Widget _buildCampaignPreviewCard(List categorySettings, bool isDark) {
    final campaignSettings = categorySettings
        .whereType<Map>()
        .map((setting) => Map<String, dynamic>.from(setting))
        .where((setting) {
          final key = setting['key'] as String? ?? '';
          return key == 'email_campaign_header' ||
              key == 'email_campaign_footer';
        })
        .toList();
    final header = _controllers['email_campaign_header']?.text ?? '';
    final footer = _controllers['email_campaign_footer']?.text ?? '';
    final color = AdminColors.primaryBlue;
    final hasModifiedCampaignSetting = campaignSettings.any((setting) {
      final key = setting['key'] as String? ?? '';
      return _modifiedKeys.contains(key);
    });

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: false,
          tilePadding: EdgeInsets.zero,
          childrenPadding: EdgeInsets.zero,
          leading: Icon(Icons.campaign_outlined, size: 20, color: color),
          title: Text(
            'Campaign Email Template',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          subtitle: Text(
            '${campaignSettings.length} editable fields',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasModifiedCampaignSetting)
                ElevatedButton.icon(
                  onPressed: _isSaving
                      ? null
                      : () async {
                          for (final setting in campaignSettings) {
                            final key = setting['key'] as String? ?? '';
                            if (_modifiedKeys.contains(key)) {
                              await _saveSetting(key);
                            }
                          }
                        },
                  icon: const Icon(Icons.save, size: 16),
                  label: const Text('Save'),
                ),
              const Icon(Icons.expand_more),
            ],
          ),
          children: [
            const SizedBox(height: 8),
            Text(
              'Edit the reusable header and footer used by all campaign emails. Campaign subject, body, CTA, audience, and schedule are edited when creating or editing a campaign.',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AdminColors.darkBackground : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? Colors.white12 : Colors.grey.shade300,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Editable template fields',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? Colors.white
                          : AdminColors.lightTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final setting in campaignSettings) ...[
                    _buildEmailFieldEditor(setting, isDark),
                    const SizedBox(height: 4),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.3)
                    : Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Email preview',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? Colors.white
                          : AdminColors.lightTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Subject: Unlock Summer Rewards Inside!',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1),
                  const SizedBox(height: 8),
                  if (header.isNotEmpty)
                    Text(
                      header,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                  if (header.isNotEmpty) const SizedBox(height: 8),
                  Text(
                    'Hi Alex,',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Shop on K-Mall for the first time and unlock exclusive bonus rewards!',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Center(
                      child: Text(
                        'Shop and Earn',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  if (footer.isNotEmpty) const SizedBox(height: 8),
                  if (footer.isNotEmpty)
                    Text(
                      footer,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white38 : Colors.black38,
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    'Thanks for being part of BigK Wallet.',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white38 : Colors.black38,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
