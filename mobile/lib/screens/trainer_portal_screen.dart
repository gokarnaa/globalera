import 'package:flutter/material.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../utils/nepali_date_helper.dart';
import 'attendance_screen.dart';
import 'map_screen.dart';
import 'settings_screen.dart';

class TrainerPortalScreen extends StatefulWidget {
  final AppSettings settings;
  const TrainerPortalScreen({super.key, required this.settings});

  @override
  State<TrainerPortalScreen> createState() => _TrainerPortalScreenState();
}

class _TrainerPortalScreenState extends State<TrainerPortalScreen> {
  int _tab = 0;
  bool _loading = true;
  List<TrainingGroupModel> _myGroups = [];
  List<StudentModel> _myStudents = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final session = widget.settings.session!;
      final res = await Future.wait([
        widget.settings.api.fetchGroups(),
        widget.settings.api.fetchStudents(),
      ]);
      final allGroups = res[0] as List<TrainingGroupModel>;
      final allStudents = res[1] as List<StudentModel>;

      final assigned = session.trainerId != null && session.trainerId!.isNotEmpty
          ? allGroups.where((g) => g.trainerId == session.trainerId).toList()
          : allGroups;
      final groupIds = assigned.map((g) => g.id).toSet();
      final students = allStudents
          .where((s) => s.groupId != null && groupIds.contains(s.groupId))
          .toList();

      if (!mounted) return;
      setState(() {
        _myGroups = assigned;
        _myStudents = students;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.settings.session!;

    final pages = [
      Scaffold(
        appBar: AppBar(
          title: Text('Trainer: ${session.name}'),
          actions: [
            IconButton(
              tooltip: 'Campus Map',
              icon: const Icon(Icons.map_rounded),
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const MapScreen())),
            ),
            IconButton(
                icon: const Icon(Icons.refresh_rounded), onPressed: _load),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.calendar_today_rounded),
                        title: Text(NepaliDateHelper.formatDualToday(),
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13)),
                        subtitle: Text(
                            '${_myGroups.length} Assigned Batches • ${_myStudents.length} Trainees'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._myGroups.map((g) => Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            title: Text('${g.groupCode} • Shift ${g.shift}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                            subtitle: Text(
                                '${g.startTime} - ${g.endTime} • Start ${NepaliDateHelper.toBsShort(g.startDate)} BS'),
                            trailing: Chip(label: Text(g.status)),
                          ),
                        )),
                  ],
                ),
              ),
      ),
      AttendanceScreen(settings: widget.settings),
      Scaffold(
        appBar: AppBar(title: Text('My Trainees (${_myStudents.length})')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _myStudents.length,
                itemBuilder: (_, i) {
                  final s = _myStudents[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(s.name,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${s.tgid} • ${s.phone}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.call_rounded,
                                color: Colors.green),
                            onPressed: () => QuickActions.call(s.phone),
                          ),
                          IconButton(
                            icon: const Icon(Icons.chat_rounded,
                                color: Color(0xFF16A34A)),
                            onPressed: () => QuickActions.whatsApp(s.phone),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
      SettingsScreen(settings: widget.settings),
    ];

    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.groups_outlined),
              selectedIcon: Icon(Icons.groups_rounded),
              label: 'Batches'),
          NavigationDestination(
              icon: Icon(Icons.fact_check_outlined),
              selectedIcon: Icon(Icons.fact_check_rounded),
              label: 'Attendance'),
          NavigationDestination(
              icon: Icon(Icons.school_outlined),
              selectedIcon: Icon(Icons.school_rounded),
              label: 'Trainees'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'Settings'),
        ],
      ),
    );
  }
}
