import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../theme/erp_tokens.dart';
import '../utils/nepali_date_helper.dart';
import '../widgets/erp_detail_sheet.dart';
import '../widgets/erp_entity_card.dart';
import 'academics_screen.dart';
import 'admin_modules_screen.dart';
import 'attendance_screen.dart';
import 'complete_erp_modules_screen.dart';
import 'map_screen.dart';
import 'placements_reports_screen.dart';
import 'settings_screen.dart';

class MoreScreen extends StatelessWidget {
  final AppSettings settings;
  const MoreScreen({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final sections = [
      (
        'ACADEMICS & CTEVT CURRICULUM',
        [
          (
            'Daily Attendance',
            'Mark P / L / A per batch with BS+AD date & biometric sync',
            Icons.fact_check_rounded,
            ErpTone.success,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => AttendanceScreen(settings: settings)),
                ),
          ),
          (
            'Occupations Master',
            'Manage vocational trade sectors & CTEVT occupation codes',
            Icons.category_rounded,
            ErpTone.info,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => OccupationsScreen(settings: settings)),
                ),
          ),
          (
            'Courses & Training Batches',
            'Manage CTEVT curricula, 390h weightage, fees & running shifts',
            Icons.menu_book_rounded,
            ErpTone.brand,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => _CoursesBatchesPage(settings: settings)),
                ),
          ),
          (
            'CTEVT 6-Stage Academic Hub',
            'Modules → Work Plan → Lesson → Log Book → Evaluation → Progress',
            Icons.account_tree_rounded,
            ErpTone.purple,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WorkPlanSyllabusScreen(
                      settings: settings,
                      initialStage: 0,
                    ),
                  ),
                ),
          ),
          (
            'Work Plan & CTEVT Syllabus',
            'Daily planned activities, 5-tile cards & auto-schedule generator',
            Icons.event_note_rounded,
            ErpTone.brand,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          WorkPlanSyllabusScreen(settings: settings)),
                ),
          ),
          (
            'CTEVT 4-Step Lesson Plans',
            'Intro 15m • Demo 30m • Practice 60m • Check 15m instructional cards',
            Icons.assignment_rounded,
            ErpTone.purple,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => LessonPlanScreen(settings: settings)),
                ),
          ),
          (
            'Daily Class & Lab Log Book',
            'Theory/Practical hours, 90% attendance sync & lab photo evidence',
            Icons.auto_stories_rounded,
            ErpTone.info,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => CtevtLogBookScreen(settings: settings)),
                ),
          ),
          (
            'Competency Evaluations',
            'Theory (/20) + Practical (/80) scorecards, grades & rubric criteria',
            Icons.assessment_rounded,
            ErpTone.teal,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          CompetencyEvaluationScreen(settings: settings)),
                ),
          ),
          (
            'Training Progress & Final Reports',
            'Unit completion, learning achievement & CTEVT final transcripts',
            Icons.workspace_premium_rounded,
            ErpTone.success,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          TrainingProgressScreen(settings: settings)),
                ),
          ),
          (
            'Admissions & Fee Agreements',
            'Formal enrollment contracts & 2-installment plans',
            Icons.how_to_reg_rounded,
            ErpTone.success,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => AdmissionsScreen(settings: settings)),
                ),
          ),
          (
            'Trainers Directory',
            'Certified instructors CRUD + 1-tap Call & WhatsApp',
            Icons.badge_rounded,
            ErpTone.purple,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => _TrainersPage(settings: settings)),
                ),
          ),
          (
            'Academic Calendar & Holidays',
            'Dual Bikram Sambat (BS) + AD holiday schedule',
            Icons.event_busy_rounded,
            ErpTone.warning,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => HolidaysScreen(settings: settings)),
                ),
          ),
          (
            'Live Biometric Monitor',
            'Real-time fingerprint & RFID attendance punch logs',
            Icons.fingerprint_rounded,
            ErpTone.success,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          LiveBiometricMonitorScreen(settings: settings)),
                ),
          ),
        ],
      ),
      (
        'FINANCE, OJT & EMPLOYMENT PLACEMENT',
        [
          (
            'Industry OJT & Placements (EPP)',
            'OJT supervision, graduate jobs, salaries & 3M/6M retention',
            Icons.work_rounded,
            ErpTone.purple,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => OjtPlacementsScreen(settings: settings)),
                ),
          ),
          (
            'Partner Employers',
            'Industry hosts, MoUs & 1-tap Supervisor Call/WhatsApp',
            Icons.business_rounded,
            ErpTone.brand,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => EmployersScreen(settings: settings)),
                ),
          ),
          (
            'Fee Payments & Receipts',
            'Collect trainee fees & share WhatsApp receipts',
            Icons.receipt_long_rounded,
            ErpTone.success,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => _PaymentsPage(settings: settings)),
                ),
          ),
          (
            'Expenses & Finance Summary',
            'Income vs Expense KPIs & operating expenditure ledger',
            Icons.account_balance_wallet_rounded,
            ErpTone.danger,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          ExpensesFinanceScreen(settings: settings)),
                ),
          ),
          (
            'Payouts, Cash Closing & Vendors',
            'Trainer payouts, daily counter cash & supplier payables',
            Icons.point_of_sale_rounded,
            ErpTone.teal,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          FinanceFullSuiteScreen(settings: settings)),
                ),
          ),
          (
            'Referral Partners / Agents',
            'Track referral agents & commission percentages',
            Icons.handshake_rounded,
            ErpTone.purple,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => AgentsScreen(settings: settings)),
                ),
          ),
          (
            'Issued Certificates',
            'Verified CTEVT graduate certificates & issue dates',
            Icons.workspace_premium_rounded,
            ErpTone.warning,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => _CertificatesPage(settings: settings)),
                ),
          ),
          (
            'Executive Reports & Audit Trail',
            'Lead conversion %, Financial Net Surplus & Security Logs',
            Icons.bar_chart_rounded,
            ErpTone.teal,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          ReportsAnalyticsScreen(settings: settings)),
                ),
          ),
        ],
      ),
      (
        'COMMUNICATION & SYSTEM',
        [
          (
            'Aakash SMS Broadcast',
            'Send instant SMS via Aakash SMS Nepal gateway',
            Icons.sms_rounded,
            ErpTone.info,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => SmsBroadcastScreen(settings: settings)),
                ),
          ),
          (
            'Notice Board',
            'Publish official notices for Students, Trainers & Staff',
            Icons.campaign_rounded,
            ErpTone.warning,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => NoticesScreen(settings: settings)),
                ),
          ),
          (
            'User Access & PIN/OTP Portals',
            'Manage Admin, Staff, Trainer & Student logins',
            Icons.admin_panel_settings_rounded,
            ErpTone.brand,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => UsersAccessScreen(settings: settings)),
                ),
          ),
          (
            'Campus & OJT Map',
            'Built-in Map / Satellite / Hybrid / Terrain & Search',
            Icons.map_rounded,
            ErpTone.teal,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MapScreen()),
                ),
          ),
          (
            'Settings, Themes & OTA Update',
            '4 Themes, Compulsory PIN, Biometric & In-Place APK Update',
            Icons.settings_rounded,
            ErpTone.neutral,
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => SettingsScreen(settings: settings)),
                ),
          ),
        ],
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('All ERP Modules')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          for (final sec in sections) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
              child: Text(
                sec.$1,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                  color: c.textMuted,
                ),
              ),
            ),
            ...sec.$2.map((item) {
              final p = c.tone(item.$4);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: c.cardBg,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: c.borderSubtle),
                ),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13)),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 3),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.softBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.border),
                    ),
                    child: Icon(item.$3, color: p.fg, size: 20),
                  ),
                  title: Text(item.$1,
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: c.textPrimary)),
                  subtitle: Text(item.$2,
                      style: TextStyle(fontSize: 12.2, color: c.textMuted)),
                  trailing:
                      Icon(Icons.chevron_right_rounded, color: c.textMuted),
                  onTap: item.$5,
                ),
              );
            }),
            const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }
}

// COURSES & TRAINING BATCHES (2-Tier Card + Real Capacity Progress + Full 360° Sheet)
class _CoursesBatchesPage extends StatefulWidget {
  final AppSettings settings;
  const _CoursesBatchesPage({required this.settings});

  @override
  State<_CoursesBatchesPage> createState() => _CoursesBatchesPageState();
}

class _CoursesBatchesPageState extends State<_CoursesBatchesPage> {
  bool _loading = true;
  List<CourseModel> _courses = [];
  List<TrainingGroupModel> _groups = [];
  List<TrainerModel> _trainers = [];
  List<StudentModel> _students = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      widget.settings.api.fetchCourses(),
      widget.settings.api.fetchGroups(),
      widget.settings.api.fetchTrainers(),
      widget.settings.api.fetchStudents(),
    ]);
    if (!mounted) return;
    setState(() {
      _courses = res[0] as List<CourseModel>;
      _groups = res[1] as List<TrainingGroupModel>;
      _trainers = res[2] as List<TrainerModel>;
      _students = res[3] as List<StudentModel>;
      _loading = false;
    });
  }

  Future<void> _openCourseForm([CourseModel? existing]) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final codeCtrl = TextEditingController(text: existing?.courseCode ?? '');
    final priceCtrl = TextEditingController(
        text: existing != null ? existing.price.toStringAsFixed(0) : '15000');
    final hoursCtrl =
        TextEditingController(text: '${existing?.totalHours ?? 390}');
    String level = existing?.level ?? 'Level 1';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 18,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(existing == null ? 'Add CTEVT Course' : 'Edit Course',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextField(
                    controller: titleCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Course Title *')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                          controller: codeCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Course Code')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue:
                            ['Level 1', 'Level 2', 'Level 3', 'Basic Short']
                                    .contains(level)
                                ? level
                                : 'Level 1',
                        decoration:
                            const InputDecoration(labelText: 'CTEVT Level'),
                        items: ['Level 1', 'Level 2', 'Level 3', 'Basic Short']
                            .map((l) =>
                                DropdownMenuItem(value: l, child: Text(l)))
                            .toList(),
                        onChanged: (v) =>
                            setSheet(() => level = v ?? 'Level 1'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Fee (NPR)')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                          controller: hoursCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Total Hours')),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () async {
                    if (titleCtrl.text.trim().isEmpty) return;
                    await widget.settings.api.upsertCourse(CourseModel(
                      id: existing?.id ??
                          'CRS-${DateTime.now().millisecondsSinceEpoch}',
                      title: titleCtrl.text.trim(),
                      courseCode: codeCtrl.text.trim(),
                      level: level,
                      price: double.tryParse(priceCtrl.text.trim()) ?? 0,
                      totalHours: int.tryParse(hoursCtrl.text.trim()) ?? 390,
                    ));
                    if (ctx.mounted) Navigator.pop(ctx);
                    _load();
                  },
                  child: const Text('Save Course'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openBatchForm([TrainingGroupModel? existing]) async {
    final codeCtrl = TextEditingController(text: existing?.groupCode ?? '');
    String? courseId = existing?.courseId ??
        (_courses.isNotEmpty ? _courses.first.id : null);
    String? trainerId = existing?.trainerId ??
        (_trainers.isNotEmpty ? _trainers.first.id : null);
    String shift = existing?.shift ?? 'A';
    final startCtrl =
        TextEditingController(text: existing?.startTime ?? '07:00 AM');
    final endCtrl =
        TextEditingController(text: existing?.endTime ?? '09:00 AM');
    final capCtrl =
        TextEditingController(text: '${existing?.maxCapacity ?? 25}');
    String status = existing?.status ?? 'Running';
    DateTime startDt =
        DateTime.tryParse(existing?.startDate ?? '') ?? DateTime.now();
    DateTime endDt = DateTime.tryParse(existing?.expectedEndDate ?? '') ??
        DateTime.now().add(const Duration(days: 90));

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 18,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                    existing == null
                        ? 'Create Training Batch'
                        : 'Edit Training Batch',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextField(
                    controller: codeCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Batch / Group Code *')),
                const SizedBox(height: 10),
                if (_courses.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue:
                        _courses.any((c) => c.id == courseId) ? courseId : null,
                    decoration: const InputDecoration(labelText: 'Course *'),
                    items: _courses
                        .map((c) => DropdownMenuItem<String?>(
                              value: c.id,
                              child: Text(c.title,
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) => setSheet(() => courseId = v),
                  ),
                const SizedBox(height: 10),
                if (_trainers.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: _trainers.any((t) => t.id == trainerId)
                        ? trainerId
                        : null,
                    decoration:
                        const InputDecoration(labelText: 'Assigned Trainer'),
                    items: [
                      const DropdownMenuItem<String?>(
                          value: null, child: Text('Unassigned')),
                      ..._trainers.map((t) => DropdownMenuItem<String?>(
                            value: t.id,
                            child: Text(t.name),
                          )),
                    ],
                    onChanged: (v) => setSheet(() => trainerId = v),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: ['A', 'B', 'C', 'D', 'E'].contains(shift)
                            ? shift
                            : 'A',
                        decoration: const InputDecoration(labelText: 'Shift'),
                        items: ['A', 'B', 'C', 'D', 'E']
                            .map((s) => DropdownMenuItem(
                                value: s, child: Text('Shift $s')))
                            .toList(),
                        onChanged: (v) => setSheet(() => shift = v ?? 'A'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: [
                          'Upcoming',
                          'Running',
                          'OJT Phase',
                          'Completed'
                        ].contains(status)
                            ? status
                            : 'Running',
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: ['Upcoming', 'Running', 'OJT Phase', 'Completed']
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) =>
                            setSheet(() => status = v ?? 'Running'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                          controller: startCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Start Time')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                          controller: endCtrl,
                          decoration:
                              const InputDecoration(labelText: 'End Time')),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 72,
                      child: TextField(
                          controller: capCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Cap')),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final d = await showDatePicker(
                            context: ctx,
                            initialDate: startDt,
                            firstDate: DateTime(2024),
                            lastDate: DateTime(2030),
                          );
                          if (d != null) setSheet(() => startDt = d);
                        },
                        child: Text(
                            'Start: ${NepaliDateHelper.toBsShort(startDt.toIso8601String())}'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final d = await showDatePicker(
                            context: ctx,
                            initialDate: endDt,
                            firstDate: DateTime(2024),
                            lastDate: DateTime(2030),
                          );
                          if (d != null) setSheet(() => endDt = d);
                        },
                        child: Text(
                            'End: ${NepaliDateHelper.toBsShort(endDt.toIso8601String())}'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () async {
                    if (codeCtrl.text.trim().isEmpty) return;
                    await widget.settings.api.upsertGroup(TrainingGroupModel(
                      id: existing?.id ??
                          'GRP-${DateTime.now().millisecondsSinceEpoch}',
                      groupCode: codeCtrl.text.trim(),
                      courseId: courseId,
                      trainerId: trainerId,
                      shift: shift,
                      startTime: startCtrl.text.trim(),
                      endTime: endCtrl.text.trim(),
                      startDate: startDt.toIso8601String().substring(0, 10),
                      expectedEndDate: endDt.toIso8601String().substring(0, 10),
                      maxCapacity: int.tryParse(capCtrl.text.trim()) ?? 25,
                      status: status,
                    ));
                    if (ctx.mounted) Navigator.pop(ctx);
                    _load();
                  },
                  child: const Text('Save Training Batch'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _updateBatchStatus(
      TrainingGroupModel g, String nextStatus) async {
    await widget.settings.api.upsertGroup(TrainingGroupModel(
      id: g.id,
      groupCode: g.groupCode,
      courseId: g.courseId,
      trainerId: g.trainerId,
      shift: g.shift,
      startTime: g.startTime,
      endTime: g.endTime,
      startDate: g.startDate,
      expectedEndDate: g.expectedEndDate,
      maxCapacity: g.maxCapacity,
      status: nextStatus,
    ));
    _load();
  }

  Future<void> _deleteBatch(TrainingGroupModel g) async {
    final ok = await ErpConfirmDialog.confirmDelete(
      context,
      title: 'Delete Training Batch?',
      itemName: g.groupCode,
    );
    if (!ok) return;
    await widget.settings.api.deleteGroup(g.id);
    _load();
  }

  Future<void> _deleteCourse(CourseModel c) async {
    final ok = await ErpConfirmDialog.confirmDelete(
      context,
      title: 'Delete Course?',
      itemName: c.title,
    );
    if (!ok) return;
    await widget.settings.api.deleteCourse(c.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final nf = NumberFormat('#,##0');
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Courses & Training Batches'),
          actions: [
            IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _load),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: 'Batches (${_groups.length})'),
              Tab(text: 'Courses (${_courses.length})'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  // TAB 1: TRAINING BATCHES
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: () => _openBatchForm(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Batch'),
                    ),
                    body: _groups.isEmpty
                        ? ErpEmptyState(
                            icon: Icons.groups_outlined,
                            title: 'No Training Batches Created',
                            subtitle:
                                'Create running shift batches linked to courses and trainers.',
                            actionLabel: 'Create Batch',
                            onAction: () => _openBatchForm(),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                            itemCount: _groups.length,
                            itemBuilder: (_, i) {
                              final g = _groups[i];
                              final tr = _trainers
                                  .where((t) => t.id == g.trainerId)
                                  .firstOrNull;
                              final cr = _courses
                                  .where((c) => c.id == g.courseId)
                                  .firstOrNull;
                              final enrolled = _students
                                  .where((s) => s.groupId == g.id)
                                  .length;
                              final cap =
                                  g.maxCapacity > 0 ? g.maxCapacity : 25;
                              final startBs =
                                  NepaliDateHelper.toBsShort(g.startDate);
                              final endBs =
                                  NepaliDateHelper.toBsShort(g.expectedEndDate);

                              return ErpEntityCard(
                                title: cr?.title ?? g.groupCode,
                                code: g.groupCode,
                                subtitle: 'Shift ${g.shift}',
                                topPillLabel: '$enrolled / $cap Seats',
                                topPillIcon: Icons.groups_rounded,
                                statusLabel: g.status,
                                statusOptions: const [
                                  'Upcoming',
                                  'Running',
                                  'OJT Phase',
                                  'Completed'
                                ],
                                onStatusChanged: (st) =>
                                    _updateBatchStatus(g, st),
                                avatarText: 'S-${g.shift}',
                                onTap: () => showErpDetailSheet(
                                  context,
                                  title: cr?.title ?? g.groupCode,
                                  code: g.groupCode,
                                  subtitle: 'Shift ${g.shift}',
                                  statusLabel: g.status,
                                  avatarText: 'S-${g.shift}',
                                  chips: [
                                    ErpDetailChip(
                                      label: '${g.startTime} - ${g.endTime}',
                                      icon: Icons.schedule_rounded,
                                      tone: ErpTone.info,
                                    ),
                                    ErpDetailChip(
                                      label: '$enrolled / $cap Seats',
                                      icon: Icons.groups_rounded,
                                      tone: ErpTone.success,
                                    ),
                                  ],
                                  fields: [
                                    ErpCardField(
                                      label: 'Lead Trainer',
                                      value: tr?.name ?? 'Unassigned',
                                      icon: Icons.person_outline_rounded,
                                    ),
                                    ErpCardField(
                                      label: 'Shift Timing',
                                      value: '${g.startTime} - ${g.endTime}',
                                      icon: Icons.access_time_rounded,
                                    ),
                                    ErpCardField(
                                      label: 'Start Date',
                                      value: '$startBs BS (${g.startDate})',
                                      icon: Icons.play_arrow_rounded,
                                    ),
                                    ErpCardField(
                                      label: 'Expected Completion',
                                      value: '$endBs BS (${g.expectedEndDate})',
                                      icon: Icons.flag_outlined,
                                    ),
                                  ],
                                  onEdit: () => _openBatchForm(g),
                                  onDelete: () => _deleteBatch(g),
                                ),
                                fields: [
                                  ErpCardField(
                                    label: 'Timing',
                                    value: '${g.startTime} - ${g.endTime}',
                                    icon: Icons.schedule_rounded,
                                  ),
                                  ErpCardField(
                                    label: 'Trainer',
                                    value: tr?.name ?? 'Unassigned',
                                    icon: Icons.person_outline_rounded,
                                  ),
                                  ErpCardField(
                                    label: 'Start Date',
                                    value: '$startBs BS',
                                    icon: Icons.event_outlined,
                                  ),
                                  ErpCardField(
                                    label: 'Completion',
                                    value: '$endBs BS',
                                    icon: Icons.flag_outlined,
                                  ),
                                ],
                                progress: ErpCardProgress(
                                  label: 'Seat Occupancy',
                                  trailingText: '$enrolled / $cap Trainees',
                                  fraction: enrolled / cap,
                                  tone: ErpTone.brand,
                                ),
                                actions: [
                                  ErpCardAction(
                                    label: 'Edit Batch',
                                    icon: Icons.edit_outlined,
                                    tone: ErpTone.info,
                                    onTap: () => _openBatchForm(g),
                                  ),
                                  ErpCardAction(
                                    label: 'Delete Batch',
                                    icon: Icons.delete_outline_rounded,
                                    tone: ErpTone.danger,
                                    onTap: () => _deleteBatch(g),
                                  ),
                                ],
                              );
                            },
                          ),
                  ),

                  // TAB 2: COURSES
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: () => _openCourseForm(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Course'),
                    ),
                    body: _courses.isEmpty
                        ? ErpEmptyState(
                            icon: Icons.menu_book_outlined,
                            title: 'No CTEVT Courses Defined',
                            subtitle:
                                'Add vocational courses with CTEVT level, 390h hours, and fee structure.',
                            actionLabel: 'Add Course',
                            onAction: () => _openCourseForm(),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                            itemCount: _courses.length,
                            itemBuilder: (_, i) {
                              final c = _courses[i];
                              final batchCount = _groups
                                  .where((g) => g.courseId == c.id)
                                  .length;

                              return ErpEntityCard(
                                title: c.title,
                                code: (c.courseCode != null &&
                                        c.courseCode!.isNotEmpty)
                                    ? c.courseCode
                                    : c.level,
                                subtitle:
                                    '${c.durationValue} ${c.durationUnit}',
                                statusLabel: 'NPR ${nf.format(c.price)}',
                                tone: ErpTone.brand,
                                avatarIcon: Icons.school_rounded,
                                onTap: () => showErpDetailSheet(
                                  context,
                                  title: c.title,
                                  code: c.courseCode ?? c.id,
                                  subtitle: c.level,
                                  statusLabel: c.status,
                                  avatarIcon: Icons.school_rounded,
                                  fields: [
                                    ErpCardField(
                                      label: 'CTEVT Level',
                                      value: c.level,
                                      icon: Icons.workspace_premium_outlined,
                                    ),
                                    ErpCardField(
                                      label: 'Duration',
                                      value:
                                          '${c.durationValue} ${c.durationUnit} (${c.totalHours}h)',
                                      icon: Icons.timer_outlined,
                                    ),
                                    ErpCardField(
                                      label: 'Standard Fee',
                                      value: 'NPR ${nf.format(c.price)}',
                                      icon: Icons.payments_outlined,
                                      valueColor: const Color(0xFF059669),
                                    ),
                                    ErpCardField(
                                      label: 'Linked Batches',
                                      value: '$batchCount Batches',
                                      icon: Icons.groups_outlined,
                                    ),
                                  ],
                                  onEdit: () => _openCourseForm(c),
                                  onDelete: () => _deleteCourse(c),
                                ),
                                fields: [
                                  ErpCardField(
                                    label: 'Curriculum Hours',
                                    value: '${c.totalHours} Hours',
                                    icon: Icons.timer_outlined,
                                  ),
                                  ErpCardField(
                                    label: 'CTEVT Level',
                                    value: c.level,
                                    icon: Icons.workspace_premium_outlined,
                                  ),
                                ],
                                actions: [
                                  ErpCardAction(
                                    label: 'Edit Course',
                                    icon: Icons.edit_outlined,
                                    tone: ErpTone.info,
                                    onTap: () => _openCourseForm(c),
                                  ),
                                  ErpCardAction(
                                    label: 'Delete Course',
                                    icon: Icons.delete_outline_rounded,
                                    tone: ErpTone.danger,
                                    onTap: () => _deleteCourse(c),
                                  ),
                                ],
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _PaymentsPage extends StatefulWidget {
  final AppSettings settings;
  const _PaymentsPage({required this.settings});

  @override
  State<_PaymentsPage> createState() => _PaymentsPageState();
}

class _PaymentsPageState extends State<_PaymentsPage> {
  bool _loading = true;
  List<PaymentModel> _payments = [];
  List<StudentModel> _students = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      widget.settings.api.fetchPayments(),
      widget.settings.api.fetchStudents(),
    ]);
    if (!mounted) return;
    setState(() {
      _payments = res[0] as List<PaymentModel>;
      _students = res[1] as List<StudentModel>;
      _loading = false;
    });
  }

  Future<void> _addPayment() async {
    String? studentId = _students.isNotEmpty ? _students.first.id : null;
    final amountCtrl = TextEditingController();
    final remarksCtrl = TextEditingController();
    String method = 'Cash';
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 18,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Record Fee Payment',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                if (_students.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: studentId,
                    decoration: const InputDecoration(labelText: 'Student'),
                    items: _students
                        .map((s) => DropdownMenuItem(
                            value: s.id, child: Text('${s.name} (${s.tgid})')))
                        .toList(),
                    onChanged: (v) => setSheet(() => studentId = v),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Amount Paid (NPR) *'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: method,
                  decoration: const InputDecoration(labelText: 'Method'),
                  items: ['Cash', 'eSewa / Fonepay', 'Bank Transfer', 'Cheque']
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) => setSheet(() => method = v ?? 'Cash'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: remarksCtrl,
                  decoration: const InputDecoration(labelText: 'Remarks'),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final amt =
                              double.tryParse(amountCtrl.text.trim()) ?? 0;
                          if (amt <= 0) return;
                          setSheet(() => saving = true);
                          final now = DateTime.now();
                          final p = PaymentModel(
                            id: 'PAY-${now.millisecondsSinceEpoch}',
                            receiptNo:
                                'RCP-${now.millisecondsSinceEpoch % 100000}',
                            studentId: studentId,
                            amount: amt,
                            netAmount: amt,
                            paymentDate: now.toIso8601String().substring(0, 10),
                            paymentMethod: method,
                            remarks: remarksCtrl.text.trim(),
                          );
                          await widget.settings.api.addPayment(p);
                          if (ctx.mounted) Navigator.pop(ctx);
                          _load();
                        },
                  child: Text(saving ? 'Saving...' : 'Save Receipt'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nf = NumberFormat('#,##0');
    final total = _payments.fold<double>(0, (s, p) => s + p.netAmount);

    return Scaffold(
      appBar: AppBar(
        title: Text('Fee Receipts (${_payments.length})'),
        actions: [
          IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPayment,
        icon: const Icon(Icons.add_card_rounded),
        label: const Text('Collect Fee'),
      ),
      body: Column(
        children: [
          ErpKpiStrip(
            items: [
              ErpKpiItem(
                label: 'Receipts',
                value: '${_payments.length}',
                icon: Icons.receipt_long_rounded,
                tone: ErpTone.brand,
              ),
              ErpKpiItem(
                label: 'Collected',
                value: 'NPR ${nf.format(total)}',
                icon: Icons.payments_rounded,
                tone: ErpTone.success,
              ),
            ],
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _payments.isEmpty
                    ? ErpEmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'No Fee Receipts Yet',
                        subtitle:
                            'Collect trainee fee installments and share verified receipts.',
                        actionLabel: 'Collect Fee',
                        onAction: _addPayment,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
                        itemCount: _payments.length,
                        itemBuilder: (_, i) {
                          final p = _payments[i];
                          final st = _students
                              .where((s) => s.id == p.studentId)
                              .firstOrNull;
                          final bs =
                              NepaliDateHelper.toBsShort(p.paymentDate);
                          return ErpEntityCard(
                            title: st?.name ?? 'Trainee Receipt',
                            code: p.receiptNo,
                            subtitle: st?.tgid,
                            statusLabel: 'NPR ${nf.format(p.netAmount)}',
                            tone: ErpTone.success,
                            avatarIcon: Icons.receipt_long_rounded,
                            onTap: () => showErpDetailSheet(
                              context,
                              title: st?.name ?? p.receiptNo,
                              code: p.receiptNo,
                              subtitle: st?.tgid,
                              statusLabel: 'Paid ✓',
                              tone: ErpTone.success,
                              avatarIcon: Icons.receipt_long_rounded,
                              fields: [
                                ErpCardField(
                                  label: 'Net Paid',
                                  value: 'NPR ${nf.format(p.netAmount)}',
                                  icon: Icons.payments_outlined,
                                  valueColor: const Color(0xFF059669),
                                ),
                                ErpCardField(
                                  label: 'Payment Mode',
                                  value: p.paymentMethod,
                                  icon: Icons.account_balance_wallet_outlined,
                                ),
                                ErpCardField(
                                  label: 'Receipt Date',
                                  value: '$bs BS (${p.paymentDate})',
                                  icon: Icons.event_outlined,
                                  fullWidth: true,
                                ),
                              ],
                              sections: [
                                if (p.remarks != null &&
                                    p.remarks!.trim().isNotEmpty)
                                  ErpDetailSection(
                                    title: 'Receipt Remarks',
                                    content: p.remarks!,
                                  ),
                              ],
                              onWhatsApp: (st != null && st.phone.isNotEmpty)
                                  ? () => QuickActions.whatsApp(
                                        st.phone,
                                        message:
                                            'Global Era Technical School Fee Receipt\nReceipt No: ${p.receiptNo}\nStudent: ${st.name} (${st.tgid})\nAmount Paid: NPR ${nf.format(p.netAmount)}\nMethod: ${p.paymentMethod}\nDate: $bs BS\nThank you!',
                                      )
                                  : null,
                            ),
                            fields: [
                              ErpCardField(
                                label: 'Method',
                                value: p.paymentMethod,
                                icon: Icons.account_balance_wallet_outlined,
                              ),
                              ErpCardField(
                                label: 'Receipt Date',
                                value: '$bs BS',
                                icon: Icons.event_outlined,
                              ),
                            ],
                            actions: [
                              if (st != null && st.phone.isNotEmpty)
                                ErpCardAction(
                                  label: 'Share Receipt on WhatsApp',
                                  icon: Icons.chat_rounded,
                                  tone: ErpTone.teal,
                                  onTap: () => QuickActions.whatsApp(
                                    st.phone,
                                    message:
                                        'Global Era Technical School Fee Receipt\nReceipt No: ${p.receiptNo}\nStudent: ${st.name} (${st.tgid})\nAmount Paid: NPR ${nf.format(p.netAmount)}\nMethod: ${p.paymentMethod}\nDate: $bs BS\nThank you!',
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _CertificatesPage extends StatelessWidget {
  final AppSettings settings;
  const _CertificatesPage({required this.settings});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Issued Certificates')),
      body: FutureBuilder(
        future: Future.wait([
          settings.api.fetchCertificates(),
          settings.api.fetchStudents(),
          settings.api.fetchCourses(),
        ]),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final certs = snap.data![0] as List<CertificateModel>;
          final students = snap.data![1] as List<StudentModel>;
          final courses = snap.data![2] as List<CourseModel>;
          if (certs.isEmpty) {
            return const ErpEmptyState(
              icon: Icons.workspace_premium_outlined,
              title: 'No Certificates Issued Yet',
              subtitle:
                  'Certificates issued from the Web Certificate Studio sync here automatically.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: certs.length,
            itemBuilder: (_, i) {
              final c = certs[i];
              final st =
                  students.where((s) => s.id == c.studentId).firstOrNull;
              final cr = courses.where((x) => x.id == c.courseId).firstOrNull;
              final bs = NepaliDateHelper.toBsShort(c.issueDate);
              return ErpEntityCard(
                title: st?.name ?? c.certificateNo,
                code: c.certificateNo,
                subtitle: cr?.title,
                statusLabel: c.status,
                tone: ErpTone.warning,
                avatarIcon: Icons.workspace_premium_rounded,
                onTap: () => showErpDetailSheet(
                  context,
                  title: st?.name ?? c.certificateNo,
                  code: c.certificateNo,
                  subtitle: cr?.title,
                  statusLabel: c.status,
                  tone: ErpTone.warning,
                  avatarIcon: Icons.workspace_premium_rounded,
                  fields: [
                    ErpCardField(
                      label: 'Certificate No',
                      value: c.certificateNo,
                      icon: Icons.verified_outlined,
                    ),
                    ErpCardField(
                      label: 'Grade / Division',
                      value: c.gradeDivision,
                      icon: Icons.military_tech_outlined,
                    ),
                    ErpCardField(
                      label: 'Issue Date',
                      value: '$bs BS (${c.issueDate})',
                      icon: Icons.event_outlined,
                      fullWidth: true,
                    ),
                  ],
                ),
                fields: [
                  ErpCardField(
                    label: 'Issued On',
                    value: '$bs BS',
                    icon: Icons.event_outlined,
                  ),
                  ErpCardField(
                    label: 'Grade',
                    value: c.gradeDivision,
                    icon: Icons.military_tech_outlined,
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _TrainersPage extends StatefulWidget {
  final AppSettings settings;
  const _TrainersPage({required this.settings});

  @override
  State<_TrainersPage> createState() => _TrainersPageState();
}

class _TrainersPageState extends State<_TrainersPage> {
  bool _loading = true;
  List<TrainerModel> _trainers = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await widget.settings.api.fetchTrainers();
    if (!mounted) return;
    setState(() {
      _trainers = list;
      _loading = false;
    });
  }

  Future<void> _openTrainerForm([TrainerModel? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final specCtrl =
        TextEditingController(text: existing?.specialization ?? '');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 18,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                  existing == null
                      ? 'Add Certified Trainer'
                      : 'Edit Certified Trainer',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name *')),
              const SizedBox(height: 10),
              TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone *')),
              const SizedBox(height: 10),
              TextField(
                  controller: specCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Specialization / Trade')),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty ||
                      phoneCtrl.text.trim().isEmpty) {
                    return;
                  }
                  await widget.settings.api.upsertTrainer(TrainerModel(
                    id: existing?.id ??
                        'TRN-${DateTime.now().millisecondsSinceEpoch}',
                    name: nameCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                    specialization: specCtrl.text.trim(),
                  ));
                  if (ctx.mounted) Navigator.pop(ctx);
                  _load();
                },
                child: const Text('Save Trainer'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Trainers Directory (${_trainers.length})')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openTrainerForm(),
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Add Trainer'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _trainers.isEmpty
              ? ErpEmptyState(
                  icon: Icons.badge_outlined,
                  title: 'No Trainers Added Yet',
                  subtitle: 'Register CTEVT-certified trainers and instructors.',
                  actionLabel: 'Add Trainer',
                  onAction: () => _openTrainerForm(),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                  itemCount: _trainers.length,
                  itemBuilder: (_, i) {
                    final t = _trainers[i];
                    return ErpEntityCard(
                      title: t.name,
                      subtitle: t.specialization ?? 'Vocational Instructor',
                      statusLabel: t.status,
                      tone: ErpTone.purple,
                      commActions: [
                        ErpCommAction.call(() => QuickActions.call(t.phone)),
                        ErpCommAction.sms(() => QuickActions.sms(t.phone)),
                        ErpCommAction.whatsApp(
                            () => QuickActions.whatsApp(t.phone)),
                      ],
                      onTap: () => showErpDetailSheet(
                        context,
                        title: t.name,
                        code: t.id,
                        subtitle: t.specialization ?? 'Certified Instructor',
                        statusLabel: t.status,
                        tone: ErpTone.purple,
                        fields: [
                          ErpCardField(
                            label: 'Mobile',
                            value: t.phone,
                            icon: Icons.phone_outlined,
                          ),
                          ErpCardField(
                            label: 'Specialization',
                            value: t.specialization ?? 'Vocational Trade',
                            icon: Icons.workspace_premium_outlined,
                          ),
                        ],
                        onEdit: () => _openTrainerForm(t),
                        onCall: () => QuickActions.call(t.phone),
                        onWhatsApp: () => QuickActions.whatsApp(t.phone),
                      ),
                      fields: [
                        ErpCardField(
                          label: 'Mobile',
                          value: t.phone,
                          icon: Icons.phone_outlined,
                        ),
                        ErpCardField(
                          label: 'Trade',
                          value: t.specialization ?? 'Instructor',
                          icon: Icons.school_outlined,
                        ),
                      ],
                      actions: [
                        ErpCardAction(
                          label: 'Call Trainer',
                          icon: Icons.call_rounded,
                          tone: ErpTone.success,
                          onTap: () => QuickActions.call(t.phone),
                        ),
                        ErpCardAction(
                          label: 'WhatsApp Trainer',
                          icon: Icons.chat_rounded,
                          tone: ErpTone.teal,
                          onTap: () => QuickActions.whatsApp(t.phone),
                        ),
                        ErpCardAction(
                          label: 'Edit Trainer',
                          icon: Icons.edit_outlined,
                          tone: ErpTone.info,
                          onTap: () => _openTrainerForm(t),
                        ),
                      ],
                    );
                  },
                ),
    );
  }
}
