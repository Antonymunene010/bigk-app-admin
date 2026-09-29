import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:universal_html/html.dart' as html;

import '../../data/mock_admin_data.dart';
import '../../services/admin_api.dart';
import '../../services/admin_auth_service.dart';
import '../../services/localization_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/breakpoints.dart';
import '../screens/dashboard_screen.dart';
import '../screens/payments_screen.dart';

import '../screens/reward_tasks_screen.dart';
import '../screens/campaigns_screen.dart';
import '../screens/achievements_screen.dart';
import '../screens/task_analytics_screen.dart';
import '../screens/transactions_screen.dart';
import '../screens/users_screen.dart';
import '../screens/admin_users_screen.dart';
import '../screens/app_settings_screen.dart';
import '../screens/support_submissions_screen.dart';
import '../widgets/desktop_experience_banner.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  String _selectedKey = 'dashboard';
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Nudge notification polling
  Timer? _nudgeTimer;
  int _lastAlertCount = -1; // -1 means not yet loaded
  int _seenNudgeCount = 0;
  OverlayEntry? _notificationOverlay;
  OverlayEntry? _alertCenterOverlay;
  final GlobalKey _bellIconKey = GlobalKey();
  List<AlertEvent> _alerts = const [];
  Future<Map<String, dynamic>>? _dashboardFuture;

  // Navigation items with localization keys (admin_users at second-last position)
  static const _navItemsData = [
    (icon: Icons.dashboard_outlined, key: 'dashboard'),
    (icon: Icons.people_alt_outlined, key: 'users'),
    (icon: Icons.swap_vert_outlined, key: 'ledger'),
    (icon: Icons.emoji_events_outlined, key: 'rewards'),
    (icon: Icons.account_balance_wallet_outlined, key: 'payments'),
    (icon: Icons.forum_outlined, key: 'feedback'),
    (icon: Icons.admin_panel_settings_outlined, key: 'admin_users'),
    (icon: Icons.settings_outlined, key: 'settings'),
  ];

  @override
  void initState() {
    super.initState();
    _dashboardFuture = AdminApi.instance.fetchDashboardAnalytics();
    _startNudgePolling();
  }

  @override
  void dispose() {
    _nudgeTimer?.cancel();
    _dismissNotification();
    _dismissAlertCenter();
    super.dispose();
  }

  void _startNudgePolling() {
    // Initial check
    _checkForNudges();
    // Poll every 30 seconds
    _nudgeTimer = Timer.periodic(const Duration(seconds: 30), (_) => _checkForNudges());
  }

  Future<void> _checkForNudges() async {
    // Only show notifications when the admin tab is actively visible
    if (html.document.hidden == true) return;

    try {
      final alerts = await AdminApi.instance.fetchAlertEvents();
      // Filter for submission nudge alerts
      final nudgeAlerts = alerts.where((a) => a.title == 'Submission Review Reminder').toList();

      if (mounted) {
        setState(() {
          _alerts = alerts;
        });
      }
      
      if (_lastAlertCount == -1) {
        // First load — just record the count, don't show notifications
        _lastAlertCount = nudgeAlerts.length;
        _seenNudgeCount = nudgeAlerts.length;
        return;
      }

      if (nudgeAlerts.length > _lastAlertCount) {
        // New nudge alert(s) detected
        final newCount = nudgeAlerts.length - _lastAlertCount;
        final latestAlert = nudgeAlerts.first; // Most recent
        _showNudgeNotification(latestAlert.message, newCount);
      }
      _lastAlertCount = nudgeAlerts.length;
    } catch (e) {
      debugPrint('[AdminShell] Nudge poll error: $e');
    }
  }

  void _showNudgeNotification(String message, int count) {
    _dismissNotification();
    
    final overlay = Overlay.of(context);
    _notificationOverlay = OverlayEntry(
      builder: (context) => _NudgeNotificationToast(
        message: message,
        count: count,
        onDismiss: _dismissNotification,
        onViewSubmissions: () {
          _dismissNotification();
          setState(() => _selectedKey = 'rewards');
        },
      ),
    );
    overlay.insert(_notificationOverlay!);
    
    // Auto-dismiss after 8 seconds
    Future.delayed(const Duration(seconds: 8), _dismissNotification);
  }

  void _dismissNotification() {
    _notificationOverlay?.remove();
    _notificationOverlay = null;
  }

  void _dismissAlertCenter() {
    _alertCenterOverlay?.remove();
    _alertCenterOverlay = null;
  }

  int get _unreadNudgeCount {
    final nudgeCount = _alerts.where((a) => a.title == 'Submission Review Reminder').length;
    final unread = nudgeCount - _seenNudgeCount;
    return unread > 0 ? unread : 0;
  }

  void _openAlertCenter() {
    // Toggle: if already open, close it
    if (_alertCenterOverlay != null) {
      _dismissAlertCenter();
      return;
    }

    // Update seen count without setState to avoid rebuilding pages
    _seenNudgeCount = _alerts.where((a) => a.title == 'Submission Review Reminder').length;

    // Get position of bell icon
    final RenderBox? renderBox = _bellIconKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    
    final position = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    final overlay = Overlay.of(context);
    _alertCenterOverlay = OverlayEntry(
      builder: (context) => _NotificationDropdown(
        alerts: _alerts,
        anchorPosition: position,
        anchorSize: size,
        onDismiss: _dismissAlertCenter,
        onClearAlert: (alert) {
          setState(() {
            _alerts = _alerts.where((a) => a != alert).toList();
          });
          // Rebuild overlay
          _alertCenterOverlay?.markNeedsBuild();
        },
        onClearAll: () {
          setState(() {
            _alerts = [];
          });
          _dismissAlertCenter();
        },
        onViewRewards: () {
          _dismissAlertCenter();
          setState(() => _selectedKey = 'rewards');
        },
      ),
    );
    overlay.insert(_alertCenterOverlay!);
  }

  List<_NavItem> _getDestinations(BuildContext context) {
    final session = AdminAuthService().currentSession;

    return _navItemsData
        .where((item) {
          switch (item.key) {
            case 'dashboard':
              return true;
            case 'users':
              return session?.canViewUsers ?? false;
            case 'ledger':
              return (session?.canViewTransactions ?? false) || (session?.canViewWallets ?? false);
            case 'rewards':
              return (session?.canManageCampaigns ?? false) || (session?.canDistributeRewards ?? false);
            case 'payments':
              return (session?.canExecuteAdjustments ?? false) || (session?.canViewTransactions ?? false);
            case 'feedback':
              return session?.canViewUsers ?? false;
            case 'admin_users':
              return (session?.canViewAdmins ?? false) || (session?.canManageAdmins ?? false);
            case 'settings':
              return session?.canManageSettings ?? false;
            default:
              return true;
          }
        })
        .map((item) {
          String label = context.tr(item.key);
          if (item.key == 'admin_users' && (label == 'admin_users' || label.isEmpty)) {
            label = 'Access Control';
          }
          return _NavItem(icon: item.icon, label: label, key: item.key);
        })
        .toList();
  }

  void _selectNav(String key) {
    setState(() => _selectedKey = key);
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
  }

  Widget _buildExpandedSidebar(List<_NavItem> destinations, bool isDark) {
    final settings = SettingsService.instance;
    return Container(
      width: 220,
      color: isDark ? const Color(0xFF1a2332) : const Color(0xFFF5F7FA),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/images/bigk_logo.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('admin'),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: isDark
                              ? Colors.white
                              : AdminColors.lightTextPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        context.tr('admin_console'),
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? Colors.white54
                              : AdminColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: isDark ? Colors.white10 : Colors.black12),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              children: [
                for (var i = 0; i < destinations.length; i++)
                  _buildNavItem(i, isDark, destinations),
              ],
            ),
          ),
          Divider(height: 1, color: isDark ? Colors.white10 : Colors.black12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                PopupMenuButton<String>(
                  tooltip: context.tr('language'),
                  onSelected: (lang) => settings.setLanguage(lang),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'en',
                      child: Row(
                        children: [
                          if (settings.locale.languageCode == 'en')
                            const Icon(Icons.check, size: 18),
                          const SizedBox(width: 8),
                          const Text('English'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'zh',
                      child: Row(
                        children: [
                          if (settings.locale.languageCode == 'zh')
                            const Icon(Icons.check, size: 18),
                          const SizedBox(width: 8),
                          const Text('中文'),
                        ],
                      ),
                    ),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.language,
                          size: 20,
                          color: isDark ? Colors.white70 : AdminColors.lightTextSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          settings.locale.languageCode.toUpperCase(),
                          style: TextStyle(
                            color: isDark ? Colors.white70 : AdminColors.lightTextSecondary,
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                PopupMenuButton<ThemeMode>(
                  tooltip: 'Theme',
                  onSelected: settings.setThemeMode,
                  itemBuilder: (context) => ThemeMode.values
                      .map(
                        (mode) => PopupMenuItem<ThemeMode>(
                          value: mode,
                          child: Row(
                            children: [
                              if (settings.themeMode == mode)
                                const Icon(Icons.check, size: 18)
                              else
                                const SizedBox(width: 18),
                              const SizedBox(width: 8),
                              Icon(
                                mode == ThemeMode.system
                                    ? Icons.brightness_auto_outlined
                                    : mode == ThemeMode.light
                                        ? Icons.light_mode_outlined
                                        : Icons.dark_mode_outlined,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                mode == ThemeMode.system
                                    ? 'System'
                                    : mode == ThemeMode.light
                                        ? 'Light'
                                        : 'Dark',
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      settings.themeMode == ThemeMode.system
                          ? Icons.brightness_auto_outlined
                          : settings.themeMode == ThemeMode.light
                              ? Icons.light_mode_outlined
                              : Icons.dark_mode_outlined,
                      color: isDark ? Colors.white70 : AdminColors.lightTextSecondary,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactRail(List<_NavItem> destinations, bool isDark) {
    return Container(
      width: 72,
      color: isDark ? const Color(0xFF1a2332) : const Color(0xFFF5F7FA),
      child: Column(
        children: [
          const SizedBox(height: 16),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/images/bigk_logo.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: ListView(
              children: [
                for (var i = 0; i < destinations.length; i++)
                  _buildCompactNavItem(i, isDark, destinations),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final destinations = _getDestinations(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final useDrawer = context.useDrawerNav;
    final useExpanded = context.useExpandedSidebar;

    return Scaffold(
      key: _scaffoldKey,
      drawer: useDrawer
          ? Drawer(
              width: 280,
              backgroundColor:
                  isDark ? const Color(0xFF1a2332) : const Color(0xFFF5F7FA),
              child: SafeArea(
                child: _buildExpandedSidebar(destinations, isDark),
              ),
            )
          : null,
      body: Column(
        children: [
          const DesktopExperienceBanner(),
          Expanded(
            child: Row(
              children: [
                if (!useDrawer)
                  useExpanded
                      ? _buildExpandedSidebar(destinations, isDark)
                      : _buildCompactRail(destinations, isDark),
                Expanded(
                  child: Column(
                    children: [
                      _TopBar(
                        onSearch: (value) {},
                        onLogout: widget.onLogout,
                        notificationCount: _unreadNudgeCount,
                        onOpenNotifications: _openAlertCenter,
                        bellIconKey: _bellIconKey,
                        onMenuPressed: useDrawer
                            ? () => _scaffoldKey.currentState?.openDrawer()
                            : null,
                        compact: context.isMobile,
                      ),
                      Expanded(
                        child: _buildPage(
                          destinations.any((d) => d.key == _selectedKey)
                              ? _selectedKey
                              : (destinations.isNotEmpty ? destinations.first.key : 'dashboard'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Build nav item with full row highlighting (like merchant dashboard)
  Widget _buildNavItem(int index, bool isDark, List<_NavItem> destinations) {
    final item = destinations[index];
    final isSelected = _selectedKey == item.key;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
        child: Material(
          color: isSelected
              ? AdminColors.primaryBlue.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
          onTap: () => _selectNav(item.key),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  item.icon,
                  color: isSelected
                      ? AdminColors.primaryBlue
                      : (isDark ? Colors.white54 : AdminColors.lightTextSecondary),
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      color: isSelected
                          ? AdminColors.primaryBlue
                          : (isDark ? Colors.white : AdminColors.lightTextPrimary),
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      fontSize: 14,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Build compact nav item for narrow rail
  Widget _buildCompactNavItem(int index, bool isDark, List<_NavItem> destinations) {
    final item = destinations[index];
    final isSelected = _selectedKey == item.key;
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Tooltip(
        message: item.label,
        child: Material(
          color: isSelected
              ? AdminColors.primaryBlue.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: () => _selectNav(item.key),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.all(12),
              child: Icon(
                item.icon,
                color: isSelected
                    ? AdminColors.primaryBlue
                    : (isDark ? Colors.white54 : AdminColors.lightTextSecondary),
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPage(String key) {
    switch (key) {
      case 'dashboard':
        return FutureBuilder<Map<String, dynamic>>(
          future: _dashboardFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error, size: 48, color: Colors.red),
                    const SizedBox(height: 16),
                    Text('${context.tr('error_loading')}: ${snapshot.error}'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => setState(() {
                        _dashboardFuture = AdminApi.instance.fetchDashboardAnalytics();
                      }),
                      child: Text(context.tr('retry')),
                    ),
                  ],
                ),
              );
            }
            final data = snapshot.data!;
            return DashboardScreen(
              metrics: data['metrics'] as List<AdminMetric>,
              recentEvents: data['recentEvents'] as List<RecentLedgerEvent>,
              operationalStats: data['operationalStats'] as List<OperationalStat>,
              onViewAllTransactions: () => setState(() => _selectedKey = 'ledger'),
            );
          },
        );
      case 'users':
        return const UsersScreen();
      case 'ledger':
        return const TransactionsScreen();
      case 'rewards':
        return const _RewardsTabView();
      case 'payments':
        return const PaymentsScreen();
      case 'feedback':
        return const SupportSubmissionsScreen();
      case 'admin_users':
        final session = AdminAuthService().currentSession;
        if (session?.canManageAdmins != true) {
          return const Center(child: Text('Access Denied'));
        }
        return const AdminUsersScreen();
      case 'settings':
        return const AppSettingsScreen();
      default:
        return const SizedBox.shrink();
    }
  }

  // Merchant dashboard, discounts screen, and stat cards removed —
  // merchants now use the dedicated PlenorHub (kcoin_merchant) app.
}

class _NavItem {
  const _NavItem({required this.icon, required this.label, required this.key});

  final IconData icon;
  final String label;
  final String key;
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.onSearch,
    required this.onOpenNotifications,
    required this.notificationCount,
    required this.bellIconKey,
    this.onLogout,
    this.onMenuPressed,
    this.compact = false,
  });

  final ValueChanged<String> onSearch;
  final VoidCallback onOpenNotifications;
  final int notificationCount;
  final GlobalKey bellIconKey;
  final VoidCallback? onLogout;
  final VoidCallback? onMenuPressed;
  final bool compact;

  IconData _themeIconForMode(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => Icons.brightness_auto_outlined,
      ThemeMode.light => Icons.light_mode_outlined,
      ThemeMode.dark => Icons.dark_mode_outlined,
    };
  }

  String _themeLabelForMode(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => 'System',
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = SettingsService.instance;
    final isDark = theme.brightness == Brightness.dark;
    
    return Container(
      height: compact ? 60 : 72,
      padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 24),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: isDark ? Colors.white.withValues(alpha: 0.05) : AdminColors.lightBorder)),
      ),
      child: Row(
        children: [
          if (onMenuPressed != null) ...[
            IconButton(
              tooltip: 'Menu',
              onPressed: onMenuPressed,
              icon: const Icon(Icons.menu),
            ),
            const SizedBox(width: 4),
          ],
          Text(
            context.tr('admin_console'),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: compact ? 16 : null,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(width: 24),
          if (!compact) ...[
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  onChanged: onSearch,
                  decoration: InputDecoration(
                    hintText: context.tr('search'),
                    prefixIcon: const Icon(Icons.search),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
          ] else ...[
            const Spacer(),
          ],
            // Language toggle
            Container(
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isDark 
                    ? Colors.white.withValues(alpha: 0.05)
                    : AdminColors.lightBorder.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: PopupMenuButton<String>(
                tooltip: context.tr('language'),
                onSelected: (lang) => settings.setLanguage(lang),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'en',
                    child: Row(
                      children: [
                        if (settings.locale.languageCode == 'en')
                          const Icon(Icons.check, size: 18),
                        const SizedBox(width: 8),
                        const Text('English'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'zh',
                    child: Row(
                      children: [
                        if (settings.locale.languageCode == 'zh')
                          const Icon(Icons.check, size: 18),
                        const SizedBox(width: 8),
                        const Text('中文'),
                      ],
                    ),
                  ),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.language,
                        size: 18,
                        color: isDark ? Colors.white70 : AdminColors.lightTextSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        settings.locale.languageCode.toUpperCase(),
                        style: TextStyle(
                          color: isDark ? Colors.white70 : AdminColors.lightTextSecondary,
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Theme selector
            Container(
              height: 40,
              width: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isDark 
                    ? Colors.white.withValues(alpha: 0.05)
                    : AdminColors.lightBorder.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: PopupMenuButton<ThemeMode>(
                tooltip: 'Theme',
                onSelected: settings.setThemeMode,
                itemBuilder: (context) => ThemeMode.values
                    .map(
                      (mode) => PopupMenuItem<ThemeMode>(
                        value: mode,
                        child: Row(
                          children: [
                            if (settings.themeMode == mode)
                              const Icon(Icons.check, size: 18)
                            else
                              const SizedBox(width: 18),
                            const SizedBox(width: 8),
                            Icon(_themeIconForMode(mode), size: 18),
                            const SizedBox(width: 8),
                            Text(_themeLabelForMode(mode)),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                child: Center(
                  child: Icon(
                    _themeIconForMode(settings.themeMode),
                    size: 20,
                    color: isDark ? Colors.white70 : AdminColors.lightTextSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
          Container(
            key: bellIconKey,
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: isDark 
                  ? Colors.white.withValues(alpha: 0.05)
                  : AdminColors.lightBorder.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onOpenNotifications,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.notifications_none,
                    size: 20,
                    color: isDark ? Colors.white70 : AdminColors.lightTextSecondary,
                  ),
                  if (notificationCount > 0)
                    Positioned(
                      right: 4,
                      top: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                        child: Text(
                          notificationCount > 99 ? '99+' : '$notificationCount',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          _AvatarMenuButton(theme: theme, onLogout: onLogout),
        ],
      ),
    );
  }
}

class _AvatarMenuButton extends StatelessWidget {
  const _AvatarMenuButton({required this.theme, this.onLogout});

  final ThemeData theme;
  final VoidCallback? onLogout;

  void _showChangePasswordDialog(BuildContext context) {
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    bool isOldPasswordVisible = false;
    bool isNewPasswordVisible = false;
    bool isSaving = false;
    String newPwdValue = '';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final hasMinLength = newPwdValue.length >= 8;
          final hasUppercase = RegExp(r'[A-Z]').hasMatch(newPwdValue);
          final hasDigit = RegExp(r'[0-9]').hasMatch(newPwdValue);
          final hasSpecial = RegExp(r'[@$!%*?&#]').hasMatch(newPwdValue);
          final allPassed = hasMinLength && hasUppercase && hasDigit && hasSpecial;

          Widget ruleRow(String label, bool passed) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Icon(
                    passed ? Icons.check_circle : Icons.cancel,
                    size: 16,
                    color: passed ? Colors.green : Colors.red.shade300,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: passed ? Colors.green : Colors.grey,
                    ),
                  ),
                ],
              ),
            );
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Change Admin Password'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Enter your current password and a new password below:'),
                const SizedBox(height: 16),
                TextField(
                  controller: oldPasswordController,
                  obscureText: !isOldPasswordVisible,
                  decoration: InputDecoration(
                    labelText: 'Current (Old) Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(isOldPasswordVisible ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setDialogState(() => isOldPasswordVisible = !isOldPasswordVisible),
                      tooltip: isOldPasswordVisible ? 'Hide password' : 'Show password',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newPasswordController,
                  obscureText: !isNewPasswordVisible,
                  onChanged: (v) => setDialogState(() => newPwdValue = v),
                  decoration: InputDecoration(
                    labelText: 'New Password',
                    prefixIcon: const Icon(Icons.lock_reset),
                    suffixIcon: IconButton(
                      icon: Icon(isNewPasswordVisible ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setDialogState(() => isNewPasswordVisible = !isNewPasswordVisible),
                      tooltip: isNewPasswordVisible ? 'Hide password' : 'Show password',
                    ),
                  ),
                ),
                if (newPwdValue.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ruleRow('At least 8 characters', hasMinLength),
                  ruleRow('At least 1 uppercase letter (A-Z)', hasUppercase),
                  ruleRow('At least 1 digit (0-9)', hasDigit),
                  ruleRow('At least 1 special character (@\$!%*?&#)', hasSpecial),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: (isSaving || !allPassed)
                    ? null
                    : () async {
                        final oldPwd = oldPasswordController.text.trim();
                        if (oldPwd.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please enter your current password'), backgroundColor: Colors.red),
                          );
                          return;
                        }
                        setDialogState(() => isSaving = true);
                        try {
                          await AdminApi.instance.changePassword(oldPwd, newPwdValue.trim());
                          if (context.mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Password updated successfully'), backgroundColor: Colors.green),
                            );
                          }
                        } catch (e) {
                          setDialogState(() => isSaving = false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Failed to update password: $e'), backgroundColor: Colors.red),
                            );
                          }
                        }
                      },
                child: isSaving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Update Password'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showProfileDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.2),
              child: Icon(Icons.person, color: theme.colorScheme.primary),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Admin Profile', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text('System Administrator', style: TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(),
            const SizedBox(height: 8),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.badge_outlined),
              title: Text('Role', style: TextStyle(fontSize: 12, color: Colors.grey)),
              subtitle: Text('Super Admin (Platform)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.email_outlined),
              title: Text('Account Email', style: TextStyle(fontSize: 12, color: Colors.grey)),
              subtitle: Text('admin@bigkpay.com', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
            ),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.security),
              title: Text('Status', style: TextStyle(fontSize: 12, color: Colors.grey)),
              subtitle: Text('Active & Verified', style: TextStyle(fontSize: 14, color: Colors.green, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _showChangePasswordDialog(context);
            },
            icon: const Icon(Icons.lock_reset, size: 18),
            label: const Text('Change Password'),
          ),
          if (onLogout != null)
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                Navigator.pop(ctx);
                onLogout!();
              },
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Sign Out'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Account',
      color: theme.cardColor,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onSelected: (value) {
        if (value == 'SignOut' && onLogout != null) {
          onLogout!();
        } else if (value == 'ChangePassword') {
          _showChangePasswordDialog(context);
        } else if (value == 'Profile') {
          _showProfileDialog(context);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'Profile', child: ListTile(leading: Icon(Icons.person_outline), title: Text('Profile'))),
        const PopupMenuItem(value: 'ChangePassword', child: ListTile(leading: Icon(Icons.lock_reset), title: Text('Change Password'))),
        const PopupMenuDivider(),
        const PopupMenuItem(value: 'SignOut', child: ListTile(leading: Icon(Icons.logout), title: Text('Sign out'))),
      ],
      child: CircleAvatar(
        radius: 20,
        backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.2),
        child: Icon(Icons.person, size: 20, color: theme.brightness == Brightness.dark ? Colors.white : AdminColors.lightTextPrimary),
      ),
    );
  }
}

/// Tabbed view for Rewards section (Tasks + Achievements)
class _RewardsTabView extends StatelessWidget {
  const _RewardsTabView();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DefaultTabController(
      length: 4,
      child: Column(
        children: [
          Container(
            color: isDark ? AdminColors.cardSurface : AdminColors.lightCardSurface,
            child: TabBar(
              tabs: [
                const Tab(text: 'Campaigns', icon: Icon(Icons.campaign_outlined)),
                Tab(text: context.tr('tasks'), icon: const Icon(Icons.task_alt)),
                Tab(text: context.tr('rewards'), icon: const Icon(Icons.emoji_events)),
                Tab(text: context.tr('operational_analytics'), icon: const Icon(Icons.analytics)),
              ],
              indicatorColor: AdminColors.accentTeal,
              labelColor: isDark ? Colors.white : AdminColors.lightTextPrimary,
              unselectedLabelColor: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
            ),
          ),
          const Expanded(
            child: TabBarView(
              children: [
                CampaignsScreen(),
                RewardTasksScreen(),
                AchievementsScreen(),
                TaskAnalyticsScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated toast notification for nudge alerts — appears at top-right
class _NudgeNotificationToast extends StatefulWidget {
  const _NudgeNotificationToast({
    required this.message,
    required this.count,
    required this.onDismiss,
    required this.onViewSubmissions,
  });

  final String message;
  final int count;
  final VoidCallback onDismiss;
  final VoidCallback onViewSubmissions;

  @override
  State<_NudgeNotificationToast> createState() => _NudgeNotificationToastState();
}

class _NudgeNotificationToastState extends State<_NudgeNotificationToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 16,
      right: 16,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(16),
            color: const Color(0xFF1a2332),
            child: Container(
              width: 380,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.amber.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.amber.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.notifications_active,
                          color: Colors.amber,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          widget.count == 1
                              ? 'Submission Review Requested'
                              : '${widget.count} New Review Requests',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: widget.onDismiss,
                        borderRadius: BorderRadius.circular(20),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.close, color: Colors.white54, size: 18),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.message,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: widget.onViewSubmissions,
                      icon: const Icon(Icons.visibility, size: 16),
                      label: const Text('View Submissions'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.amber,
                        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating notification dropdown that appears below the bell icon
class _NotificationDropdown extends StatelessWidget {
  const _NotificationDropdown({
    required this.alerts,
    required this.anchorPosition,
    required this.anchorSize,
    required this.onDismiss,
    required this.onClearAlert,
    required this.onClearAll,
    required this.onViewRewards,
  });

  final List<AlertEvent> alerts;
  final Offset anchorPosition;
  final Size anchorSize;
  final VoidCallback onDismiss;
  final void Function(AlertEvent) onClearAlert;
  final VoidCallback onClearAll;
  final VoidCallback onViewRewards;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const dropdownWidth = 380.0;
    const maxHeight = 420.0;

    // Position dropdown below and to the left of the bell icon
    final left = anchorPosition.dx + anchorSize.width - dropdownWidth;
    final top = anchorPosition.dy + anchorSize.height + 8;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // Tap outside to dismiss - absorbs all pointer events
          Positioned.fill(
            child: GestureDetector(
              onTap: onDismiss,
              onPanDown: (_) {}, // Absorb pan events
              behavior: HitTestBehavior.opaque,
              child: const ColoredBox(color: Colors.transparent),
            ),
          ),
        // Dropdown card
        Positioned(
          left: left.clamp(16.0, MediaQuery.of(context).size.width - dropdownWidth - 16),
          top: top,
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(16),
            color: isDark ? const Color(0xFF1E2A3A) : Colors.white,
            child: Container(
              width: dropdownWidth,
              constraints: const BoxConstraints(maxHeight: maxHeight),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? Colors.white.withOpacity(0.1) : Colors.grey.shade200,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 8, 12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.notifications_outlined,
                          size: 20,
                          color: isDark ? Colors.white70 : AdminColors.lightTextSecondary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Notifications',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                          ),
                        ),
                        const Spacer(),
                        if (alerts.isNotEmpty)
                          TextButton(
                            onPressed: onClearAll,
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.red.shade400,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            child: const Text('Clear all', style: TextStyle(fontSize: 12)),
                          ),
                        IconButton(
                          onPressed: onDismiss,
                          icon: Icon(
                            Icons.close,
                            size: 18,
                            color: isDark ? Colors.white54 : Colors.grey,
                          ),
                          splashRadius: 18,
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: isDark ? Colors.white12 : Colors.grey.shade200),
                  // Content
                  if (alerts.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: [
                          Icon(
                            Icons.notifications_off_outlined,
                            size: 48,
                            color: isDark ? Colors.white24 : Colors.grey.shade300,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No notifications',
                            style: TextStyle(
                              color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: alerts.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: isDark ? Colors.white10 : Colors.grey.shade100,
                        ),
                        itemBuilder: (context, index) {
                          final alert = alerts[index];
                          final isSubmissionReminder = alert.title == 'Submission Review Reminder';
                          return _NotificationItem(
                            alert: alert,
                            isSubmissionReminder: isSubmissionReminder,
                            isDark: isDark,
                            onClear: () => onClearAlert(alert),
                            onTap: isSubmissionReminder ? onViewRewards : null,
                          );
                        },
                      ),
                    ),
                  // Footer with action button
                  if (alerts.any((a) => a.title == 'Submission Review Reminder')) ...[
                    Divider(height: 1, color: isDark ? Colors.white12 : Colors.grey.shade200),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: onViewRewards,
                          icon: const Icon(Icons.visibility, size: 18),
                          label: const Text('View Pending Submissions'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AdminColors.primaryBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        ],
      ),
    );
  }
}

/// Single notification item in the dropdown
class _NotificationItem extends StatelessWidget {
  const _NotificationItem({
    required this.alert,
    required this.isSubmissionReminder,
    required this.isDark,
    required this.onClear,
    this.onTap,
  });

  final AlertEvent alert;
  final bool isSubmissionReminder;
  final bool isDark;
  final VoidCallback onClear;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSubmissionReminder
                    ? Colors.amber.withOpacity(0.15)
                    : AdminColors.primaryBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isSubmissionReminder ? Icons.rate_review : Icons.info_outline,
                size: 18,
                color: isSubmissionReminder ? Colors.amber : AdminColors.primaryBlue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    alert.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    alert.message,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white70 : AdminColors.lightTextSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    DateFormat('MMM d, y • HH:mm').format(alert.timestamp),
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white38 : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: onClear,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.close,
                  size: 16,
                  color: isDark ? Colors.white38 : Colors.grey,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
