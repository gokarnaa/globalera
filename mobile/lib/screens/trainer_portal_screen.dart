import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../theme/erp_tokens.dart';
import '../utils/nepali_date_helper.dart';
import '../widgets/erp_detail_sheet.dart';
import '../widgets/erp_entity_card.dart';
import '../widgets/erp_student_card.dart';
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
  List<CourseModel> _courses = [];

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
        widget.settings.api.fetchCourses(),
      ]);
      final allGroups = res[0] as List<TrainingGroupModel>;
      final allStudents = res[1] as List<StudentModel>;
      final allCourses = res[2] as List<CourseModel>;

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
        _courses = allCourses;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.settings.session!;
    final c = ErpColors.of(context);

    final pages = [
      // Tab 0: Batches Overview
      Scaffold(
        appBar: AppBar(
          title: Text('Trainer: ${session.name}'),
          actions: [
            IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _load),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ErpEntityCard(
                      title: NepaliDateHelper.formatDualToday(),
                      code: 'TRAINER PORTAL',
                      subtitle: session.specialization ?? 'Certified Instructor',
                      statusLabel: 'Online',
                      tone: ErpTone.brand,
                      avatarIcon: Icons.calendar_today_rounded,
                      fields: [
                        ErpCardField(
                          label: 'Assigned Batches',
                          value: '${_myGroups.length} Batches',
                          icon: Icons.groups_outlined,
                        ),
                        ErpCardField(
                          label: 'Active Trainees',
                          value: '${_myStudents.length} Trainees',
                          icon: Icons.school_outlined,
                        ),
                      ],
                    ),
                    if (_myGroups.isEmpty)
                      const ErpEmptyState(
                        icon: Icons.groups_outlined,
                        title: 'No Assigned Batches Yet',
                        subtitle:
                            'Batches assigned to your trainer profile appear here automatically.',
                      )
                    else
                      ..._myGroups.map((g) {
                        final cr = _courses
                            .where((x) => x.id == g.courseId)
                            .firstOrNull;
                        final count =
                            _myStudents.where((s) => s.groupId == g.id).length;
                        final cap = g.maxCapacity > 0 ? g.maxCapacity : 25;
                        final startBs = NepaliDateHelper.toBsShort(g.startDate);
                        final endBs =
                            NepaliDateHelper.toBsShort(g.expectedEndDate);

                        return ErpEntityCard(
                          title: cr?.title ?? g.groupCode,
                          code: g.groupCode,
                          subtitle: 'Shift ${g.shift}',
                          statusLabel: g.status,
                          avatarText: 'S-${g.shift}',
                          onTap: () => showErpDetailSheet(
                            context,
                            title: cr?.title ?? g.groupCode,
                            code: g.groupCode,
                            subtitle: 'Shift ${g.shift}',
                            statusLabel: g.status,
                            avatarText: 'S-${g.shift}',
                            fields: [
                              ErpCardField(
                                label: 'Class Timing',
                                value: '${g.startTime} - ${g.endTime}',
                                icon: Icons.schedule_rounded,
                              ),
                              ErpCardField(
                                label: 'Enrolled Trainees',
                                value: '$count / $cap',
                                icon: Icons.groups_outlined,
                              ),
                              ErpCardField(
                                label: 'Start Date',
                                value: '$startBs BS (${g.startDate})',
                                icon: Icons.play_arrow_rounded,
                              ),
                              ErpCardField(
                                label: 'Expected End',
                                value: '$endBs BS (${g.expectedEndDate})',
                                icon: Icons.flag_outlined,
                              ),
                            ],
                          ),
                          fields: [
                            ErpCardField(
                              label: 'Timing',
                              value: '${g.startTime} - ${g.endTime}',
                              icon: Icons.schedule_rounded,
                            ),
                            ErpCardField(
                              label: 'Start Date',
                              value: '$startBs BS',
                              icon: Icons.event_outlined,
                            ),
                          ],
                          progress: ErpCardProgress(
                            label: 'Enrolled Trainees',
                            trailingText: '$count / $cap Seats',
                            fraction: count / cap,
                            tone: ErpTone.brand,
                          ),
                        );
                      }),
                  ],
                ),
              ),
      ),

      // Tab 1: Daily Attendance (Strictly filtered to Trainer's assigned batches)
      AttendanceScreen(
        settings: widget.settings,
        filterTrainerId: session.trainerId,
      ),

      // Tab 2: CTEVT 6-Stage Academic Hub (defaults to Daily Log Book, switchable across all 6 stages!)
      CtevtLogBookScreen(
        settings: widget.settings,
        filterTrainerId: session.trainerId,
        embeddedInTab: true,
      ),

      // Tab 3: Assigned Trainees
      Scaffold(
        appBar: AppBar(title: Text('My Trainees (${_myStudents.length})')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _myStudents.isEmpty
                ? const ErpEmptyState(
                    icon: Icons.school_outlined,
                    title: 'No Trainees in Your Batches',
                    subtitle:
                        'Trainees enrolled in your assigned batches appear here.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _myStudents.length,
                    itemBuilder: (_, i) {
                      final s = _myStudents[i];
                      final grp = _myGroups
                          .where((g) => g.id == s.groupId)
                          .firstOrNull;
                      final crs = _courses
                          .where((c) => c.id == grp?.courseId)
                          .firstOrNull;
                      return ErpStudentMasterCard(
                        student: s,
                        group: grp,
                        course: crs,
                        onViewDetails: () => showErpDetailSheet(
                          context,
                          title: s.name,
                          code: s.tgid,
                          subtitle: grp != null
                              ? 'Batch ${grp.groupCode} (Shift ${grp.shift})'
                              : null,
                          statusLabel: s.status,
                          fields: [
                            ErpCardField(
                              label: 'Mobile',
                              value: s.phone,
                              icon: Icons.phone_outlined,
                            ),
                            ErpCardField(
                              label: 'Biometric ID',
                              value: s.biometricId ?? 'Not Linked',
                              icon: Icons.fingerprint_rounded,
                            ),
                          ],
                          onCall: () => QuickActions.call(s.phone),
                          onWhatsApp: () => QuickActions.whatsApp(s.phone),
                        ),
                        onOpenAttendance: () =>
                            StudentQuickSheets.showAttendanceHistory(
                          context,
                          settings: widget.settings,
                          student: s,
                        ),
                        onOpenLessons: () =>
                            StudentQuickSheets.showLessonsAndSyllabus(
                          context,
                          settings: widget.settings,
                          student: s,
                          course: crs,
                        ),
                        onOpenQrId: () =>
                            StudentQuickSheets.showDigitalQrIdDialog(
                          context,
                          student: s,
                          course: crs,
                          group: grp,
                        ),
                        onCall: () => QuickActions.call(s.phone),
                        onWhatsApp: () => QuickActions.whatsApp(s.phone),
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
            for (final item in [
              (
                'Syllabus Modules & Work Plans',
                '390h curriculum units, daily activities & auto-scheduler',
                Icons.event_note_rounded,
                ErpTone.brand,
                () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => WorkPlanSyllabusScreen(
                                settings: widget.settings,
                                filterTrainerId: session.trainerId,
                              )),
                    ),
              ),
              (
                'CTEVT 4-Step Lesson Plans',
                '15m Intro • 30m Demo • 60m Practice • 15m Check plans',
                Icons.assignment_rounded,
                ErpTone.purple,
                () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => LessonPlanScreen(
                                settings: widget.settings,
                                filterTrainerId: session.trainerId,
                              )),
                    ),
              ),
              (
                'Competency Evaluations (20T + 80P)',
                'Score Theory + Practical marks, rubric criteria & bulk score',
                Icons.assessment_rounded,
                ErpTone.success,
                () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => CompetencyEvaluationScreen(
                                settings: widget.settings,
                                filterTrainerId: session.trainerId,
                              )),
                    ),
              ),
              (
                'Training Progress & Final Reports',
                'Module completion bars & CTEVT trainee final transcripts',
                Icons.workspace_premium_rounded,
                ErpTone.info,
                () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => TrainingProgressScreen(
                                settings: widget.settings,
                                filterTrainerId: session.trainerId,
                              )),
                    ),
              ),
              (
                'My Payouts & Earnings',
                'View salary & commission payment vouchers',
                Icons.payments_rounded,
                ErpTone.teal,
                () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => _TrainerMyPayoutsPage(
                                settings: widget.settings,
                                trainerId: session.trainerId,
                              )),
                    ),
              ),
              (
                'Notice Board',
                'Read official institute announcements',
                Icons.campaign_rounded,
                ErpTone.warning,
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
                'Academic Calendar & Holidays',
                'Dual Bikram Sambat (BS) + AD schedule',
                Icons.event_busy_rounded,
                ErpTone.info,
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
                '4 Themes, Security PIN & OTA App Update',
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
            return const ErpEmptyState(
              icon: Icons.payments_outlined,
              title: 'No Payout Vouchers Recorded Yet',
              subtitle:
                  'Salary and batch commission disbursements appear here.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: mine.length,
            itemBuilder: (_, i) {
              final p = mine[i];
              final bs = NepaliDateHelper.toBsShort(p.payoutDate);
              return ErpEntityCard(
                title: p.payoutType,
                code: p.voucherNo,
                statusLabel: 'NPR ${nf.format(p.amount)}',
                tone: ErpTone.success,
                avatarIcon: Icons.payments_rounded,
                fields: [
                  ErpCardField(
                    label: 'Payout Date',
                    value: '$bs BS',
                    icon: Icons.event_outlined,
                  ),
                  ErpCardField(
                    label: 'Method',
                    value: p.paymentMethod,
                    icon: Icons.account_balance_outlined,
                  ),
                ],
                previewText: p.remarks,
              );
            },
          );
        },
      ),
    );
  }
}
