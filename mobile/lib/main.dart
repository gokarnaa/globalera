import 'package:flutter/material.dart';
import 'screens/dashboard_screen.dart';
import 'screens/leads_screen.dart';
import 'screens/live_chat_screen.dart';
import 'screens/lock_screen.dart';
import 'screens/login_screen.dart';
import 'screens/more_screen.dart';
import 'screens/student_portal_screen.dart';
import 'screens/students_screen.dart';
import 'screens/trainer_portal_screen.dart';
import 'services/app_settings.dart';
import 'services/ota_service.dart';
import 'widgets/ota_update_dialog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = AppSettings();
  await settings.load();
  runApp(GlobalEraErpApp(settings: settings));
}

class GlobalEraErpApp extends StatelessWidget {
  final AppSettings settings;
  const GlobalEraErpApp({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (_, _) => MaterialApp(
        title: 'Global Era ERP',
        debugShowCheckedModeBanner: false,
        theme: settings.themeData,
        home: _RootShell(settings: settings),
      ),
    );
  }
}

class _RootShell extends StatefulWidget {
  final AppSettings settings;
  const _RootShell({required this.settings});

  @override
  State<_RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<_RootShell> {
  int _tabIndex = 0;
  int _unreadChats = 0;
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    _unlocked = !widget.settings.shouldShowLockOnLaunch;
    WidgetsBinding.instance.addPostFrameCallback((_) => _silentOtaCheck());
  }

  Future<void> _silentOtaCheck() async {
    try {
      final res = await OtaService.checkForUpdate(
        customApiBase: widget.settings.otaApiBase,
      );
      if (mounted && res.updateAvailable) {
        await showOtaUpdateDialog(context, res);
      }
    } catch (_) {
      // Silent on launch
    }
  }

  @override
  Widget build(BuildContext context) {
    // 1) First-time login via Aakash SMS OTP
    if (!widget.settings.isLoggedIn) {
      return LoginScreen(
        settings: widget.settings,
        onLoginComplete: () => setState(() => _unlocked = true),
      );
    }

    // 2) Returning user: Biometric / 4-Digit PIN Gate
    if (widget.settings.shouldShowLockOnLaunch && !_unlocked) {
      return LockScreen(
        settings: widget.settings,
        onUnlocked: () => setState(() => _unlocked = true),
        onForgotPin: () async {
          await widget.settings.logout();
          if (mounted) setState(() => _unlocked = false);
        },
      );
    }

    final session = widget.settings.session!;

    // 3) Role-Based Portals
    if (session.isStudent) {
      return StudentPortalScreen(settings: widget.settings);
    }
    if (session.isTrainer) {
      return TrainerPortalScreen(settings: widget.settings);
    }

    // 4) ADMIN / STAFF Full 5-Tab Management Suite with Live Chat Hub
    final screens = [
      DashboardScreen(
        settings: widget.settings,
        onNavigateTab: (idx) => setState(() => _tabIndex = idx),
      ),
      LiveChatScreen(
        settings: widget.settings,
        onUnreadCountChanged: (count) {
          if (mounted && count != _unreadChats) {
            setState(() => _unreadChats = count);
          }
        },
      ),
      LeadsScreen(settings: widget.settings),
      StudentsScreen(settings: widget.settings),
      MoreScreen(settings: widget.settings),
    ];

    return Scaffold(
      body: IndexedStack(index: _tabIndex, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _unreadChats > 0,
              label: Text('$_unreadChats'),
              child: const Icon(Icons.forum_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: _unreadChats > 0,
              label: Text('$_unreadChats'),
              child: const Icon(Icons.forum_rounded),
            ),
            label: 'Live Chat',
          ),
          const NavigationDestination(
            icon: Icon(Icons.contact_phone_outlined),
            selectedIcon: Icon(Icons.contact_phone_rounded),
            label: 'Leads',
          ),
          const NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school_rounded),
            label: 'Students',
          ),
          const NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'More',
          ),
        ],
      ),
    );
  }
}
