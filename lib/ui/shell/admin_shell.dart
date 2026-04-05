import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:universal_html/html.dart' as html;

import '../../data/mock_admin_data.dart';
import '../../services/admin_api.dart';
import '../../services/localization_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../screens/dashboard_screen.dart';
import '../screens/payments_screen.dart';

import '../screens/reward_tasks_screen.dart';
import '../screens/achievements_screen.dart';
import '../screens/task_analytics_screen.dart';
import '../screens/transactions_screen.dart';
import '../screens/users_screen.dart';
import '../screens/app_settings_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  // Nudge notification polling
  Timer? _nudgeTimer;
  int _lastAlertCount = -1; // -1 means not yet loaded
  int _seenNudgeCount = 0;
  OverlayEntry? _notificationOverlay;
  List<AlertEvent> _alerts = const [];

  // Navigation items with localization keys
  static const _navItemsData = [
    (icon: Icons.dashboard_outlined, key: 'dashboard'),
    (icon: Icons.people_alt_outlined, key: 'users'),
    (icon: Icons.swap_vert_outlined, key: 'ledger'),
    (icon: Icons.emoji_events_outlined, key: 'rewards'),
    (icon: Icons.account_balance_wallet_outlined, key: 'payments'),
    (icon: Icons.settings_outlined, key: 'settings'),
  ];

  @override
  void initState() {
    super.initState();
    _startNudgePolling();
  }

  @override
  void dispose() {
    _nudgeTimer?.cancel();
    _dismissNotification();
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
          setState(() => _index = 3); // Navigate to Rewards tab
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

  int get _unreadNudgeCount {
    final nudgeCount = _alerts.where((a) => a.title == 'Submission Review Reminder').length;
    final unread = nudgeCount - _seenNudgeCount;
    return unread > 0 ? unread : 0;
  }

  Future<void> _openAlertCenter() async {
    if (mounted) {
      setState(() {
        _seenNudgeCount = _alerts.where((a) => a.title == 'Submission Review Reminder').length;
      });
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final isDark = theme.brightness == Brightness.dark;
        return AlertDialog(
          title: const Text('Notifications'),
          content: SizedBox(
            width: 420,
            child: _alerts.isEmpty
                ? const Text('No alerts yet.')
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: _alerts.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final alert = _alerts[index];
                      final isSubmissionReminder = alert.title == 'Submission Review Reminder';
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          radius: 18,
                          backgroundColor: isSubmissionReminder
                              ? Colors.amber.withValues(alpha: 0.16)
                              : Colors.blue.withValues(alpha: 0.12),
                          child: Icon(
                            isSubmissionReminder ? Icons.notifications_active : Icons.info_outline,
                            size: 18,
                            color: isSubmissionReminder ? Colors.amber : Colors.blue,
                          ),
                        ),
                        title: Text(
                          alert.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(alert.message),
                              const SizedBox(height: 4),
                              Text(
                                DateFormat('MMM d, y • HH:mm').format(alert.timestamp),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          actions: [
            if (_alerts.any((a) => a.title == 'Submission Review Reminder'))
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  setState(() => _index = 3);
                },
                child: const Text('View rewards'),
              ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  List<_NavItem> _getDestinations(BuildContext context) {
    return _navItemsData
        .map((item) => _NavItem(icon: item.icon, label: context.tr(item.key)))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool useRail = constraints.maxWidth > 960;
        return Scaffold(
          body: Row(
            children: [
              if (useRail)
                Builder(
                  builder: (context) {
                    final destinations = _getDestinations(context);
                    final isDark = Theme.of(context).brightness == Brightness.dark;
                    return Container(
                      width: 220,
                      // Sidebar with contrast color (slightly lighter/different than main content)
                      color: isDark 
                          ? const Color(0xFF1a2332) // Darker blue-grey for sidebar
                          : const Color(0xFFF5F7FA), // Light grey for light mode
                      child: Column(
                        children: [
                          // Logo header with admin branding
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
                                    child: Image.asset('assets/images/bigk_logo.png', fit: BoxFit.cover),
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
                                          color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        context.tr('admin_console'),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Divider(height: 1, color: isDark ? Colors.white10 : Colors.black12),
                          
                          // Navigation items with full row highlighting
                          Expanded(
                            child: ListView(
                              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                              children: [
                                for (var i = 0; i < destinations.length; i++)
                                  _buildNavItem(i, isDark, destinations),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                )
              else
                Builder(
                  builder: (context) {
                    final destinations = _getDestinations(context);
                    final isDark = Theme.of(context).brightness == Brightness.dark;
                    return Container(
                      width: 72,
                      color: isDark 
                          ? const Color(0xFF1a2332) 
                          : const Color(0xFFF5F7FA),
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
                              child: Image.asset('assets/images/bigk_logo.png', fit: BoxFit.cover),
                            ),
                          ),
                          const SizedBox(height: 24),
                          for (var i = 0; i < destinations.length; i++)
                            _buildCompactNavItem(i, isDark, destinations),
                        ],
                      ),
                    );
                  }
                ),
              Expanded(
                child: Column(
                  children: [
                    _TopBar(
                      onSearch: (value) {},
                      onLogout: widget.onLogout,
                      notificationCount: _unreadNudgeCount,
                      onOpenNotifications: _openAlertCenter,
                    ),
                    Expanded(child: _buildPage(_index)),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: useRail
              ? null
              : Builder(
                  builder: (context) {
                    final destinations = _getDestinations(context);
                    return NavigationBar(
                      selectedIndex: _index,
                      onDestinationSelected: (value) => setState(() => _index = value),
                      destinations: [
                        for (final destination in destinations)
                          NavigationDestination(
                            icon: Icon(destination.icon),
                            label: destination.label,
                          ),
                      ],
                    );
                  }
                ),
        );
      },
    );
  }

  // Build nav item with full row highlighting (like merchant dashboard)
  Widget _buildNavItem(int index, bool isDark, List<_NavItem> destinations) {
    final isSelected = _index == index;
    final item = destinations[index];
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: isSelected
            ? AdminColors.primaryBlue.withValues(alpha: 0.15)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () => setState(() => _index = index),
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
    final isSelected = _index == index;
    final item = destinations[index];
    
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
            onTap: () => setState(() => _index = index),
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

  Widget _buildPage(int index) {
    switch (index) {
      case 0:
        return FutureBuilder<Map<String, dynamic>>(
          future: AdminApi.instance.fetchDashboardAnalytics(),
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
                      onPressed: () => setState(() {}),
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
            );
          },
        );
      case 1:
        return const UsersScreen();
      case 2:
        return const TransactionsScreen();
      case 3:
        return const _RewardsTabView();
      case 4:
        return const PaymentsScreen();
      case 5:
        return const AppSettingsScreen();
      default:
        return const SizedBox.shrink();
    }
  }

  // Merchant dashboard, discounts screen, and stat cards removed —
  // merchants now use the dedicated PlenorHub (kcoin_merchant) app.
}

class _NavItem {
  const _NavItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.onSearch,
    required this.onOpenNotifications,
    required this.notificationCount,
    this.onLogout,
  });

  final ValueChanged<String> onSearch;
  final VoidCallback onOpenNotifications;
  final int notificationCount;
  final VoidCallback? onLogout;

  IconData _themeIconForMode(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => Icons.brightness_auto_outlined,
      ThemeMode.light => Icons.dark_mode_outlined,
      ThemeMode.dark => Icons.light_mode_outlined,
    };
  }

  String _themeTooltipForMode(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => 'Using device theme',
      ThemeMode.light => 'Switch to dark mode',
      ThemeMode.dark => 'Follow device theme',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = SettingsService.instance;
    final isDark = theme.brightness == Brightness.dark;
    
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: isDark ? Colors.white.withValues(alpha: 0.05) : AdminColors.lightBorder)),
      ),
      child: Row(
        children: [
          Text(
            context.tr('admin_console'),
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: TextField(
              onChanged: onSearch,
              decoration: InputDecoration(
                hintText: context.tr('search'),
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
          const SizedBox(width: 16),
          // Language toggle
          Container(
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
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Theme toggle
          Container(
            decoration: BoxDecoration(
              color: isDark 
                  ? Colors.white.withValues(alpha: 0.05)
                  : AdminColors.lightBorder.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              onPressed: () => settings.toggleTheme(),
              icon: Icon(
                _themeIconForMode(settings.themeMode),
                color: isDark ? Colors.white70 : AdminColors.lightTextSecondary,
              ),
              tooltip: _themeTooltipForMode(settings.themeMode),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            decoration: BoxDecoration(
              color: isDark 
                  ? Colors.white.withValues(alpha: 0.05)
                  : AdminColors.lightBorder.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  onPressed: onOpenNotifications,
                  icon: Icon(
                    Icons.notifications_none,
                    color: isDark ? Colors.white70 : AdminColors.lightTextSecondary,
                  ),
                  tooltip: 'Notifications',
                ),
                if (notificationCount > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      child: Text(
                        notificationCount > 99 ? '99+' : '$notificationCount',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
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
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$value action coming soon.')),
          );
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'Profile', child: ListTile(leading: Icon(Icons.person_outline), title: Text('Profile'))),
        const PopupMenuDivider(),
        const PopupMenuItem(value: 'SignOut', child: ListTile(leading: Icon(Icons.logout), title: Text('Sign out'))),
      ],
      child: CircleAvatar(
        radius: 18,
        backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.2),
        child: Icon(Icons.person, color: theme.brightness == Brightness.dark ? Colors.white : AdminColors.lightTextPrimary),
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
      length: 3,
      child: Column(
        children: [
          Container(
            color: isDark ? AdminColors.cardSurface : AdminColors.lightCardSurface,
            child: TabBar(
              tabs: [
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
