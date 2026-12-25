import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../utils/nepali_date_helper.dart';
import 'academics_screen.dart';
import 'admin_modules_screen.dart';
import 'attendance_screen.dart';
import 'complete_erp_modules_screen.dart';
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

      final assigned =
          session.trainerId != null && session.trainerId!.isNotEmpty
              ? allGroups
                  .where((g) => g.trainerId == session.trainerId)
                  .toList()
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
      // Tab 0: Batches Overview
      Scaffold(
        appBar: AppBar(
          title: Text('Trainer: ${session.name}'),
          actions: [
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

      // Tab 1: Daily Attendance (Strictly filtered to Trainer's assigned batches)
      AttendanceScreen(
        settings: widget.settings,
        filterTrainerId: session.trainerId,
      ),

      // Tab 2: CTEVT Daily Log Book
      CtevtLogBookScreen(
        settings: widget.settings,
        filterTrainerId: session.trainerId,
      ),

      // Tab 3: Assigned Trainees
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

      // Tab 4: Trainer More Hub
      Scaffold(
        appBar: AppBar(title: const Text('Trainer Tools & Settings')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.event_note_rounded,
                    color: Color(0xFF2563EB)),
                title: const Text('Work Plan & CTEVT Syllabus',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('Track session completion & curriculum'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          WorkPlanSyllabusScreen(settings: widget.settings)),
                ),
              ),
            ),
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.assignment_rounded,
                    color: Color(0xFF6366F1)),
                title: const Text('CTEVT Lesson Plans',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('4-step lesson objectives & homework'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          LessonPlanScreen(settings: widget.settings)),
                ),
              ),
            ),
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.assessment_rounded,
                    color: Color(0xFF059669)),
                title: const Text('Competency Evaluations',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('Mark trainee skill mastery'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => CompetencyEvaluationScreen(
                          settings: widget.settings)),
                ),
              ),
            ),
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.payments_rounded,
                    color: Color(0xFF059669)),
                title: const Text('My Payouts & Earnings',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('View salary & commission vouchers'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => _TrainerMyPayoutsPage(
                            settings: widget.settings,
                            trainerId: session.trainerId,
                          )),
                ),
              ),
            ),
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.campaign_rounded,
                    color: Color(0xFFEA580C)),
                title: const Text('Notice Board',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => NoticesScreen(
                            settings: widget.settings,
                            readOnly: true,
                          )),
                ),
              ),
            ),
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.event_busy_rounded,
                    color: Color(0xFFD97706)),
                title: const Text('Academic Calendar & Holidays',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => HolidaysScreen(
                            settings: widget.settings,
                            readOnly: true,
                          )),
                ),
              ),
            ),
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading:
                    const Icon(Icons.map_rounded, color: Color(0xFF0D9488)),
                title: const Text('Campus & OJT Map',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MapScreen()),
                ),
              ),
            ),
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.settings_rounded),
                title: const Text('Settings, Security & Logout',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          SettingsScreen(settings: widget.settings)),
                ),
              ),
            ),
          ],
        ),
      ),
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
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: 'Log Book'),
          NavigationDestination(
              icon: Icon(Icons.school_outlined),
              selectedIcon: Icon(Icons.school_rounded),
              label: 'Trainees'),
          NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view_rounded),
              label: 'More'),
        ],
      ),
    );
  }
}

class _TrainerMyPayoutsPage extends StatelessWidget {
  final AppSettings settings;
  final String? trainerId;
  const _TrainerMyPayoutsPage({
    required this.settings,
    required this.trainerId,
  });

  @override
  Widget build(BuildContext context) {
    final nf = NumberFormat('#,##0');
    return Scaffold(
      appBar: AppBar(title: const Text('My Payouts & Earnings')),
      body: FutureBuilder<List<TrainerPayoutModel>>(
        future: settings.api.fetchTrainerPayouts(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final mine = (trainerId != null && trainerId!.isNotEmpty)
              ? snap.data!.where((p) => p.trainerId == trainerId).toList()
              : snap.data!;
          if (mine.isEmpty) {
            return const Center(child: Text('No payout vouchers recorded yet.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: mine.length,
            itemBuilder: (_, i) {
              final p = mine[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.payments_rounded,
                      color: Color(0xFF059669)),
                  title: Text('${p.voucherNo} • ${p.payoutType}',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(
                      '${NepaliDateHelper.toBsShort(p.payoutDate)} BS • ${p.paymentMethod}'),
                  trailing: Text('NPR ${nf.format(p.amount)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF059669))),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
