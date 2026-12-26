import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../theme/erp_tokens.dart';
import '../utils/nepali_date_helper.dart';
import '../widgets/erp_detail_sheet.dart';
import '../widgets/erp_entity_card.dart';
import 'admin_modules_screen.dart';
import 'map_screen.dart';
import 'settings_screen.dart';

class StudentPortalScreen extends StatefulWidget {
  final AppSettings settings;
  const StudentPortalScreen({super.key, required this.settings});

  @override
  State<StudentPortalScreen> createState() => _StudentPortalScreenState();
}

class _StudentPortalScreenState extends State<StudentPortalScreen> {
  static const String _institutePhone = '9803614574';

  int _tab = 0;
  bool _loading = true;
  String? _error;
  StudentModel? _me;
  TrainingGroupModel? _myGroup;
  CourseModel? _myCourse;
  List<AttendanceModel> _myAttendance = [];
  List<PaymentModel> _myPayments = [];
  List<CertificateModel> _myCertificates = [];
  List<NoticeModel> _notices = [];
  List<SyllabusModel> _mySyllabi = [];
  List<EvaluationModel> _myEvaluations = [];
  List<OjtRecordModel> _myOjts = [];
  List<JobOpeningModel> _openJobs = [];
  List<EmployerModel> _employers = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _clean10(String raw) {
    final d = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return d.length > 10 ? d.substring(d.length - 10) : d;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final session = widget.settings.session!;
      final api = widget.settings.api;
      final res = await Future.wait([
        api.fetchStudents(),
        api.fetchGroups(),
        api.fetchCourses(),
        api.fetchPayments(),
        api.fetchCertificates(),
        api.fetchNotices(),
        api.fetchSyllabi(),
        api.fetchEvaluations(),
        api.fetchOjts(),
        api.fetchJobOpenings(),
        api.fetchEmployers(),
      ]);

      final students = res[0] as List<StudentModel>;
      final groups = res[1] as List<TrainingGroupModel>;
      final courses = res[2] as List<CourseModel>;
      final payments = res[3] as List<PaymentModel>;
      final certs = res[4] as List<CertificateModel>;
      final notices = res[5] as List<NoticeModel>;
      final syllabi = res[6] as List<SyllabusModel>;
      final evals = res[7] as List<EvaluationModel>;
      final ojts = res[8] as List<OjtRecordModel>;
      final jobs = res[9] as List<JobOpeningModel>;
      final employers = res[10] as List<EmployerModel>;

      StudentModel? me;
      if (session.studentId != null && session.studentId!.isNotEmpty) {
        me = students.where((s) => s.id == session.studentId).firstOrNull;
      }
      me ??= students
          .where((s) => _clean10(s.phone) == _clean10(session.phone))
          .firstOrNull;

      final attendance = me != null
          ? await api.fetchStudentAttendance(me.id)
          : <AttendanceModel>[];

      final group = me?.groupId == null
          ? null
          : groups.where((g) => g.id == me!.groupId).firstOrNull;
      final course = group?.courseId == null
          ? null
          : courses.where((c) => c.id == group!.courseId).firstOrNull;

      final courseSyllabi = (course == null
              ? syllabi
              : syllabi.where((s) => s.courseId == course.id).toList())
        ..sort((a, b) => a.unitNo.compareTo(b.unitNo));

      if (!mounted) return;
      setState(() {
        _me = me;
        _myGroup = group;
        _myCourse = course;
        _myAttendance = attendance;
        _myPayments = me == null
            ? []
            : payments.where((p) => p.studentId == me!.id).toList();
        _myCertificates = me == null
            ? []
            : certs.where((c) => c.studentId == me!.id).toList();
        _notices = notices
            .where((n) => n.targetRole == 'ALL' || n.targetRole == 'STUDENT')
            .toList();
        _mySyllabi = courseSyllabi;
        _myEvaluations = me == null
            ? []
            : evals.where((e) => e.studentId == me!.id).toList();
        _myOjts =
            me == null ? [] : ojts.where((o) => o.studentId == me!.id).toList();
        _openJobs = jobs.where((j) => j.status == 'Open').toList();
        _employers = employers;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  double get _attendancePercent {
    if (_myAttendance.isEmpty) return 100;
    final p = _myAttendance.where((a) => a.status == 'present').length;
    final l = _myAttendance.where((a) => a.status == 'late').length;
    return ((p + l * 0.5) / _myAttendance.length) * 100;
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.settings.session!;
    final nf = NumberFormat('#,##0');
    final c = ErpColors.of(context);
    final attPct = _attendancePercent;

    Widget body;
    if (_tab == 4) {
      // Tab 4: Student More Hub
      body = ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ErpEntityCard(
            title: 'Prabidhik School Helpdesk',
            code: _institutePhone,
            subtitle: 'Jorpati, Gokarneshwor, Kathmandu',
            statusLabel: 'Support',
            tone: ErpTone.brand,
            avatarIcon: Icons.support_agent_rounded,
            actions: [
              ErpCardAction(
                label: 'Call Institute Office',
                icon: Icons.call_rounded,
                tone: ErpTone.success,
                onTap: () => QuickActions.call(_institutePhone),
              ),
              ErpCardAction(
                label: 'WhatsApp Helpdesk',
                icon: Icons.chat_rounded,
                tone: ErpTone.teal,
                onTap: () => QuickActions.whatsApp(
                  _institutePhone,
                  message:
                      'Namaste! I am ${_me?.name ?? session.name} (${_me?.tgid ?? ''}). I need help regarding my training.',
                ),
              ),
            ],
          ),
          for (final item in [
            (
              'Academic Calendar & Holidays',
              'View dual BS+AD institute holidays',
              Icons.event_busy_rounded,
              ErpTone.warning,
              () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => HolidaysScreen(
                              settings: widget.settings,
                              readOnly: true,
                            )),
                  ),
            ),
            (
              'Notice Board',
              'All official announcements',
              Icons.campaign_rounded,
              ErpTone.info,
              () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => NoticesScreen(
                              settings: widget.settings,
                              readOnly: true,
                            )),
                  ),
            ),
            (
              'Campus & OJT Map',
              'Directions & partner OJT locations',
              Icons.map_rounded,
              ErpTone.teal,
              () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MapScreen()),
                  ),
            ),
            (
              'Settings, Themes, PIN & Logout',
              '4 Themes, Security PIN & OTA Update',
              Icons.settings_rounded,
              ErpTone.neutral,
              () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            SettingsScreen(settings: widget.settings)),
                  ),
            ),
          ])
            Builder(
              builder: (_) {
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
              },
            ),
        ],
      );
    } else if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_error != null) {
      body = ErpEmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Could Not Load Student Portal',
        subtitle: _error!,
        actionLabel: 'Retry',
        onAction: _load,
      );
    } else if (_tab == 0) {
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Executive Navy Digital Student ID Card (Intentional Identity Card)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF0F2E5A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.65),
                    width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'GLOBAL ERA TECHNICAL SCHOOL',
                        style: TextStyle(
                            color: Color(0xFFFCD34D),
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                            letterSpacing: 0.6),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _me?.status ?? 'Active',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _me?.name ?? session.name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 20),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'TGID: ${_me?.tgid ?? '—'}  •  ${_myCourse?.title ?? 'Vocational Training'}',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    NepaliDateHelper.formatDualToday(),
                    style:
                        const TextStyle(color: Colors.white60, fontSize: 11.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ErpKpiStrip(
              padding: EdgeInsets.zero,
              items: [
                ErpKpiItem(
                  label: 'Attendance',
                  value: '${attPct.toStringAsFixed(0)}%',
                  icon: Icons.fact_check_rounded,
                  tone: attPct >= 80 ? ErpTone.success : ErpTone.danger,
                ),
                ErpKpiItem(
                  label: 'Fee Due',
                  value: (_me?.feeDue ?? 0) > 0
                      ? 'NPR ${nf.format(_me?.feeDue ?? 0)}'
                      : 'Cleared ✓',
                  icon: Icons.payments_rounded,
                  tone: (_me?.feeDue ?? 0) > 0
                      ? ErpTone.warning
                      : ErpTone.success,
                ),
              ],
            ),
            if (_myGroup != null) ...[
              const SizedBox(height: 12),
              ErpEntityCard(
                title: _myCourse?.title ?? _myGroup!.groupCode,
                code: _myGroup!.groupCode,
                subtitle: 'Shift ${_myGroup!.shift}',
                statusLabel: _myGroup!.status,
                avatarIcon: Icons.groups_rounded,
                fields: [
                  ErpCardField(
                    label: 'Class Timing',
                    value: '${_myGroup!.startTime} - ${_myGroup!.endTime}',
                    icon: Icons.schedule_rounded,
                  ),
                  ErpCardField(
                    label: 'Start Date',
                    value:
                        '${NepaliDateHelper.toBsShort(_myGroup!.startDate)} BS',
                    icon: Icons.event_outlined,
                  ),
                ],
              ),
            ],
            if (_notices.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Latest Official Notices',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: c.textPrimary)),
              const SizedBox(height: 8),
              ..._notices.take(3).map((n) {
                final bs = NepaliDateHelper.toBsShort(n.publishDate);
                return ErpEntityCard(
                  title: n.title,
                  subtitle: '$bs BS',
                  statusLabel: n.isUrgent ? 'Urgent' : 'Notice',
                  tone: n.isUrgent ? ErpTone.danger : ErpTone.warning,
                  avatarIcon: Icons.campaign_rounded,
                  previewText: n.content,
                  onTap: () => showErpDetailSheet(
                    context,
                    title: n.title,
                    subtitle: 'Published $bs BS (${n.publishDate})',
                    statusLabel: n.isUrgent ? 'Urgent' : 'Notice',
                    tone: n.isUrgent ? ErpTone.danger : ErpTone.warning,
                    avatarIcon: Icons.campaign_rounded,
                    sections: [
                      ErpDetailSection(
                        title: 'Announcement Details',
                        content: n.content,
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      );
    } else if (_tab == 1) {
      // MY ATTENDANCE TAB
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ErpEntityCard(
              title: 'CTEVT 80% Attendance Requirement',
              statusLabel: '${attPct.toStringAsFixed(1)}%',
              tone: attPct >= 80 ? ErpTone.success : ErpTone.warning,
              avatarIcon: Icons.fact_check_rounded,
              fields: [
                ErpCardField(
                  label: 'Logged Days',
                  value: '${_myAttendance.length} Days',
                  icon: Icons.calendar_month_outlined,
                ),
                ErpCardField(
                  label: 'Eligibility',
                  value: attPct >= 80 ? 'Eligible ✓' : 'Below 80%',
                  icon: Icons.verified_outlined,
                ),
              ],
              progress: ErpCardProgress(
                label: 'Attendance Progress',
                trailingText: '${attPct.toStringAsFixed(1)}%',
                fraction: attPct / 100,
                tone: attPct >= 80 ? ErpTone.success : ErpTone.warning,
              ),
            ),
            if (_myAttendance.isEmpty)
              const ErpEmptyState(
                icon: Icons.fact_check_outlined,
                title: 'No Attendance Records Yet',
                subtitle:
                    'Daily attendance marked by trainer or biometric scanner appears here.',
              )
            else
              ..._myAttendance.map((a) {
                final bs = NepaliDateHelper.toBsShort(a.date);
                return ErpEntityCard(
                  title: '$bs BS',
                  subtitle: '${a.date} AD',
                  statusLabel: a.status.toUpperCase(),
                  avatarIcon: Icons.event_available_rounded,
                );
              }),
          ],
        ),
      );
    } else if (_tab == 2) {
      // MY FEES TAB
      body = RefreshIndicator(
        onRefresh: _load,
        child: _myPayments.isEmpty
            ? const ErpEmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No Fee Receipts Recorded Yet',
                subtitle: 'Official fee payment receipts appear here.',
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _myPayments.length,
                itemBuilder: (_, i) {
                  final p = _myPayments[i];
                  final bs = NepaliDateHelper.toBsShort(p.paymentDate);
                  return ErpEntityCard(
                    title: 'Fee Installment Receipt',
                    code: p.receiptNo,
                    statusLabel: 'NPR ${nf.format(p.netAmount)}',
                    tone: ErpTone.success,
                    avatarIcon: Icons.receipt_long_rounded,
                    fields: [
                      ErpCardField(
                        label: 'Payment Date',
                        value: '$bs BS',
                        icon: Icons.event_outlined,
                      ),
                      ErpCardField(
                        label: 'Method',
                        value: p.paymentMethod,
                        icon: Icons.payments_outlined,
                      ),
                    ],
                  );
                },
              ),
      );
    } else {
      // TAB 3: LEARNING (Syllabus Mastery, Certificates, OJT & Open Jobs)
      body = DefaultTabController(
        length: 3,
        child: Column(
          children: [
            const TabBar(
              tabs: [
                Tab(text: 'Syllabus'),
                Tab(text: 'Certificates'),
                Tab(text: 'OJT & Jobs'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  // Sub-tab 1: Syllabus & Competency Mastery (Tap for full 360° Learning Outcomes!)
                  _mySyllabi.isEmpty
                      ? const ErpEmptyState(
                          icon: Icons.menu_book_outlined,
                          title: 'No Syllabus Units Available',
                          subtitle:
                              'Curriculum units for your course appear here.',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _mySyllabi.length,
                          itemBuilder: (_, i) {
                            final s = _mySyllabi[i];
                            final ev = _myEvaluations
                                .where((e) => e.syllabusId == s.id)
                                .firstOrNull;
                            final mastered = ev?.mastered == true;
                            final tot = s.totalHours > 0
                                ? s.totalHours
                                : (s.theoryHours + s.practicalHours);

                            return ErpEntityCard(
                              title: s.title,
                              code: 'UNIT-${s.unitNo}',
                              statusLabel: ev != null
                                  ? '${ev.grade} • ${ev.totalMarks.toStringAsFixed(0)}%'
                                  : (mastered ? 'Mastered' : 'Learning'),
                              tone:
                                  mastered ? ErpTone.success : ErpTone.info,
                              avatarText: 'U${s.unitNo}',
                              onTap: () => showErpDetailSheet(
                                context,
                                title: s.title,
                                code: 'UNIT-${s.unitNo}',
                                statusLabel: ev != null
                                    ? '${ev.competencyStatus} (${ev.totalMarks.toStringAsFixed(0)}%)'
                                    : (mastered ? 'Mastered ✓' : 'In Progress'),
                                tone: mastered ? ErpTone.success : ErpTone.info,
                                avatarText: 'U${s.unitNo}',
                                fields: [
                                  ErpCardField(
                                    label: 'Theory',
                                    value: ev != null
                                        ? '${ev.theoryMarks.toStringAsFixed(0)}/20 Marks (${s.theoryHours}h)'
                                        : '${s.theoryHours}h',
                                    icon: Icons.menu_book_outlined,
                                  ),
                                  ErpCardField(
                                    label: 'Practical',
                                    value: ev != null
                                        ? '${ev.practicalMarks.toStringAsFixed(0)}/80 Marks (${s.practicalHours}h)'
                                        : '${s.practicalHours}h',
                                    icon: Icons
                                        .precision_manufacturing_outlined,
                                  ),
                                ],
                                sections: [
                                  if (s.learningOutcome != null &&
                                      s.learningOutcome!.trim().isNotEmpty)
                                    ErpDetailSection(
                                      title: 'Learning Outcomes',
                                      content: s.learningOutcome!,
                                      icon: Icons.lightbulb_outline_rounded,
                                    ),
                                  if (s.toolsAndMaterials != null &&
                                      s.toolsAndMaterials!.trim().isNotEmpty)
                                    ErpDetailSection(
                                      title: 'Tools & Materials',
                                      content: s.toolsAndMaterials!,
                                      icon: Icons.handyman_outlined,
                                      tone: ErpTone.teal,
                                    ),
                                  if (ev != null && ev.cleanRemarks.isNotEmpty)
                                    ErpDetailSection(
                                      title: 'Evaluator Remarks & Rubric',
                                      content: ev.cleanRemarks,
                                      icon: Icons.psychology_outlined,
                                      tone: ErpTone.purple,
                                    ),
                                ],
                              ),
                              fields: [
                                ErpCardField(
                                  label: 'Theory',
                                  value: ev != null
                                      ? '${ev.theoryMarks.toStringAsFixed(0)} / 20 (${s.theoryHours}h)'
                                      : '${s.theoryHours} Hours',
                                  icon: Icons.menu_book_outlined,
                                ),
                                ErpCardField(
                                  label: 'Practical',
                                  value: ev != null
                                      ? '${ev.practicalMarks.toStringAsFixed(0)} / 80 ($tot h)'
                                      : '${s.practicalHours} Hours ($tot h)',
                                  icon:
                                      Icons.precision_manufacturing_outlined,
                                ),
                              ],
                              previewText: s.learningOutcome,
                            );
                          },
                        ),

                  // Sub-tab 2: Issued Certificates
                  _myCertificates.isEmpty
                      ? const ErpEmptyState(
                          icon: Icons.workspace_premium_outlined,
                          title: 'No Certificate Issued Yet',
                          subtitle:
                              'Complete 80% attendance, competency mastery, and fee clearance to receive your certificate.',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _myCertificates.length,
                          itemBuilder: (_, i) {
                            final cert = _myCertificates[i];
                            final bs =
                                NepaliDateHelper.toBsShort(cert.issueDate);
                            return ErpEntityCard(
                              title: _myCourse?.title ?? 'CTEVT Certificate',
                              code: cert.certificateNo,
                              statusLabel: cert.status,
                              tone: ErpTone.warning,
                              avatarIcon: Icons.workspace_premium_rounded,
                              fields: [
                                ErpCardField(
                                  label: 'Issue Date',
                                  value: '$bs BS',
                                  icon: Icons.event_outlined,
                                ),
                                ErpCardField(
                                  label: 'Grade',
                                  value: cert.gradeDivision,
                                  icon: Icons.military_tech_outlined,
                                ),
                              ],
                            );
                          },
                        ),

                  // Sub-tab 3: My OJT & Open Job Opportunities
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text('My OJT Placement (${_myOjts.length})',
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: c.textPrimary)),
                      const SizedBox(height: 8),
                      if (_myOjts.isEmpty)
                        const ErpEntityCard(
                          title: 'No OJT Assigned Yet',
                          subtitle:
                              'Assigned after classroom completion & 2nd fee installment clearance.',
                          statusLabel: 'Upcoming',
                          tone: ErpTone.neutral,
                          avatarIcon: Icons.work_outline_rounded,
                        )
                      else
                        ..._myOjts.map((o) {
                          final emp = _employers
                              .where((e) => e.id == o.employerId)
                              .firstOrNull;
                          return ErpEntityCard(
                            title: emp?.name ?? 'Host Industry',
                            statusLabel: o.status,
                            tone: ErpTone.purple,
                            avatarIcon: Icons.work_rounded,
                            fields: [
                              ErpCardField(
                                label: 'Period (BS)',
                                value:
                                    '${NepaliDateHelper.toBsShort(o.startDate)} → ${NepaliDateHelper.toBsShort(o.endDate)} BS',
                                icon: Icons.date_range_outlined,
                                fullWidth: true,
                              ),
                            ],
                          );
                        }),
                      const SizedBox(height: 10),
                      Text('Open Job Opportunities (${_openJobs.length})',
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: c.textPrimary)),
                      const SizedBox(height: 8),
                      if (_openJobs.isEmpty)
                        const ErpEntityCard(
                          title: 'No Open Job Postings Right Now',
                          subtitle: 'Check back soon for new vacancies.',
                          statusLabel: 'Closed',
                          tone: ErpTone.neutral,
                          avatarIcon: Icons.campaign_outlined,
                        )
                      else
                        ..._openJobs.map((j) {
                          final emp = _employers
                              .where((e) => e.id == j.employerId)
                              .firstOrNull;
                          return ErpEntityCard(
                            title: j.title,
                            subtitle: emp?.name,
                            statusLabel: '${j.vacancies} Open',
                            tone: ErpTone.success,
                            avatarIcon: Icons.work_outline_rounded,
                            fields: [
                              ErpCardField(
                                label: 'Location',
                                value: j.location ?? 'Kathmandu',
                                icon: Icons.place_outlined,
                              ),
                              ErpCardField(
                                label: 'Salary / Type',
                                value: j.salaryRange ?? j.employmentType,
                                icon: Icons.payments_outlined,
                              ),
                            ],
                            primaryActionLabel: 'Apply via WhatsApp',
                            primaryActionIcon: Icons.chat_rounded,
                            primaryActionTone: ErpTone.success,
                            onPrimaryAction: () => QuickActions.whatsApp(
                              _institutePhone,
                              message:
                                  'Namaste! I am ${_me?.name ?? session.name} (${_me?.tgid ?? ''}). I want to apply for the job: ${j.title}.',
                            ),
                          );
                        }),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_tab == 4 ? 'Student Help & More' : 'Student Portal'),
        actions: [
          if (_tab != 4)
            IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _load),
        ],
      ),
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.badge_outlined),
              selectedIcon: Icon(Icons.badge_rounded),
              label: 'My Home'),
          NavigationDestination(
              icon: Icon(Icons.fact_check_outlined),
              selectedIcon: Icon(Icons.fact_check_rounded),
              label: 'Attendance'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'My Fees'),
          NavigationDestination(
              icon: Icon(Icons.school_outlined),
              selectedIcon: Icon(Icons.school_rounded),
              label: 'Learning'),
          NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view_rounded),
              label: 'More'),
        ],
      ),
    );
  }
}
