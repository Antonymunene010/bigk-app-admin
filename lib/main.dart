import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'services/admin_auth_service.dart';
import 'services/localization_service.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';
import 'ui/screens/login_screen.dart';
import 'ui/shell/admin_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    try {
      dotenv.testLoad(fileInput: '');
    } catch (_) {}
  }
  await SettingsService.instance.initialize();
  runApp(const KCCAdminApp());
}

class KCCAdminApp extends StatefulWidget {
  const KCCAdminApp({super.key});

  @override
  State<KCCAdminApp> createState() => _KCCAdminAppState();
}

class _KCCAdminAppState extends State<KCCAdminApp> {
  final _authService = AdminAuthService();
  final _settings = SettingsService.instance;
  bool _isLoading = true;
  bool _isAuthenticated = false;

  @override
  void initState() {
    super.initState();
    _setupAuthFailureHandler();
    _checkAuth();
    _settings.addListener(_onSettingsChanged);
  }
  
  @override
  void dispose() {
    _settings.removeListener(_onSettingsChanged);
    super.dispose();
  }
  
  void _onSettingsChanged() {
    setState(() {});
  }
  
  void _setupAuthFailureHandler() {
    // Set up callback for when authentication fails (e.g., token expired/invalid)
    AdminAuthService.onAuthFailure = () {
      if (mounted) {
        setState(() => _isAuthenticated = false);
      }
    };
  }

  Future<void> _checkAuth() async {
    final session = await _authService.loadSession();
    setState(() {
      _isAuthenticated = session != null;
      _isLoading = false;
    });
  }

  void _onLoginSuccess() {
    setState(() => _isAuthenticated = true);
  }

  void _onLogout() {
    _authService.logout();
    setState(() => _isAuthenticated = false);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BigK Admin Console',
      debugShowCheckedModeBanner: false,
      theme: AdminTheme.build(dark: false),
      darkTheme: AdminTheme.build(dark: true),
      themeMode: _settings.themeMode,
      locale: _settings.locale,
      supportedLocales: const [
        Locale('en'),
        Locale('zh'),
      ],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: _isLoading
          ? const _LoadingScreen()
          : _isAuthenticated
              ? AdminShell(onLogout: _onLogout)
              : AdminLoginScreen(onLoginSuccess: _onLoginSuccess),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              isDark ? const Color(0xFF1A1A2E) : const Color(0xFFF8FAFC),
              isDark ? const Color(0xFF16213E) : const Color(0xFFE2E8F0),
            ],
          ),
        ),
        child: const Center(
          child: CircularProgressIndicator(
            color: Color(0xFFFF6B35),
          ),
        ),
      ),
    );
  }
}
