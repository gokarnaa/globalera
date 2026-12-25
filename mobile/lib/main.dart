import 'package:flutter/material.dart';
import 'screens/attendance_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/leads_screen.dart';
import 'screens/lock_screen.dart';
import 'screens/more_screen.dart';
import 'screens/students_screen.dart';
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
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    _unlocked = !widget.settings.biometricEnabled;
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
    if (widget.settings.biometricEnabled && !_unlocked) {
      return LockScreen(
        settings: widget.settings,
        onUnlocked: () => setState(() => _unlocked = true),
      );
    }

    final screens = [
      DashboardScreen(
        settings: widget.settings,
        onNavigateTab: (idx) => setState(() => _tabIndex = idx),
      ),
      LeadsScreen(settings: widget.settings),
      StudentsScreen(settings: widget.settings),
      AttendanceScreen(settings: widget.settings),
      MoreScreen(settings: widget.settings),
    ];

    return Scaffold(
      body: IndexedStack(index: _tabIndex, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.contact_phone_outlined),
            selectedIcon: Icon(Icons.contact_phone_rounded),
            label: 'Leads',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school_rounded),
            label: 'Students',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check_rounded),
            label: 'Attendance',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'More',
          ),
        ],
      ),
    );
  }
}
