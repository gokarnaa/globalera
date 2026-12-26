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
import 'placements_reports_screen.dart';
import 'settings_screen.dart';

class MoreScreen extends StatelessWidget {
  final AppSettings settings;
  const MoreScreen({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    final sections = [
      (
        'ACADEMICS & OPERATIONS',
        [
          (
            'Daily Attendance',
            'Mark P / L / A per batch with BS+AD date',
            Icons.fact_check_rounded,
            const Color(0xFF059669),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => AttendanceScreen(settings: settings)),
                ),
          ),
          (
            'Courses & Batches',
            'Manage CTEVT curricula, hours, fees & batches',
            Icons.menu_book_rounded,
            const Color(0xFF2563EB),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => _CoursesBatchesPage(settings: settings)),
                ),
          ),
          (
            'Occupations Master',
            'Manage vocational trade categories & codes',
            Icons.category_rounded,
            const Color(0xFF0284C7),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => OccupationsScreen(settings: settings)),
                ),
          ),
          (
            'Admissions & Fee Agreements',
            'Formal enrollment contracts & installment plans',
            Icons.how_to_reg_rounded,
            const Color(0xFF059669),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => AdmissionsScreen(settings: settings)),
                ),
          ),
          (
            'CTEVT Lesson Plans',
            '4-step instructional objectives & assessments',
            Icons.assignment_rounded,
            const Color(0xFF6366F1),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => LessonPlanScreen(settings: settings)),
                ),
          ),
          (
            'Trainers Directory',
            'Instructors CRUD + 1-tap Call & WhatsApp',
            Icons.badge_rounded,
            const Color(0xFF7C3AED),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => _TrainersPage(settings: settings)),
                ),
          ),
          (
            'Academic Calendar & Holidays',
            'Dual BS+AD holiday schedule',
            Icons.event_busy_rounded,
            const Color(0xFFD97706),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => HolidaysScreen(settings: settings)),
                ),
          ),
          (
            'CTEVT Daily Log Book',
            'Daily instructional delivery & practical hours',
            Icons.auto_stories_rounded,
            const Color(0xFF0284C7),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => CtevtLogBookScreen(settings: settings)),
                ),
          ),
          (
            'Work Plan & CTEVT Syllabus',
            'Session progress & unit-wise curriculum',
            Icons.event_note_rounded,
            const Color(0xFF4F46E5),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          WorkPlanSyllabusScreen(settings: settings)),
                ),
          ),
          (
            'Competency Evaluations',
            'Trainee skill mastery matrix',
            Icons.assessment_rounded,
            const Color(0xFF0D9488),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          CompetencyEvaluationScreen(settings: settings)),
                ),
          ),
          (
            'Live Biometric Monitor',
            'Real-time fingerprint & RFID punch logs',
            Icons.fingerprint_rounded,
            const Color(0xFF059669),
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
        'FINANCE, PLACEMENTS & CERTIFICATES',
        [
          (
            'Fee Payments & Receipts',
            'View receipts & collect trainee fees',
            Icons.receipt_long_rounded,
            const Color(0xFF059669),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => _PaymentsPage(settings: settings)),
                ),
          ),
          (
            'Expenses & Finance Summary',
            'Income vs Expense KPIs & operating expenses',
            Icons.account_balance_wallet_rounded,
            const Color(0xFFDC2626),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          ExpensesFinanceScreen(settings: settings)),
                ),
          ),
          (
            'Payouts, Cash Closing & Vendors',
            'Trainer payouts, daily counter cash & suppliers',
            Icons.point_of_sale_rounded,
            const Color(0xFF0F766E),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          FinanceFullSuiteScreen(settings: settings)),
                ),
          ),
          (
            'Referral Partners / Agents',
            'Track referral agents & commission rates',
            Icons.handshake_rounded,
            const Color(0xFF9333EA),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => AgentsScreen(settings: settings)),
                ),
          ),
          (
            'Issued Certificates',
            'Verified CTEVT certificates & issue dates',
            Icons.workspace_premium_rounded,
            const Color(0xFFD97706),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => _CertificatesPage(settings: settings)),
                ),
          ),
          (
            'Partner Employers',
            'Industry partners, MoUs & 1-tap Call/WA',
            Icons.business_rounded,
            const Color(0xFF1D4ED8),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => EmployersScreen(settings: settings)),
                ),
          ),
          (
            'Industry OJT & Placements (EPP)',
            'OJT tracking & graduate employment records',
            Icons.work_rounded,
            const Color(0xFF7C3AED),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => OjtPlacementsScreen(settings: settings)),
                ),
          ),
          (
            'Executive Reports & Audit Trail',
            'Conversion %, Financial Net Surplus & Security Logs',
            Icons.bar_chart_rounded,
            const Color(0xFF0F766E),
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
            'Send instant SMS via Aakash SMS gateway',
            Icons.sms_rounded,
            const Color(0xFF0284C7),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => SmsBroadcastScreen(settings: settings)),
                ),
          ),
          (
            'Notice Board',
            'Publish notices for Students, Trainers & Staff',
            Icons.campaign_rounded,
            const Color(0xFFEA580C),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => NoticesScreen(settings: settings)),
                ),
          ),
          (
            'User Access & OTP Portals',
            'Manage Admin, Staff, Trainer & Student logins',
            Icons.admin_panel_settings_rounded,
            const Color(0xFF4F46E5),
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
            const Color(0xFF0D9488),
            () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MapScreen()),
                ),
          ),
          (
            'Settings, Themes & OTA Update',
            '4 Themes, Fingerprint/PIN lock, Logout & APK Update',
            Icons.settings_rounded,
            const Color(0xFF475569),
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
      appBar: AppBar(title: const Text('All Admin Modules')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final sec in sections) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
              child: Text(
                sec.$1,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: Theme.of(context).colorScheme.primary,
                    ),
              ),
            ),
            ...sec.$2.map((item) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: item.$4.withValues(alpha: 0.14),
                      child: Icon(item.$3, color: item.$4),
                    ),
                    title: Text(item.$1,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(item.$2),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: item.$5,
                  ),
                )),
            const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }
}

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
    ]);
    if (!mounted) return;
    setState(() {
      _courses = res[0] as List<CourseModel>;
      _groups = res[1] as List<TrainingGroupModel>;
      _trainers = res[2] as List<TrainerModel>;
      _loading = false;
    });
  }

  Future<void> _openCourseForm([CourseModel? existing]) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final priceCtrl = TextEditingController(
        text: existing != null ? existing.price.toStringAsFixed(0) : '15000');
    final hoursCtrl =
        TextEditingController(text: '${existing?.totalHours ?? 390}');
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(existing == null ? 'Add New Course' : 'Edit Course',
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Course Title *')),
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
                        initialValue: shift,
                        decoration: const InputDecoration(labelText: 'Shift'),
                        items: ['A', 'B', 'C', 'D', 'E']
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text('Shift $s')))
                            .toList(),
                        onChanged: (v) => setSheet(() => shift = v ?? 'A'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: status,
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

  @override
  Widget build(BuildContext context) {
    final nf = NumberFormat('#,##0');
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Courses & Training Batches'),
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
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: () => _openBatchForm(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Batch'),
                    ),
                    body: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                      itemCount: _groups.length,
                      itemBuilder: (_, i) {
                        final g = _groups[i];
                        final tr = _trainers
                            .where((t) => t.id == g.trainerId)
                            .firstOrNull;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            title: Text('${g.groupCode} • Shift ${g.shift}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                            subtitle: Text(
                                '${g.startTime} - ${g.endTime} • ${tr?.name ?? 'Unassigned'} • ${NepaliDateHelper.toBsShort(g.startDate)} BS'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_rounded, size: 20),
                                  onPressed: () => _openBatchForm(g),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded,
                                      size: 20),
                                  onPressed: () async {
                                    await widget.settings.api.deleteGroup(g.id);
                                    _load();
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: () => _openCourseForm(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Course'),
                    ),
                    body: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                      itemCount: _courses.length,
                      itemBuilder: (_, i) {
                        final c = _courses[i];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            title: Text(c.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            subtitle: Text(
                                '${c.level} • ${c.durationValue} ${c.durationUnit} (${c.totalHours} hrs) • NPR ${nf.format(c.price)}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_rounded, size: 20),
                                  onPressed: () => _openCourseForm(c),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded,
                                      size: 20),
                                  onPressed: () async {
                                    await widget.settings.api
                                        .deleteCourse(c.id);
                                    _load();
                                  },
                                ),
                              ],
                            ),
                          ),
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Record Fee Payment',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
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
                        final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final nf = NumberFormat('#,##0');
    return Scaffold(
      appBar: AppBar(title: const Text('Fee Payments & Ledger')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPayment,
        icon: const Icon(Icons.add_card_rounded),
        label: const Text('Collect Fee'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              itemCount: _payments.length,
              itemBuilder: (_, i) {
                final p = _payments[i];
                final st =
                    _students.where((s) => s.id == p.studentId).firstOrNull;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(st?.name ?? p.receiptNo,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        '${p.receiptNo} • ${p.paymentMethod} • ${NepaliDateHelper.toBsShort(p.paymentDate)} BS'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('NPR ${nf.format(p.netAmount)}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF059669))),
                        if (st != null && st.phone.isNotEmpty)
                          IconButton(
                            tooltip: 'Share Receipt on WhatsApp',
                            icon: const Icon(Icons.chat_rounded,
                                color: Color(0xFF16A34A), size: 20),
                            onPressed: () => QuickActions.whatsApp(
                              st.phone,
                              message:
                                  'Global Era Technical School Fee Receipt\nReceipt No: ${p.receiptNo}\nStudent: ${st.name} (${st.tgid})\nAmount Paid: NPR ${nf.format(p.netAmount)}\nMethod: ${p.paymentMethod}\nDate: ${NepaliDateHelper.toBsShort(p.paymentDate)} BS\nThank you!',
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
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
        ]),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final certs = snap.data![0] as List<CertificateModel>;
          final students = snap.data![1] as List<StudentModel>;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: certs.length,
            itemBuilder: (_, i) {
              final c = certs[i];
              final st =
                  students.where((s) => s.id == c.studentId).firstOrNull;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.workspace_premium_rounded,
                      color: Color(0xFFD97706)),
                  title: Text(st?.name ?? c.certificateNo,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                      '${c.certificateNo} • Issued ${NepaliDateHelper.toBsShort(c.issueDate)} BS'),
                  trailing: Chip(label: Text(c.status)),
                ),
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

  Future<void> _addTrainer() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final specCtrl = TextEditingController();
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Add Certified Trainer',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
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
                decoration:
                    const InputDecoration(labelText: 'Specialization / Trade')),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty ||
                    phoneCtrl.text.trim().isEmpty) {
                  return;
                }
                await widget.settings.api.upsertTrainer(TrainerModel(
                  id: 'TRN-${DateTime.now().millisecondsSinceEpoch}',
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trainers Directory')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addTrainer,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Add Trainer'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              itemCount: _trainers.length,
              itemBuilder: (_, i) {
                final t = _trainers[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                        child: Text(t.name.isNotEmpty ? t.name[0] : 'T')),
                    title: Text(t.name,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        '${t.specialization ?? 'Instructor'} • ${t.phone}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.call_rounded,
                              color: Colors.green),
                          onPressed: () => QuickActions.call(t.phone),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chat_rounded,
                              color: Color(0xFF16A34A)),
                          onPressed: () => QuickActions.whatsApp(t.phone),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
