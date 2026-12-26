import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../theme/erp_tokens.dart';
import '../utils/nepali_date_helper.dart';
import '../widgets/ctevt_reference_cards.dart';
import '../widgets/erp_academic_cards.dart';
import '../widgets/erp_entity_card.dart';

/// ============================================================================
/// UNIFIED 6-STAGE CTEVT ACADEMIC LIFECYCLE HUB
///   Stage 0: 1. Course Curriculum & Syllabus Modules (`MOD-01`)
///   Stage 1: 2. Work Plan — Daily Training Activity Plan (`WP-045`)
///   Stage 2: 3. Lesson Plan — 4-Step Instructional Plan (`LP-001`)
///   Stage 3: 4. Daily Class & Lab Log Book (`LB-001` + Image-4 Modal Form)
///   Stage 4: 5. Competency Evaluation Scorecard (`EV-014`)
///   Stage 5: 6. Training Progress & Final Assessment Report (`TP-1043`)
/// ============================================================================
class CtevtAcademicHubScreen extends StatefulWidget {
  final AppSettings settings;
  final int initialStage;
  final String? filterTrainerId;
  final String? initialGroupId;
  final bool embeddedInTab;

  const CtevtAcademicHubScreen({
    super.key,
    required this.settings,
    this.initialStage = 1,
    this.filterTrainerId,
    this.initialGroupId,
    this.embeddedInTab = false,
  });

  @override
  State<CtevtAcademicHubScreen> createState() => _CtevtAcademicHubScreenState();
}

class _CtevtAcademicHubScreenState extends State<CtevtAcademicHubScreen> {
  late int _stage;
  bool _loading = true;
  String? _error;

  List<CourseModel> _courses = [];
  List<TrainingGroupModel> _groups = [];
  List<SyllabusModel> _syllabi = [];
  List<WorkPlanModel> _workPlans = [];
  List<LessonPlanModel> _lessonPlans = [];
  List<LogBookModel> _logBooks = [];
  List<EvaluationModel> _evaluations = [];
  List<StudentModel> _students = [];
  List<AttendanceModel> _attendances = [];
  List<HolidayModel> _holidays = [];
  List<OjtRecordModel> _ojts = [];

  String? _selectedGroupId;
  String? _selectedCourseId;
  String? _selectedSyllabusId;
  String _wpStatusFilter = 'All';

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _stage = widget.initialStage.clamp(0, 5);
    _selectedGroupId = widget.initialGroupId;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = widget.settings.api;
      final res = await Future.wait([
        api.fetchCourses(),
        api.fetchGroups(),
        api.fetchSyllabi(),
        api.fetchWorkPlans(),
        api.fetchLessonPlans(),
        api.fetchLogBooks(),
        api.fetchEvaluations(),
        api.fetchStudents(),
        api.fetchAllAttendances(),
        api.fetchHolidays(),
        api.fetchOjts(),
      ]);

      final allCourses = res[0] as List<CourseModel>;
      final allGroups = res[1] as List<TrainingGroupModel>;
      final groups = (widget.filterTrainerId != null &&
              widget.filterTrainerId!.trim().isNotEmpty)
          ? allGroups
              .where((g) => g.trainerId == widget.filterTrainerId)
              .toList()
          : allGroups;

      String? nextGroupId = _selectedGroupId;
      if (nextGroupId != null && !groups.any((g) => g.id == nextGroupId)) {
        nextGroupId = null;
      }
      nextGroupId ??= groups.isNotEmpty ? groups.first.id : null;

      final activeGrp = groups.where((g) => g.id == nextGroupId).firstOrNull;
      String? nextCourseId = activeGrp?.courseId ?? _selectedCourseId;
      if (nextCourseId == null && allCourses.isNotEmpty) {
        nextCourseId = allCourses.first.id;
      }

      if (!mounted) return;
      setState(() {
        _courses = allCourses;
        _groups = groups;
        _syllabi = (res[2] as List<SyllabusModel>)
          ..sort((a, b) => a.unitNo.compareTo(b.unitNo));
        _workPlans = res[3] as List<WorkPlanModel>;
        _lessonPlans = res[4] as List<LessonPlanModel>;
        _logBooks = res[5] as List<LogBookModel>;
        _evaluations = res[6] as List<EvaluationModel>;
        _students = res[7] as List<StudentModel>;
        _attendances = res[8] as List<AttendanceModel>;
        _holidays = res[9] as List<HolidayModel>;
        _ojts = res[10] as List<OjtRecordModel>;
        _selectedGroupId = nextGroupId;
        _selectedCourseId = nextCourseId;
        if (_selectedSyllabusId != null &&
            !_syllabi.any((s) => s.id == _selectedSyllabusId)) {
          _selectedSyllabusId = null;
        }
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

  TrainingGroupModel? get _activeGroup =>
      _groups.where((g) => g.id == _selectedGroupId).firstOrNull;

  CourseModel? get _activeCourse {
    final cid = _activeGroup?.courseId ?? _selectedCourseId;
    return _courses.where((c) => c.id == cid).firstOrNull;
  }

  List<SyllabusModel> get _courseModules {
    final cid = _activeCourse?.id;
    if (cid == null) return _syllabi;
    return _syllabi.where((s) => s.courseId == cid).toList()
      ..sort((a, b) => a.unitNo.compareTo(b.unitNo));
  }

  SyllabusModel? _resolveModuleForWorkPlan(WorkPlanModel? wp) {
    if (wp == null || wp.syllabusId == null) return null;
    return _syllabi.where((s) => s.id == wp.syllabusId).firstOrNull;
  }

  SyllabusModel? _resolveModuleForLesson(LessonPlanModel? lp) {
    if (lp == null) return null;
    final wp = _workPlans.where((w) => w.id == lp.workPlanId).firstOrNull;
    return _resolveModuleForWorkPlan(wp);
  }

  SyllabusModel? _resolveModuleForLog(LogBookModel lb) {
    if (lb.syllabusId != null && lb.syllabusId!.isNotEmpty) {
      final direct =
          _syllabi.where((s) => s.id == lb.syllabusId).firstOrNull;
      if (direct != null) return direct;
    }
    if (lb.workPlanId != null && lb.workPlanId!.isNotEmpty) {
      final wp = _workPlans.where((w) => w.id == lb.workPlanId).firstOrNull;
      final fromWp = _resolveModuleForWorkPlan(wp);
      if (fromWp != null) return fromWp;
    }
    if (lb.lessonPlanId != null && lb.lessonPlanId!.isNotEmpty) {
      final lp =
          _lessonPlans.where((l) => l.id == lb.lessonPlanId).firstOrNull;
      return _resolveModuleForLesson(lp);
    }
    return null;
  }

  (int index, int total) _computeSessionPosition(
      WorkPlanModel? wp, SyllabusModel? syl) {
    if (syl == null) return (1, 10);
    final unitWps = _workPlans
        .where((w) =>
            w.syllabusId == syl.id &&
            (_selectedGroupId == null || w.groupId == _selectedGroupId))
        .toList()
      ..sort((a, b) => a.planDate.compareTo(b.planDate));
    final estTotal = (syl.resolvedTotalHours / 2.0).ceil().clamp(1, 120);
    final total = unitWps.length > estTotal ? unitWps.length : estTotal;
    if (wp == null) return (1, total);
    final pos = unitWps.indexWhere((x) => x.id == wp.id);
    return (pos >= 0 ? pos + 1 : 1, total);
  }

  (int present, int total) _computeAttendanceCounts(
      String? groupId, String isoDate) {
    if (groupId == null || groupId.isEmpty) return (0, 0);
    final enrolled = _students.where((s) => s.groupId == groupId).length;
    final dayRows = _attendances
        .where((a) => a.groupId == groupId && a.date == isoDate)
        .toList();
    if (dayRows.isEmpty) {
      return (enrolled, enrolled);
    }
    final present = dayRows
        .where((a) => a.status == 'present' || a.status == 'late')
        .length;
    final tot = enrolled > dayRows.length ? enrolled : dayRows.length;
    return (present, tot);
  }

  void _openAddForCurrentStage() {
    switch (_stage) {
      case 0:
        _openModuleForm();
        break;
      case 1:
        _openWorkPlanForm();
        break;
      case 2:
        _openLessonPlanForm();
        break;
      case 3:
        _openLogBookForm();
        break;
      case 4:
        _openEvaluationForm();
        break;
      case 5:
        _openBulkEvaluationSheet();
        break;
    }
  }

  // ==========================================================================
  // STAGE 0 ACTIONS: 390H PRESET LOADER + ADD/EDIT SYLLABUS MODULE
  // ==========================================================================
  Future<void> _loadStandard390hPreset() async {
    final course = _activeCourse;
    if (course == null) return;
    final preset = [
      (
        1,
        'Occupational Safety, Sanitation & Workplace Hygiene',
        6,
        24,
        'Apply personal PPE, workstation hygiene, tool sanitization & hazard prevention.',
        'PPE kit, sanitizer, first-aid box, cleaning tools, inspection checklist',
        'PPE compliance; Tool sterilization accuracy; Zero workplace hazard',
        ['PPE & Personal Hygiene', 'Tool Sterilization', 'Hazard Check']
      ),
      (
        2,
        'Tools, Equipment Identification & Calibration',
        8,
        32,
        'Identify, calibrate, operate and maintain trade tools and commercial machines safely.',
        'Standard hand tools, digital measuring meters, calibration kit',
        'Correct tool selection; Safe machine startup; Routine cleaning',
        ['Machine Inspection', 'Measurement Accuracy', 'Preventive Care']
      ),
      (
        3,
        'Raw Materials Selection, Costing & Preparation',
        12,
        38,
        'Inspect raw material quality, measure accurate ratios and prepare workstation mise-en-place.',
        'Weighing scale, raw materials, storage bins, costing sheet',
        'Accurate weighing; Waste minimization; Safe storage labeling',
        ['Quality Grading', 'Ratio Weighing', 'Batch Costing']
      ),
      (
        4,
        'Core Trade Foundation Techniques & Operations',
        16,
        54,
        'Execute foundational trade operations independently following CTEVT NCS standards.',
        'Primary workshop machines, practice materials, SOP manuals',
        'SOP adherence; Operational speed; Output finish quality',
        ['SOP Execution', 'Process Control', 'Defect Correction']
      ),
      (
        5,
        'Intermediate Production & Technical Finishing',
        18,
        62,
        'Produce market-standard trade outputs with consistent finishing and quality control.',
        'Commercial lab workstation, finishing tools, quality rubric',
        'Dimensional/taste/finish standard; Independent execution; Time target',
        ['Commercial Production', 'Precision Finishing', 'Peer QC']
      ),
      (
        6,
        'Advanced Commercial Project & Customer Service',
        16,
        54,
        'Complete complex customer orders, custom designs, and professional client handling.',
        'Full production kit, packaging supplies, order specification sheet',
        'Client spec match; Packaging presentation; Delivery timeliness',
        ['Custom Order Execution', 'Packaging & Presentation', 'Client Brief']
      ),
      (
        7,
        'Entrepreneurship, Small Business & Job Readiness',
        14,
        36,
        'Prepare business plan, pricing, digital marketing, CV & industry interview readiness.',
        'Business plan template, invoice book, portfolio folder',
        'Unit profit calculation; Customer communication; OJT readiness',
        ['Pricing & Profit', 'Portfolio Building', 'Interview Drill']
      ),
    ];

    final existingNos = _courseModules.map((e) => e.unitNo).toSet();
    int added = 0;
    for (final u in preset) {
      if (existingNos.contains(u.$1)) continue;
      await widget.settings.api.upsertSyllabus(
        SyllabusModel(
          id: 'SYL-${DateTime.now().millisecondsSinceEpoch}-${u.$1}',
          courseId: course.id,
          unitNo: u.$1,
          title: u.$2,
          theoryHours: u.$3,
          practicalHours: u.$4,
          totalHours: u.$3 + u.$4,
          learningOutcome: u.$5,
          toolsAndMaterials: u.$6,
          assessmentCriteria: u.$7,
          keyTasks: u.$8,
        ),
      );
      added++;
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(added > 0
              ? 'Loaded $added CTEVT 390h Curriculum Modules!'
              : 'All standard modules already exist for this course.'),
        ),
      );
    }
    _load();
  }

  Future<void> _openModuleForm([SyllabusModel? existing]) async {
    String? courseId =
        existing?.courseId ?? _activeCourse?.id ?? (_courses.firstOrNull?.id);
    final nextNo = _courseModules.length + 1;
    final unitCtrl =
        TextEditingController(text: '${existing?.unitNo ?? nextNo}');
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final theoryCtrl =
        TextEditingController(text: '${existing?.theoryHours ?? 10}');
    final pracCtrl =
        TextEditingController(text: '${existing?.practicalHours ?? 30}');
    final outcomeCtrl =
        TextEditingController(text: existing?.learningOutcome ?? '');
    final tasksCtrl = TextEditingController(
        text: existing != null ? existing.keyTasks.join('; ') : '');
    final toolsCtrl =
        TextEditingController(text: existing?.toolsAndMaterials ?? '');
    final critCtrl =
        TextEditingController(text: existing?.assessmentCriteria ?? '');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final crs = _courses.where((c) => c.id == courseId).firstOrNull;
          return _buildReferenceModalShell(
            ctx,
            gradient: const [
              Color(0xFF432CF3),
              Color(0xFF5A35F8),
              Color(0xFF3B5BF6),
            ],
            icon: Icons.layers_rounded,
            title: existing == null
                ? 'Add CTEVT Syllabus Module'
                : 'Edit Syllabus Module',
            subtitle: '${crs?.title ?? 'CTEVT Course'} • Curriculum Unit',
            codePill: existing != null ? 'MOD-0${existing.unitNo}' : 'NEW',
            primaryLabel:
                existing == null ? 'Save Module' : 'Update Module',
            onDelete: existing != null ? () => _deleteModule(existing) : null,
            onSave: () async {
              if (titleCtrl.text.trim().isEmpty) return;
              final th = int.tryParse(theoryCtrl.text.trim()) ?? 0;
              final pr = int.tryParse(pracCtrl.text.trim()) ?? 0;
              final tasks = tasksCtrl.text
                  .split(RegExp(r'[;\n,]+'))
                  .map((s) => s.trim())
                  .where((s) => s.isNotEmpty)
                  .toList();
              await widget.settings.api.upsertSyllabus(
                SyllabusModel(
                  id: existing?.id ??
                      'SYL-${DateTime.now().millisecondsSinceEpoch}',
                  courseId: courseId,
                  unitNo: int.tryParse(unitCtrl.text.trim()) ?? 1,
                  title: titleCtrl.text.trim(),
                  theoryHours: th,
                  practicalHours: pr,
                  totalHours: th + pr,
                  learningOutcome: outcomeCtrl.text.trim(),
                  toolsAndMaterials: toolsCtrl.text.trim(),
                  assessmentCriteria: critCtrl.text.trim(),
                  keyTasks: tasks,
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
              _load();
            },
            children: [
              _coloredFormBox(
                ctx,
                bg: const Color(0xFFF8FAFC),
                border: const Color(0xFFE2E8F0),
                title: 'Course & Module Identity',
                icon: Icons.school_rounded,
                accent: const Color(0xFF4F46E5),
                child: Column(
                  children: [
                    if (_courses.isNotEmpty) ...[
                      DropdownButtonFormField<String?>(
                        initialValue: _courses.any((c) => c.id == courseId)
                            ? courseId
                            : null,
                        decoration:
                            const InputDecoration(labelText: 'Course *'),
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
                    ],
                    Row(
                      children: [
                        SizedBox(
                          width: 86,
                          child: TextField(
                            controller: unitCtrl,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Unit #'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: titleCtrl,
                            decoration: const InputDecoration(
                                labelText: 'Module / Unit Title *'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _coloredFormBox(
                      ctx,
                      bg: const Color(0xFFF5F3FF),
                      border: const Color(0xFFDDD6FE),
                      title: 'Theory Hours',
                      icon: Icons.menu_book_rounded,
                      accent: const Color(0xFF6D28D9),
                      child: TextField(
                        controller: theoryCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Theory (20%)',
                          suffixText: 'hrs',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _coloredFormBox(
                      ctx,
                      bg: const Color(0xFFECFDF5),
                      border: const Color(0xFFA7F3D0),
                      title: 'Practical Hours',
                      icon: Icons.science_outlined,
                      accent: const Color(0xFF059669),
                      child: TextField(
                        controller: pracCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Practical (80%)',
                          suffixText: 'hrs',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              _coloredFormBox(
                ctx,
                bg: const Color(0xFFEFF6FF),
                border: const Color(0xFFBFDBFE),
                title: 'Learning Outcomes & Key Tasks',
                icon: Icons.track_changes_rounded,
                accent: const Color(0xFF2563EB),
                child: Column(
                  children: [
                    TextField(
                      controller: outcomeCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                          labelText: 'Learning Outcomes'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: tasksCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Key Tasks (semicolon separated)',
                        hintText: 'PPE Check; 3-Sink Sanitization; Oven Hygiene',
                      ),
                    ),
                  ],
                ),
              ),
              _coloredFormBox(
                ctx,
                bg: const Color(0xFFFFFBEB),
                border: const Color(0xFFFDE68A),
                title: 'Tools / Materials & Assessment Criteria',
                icon: Icons.inventory_2_outlined,
                accent: const Color(0xFFD97706),
                child: Column(
                  children: [
                    TextField(
                      controller: toolsCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Tools, Equipment & Materials'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: critCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Performance & Assessment Criteria',
                        hintText:
                            'PPE worn; Accurate measurement; Zero defect...',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteModule(SyllabusModel s) async {
    final ok = await ErpConfirmDialog.confirmDelete(
      context,
      title: 'Delete Syllabus Module?',
      itemName: 'Unit ${s.unitNo}: ${s.title}',
    );
    if (!ok) return;
    await widget.settings.api.deleteSyllabus(s.id);
    _load();
  }

  // ==========================================================================
  // STAGE 1 ACTIONS: AUTO-SCHEDULE + WORK PLAN FORM
  // ==========================================================================
  Future<void> _autoScheduleWorkPlans() async {
    final grp = _activeGroup;
    final mods = _courseModules;
    if (grp == null || mods.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Select a Batch with Syllabus Modules first.')),
      );
      return;
    }

    final holidayDates = <String>{};
    for (final h in _holidays) {
      DateTime? cur = DateTime.tryParse(h.startDate);
      final end = DateTime.tryParse(h.endDate) ?? cur;
      while (cur != null && end != null && !cur.isAfter(end)) {
        holidayDates.add(cur.toIso8601String().substring(0, 10));
        cur = cur.add(const Duration(days: 1));
      }
    }

    final targetMods = _selectedSyllabusId != null
        ? mods.where((m) => m.id == _selectedSyllabusId).toList()
        : mods;

    DateTime cursor = DateTime.tryParse(grp.startDate) ?? DateTime.now();
    if (cursor.isBefore(DateTime.now().subtract(const Duration(days: 60)))) {
      cursor = DateTime.now();
    }

    int created = 0;
    for (final m in targetMods) {
      final alreadyHrs = _workPlans
          .where((w) => w.groupId == grp.id && w.syllabusId == m.id)
          .fold<int>(0, (sum, w) => sum + w.plannedHours);
      int remaining = m.resolvedTotalHours - alreadyHrs;
      int sessionNo = 1;
      final totalSess = (m.resolvedTotalHours / 2.0).ceil().clamp(1, 99);
      while (remaining > 0 && created < 25) {
        final iso = cursor.toIso8601String().substring(0, 10);
        // Skip Saturday (weekday == 6) and Holidays
        if (cursor.weekday != DateTime.saturday &&
            !holidayDates.contains(iso)) {
          final hrs = remaining >= 2 ? 2 : remaining;
          await widget.settings.api.upsertWorkPlan(
            WorkPlanModel(
              id: 'WP-${DateTime.now().millisecondsSinceEpoch}-$created',
              groupId: grp.id,
              syllabusId: m.id,
              planDate: iso,
              dayName: DateFormat('EEEE').format(cursor),
              theoryAspect:
                  'Theory Session $sessionNo/$totalSess: ${m.title} principles & safety rules.',
              practicalAspect:
                  'Practical Lab $sessionNo/$totalSess: Hands-on ${m.title} execution.',
              plannedHours: hrs,
              status: 'Pending',
            ),
          );
          remaining -= hrs;
          sessionNo++;
          created++;
        }
        cursor = cursor.add(const Duration(days: 1));
      }
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(created > 0
              ? 'Auto-scheduled $created daily Work Plan sessions (skipping Saturdays & Holidays)!'
              : 'All module hours are already scheduled for this batch.'),
        ),
      );
    }
    _load();
  }

  Future<void> _openWorkPlanForm({
    WorkPlanModel? existing,
    SyllabusModel? prefillModule,
  }) async {
    String? groupId = existing?.groupId ??
        _selectedGroupId ??
        (_groups.isNotEmpty ? _groups.first.id : null);
    String? syllabusId =
        existing?.syllabusId ?? prefillModule?.id ?? _selectedSyllabusId;
    DateTime picked =
        DateTime.tryParse(existing?.planDate ?? '') ?? DateTime.now();
    final hoursCtrl =
        TextEditingController(text: '${existing?.plannedHours ?? 2}');
    final theoryCtrl = TextEditingController(
      text: existing?.theoryAspect ??
          (prefillModule != null
              ? 'Theoretical concepts & safety standards for ${prefillModule.title}.'
              : ''),
    );
    final pracCtrl = TextEditingController(
      text: existing?.practicalAspect ??
          (prefillModule != null
              ? 'Supervised practical drill on ${prefillModule.title}.'
              : ''),
    );
    String status = existing?.status ?? 'Pending';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final grp = _groups.where((g) => g.id == groupId).firstOrNull;
          final mods = grp?.courseId == null
              ? _syllabi
              : _syllabi.where((s) => s.courseId == grp!.courseId).toList();
          final validSyl =
              mods.any((s) => s.id == syllabusId) ? syllabusId : null;
          final sylObj = mods.where((s) => s.id == validSyl).firstOrNull;

          return _buildReferenceModalShell(
            ctx,
            gradient: const [
              Color(0xFF5D2BF6),
              Color(0xFF4F35F6),
              Color(0xFF3B3BF4),
            ],
            icon: Icons.event_note_rounded,
            title: existing == null ? 'Create Work Plan' : 'Edit Work Plan',
            subtitle: sylObj != null
                ? 'Unit ${sylObj.unitNo} • ${sylObj.title}'
                : 'Daily Training Activity Plan',
            codePill: existing?.shortCode ?? 'WP-NEW',
            primaryLabel:
                existing == null ? 'Save Work Plan' : 'Update Work Plan',
            onDelete:
                existing != null ? () => _deleteWorkPlan(existing) : null,
            onSave: () async {
              await widget.settings.api.upsertWorkPlan(
                WorkPlanModel(
                  id: existing?.id ??
                      'WP-${DateTime.now().millisecondsSinceEpoch}',
                  groupId: groupId,
                  syllabusId: validSyl,
                  planDate: picked.toIso8601String().substring(0, 10),
                  dayName: DateFormat('EEEE').format(picked),
                  theoryAspect: theoryCtrl.text.trim(),
                  practicalAspect: pracCtrl.text.trim(),
                  plannedHours: int.tryParse(hoursCtrl.text.trim()) ?? 2,
                  status: status,
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
              _load();
            },
            children: [
              _coloredFormBox(
                ctx,
                bg: const Color(0xFFF8FAFC),
                border: const Color(0xFFE2E8F0),
                title: 'Batch, Module & Planned Schedule',
                icon: Icons.calendar_month_rounded,
                accent: const Color(0xFF5B2EFF),
                child: Column(
                  children: [
                    if (_groups.isNotEmpty) ...[
                      DropdownButtonFormField<String?>(
                        initialValue: _groups.any((g) => g.id == groupId)
                            ? groupId
                            : null,
                        decoration: const InputDecoration(
                            labelText: 'Training Batch *'),
                        items: _groups
                            .map((g) => DropdownMenuItem<String?>(
                                  value: g.id,
                                  child: Text(
                                      '${g.groupCode} (Shift ${g.shift})'),
                                ))
                            .toList(),
                        onChanged: (v) => setSheet(() {
                          groupId = v;
                          syllabusId = null;
                        }),
                      ),
                      const SizedBox(height: 10),
                    ],
                    DropdownButtonFormField<String?>(
                      initialValue: validSyl,
                      decoration: const InputDecoration(
                          labelText: 'Syllabus Module (Unit) *'),
                      items: [
                        const DropdownMenuItem<String?>(
                            value: null, child: Text('Select Module')),
                        ...mods.map((s) => DropdownMenuItem<String?>(
                              value: s.id,
                              child: Text(
                                  'Unit ${s.unitNo}: ${s.title} (${s.resolvedTotalHours}h)',
                                  overflow: TextOverflow.ellipsis),
                            )),
                      ],
                      onChanged: (v) {
                        final pickedMod =
                            mods.where((m) => m.id == v).firstOrNull;
                        setSheet(() {
                          syllabusId = v;
                          if (pickedMod != null &&
                              theoryCtrl.text.trim().isEmpty) {
                            theoryCtrl.text =
                                'Theoretical knowledge & safety standards for ${pickedMod.title}.';
                          }
                          if (pickedMod != null &&
                              pracCtrl.text.trim().isEmpty) {
                            pracCtrl.text =
                                'Supervised practical lab drill on ${pickedMod.title}.';
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final d = await showDatePicker(
                                context: ctx,
                                initialDate: picked,
                                firstDate: DateTime(2024),
                                lastDate: DateTime(2030),
                              );
                              if (d != null) setSheet(() => picked = d);
                            },
                            icon: const Icon(Icons.event_rounded),
                            label: Text(
                              '${NepaliDateHelper.toBsShort(picked.toIso8601String())} BS',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: hoursCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Hours *', suffixText: 'h'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: status,
                            decoration:
                                const InputDecoration(labelText: 'Status'),
                            items: const ['Pending', 'Completed', 'Rescheduled']
                                .map((s) =>
                                    DropdownMenuItem(value: s, child: Text(s)))
                                .toList(),
                            onChanged: (v) =>
                                setSheet(() => status = v ?? 'Pending'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _coloredFormBox(
                ctx,
                bg: const Color(0xFFF5F3FF),
                border: const Color(0xFFDDD6FE),
                title: 'Theory Activities (Planned)',
                icon: Icons.menu_book_rounded,
                accent: const Color(0xFF6D28D9),
                child: TextField(
                  controller: theoryCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Enter planned theoretical topics & concepts...',
                  ),
                ),
              ),
              _coloredFormBox(
                ctx,
                bg: const Color(0xFFECFDF5),
                border: const Color(0xFFA7F3D0),
                title: 'Practical Activities (Planned)',
                icon: Icons.handyman_rounded,
                accent: const Color(0xFF059669),
                child: TextField(
                  controller: pracCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Enter hands-on workshop / lab activities...',
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteWorkPlan(WorkPlanModel wp) async {
    final ok = await ErpConfirmDialog.confirmDelete(
      context,
      title: 'Delete Work Plan?',
      itemName: '${wp.shortCode} (${wp.planDate})',
    );
    if (!ok) return;
    await widget.settings.api.deleteWorkPlan(wp.id);
    _load();
  }

  // ==========================================================================
  // STAGE 2 ACTIONS: 4-STEP LESSON PLAN FORM (100% Synced with Web!)
  // ==========================================================================
  Future<void> _openLessonPlanForm({
    LessonPlanModel? existing,
    WorkPlanModel? prefillWorkPlan,
  }) async {
    String? groupId = existing?.groupId ??
        prefillWorkPlan?.groupId ??
        _selectedGroupId ??
        (_groups.firstOrNull?.id);
    String? workPlanId = existing?.workPlanId ?? prefillWorkPlan?.id;
    final preSyl = _resolveModuleForWorkPlan(prefillWorkPlan);

    final objCtrl = TextEditingController(
      text: existing?.objectives ??
          (preSyl != null
              ? 'Trainees will demonstrate technical skills and safety standards for ${preSyl.title} independently.'
              : ''),
    );
    final steps = existing?.fourSteps ??
        [
          '15 mins: Prior knowledge check, PPE safety & session objective intro.',
          preSyl != null
              ? '30 mins: Live trainer demonstration on ${preSyl.title}.'
              : '30 mins: Step-by-step live practical demonstration by trainer.',
          prefillWorkPlan?.practicalAspect?.isNotEmpty == true
              ? '60 mins: ${prefillWorkPlan!.practicalAspect}'
              : '60 mins: Guided hands-on lab practice by trainees in groups.',
          '15 mins: Skill verification check, oral Q&A & homework wrap-up.',
        ];
    final step1Ctrl = TextEditingController(text: steps[0]);
    final step2Ctrl = TextEditingController(text: steps[1]);
    final step3Ctrl = TextEditingController(text: steps[2]);
    final step4Ctrl = TextEditingController(text: steps[3]);
    final matCtrl = TextEditingController(
      text: existing?.materialsNeeded ?? (preSyl?.toolsAndMaterials ?? ''),
    );
    final assCtrl = TextEditingController(
      text: existing?.assessmentMethod ??
          (preSyl?.assessmentCriteria ??
              'Direct practical observation & oral safety Q&A'),
    );
    final hwCtrl = TextEditingController(
      text: existing?.homework ??
          'Review SOP checklist & prepare workstation notes for next session.',
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final batchWps = _workPlans
              .where((w) => groupId == null || w.groupId == groupId)
              .toList();
          final validWpId =
              batchWps.any((w) => w.id == workPlanId) ? workPlanId : null;
          final linkedWp =
              batchWps.where((w) => w.id == validWpId).firstOrNull;
          final syl = _resolveModuleForWorkPlan(linkedWp);

          return _buildReferenceModalShell(
            ctx,
            gradient: const [
              Color(0xFF7B2CBF),
              Color(0xFF4C35E8),
              Color(0xFF1D39F0),
            ],
            icon: Icons.assignment_rounded,
            title: existing == null
                ? 'Create 4-Step Lesson Plan'
                : 'Edit 4-Step Lesson Plan',
            subtitle: syl != null
                ? 'Unit ${syl.unitNo} • ${syl.title}'
                : 'CTEVT 4-Step Instructional Plan',
            codePill: existing?.shortCode ?? 'LP-NEW',
            primaryLabel:
                existing == null ? 'Save Lesson Plan' : 'Update Lesson Plan',
            onDelete:
                existing != null ? () => _deleteLessonPlan(existing) : null,
            onSave: () async {
              if (objCtrl.text.trim().isEmpty) return;
              final compiledMethodology =
                  '${step1Ctrl.text.trim()} | ${step2Ctrl.text.trim()} | ${step3Ctrl.text.trim()} | ${step4Ctrl.text.trim()}';
              await widget.settings.api.upsertLessonPlan(
                LessonPlanModel(
                  id: existing?.id ??
                      'LP-${DateTime.now().millisecondsSinceEpoch}',
                  workPlanId: validWpId,
                  groupId: groupId,
                  objectives: objCtrl.text.trim(),
                  materialsNeeded: matCtrl.text.trim(),
                  methodology: compiledMethodology,
                  assessmentMethod: assCtrl.text.trim(),
                  homework: hwCtrl.text.trim(),
                  notes: notesCtrl.text.trim(),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
              _load();
            },
            children: [
              _coloredFormBox(
                ctx,
                bg: const Color(0xFFF8FAFC),
                border: const Color(0xFFE2E8F0),
                title: 'Batch, Work Plan Link & Learning Objective',
                icon: Icons.link_rounded,
                accent: const Color(0xFF4F46E5),
                child: Column(
                  children: [
                    if (_groups.isNotEmpty) ...[
                      DropdownButtonFormField<String?>(
                        initialValue: _groups.any((g) => g.id == groupId)
                            ? groupId
                            : null,
                        decoration: const InputDecoration(
                            labelText: 'Training Batch *'),
                        items: _groups
                            .map((g) => DropdownMenuItem<String?>(
                                  value: g.id,
                                  child: Text(
                                      '${g.groupCode} (Shift ${g.shift})'),
                                ))
                            .toList(),
                        onChanged: (v) => setSheet(() {
                          groupId = v;
                          workPlanId = null;
                        }),
                      ),
                      const SizedBox(height: 10),
                    ],
                    DropdownButtonFormField<String?>(
                      initialValue: validWpId,
                      decoration: const InputDecoration(
                          labelText: 'Linked Work Plan Session'),
                      items: [
                        const DropdownMenuItem<String?>(
                            value: null, child: Text('Unlinked / Direct Plan')),
                        ...batchWps.map((w) {
                          final ws = _resolveModuleForWorkPlan(w);
                          return DropdownMenuItem<String?>(
                            value: w.id,
                            child: Text(
                              '${NepaliDateHelper.toBsShort(w.planDate)} BS • ${ws != null ? 'U${ws.unitNo}: ${ws.title}' : w.shortCode}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }),
                      ],
                      onChanged: (v) {
                        final w =
                            batchWps.where((x) => x.id == v).firstOrNull;
                        final ws = _resolveModuleForWorkPlan(w);
                        setSheet(() {
                          workPlanId = v;
                          if (ws != null && objCtrl.text.trim().isEmpty) {
                            objCtrl.text =
                                'Trainees will master technical skills and safety standards for ${ws.title}.';
                          }
                          if (ws != null &&
                              matCtrl.text.trim().isEmpty &&
                              ws.toolsAndMaterials != null) {
                            matCtrl.text = ws.toolsAndMaterials!;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: objCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Learning Objectives *',
                      ),
                    ),
                  ],
                ),
              ),
              _coloredFormBox(
                ctx,
                bg: const Color(0xFFF5F3FF),
                border: const Color(0xFFDDD6FE),
                title: '4-Step Teaching Activities (15m • 30m • 60m • 15m)',
                icon: Icons.play_circle_outline_rounded,
                accent: const Color(0xFF7C3AED),
                child: Column(
                  children: [
                    TextField(
                      controller: step1Ctrl,
                      decoration: const InputDecoration(
                          labelText: '1. Intro & Motivation (15m)'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: step2Ctrl,
                      decoration: const InputDecoration(
                          labelText: '2. Trainer Demonstration (30m)'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: step3Ctrl,
                      decoration: const InputDecoration(
                          labelText: '3. Guided Lab Practice (60m)'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: step4Ctrl,
                      decoration: const InputDecoration(
                          labelText: '4. Check & Consolidation (15m)'),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _coloredFormBox(
                      ctx,
                      bg: const Color(0xFFFFFBEB),
                      border: const Color(0xFFFDE68A),
                      title: 'Materials & Aids',
                      icon: Icons.inventory_2_outlined,
                      accent: const Color(0xFFD97706),
                      child: TextField(
                        controller: matCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                            hintText: 'Tools, chemicals, charts...'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _coloredFormBox(
                      ctx,
                      bg: const Color(0xFFECFDF5),
                      border: const Color(0xFFA7F3D0),
                      title: 'Assessment Plan',
                      icon: Icons.fact_check_outlined,
                      accent: const Color(0xFF059669),
                      child: TextField(
                        controller: assCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                            hintText: 'Observation, checklist, Q&A...'),
                      ),
                    ),
                  ),
                ],
              ),
              _coloredFormBox(
                ctx,
                bg: const Color(0xFFFDF2F8),
                border: const Color(0xFFFBCFE8),
                title: 'Homework / Practice & Safety Notes',
                icon: Icons.menu_book_outlined,
                accent: const Color(0xFFDB2777),
                child: Column(
                  children: [
                    TextField(
                      controller: hwCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Homework / Practice Task'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: notesCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Safety Notes'),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteLessonPlan(LessonPlanModel lp) async {
    final ok = await ErpConfirmDialog.confirmDelete(
      context,
      title: 'Delete Lesson Plan?',
      itemName: lp.objectives,
    );
    if (!ok) return;
    await widget.settings.api.deleteLessonPlan(lp.id);
    _load();
  }

  // ==========================================================================
  // STAGE 3 ACTIONS: EXACT IMAGE 4 — DAILY CLASS & LAB LOG BOOK FORM MODAL!
  // ==========================================================================
  Future<void> _openLogBookForm({
    LogBookModel? existing,
    WorkPlanModel? prefillWorkPlan,
    LessonPlanModel? prefillLesson,
  }) async {
    String? groupId = existing?.groupId ??
        prefillLesson?.groupId ??
        prefillWorkPlan?.groupId ??
        _selectedGroupId ??
        (_groups.firstOrNull?.id);
    String? lessonPlanId = existing?.lessonPlanId ?? prefillLesson?.id;
    String? workPlanId =
        existing?.workPlanId ?? prefillWorkPlan?.id ?? prefillLesson?.workPlanId;

    final linkedWp =
        _workPlans.where((w) => w.id == workPlanId).firstOrNull ??
            prefillWorkPlan;
    final linkedSyl = (existing?.syllabusId != null
            ? _syllabi.where((s) => s.id == existing!.syllabusId).firstOrNull
            : null) ??
        _resolveModuleForWorkPlan(linkedWp) ??
        _resolveModuleForLesson(prefillLesson) ??
        (_selectedSyllabusId != null
            ? _syllabi.where((s) => s.id == _selectedSyllabusId).firstOrNull
            : _courseModules.firstOrNull);
    String? syllabusId = linkedSyl?.id;

    DateTime picked = DateTime.tryParse(
            existing?.deliveryDate ?? linkedWp?.planDate ?? '') ??
        DateTime.now();
    final isoInit = picked.toIso8601String().substring(0, 10);
    final autoAtt = _computeAttendanceCounts(groupId, isoInit);

    final grpInit = _groups.where((g) => g.id == groupId).firstOrNull;
    String shift = existing?.shift ?? grpInit?.shift ?? 'A';
    final posTuple = _computeSessionPosition(linkedWp, linkedSyl);
    String sessionLabel = existing != null && existing.sessionLabel.isNotEmpty
        ? existing.sessionLabel
        : '${posTuple.$1} / ${posTuple.$2}';

    double theoryHrs = existing?.theoryHours ?? 0.5;
    double pracHrs = existing?.practicalHours ?? 2.0;
    bool theoryCompleted = existing?.theoryCompleted ?? true;
    bool pracCompleted = existing?.practicalCompleted ?? true;
    bool markDelivered = existing?.isDelivered ?? true;

    final theoryCtrl = TextEditingController(
      text: existing?.topicsCovered ??
          linkedWp?.theoryAspect ??
          prefillLesson?.objectives ??
          (linkedSyl != null
              ? 'Covered core theory & safety standards for ${linkedSyl.title}.'
              : ''),
    );
    final pracCtrl = TextEditingController(
      text: existing?.skillsLearned ??
          linkedWp?.practicalAspect ??
          prefillLesson?.practiceStep ??
          (linkedSyl != null
              ? 'Completed hands-on lab execution for ${linkedSyl.title}.'
              : ''),
    );
    final presentCtrl = TextEditingController(
      text:
          '${(existing != null && existing.totalStudents > 0) ? existing.presentCount : autoAtt.$1}',
    );
    final totalCtrl = TextEditingController(
      text:
          '${(existing != null && existing.totalStudents > 0) ? existing.totalStudents : (autoAtt.$2 > 0 ? autoAtt.$2 : 20)}',
    );
    final matCtrl = TextEditingController(
      text: existing?.materialsUsed ??
          prefillLesson?.materialsNeeded ??
          linkedSyl?.toolsAndMaterials ??
          '',
    );
    final remarksCtrl = TextEditingController(
      text: existing?.cleanRemarks.isNotEmpty == true
          ? existing!.cleanRemarks
          : 'All present trainees actively participated and completed lab tasks.',
    );

    final List<String> uploadedPhotos = List<String>.from(
      existing?.evidenceUrls ?? const [],
    );
    bool uploadingPhoto = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final c = ErpColors.of(ctx);
          final totalDur = theoryHrs + pracHrs;
          final presNum = int.tryParse(presentCtrl.text.trim()) ?? 0;
          final totNum = int.tryParse(totalCtrl.text.trim()) ?? 1;
          final partPct =
              totNum > 0 ? ((presNum / totNum) * 100).round().clamp(0, 100) : 0;
          final curSyl =
              _syllabi.where((s) => s.id == syllabusId).firstOrNull;

          Future<void> pickAndUpload(ImageSource source) async {
            try {
              final XFile? file = await _picker.pickImage(
                source: source,
                imageQuality: 78,
                maxWidth: 1600,
              );
              if (file == null) return;
              setSheet(() => uploadingPhoto = true);
              final bytes = await file.readAsBytes();
              final url = await widget.settings.api.uploadEvidenceImage(
                bytes: bytes,
                fileName: file.name,
              );
              setSheet(() {
                uploadedPhotos.add(url);
                uploadingPhoto = false;
              });
            } catch (e) {
              setSheet(() => uploadingPhoto = false);
              if (ctx.mounted) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text('Photo upload error: $e')),
                );
              }
            }
          }

          Future<void> saveEntry({required bool delivered}) async {
            if (theoryCtrl.text.trim().isEmpty &&
                pracCtrl.text.trim().isEmpty) {
              return;
            }
            final isoDate = picked.toIso8601String().substring(0, 10);
            await widget.settings.api.upsertLogBook(
              LogBookModel(
                id: existing?.id ??
                    'LB-${DateTime.now().millisecondsSinceEpoch}',
                lessonPlanId: lessonPlanId,
                workPlanId: workPlanId,
                syllabusId: syllabusId,
                groupId: groupId,
                deliveryDate: isoDate,
                topicsCovered: theoryCtrl.text.trim().isEmpty
                    ? (curSyl?.title ?? 'Classroom Theory Session')
                    : theoryCtrl.text.trim(),
                skillsLearned: pracCtrl.text.trim(),
                materialsUsed: matCtrl.text.trim(),
                durationHours: totalDur,
                theoryHours: theoryHrs,
                practicalHours: pracHrs,
                theoryCompleted: theoryCompleted,
                practicalCompleted: pracCompleted,
                presentCount: presNum,
                totalStudents: totNum,
                shift: shift,
                sessionLabel: sessionLabel,
                evidenceUrls: uploadedPhotos,
                isDelivered: delivered,
                trainerNotes: remarksCtrl.text.trim(),
              ),
            );
            // Auto-complete linked Work Plan when delivered!
            if (delivered && workPlanId != null) {
              final wp =
                  _workPlans.where((w) => w.id == workPlanId).firstOrNull;
              if (wp != null && wp.status != 'Completed') {
                await widget.settings.api.upsertWorkPlan(
                  WorkPlanModel(
                    id: wp.id,
                    groupId: wp.groupId,
                    syllabusId: wp.syllabusId,
                    planDate: wp.planDate,
                    dayName: wp.dayName,
                    theoryAspect: wp.theoryAspect,
                    practicalAspect: wp.practicalAspect,
                    plannedHours: wp.plannedHours,
                    status: 'Completed',
                  ),
                );
              }
            }
            if (ctx.mounted) Navigator.pop(ctx);
            _load();
          }

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.93,
            minChildSize: 0.65,
            maxChildSize: 0.97,
            builder: (_, scrollCtrl) => Padding(
              padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: Container(
                decoration: BoxDecoration(
                  color: c.cardBg,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(26)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // EXACT IMAGE 4 PURPLE-INDIGO HEADER
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 13, 10, 13),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFF5B21B6),
                            Color(0xFF4F46E5),
                            Color(0xFF6D28D9),
                          ],
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Icon(Icons.menu_book_rounded,
                                color: Colors.white, size: 22),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Daily Class & Lab Log Book',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  curSyl != null
                                      ? 'Unit ${curSyl.unitNo} • ${curSyl.title}'
                                      : 'CTEVT Daily Class & Practical Record',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.8,
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4.5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              existing?.shortCode ?? 'LB-NEW',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded,
                                color: Colors.white),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: ListView(
                        controller: scrollCtrl,
                        padding: const EdgeInsets.fromLTRB(14, 13, 14, 16),
                        children: [
                          // Batch & Module Selector Row
                          if (_groups.isNotEmpty || _courseModules.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                children: [
                                  if (_groups.isNotEmpty)
                                    Expanded(
                                      child: DropdownButtonFormField<String?>(
                                        initialValue: _groups
                                                .any((g) => g.id == groupId)
                                            ? groupId
                                            : null,
                                        decoration: const InputDecoration(
                                            labelText: 'Batch *'),
                                        items: _groups
                                            .map((g) =>
                                                DropdownMenuItem<String?>(
                                                  value: g.id,
                                                  child: Text(g.groupCode,
                                                      overflow: TextOverflow
                                                          .ellipsis),
                                                ))
                                            .toList(),
                                        onChanged: (v) {
                                          final g = _groups
                                              .where((x) => x.id == v)
                                              .firstOrNull;
                                          final att = _computeAttendanceCounts(
                                            v,
                                            picked
                                                .toIso8601String()
                                                .substring(0, 10),
                                          );
                                          setSheet(() {
                                            groupId = v;
                                            if (g != null) shift = g.shift;
                                            presentCtrl.text = '${att.$1}';
                                            totalCtrl.text =
                                                '${att.$2 > 0 ? att.$2 : 20}';
                                          });
                                        },
                                      ),
                                    ),
                                  if (_groups.isNotEmpty &&
                                      _syllabi.isNotEmpty)
                                    const SizedBox(width: 8),
                                  if (_syllabi.isNotEmpty)
                                    Expanded(
                                      child: DropdownButtonFormField<String?>(
                                        initialValue: _syllabi.any(
                                                (s) => s.id == syllabusId)
                                            ? syllabusId
                                            : null,
                                        decoration: const InputDecoration(
                                            labelText: 'Unit / Module *'),
                                        items: _syllabi
                                            .map((s) =>
                                                DropdownMenuItem<String?>(
                                                  value: s.id,
                                                  child: Text(
                                                    'U${s.unitNo}: ${s.title}',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ))
                                            .toList(),
                                        onChanged: (v) =>
                                            setSheet(() => syllabusId = v),
                                      ),
                                    ),
                                ],
                              ),
                            ),

                          // ROW 1 (IMAGE 4): Actual Date * | Duration * | Shift * | Session *
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: c.subtleSurface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: c.borderSubtle),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: InkWell(
                                        onTap: () async {
                                          final d = await showDatePicker(
                                            context: ctx,
                                            initialDate: picked,
                                            firstDate: DateTime(2024),
                                            lastDate: DateTime(2030),
                                          );
                                          if (d != null) {
                                            final att =
                                                _computeAttendanceCounts(
                                              groupId,
                                              d
                                                  .toIso8601String()
                                                  .substring(0, 10),
                                            );
                                            setSheet(() {
                                              picked = d;
                                              if (att.$2 > 0) {
                                                presentCtrl.text = '${att.$1}';
                                                totalCtrl.text = '${att.$2}';
                                              }
                                            });
                                          }
                                        },
                                        borderRadius: BorderRadius.circular(11),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 9),
                                          decoration: BoxDecoration(
                                            color: c.cardBg,
                                            borderRadius:
                                                BorderRadius.circular(11),
                                            border:
                                                Border.all(color: c.borderStrong),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                  Icons.calendar_month_rounded,
                                                  size: 17,
                                                  color: Color(0xFF6D28D9)),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  '${NepaliDateHelper.toBsShort(picked.toIso8601String())} BS',
                                                  style: TextStyle(
                                                    fontSize: 12.2,
                                                    fontWeight: FontWeight.w900,
                                                    color: c.textPrimary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      flex: 2,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 9, vertical: 9),
                                        decoration: BoxDecoration(
                                          color: c.cardBg,
                                          borderRadius:
                                              BorderRadius.circular(11),
                                          border:
                                              Border.all(color: c.borderStrong),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const Icon(
                                                Icons.access_time_rounded,
                                                size: 16,
                                                color: Color(0xFF6D28D9)),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${totalDur.toStringAsFixed(1)} hrs',
                                              style: TextStyle(
                                                fontSize: 12.2,
                                                fontWeight: FontWeight.w900,
                                                color: c.textPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      flex: 2,
                                      child: DropdownButtonFormField<String>(
                                        initialValue:
                                            const ['A', 'B', 'C', 'Morning', 'Day']
                                                    .contains(shift)
                                                ? shift
                                                : 'A',
                                        decoration: const InputDecoration(
                                          labelText: 'Shift',
                                          contentPadding: EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 6),
                                        ),
                                        items: const [
                                          'A',
                                          'B',
                                          'C',
                                          'Morning',
                                          'Day'
                                        ]
                                            .map((s) => DropdownMenuItem(
                                                value: s, child: Text(s)))
                                            .toList(),
                                        onChanged: (v) =>
                                            setSheet(() => shift = v ?? 'A'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 11),

                          // ROW 2 (IMAGE 4): THEORY CARD & PRACTICAL CARD
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: c.isDark
                                  ? const Color(0xFF4C1D95)
                                      .withValues(alpha: 0.18)
                                  : const Color(0xFFF5F3FF),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: c.isDark
                                    ? const Color(0xFF7C3AED)
                                        .withValues(alpha: 0.4)
                                    : const Color(0xFFDDD6FE),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.menu_book_rounded,
                                        color: Color(0xFF6D28D9), size: 20),
                                    const SizedBox(width: 7),
                                    Text(
                                      'Theory',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        color: c.textPrimary,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      'Time:',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    DropdownButton<double>(
                                      value: const [0.0, 0.5, 1.0, 1.5, 2.0]
                                              .contains(theoryHrs)
                                          ? theoryHrs
                                          : 0.5,
                                      underline: const SizedBox.shrink(),
                                      items: const [0.0, 0.5, 1.0, 1.5, 2.0]
                                          .map((h) => DropdownMenuItem(
                                                value: h,
                                                child: Text('${h}h',
                                                    style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w900)),
                                              ))
                                          .toList(),
                                      onChanged: (v) => setSheet(
                                          () => theoryHrs = v ?? 0.5),
                                    ),
                                    const SizedBox(width: 6),
                                    FilterChip(
                                      selected: theoryCompleted,
                                      selectedColor: const Color(0xFFDDD6FE),
                                      checkmarkColor: const Color(0xFF5B21B6),
                                      label: const Text(
                                        'Completed',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF5B21B6),
                                        ),
                                      ),
                                      onSelected: (v) => setSheet(
                                          () => theoryCompleted = v),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: theoryCtrl,
                                  maxLines: 2,
                                  decoration: const InputDecoration(
                                    hintText:
                                        'Enter theory covered (short notes)...',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),

                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: c.isDark
                                  ? const Color(0xFF064E3B)
                                      .withValues(alpha: 0.22)
                                  : const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: c.isDark
                                    ? const Color(0xFF059669)
                                        .withValues(alpha: 0.4)
                                    : const Color(0xFFA7F3D0),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.science_outlined,
                                        color: Color(0xFF059669), size: 20),
                                    const SizedBox(width: 7),
                                    Text(
                                      'Practical',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        color: c.textPrimary,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      'Time:',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    DropdownButton<double>(
                                      value: const [
                                        0.5,
                                        1.0,
                                        1.5,
                                        2.0,
                                        2.5,
                                        3.0,
                                        4.0
                                      ].contains(pracHrs)
                                          ? pracHrs
                                          : 2.0,
                                      underline: const SizedBox.shrink(),
                                      items: const [
                                        0.5,
                                        1.0,
                                        1.5,
                                        2.0,
                                        2.5,
                                        3.0,
                                        4.0
                                      ]
                                          .map((h) => DropdownMenuItem(
                                                value: h,
                                                child: Text('${h}h',
                                                    style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w900)),
                                              ))
                                          .toList(),
                                      onChanged: (v) =>
                                          setSheet(() => pracHrs = v ?? 2.0),
                                    ),
                                    const SizedBox(width: 6),
                                    FilterChip(
                                      selected: pracCompleted,
                                      selectedColor: const Color(0xFFA7F3D0),
                                      checkmarkColor: const Color(0xFF065F46),
                                      label: const Text(
                                        'Completed',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF065F46),
                                        ),
                                      ),
                                      onSelected: (v) =>
                                          setSheet(() => pracCompleted = v),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: pracCtrl,
                                  maxLines: 2,
                                  decoration: const InputDecoration(
                                    hintText: 'Enter practical work done...',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),

                          // ROW 3 (IMAGE 4): PARTICIPATION (with Live 90% Donut Ring) + MATERIALS + EVIDENCE PHOTOS
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: c.isDark
                                  ? const Color(0xFF1E3A8A)
                                      .withValues(alpha: 0.2)
                                  : const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: c.isDark
                                    ? const Color(0xFF3B82F6)
                                        .withValues(alpha: 0.35)
                                    : const Color(0xFFBFDBFE),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.groups_rounded,
                                        color: Color(0xFF2563EB), size: 20),
                                    const SizedBox(width: 7),
                                    Text(
                                      'Participation (Auto-Synced with Attendance)',
                                      style: TextStyle(
                                        fontSize: 12.8,
                                        fontWeight: FontWeight.w900,
                                        color: c.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: presentCtrl,
                                        keyboardType: TextInputType.number,
                                        onChanged: (_) => setSheet(() {}),
                                        decoration: const InputDecoration(
                                          labelText: 'Present *',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: TextField(
                                        controller: totalCtrl,
                                        keyboardType: TextInputType.number,
                                        onChanged: (_) => setSheet(() {}),
                                        decoration: const InputDecoration(
                                          labelText: 'Total *',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    CtevtPercentDonut(
                                      percent: partPct,
                                      size: 56,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),

                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: c.isDark
                                        ? const Color(0xFF78350F)
                                            .withValues(alpha: 0.2)
                                        : const Color(0xFFFFFBEB),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: c.isDark
                                          ? const Color(0xFFF59E0B)
                                              .withValues(alpha: 0.35)
                                          : const Color(0xFFFDE68A),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.inventory_2_outlined,
                                              color: Color(0xFFD97706),
                                              size: 18),
                                          const SizedBox(width: 6),
                                          Text(
                                            'Materials Used',
                                            style: TextStyle(
                                              fontSize: 12.8,
                                              fontWeight: FontWeight.w900,
                                              color: c.textPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      TextField(
                                        controller: matCtrl,
                                        maxLines: 3,
                                        decoration: const InputDecoration(
                                          hintText:
                                              'List main materials, tools...',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: c.isDark
                                        ? const Color(0xFF701A75)
                                            .withValues(alpha: 0.2)
                                        : const Color(0xFFFDF4FF),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: c.isDark
                                          ? const Color(0xFFD946EF)
                                              .withValues(alpha: 0.35)
                                          : const Color(0xFFF5D0FE),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(
                                              Icons.photo_camera_outlined,
                                              color: Color(0xFF9333EA),
                                              size: 18),
                                          const SizedBox(width: 5),
                                          Expanded(
                                            child: Text(
                                              'Evidence Photos',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12.8,
                                                fontWeight: FontWeight.w900,
                                                color: c.textPrimary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: InkWell(
                                              onTap: uploadingPhoto
                                                  ? null
                                                  : () => pickAndUpload(
                                                      ImageSource.gallery),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 14,
                                                        horizontal: 6),
                                                decoration: BoxDecoration(
                                                  color: c.cardBg,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: const Color(
                                                        0xFFD8B4FE),
                                                  ),
                                                ),
                                                child: Column(
                                                  children: [
                                                    uploadingPhoto
                                                        ? const SizedBox(
                                                            width: 18,
                                                            height: 18,
                                                            child:
                                                                CircularProgressIndicator(
                                                                    strokeWidth:
                                                                        2),
                                                          )
                                                        : const Icon(
                                                            Icons
                                                                .add_photo_alternate_outlined,
                                                            color: Color(
                                                                0xFF7E22CE),
                                                          ),
                                                    const SizedBox(height: 3),
                                                    const Text(
                                                      'Upload',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                        color:
                                                            Color(0xFF6B21A8),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          InkWell(
                                            onTap: uploadingPhoto
                                                ? null
                                                : () => pickAndUpload(
                                                    ImageSource.camera),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            child: Container(
                                              width: 44,
                                              height: 66,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF3E8FF),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: const Icon(
                                                Icons.camera_alt_rounded,
                                                color: Color(0xFF7E22CE),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),

                          if (uploadedPhotos.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 70,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: uploadedPhotos.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (_, idx) => Stack(
                                  children: [
                                    GestureDetector(
                                      onTap: () => showCtevtPhotoZoomDialog(
                                          ctx, uploadedPhotos[idx]),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(11),
                                        child: Image.network(
                                          uploadedPhotos[idx],
                                          width: 86,
                                          height: 70,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 2,
                                      right: 2,
                                      child: GestureDetector(
                                        onTap: () => setSheet(() =>
                                            uploadedPhotos.removeAt(idx)),
                                        child: Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: const BoxDecoration(
                                            color: Colors.black54,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.close,
                                              size: 13, color: Colors.white),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),

                          // ROW 4 (IMAGE 4): TRAINER REMARKS
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: c.subtleSurface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: c.borderSubtle),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.chat_outlined,
                                        color: Color(0xFF6D28D9), size: 18),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Trainer Remarks',
                                      style: TextStyle(
                                        fontSize: 12.8,
                                        fontWeight: FontWeight.w900,
                                        color: c.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 7),
                                TextField(
                                  controller: remarksCtrl,
                                  decoration: const InputDecoration(
                                    hintText:
                                        'Enter remarks (absent, performance, next action)...',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ROW 5 (IMAGE 4): FOOTER BAR ([☑ Mark as Delivered] | Cancel | Save Draft | Save Log Book)
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 9, 12, 12),
                      decoration: BoxDecoration(
                        color: c.dockSurface,
                        border: Border(top: BorderSide(color: c.borderSubtle)),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 8,
                          children: [
                            InkWell(
                              onTap: () => setSheet(
                                  () => markDelivered = !markDelivered),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 7),
                                decoration: BoxDecoration(
                                  color: markDelivered
                                      ? const Color(0xFFD1FAE5)
                                      : c.subtleSurface,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      markDelivered
                                          ? Icons.check_box_rounded
                                          : Icons.check_box_outline_blank,
                                      size: 17,
                                      color: const Color(0xFF059669),
                                    ),
                                    const SizedBox(width: 5),
                                    const Text(
                                      'Delivered',
                                      style: TextStyle(
                                        fontSize: 11.8,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF065F46),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text('Cancel'),
                                ),
                                const SizedBox(width: 4),
                                FilledButton.tonal(
                                  onPressed: () => saveEntry(delivered: false),
                                  child: const Text('Save Draft',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800)),
                                ),
                                const SizedBox(width: 6),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF0B8A45),
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () =>
                                      saveEntry(delivered: markDelivered),
                                  icon:
                                      const Icon(Icons.check_rounded, size: 17),
                                  label: const Text('Save Log Book',
                                      style: TextStyle(
                                          fontSize: 12.2,
                                          fontWeight: FontWeight.w900)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _deleteLogBook(LogBookModel lb) async {
    final ok = await ErpConfirmDialog.confirmDelete(
      context,
      title: 'Delete Daily Log Book?',
      itemName: '${lb.shortCode} (${lb.deliveryDate})',
    );
    if (!ok) return;
    await widget.settings.api.deleteLogBook(lb.id);
    _load();
  }

  // ==========================================================================
  // STAGE 4 ACTIONS: COMPETENCY EVALUATION SCORECARD MODAL (Theory/20 + Prac/80)
  // ==========================================================================
  Future<void> _openEvaluationForm({
    EvaluationModel? existing,
    SyllabusModel? prefillModule,
    StudentModel? prefillStudent,
  }) async {
    String? groupId = existing?.groupId ??
        prefillStudent?.groupId ??
        _selectedGroupId ??
        (_groups.firstOrNull?.id);
    String? studentId = existing?.studentId ?? prefillStudent?.id;
    String? syllabusId = existing?.syllabusId ??
        prefillModule?.id ??
        _selectedSyllabusId ??
        (_courseModules.firstOrNull?.id);

    final theoryCtrl = TextEditingController(
        text: (existing?.theoryMarks ?? 17).toStringAsFixed(0));
    final pracCtrl = TextEditingController(
        text: (existing?.practicalMarks ?? 71).toStringAsFixed(0));
    final remarksCtrl = TextEditingController(
      text: existing?.cleanRemarks.isNotEmpty == true
          ? existing!.cleanRemarks
          : 'Demonstrated strong operational precision, tool safety and hygiene compliance.',
    );
    final improveCtrl =
        TextEditingController(text: existing?.areasToImprove ?? '');

    final initSyl = _syllabi.where((s) => s.id == syllabusId).firstOrNull;
    final Set<String> checkedCriteria = {
      ...(existing != null && existing.criteriaChecked.isNotEmpty
          ? existing.criteriaChecked
          : (initSyl?.resolvedCriteriaList ?? const <String>[])),
    };

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final batchStudents = groupId == null
              ? _students
              : _students.where((s) => s.groupId == groupId).toList();
          final grp = _groups.where((g) => g.id == groupId).firstOrNull;
          final mods = grp?.courseId == null
              ? _syllabi
              : _syllabi.where((s) => s.courseId == grp!.courseId).toList();
          final validStu =
              batchStudents.any((s) => s.id == studentId) ? studentId : null;
          final validSyl =
              mods.any((s) => s.id == syllabusId) ? syllabusId : null;
          final curSyl = mods.where((s) => s.id == validSyl).firstOrNull;
          final criteriaOptions = curSyl?.resolvedCriteriaList ??
              const [
                'PPE & Safety Compliance',
                'Tool Handling Accuracy',
                'Practical Execution Quality',
                'Time & Hygiene Standard',
              ];

          final tm =
              (double.tryParse(theoryCtrl.text.trim()) ?? 0).clamp(0.0, 20.0);
          final pm =
              (double.tryParse(pracCtrl.text.trim()) ?? 0).clamp(0.0, 80.0);
          final tot = (tm + pm).round();
          final isComp = tot >= 50;
          final grade = tot >= 80
              ? 'Distinction'
              : (tot >= 65 ? 'First Div' : (tot >= 50 ? 'Competent' : 'NYC'));

          return _buildReferenceModalShell(
            ctx,
            gradient: const [
              Color(0xFF0F766E),
              Color(0xFF0E7490),
              Color(0xFF1D4ED8),
            ],
            icon: Icons.fact_check_rounded,
            title: existing == null
                ? 'Competency Evaluation Scorecard'
                : 'Update Evaluation Scorecard',
            subtitle: curSyl != null
                ? 'Unit ${curSyl.unitNo} • ${curSyl.title}'
                : 'CTEVT Theory (20) + Practical (80) Assessment',
            codePill: existing?.shortCode ?? 'EV-NEW',
            primaryLabel: 'Save Evaluation',
            onDelete:
                existing != null ? () => _deleteEvaluation(existing) : null,
            onSave: () async {
              final targetStu = validStu ?? batchStudents.firstOrNull?.id;
              final targetSyl = validSyl ?? mods.firstOrNull?.id;
              if (targetStu == null || targetSyl == null) return;
              await widget.settings.api.upsertEvaluation(
                EvaluationModel(
                  id: existing?.id ??
                      'EV-${DateTime.now().millisecondsSinceEpoch}',
                  groupId: groupId,
                  studentId: targetStu,
                  syllabusId: targetSyl,
                  mastered: isComp,
                  theoryMarks: tm,
                  practicalMarks: pm,
                  criteriaChecked: checkedCriteria.toList(),
                  evaluatorRemarks: remarksCtrl.text.trim(),
                  areasToImprove: improveCtrl.text.trim(),
                  trainerPlan: remarksCtrl.text.trim(),
                  evaluatorName:
                      widget.settings.session?.name ?? 'Certified Evaluator',
                  evaluatedAt:
                      DateTime.now().toIso8601String().substring(0, 10),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
              _load();
            },
            children: [
              _coloredFormBox(
                ctx,
                bg: const Color(0xFFF8FAFC),
                border: const Color(0xFFE2E8F0),
                title: 'Batch, Trainee & Module',
                icon: Icons.person_pin_rounded,
                accent: const Color(0xFF0E7490),
                child: Column(
                  children: [
                    if (_groups.isNotEmpty) ...[
                      DropdownButtonFormField<String?>(
                        initialValue: _groups.any((g) => g.id == groupId)
                            ? groupId
                            : null,
                        decoration: const InputDecoration(
                            labelText: 'Training Batch *'),
                        items: _groups
                            .map((g) => DropdownMenuItem<String?>(
                                  value: g.id,
                                  child: Text(
                                      '${g.groupCode} (Shift ${g.shift})'),
                                ))
                            .toList(),
                        onChanged: (v) => setSheet(() {
                          groupId = v;
                          studentId = null;
                          syllabusId = null;
                        }),
                      ),
                      const SizedBox(height: 10),
                    ],
                    DropdownButtonFormField<String?>(
                      initialValue: validStu,
                      decoration:
                          const InputDecoration(labelText: 'Trainee *'),
                      items: batchStudents
                          .map((s) => DropdownMenuItem<String?>(
                                value: s.id,
                                child: Text('${s.name} (${s.tgid})'),
                              ))
                          .toList(),
                      onChanged: (v) => setSheet(() => studentId = v),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String?>(
                      initialValue: validSyl,
                      decoration: const InputDecoration(
                          labelText: 'Syllabus Module (Unit) *'),
                      items: mods
                          .map((s) => DropdownMenuItem<String?>(
                                value: s.id,
                                child: Text('Unit ${s.unitNo}: ${s.title}',
                                    overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) {
                        final nextMod =
                            mods.where((m) => m.id == v).firstOrNull;
                        setSheet(() {
                          syllabusId = v;
                          if (nextMod != null) {
                            checkedCriteria
                              ..clear()
                              ..addAll(nextMod.resolvedCriteriaList);
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),

              // 3-Box CTEVT Scorecard Row: Theory (/20) + Practical (/80) + Auto Grade Donut
              Row(
                children: [
                  Expanded(
                    child: _coloredFormBox(
                      ctx,
                      bg: const Color(0xFFF5F3FF),
                      border: const Color(0xFFDDD6FE),
                      title: 'Theory (/20)',
                      icon: Icons.menu_book_rounded,
                      accent: const Color(0xFF6D28D9),
                      child: TextField(
                        controller: theoryCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setSheet(() {}),
                        decoration: const InputDecoration(
                          suffixText: '/ 20',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _coloredFormBox(
                      ctx,
                      bg: const Color(0xFFECFDF5),
                      border: const Color(0xFFA7F3D0),
                      title: 'Practical (/80)',
                      icon: Icons.science_outlined,
                      accent: const Color(0xFF059669),
                      child: TextField(
                        controller: pracCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setSheet(() {}),
                        decoration: const InputDecoration(
                          suffixText: '/ 80',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Column(
                      children: [
                        CtevtPercentDonut(
                          percent: tot,
                          size: 52,
                          activeColor: isComp
                              ? const Color(0xFF059669)
                              : const Color(0xFFD97706),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          grade,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: isComp
                                ? const Color(0xFF065F46)
                                : const Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              _coloredFormBox(
                ctx,
                bg: const Color(0xFFEFF6FF),
                border: const Color(0xFFBFDBFE),
                title: 'Performance Criteria Checklist',
                icon: Icons.checklist_rounded,
                accent: const Color(0xFF2563EB),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final item in criteriaOptions)
                      FilterChip(
                        selected: checkedCriteria.contains(item),
                        label:
                            Text(item, style: const TextStyle(fontSize: 11.5)),
                        onSelected: (sel) => setSheet(() {
                          if (sel) {
                            checkedCriteria.add(item);
                          } else {
                            checkedCriteria.remove(item);
                          }
                        }),
                      ),
                  ],
                ),
              ),

              _coloredFormBox(
                ctx,
                bg: const Color(0xFFF8FAFC),
                border: const Color(0xFFE2E8F0),
                title: 'Evaluator Remarks & Improvement Notes',
                icon: Icons.rate_review_outlined,
                accent: const Color(0xFF4F46E5),
                child: Column(
                  children: [
                    TextField(
                      controller: remarksCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                          labelText: 'Evaluator Remarks'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: improveCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Areas to Improve (Optional)'),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openBulkEvaluationSheet() async {
    final grp = _activeGroup;
    final mods = _courseModules;
    if (grp == null || mods.isEmpty) return;
    String syllabusId = _selectedSyllabusId ?? mods.first.id;
    final batchStudents =
        _students.where((s) => s.groupId == grp.id).toList();
    if (batchStudents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No trainees enrolled in this batch.')),
      );
      return;
    }

    final Map<String, TextEditingController> tMap = {};
    final Map<String, TextEditingController> pMap = {};
    for (final st in batchStudents) {
      final ex = _evaluations
          .where((e) => e.studentId == st.id && e.syllabusId == syllabusId)
          .firstOrNull;
      tMap[st.id] =
          TextEditingController(text: '${(ex?.theoryMarks ?? 17).round()}');
      pMap[st.id] =
          TextEditingController(text: '${(ex?.practicalMarks ?? 70).round()}');
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final curMod = mods.where((m) => m.id == syllabusId).firstOrNull;
          return _buildReferenceModalShell(
            ctx,
            gradient: const [
              Color(0xFF0F766E),
              Color(0xFF0E7490),
              Color(0xFF1D4ED8),
            ],
            icon: Icons.bolt_rounded,
            title: 'Bulk Score Batch (${batchStudents.length} Trainees)',
            subtitle:
                '${grp.groupCode} • Unit ${curMod?.unitNo ?? 1}: ${curMod?.title ?? ''}',
            codePill: 'BULK',
            primaryLabel: 'Save All Scores',
            onSave: () async {
              final today = DateTime.now().toIso8601String().substring(0, 10);
              for (final st in batchStudents) {
                final ex = _evaluations
                    .where((e) =>
                        e.studentId == st.id && e.syllabusId == syllabusId)
                    .firstOrNull;
                final tm = (double.tryParse(tMap[st.id]!.text.trim()) ?? 17)
                    .clamp(0.0, 20.0);
                final pm = (double.tryParse(pMap[st.id]!.text.trim()) ?? 70)
                    .clamp(0.0, 80.0);
                await widget.settings.api.upsertEvaluation(
                  EvaluationModel(
                    id: ex?.id ??
                        'EV-${DateTime.now().millisecondsSinceEpoch}-${st.id}',
                    groupId: grp.id,
                    studentId: st.id,
                    syllabusId: syllabusId,
                    mastered: (tm + pm) >= 50,
                    theoryMarks: tm,
                    practicalMarks: pm,
                    criteriaChecked: curMod?.resolvedCriteriaList ?? const [],
                    evaluatorRemarks:
                        ex?.cleanRemarks ?? 'Batch competency assessment.',
                    evaluatorName:
                        widget.settings.session?.name ?? 'Certified Trainer',
                    evaluatedAt: today,
                  ),
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
              _load();
            },
            children: [
              DropdownButtonFormField<String>(
                initialValue: syllabusId,
                decoration:
                    const InputDecoration(labelText: 'Select Module to Score'),
                items: mods
                    .map((m) => DropdownMenuItem(
                          value: m.id,
                          child: Text('Unit ${m.unitNo}: ${m.title}',
                              overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setSheet(() => syllabusId = v);
                },
              ),
              const SizedBox(height: 12),
              for (final st in batchStudents)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: ErpColors.of(ctx).subtleSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: ErpColors.of(ctx).borderSubtle),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(st.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13)),
                            Text(st.tgid,
                                style: TextStyle(
                                    fontSize: 11,
                                    color: ErpColors.of(ctx).textMuted)),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 74,
                        child: TextField(
                          controller: tMap[st.id],
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'T /20',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 74,
                        child: TextField(
                          controller: pMap[st.id],
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'P /80',
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteEvaluation(EvaluationModel ev) async {
    final ok = await ErpConfirmDialog.confirmDelete(
      context,
      title: 'Delete Competency Evaluation?',
      itemName: ev.shortCode,
    );
    if (!ok) return;
    await widget.settings.api.deleteEvaluation(ev.id);
    _load();
  }

  // ==========================================================================
  // STAGE 5: FINAL CTEVT ASSESSMENT REPORT 360° POPUP
  // ==========================================================================
  void _showFinalAssessmentTranscript({
    required StudentModel student,
    required TrainingGroupModel? group,
    required CourseModel? course,
    required List<SyllabusModel> modules,
    required List<EvaluationModel> studentEvals,
    required double attPct,
    required int loggedHrs,
    required int totalCourseHrs,
    required OjtRecordModel? ojt,
  }) {
    final avgTot = studentEvals.isEmpty
        ? 0.0
        : studentEvals.fold<double>(0, (s, e) => s + e.totalMarks) /
            studentEvals.length;
    final overallGrade = avgTot >= 80
        ? 'Distinction'
        : (avgTot >= 65
            ? 'First Division'
            : (avgTot >= 50 ? 'Competent' : 'In Progress'));
    final eligible = attPct >= 80 &&
        modules.isNotEmpty &&
        studentEvals.where((e) => e.mastered || e.totalMarks >= 50).length >=
            modules.length;

    final moduleLines = modules.map((m) {
      final ev =
          studentEvals.where((e) => e.syllabusId == m.id).firstOrNull;
      if (ev == null) {
        return 'Unit ${m.unitNo}: ${m.title} — Pending Assessment';
      }
      return 'Unit ${m.unitNo}: ${m.title} — Theory ${ev.theoryMarks.toStringAsFixed(0)}/20 + Practical ${ev.practicalMarks.toStringAsFixed(0)}/80 = ${ev.totalMarks.toStringAsFixed(0)}% (${ev.grade})';
    }).join('\n');

    showErpAcademicDetailSheet(
      context,
      screenTitle: 'CTEVT Final Assessment Report',
      screenSubtitle: '${student.name} (${student.tgid})',
      categoryPill: overallGrade,
      heroTitle:
          '${course?.title ?? 'CTEVT Vocational Program'} • ${group?.groupCode ?? ''}',
      heroBadges: [
        ErpStatusBadge(
          label: eligible ? 'Certificate Eligible ✓' : 'In Training',
          tone: eligible ? ErpTone.success : ErpTone.info,
        ),
        ErpStatusBadge(
          label: 'Attendance: ${attPct.toStringAsFixed(0)}%',
          tone: attPct >= 80 ? ErpTone.success : ErpTone.warning,
        ),
        ErpStatusBadge(
          label: 'Overall: ${avgTot.toStringAsFixed(1)}%',
          tone: ErpTone.purple,
        ),
      ],
      summaryFields: [
        ErpCardField(
          label: 'Logged Hours',
          value: '$loggedHrs / ${totalCourseHrs}h',
          icon: Icons.timer_outlined,
        ),
        ErpCardField(
          label: 'OJT Status',
          value: ojt?.status ?? 'Pending Deployment',
          icon: Icons.work_outline_rounded,
        ),
        ErpCardField(
          label: 'Fee Status',
          value: student.feeDue <= 0
              ? 'Cleared ✓'
              : 'Due NPR ${student.feeDue.toStringAsFixed(0)}',
          icon: Icons.payments_outlined,
        ),
      ],
      steps: [
        ErpAcademicStep(
          stepBadge: 'Modules',
          stepSubtitle: '${studentEvals.length}/${modules.length} Scored',
          nepaliAndEnglishTitle:
              'मोड्युलगत प्राप्ताङ्क (Module-wise Theory + Practical Marks)',
          content: moduleLines.isEmpty
              ? 'No syllabus modules defined yet.'
              : moduleLines,
          icon: Icons.layers_rounded,
          tone: ErpTone.purple,
          filterCategory: 'Module Marks',
        ),
        ErpAcademicStep(
          stepBadge: 'Eligibility',
          stepSubtitle: 'CTEVT Gate',
          nepaliAndEnglishTitle:
              'प्रमाणपत्र योग्यता जाँच (CTEVT Certification Gate)',
          content:
              '1. Attendance ≥ 80%: ${attPct.toStringAsFixed(1)}% (${attPct >= 80 ? 'Met ✓' : 'Below 80%'})\n'
              '2. Curriculum Hours Delivered: $loggedHrs / $totalCourseHrs hrs\n'
              '3. Modules Competent: ${studentEvals.where((e) => e.mastered || e.totalMarks >= 50).length} / ${modules.length}\n'
              '4. Industry OJT: ${ojt != null ? '${ojt.status} (${ojt.startDate} → ${ojt.endDate})' : 'Not yet assigned'}',
          icon: Icons.workspace_premium_rounded,
          tone: eligible ? ErpTone.success : ErpTone.info,
          filterCategory: 'Eligibility',
        ),
      ],
      editButtonLabel: 'Score Module',
      onEdit: () => _openEvaluationForm(prefillStudent: student),
    );
  }

  // ==========================================================================
  // REUSABLE COLORED MODAL SHELL HELPERS
  // ==========================================================================
  Widget _buildReferenceModalShell(
    BuildContext ctx, {
    required List<Color> gradient,
    required IconData icon,
    required String title,
    required String subtitle,
    required String codePill,
    required String primaryLabel,
    required VoidCallback onSave,
    VoidCallback? onDelete,
    required List<Widget> children,
  }) {
    final c = ErpColors.of(ctx);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.90,
      minChildSize: 0.62,
      maxChildSize: 0.96,
      builder: (_, scrollCtrl) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          decoration: BoxDecoration(
            color: c.cardBg,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(16, 13, 10, 13),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: gradient),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.17),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(icon, color: Colors.white, size: 21),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.8,
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        codePill,
                        style: const TextStyle(
                          fontSize: 10.8,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded,
                          color: Colors.white),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(14, 13, 14, 16),
                  children: children,
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                decoration: BoxDecoration(
                  color: c.dockSurface,
                  border: Border(top: BorderSide(color: c.borderSubtle)),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      if (onDelete != null)
                        TextButton.icon(
                          style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFFE11D48)),
                          onPressed: () {
                            Navigator.pop(ctx);
                            onDelete();
                          },
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 18),
                          label: const Text('Delete',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      const Spacer(),
                      OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0B8A45),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: onSave,
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: Text(primaryLabel,
                            style:
                                const TextStyle(fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _coloredFormBox(
    BuildContext ctx, {
    required Color bg,
    required Color border,
    required String title,
    required IconData icon,
    required Color accent,
    required Widget child,
  }) {
    final c = ErpColors.of(ctx);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.isDark ? accent.withValues(alpha: 0.14) : bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: c.isDark ? accent.withValues(alpha: 0.35) : border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.8,
                    fontWeight: FontWeight.w900,
                    color: c.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          child,
        ],
      ),
    );
  }

  // ==========================================================================
  // MAIN SCREEN BUILD: EXECUTIVE NAVY HEADER + STICKY FILTERS + 6-STAGE HUB
  // ==========================================================================
  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final grp = _activeGroup;
    final crs = _activeCourse;
    final mods = _courseModules;

    final stageTitles = [
      'Curriculum & Modules',
      'Work Plan (Daily Activities)',
      'CTEVT 4-Step Lesson Plans',
      'Daily Class & Lab Log Book',
      'Competency Evaluations',
      'Training Progress & Reports',
    ];

    final scopedWps = _workPlans.where((w) {
      if (_selectedGroupId != null && w.groupId != _selectedGroupId) {
        return false;
      }
      if (_selectedSyllabusId != null &&
          w.syllabusId != _selectedSyllabusId) {
        return false;
      }
      return true;
    }).toList();

    final scopedLps = _lessonPlans.where((lp) {
      if (_selectedGroupId != null && lp.groupId != _selectedGroupId) {
        return false;
      }
      if (_selectedSyllabusId != null) {
        final s = _resolveModuleForLesson(lp);
        if (s?.id != _selectedSyllabusId) return false;
      }
      return true;
    }).toList();

    final scopedLogs = _logBooks.where((lb) {
      if (_selectedGroupId != null && lb.groupId != _selectedGroupId) {
        return false;
      }
      if (_selectedSyllabusId != null) {
        final s = _resolveModuleForLog(lb);
        if (s?.id != _selectedSyllabusId) return false;
      }
      return true;
    }).toList();

    final scopedEvals = _evaluations.where((ev) {
      if (_selectedGroupId != null && ev.groupId != _selectedGroupId) {
        return false;
      }
      if (_selectedSyllabusId != null &&
          ev.syllabusId != _selectedSyllabusId) {
        return false;
      }
      return true;
    }).toList();

    final batchStudents = _selectedGroupId == null
        ? _students
        : _students.where((s) => s.groupId == _selectedGroupId).toList();

    final pillLabels = [
      '1. Modules (${mods.length})',
      '2. Work Plan (${scopedWps.length})',
      '3. Lesson (${scopedLps.length})',
      '4. Log Book (${scopedLogs.length})',
      '5. Evaluation (${scopedEvals.length})',
      '6. Progress (${batchStudents.length})',
    ];

    return Scaffold(
      body: Column(
        children: [
          // 1. EXECUTIVE NAVY + GOLD WAVE TOP HEADER
          Container(
            color: const Color(0xFF0B2347),
            child: SafeArea(
              bottom: false,
              child: Stack(
                children: [
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: CustomPaint(
                      size: const Size(190, 22),
                      painter: _HubGoldWavePainter(),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
                    child: Row(
                      children: [
                        if (!widget.embeddedInTab &&
                            Navigator.of(context).canPop())
                          IconButton(
                            icon: const Icon(Icons.arrow_back_rounded,
                                color: Colors.white),
                            onPressed: () => Navigator.pop(context),
                          )
                        else
                          Container(
                            width: 38,
                            height: 38,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Icon(Icons.school_rounded,
                                color: Colors.white, size: 20),
                          ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                stageTitles[_stage],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                '${grp != null ? '${grp.groupCode} (Shift ${grp.shift})' : 'All Batches'} • ${crs?.title ?? 'CTEVT 390h Suite'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.8,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFBFDBFE),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Refresh',
                          icon: const Icon(Icons.refresh_rounded,
                              color: Colors.white),
                          onPressed: _load,
                        ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF10B981),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999)),
                          ),
                          onPressed: _openAddForCurrentStage,
                          icon: const Icon(Icons.add_rounded, size: 17),
                          label: Text(
                            _stage == 5 ? 'Bulk Score' : 'Add',
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w900),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 2. STICKY BATCH + MODULE FILTER BAR
          Container(
            color: c.cardBg,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: _compactDropdownPill(
                    c,
                    icon: Icons.groups_rounded,
                    accent: const Color(0xFF0B2347),
                    label: grp != null
                        ? '${grp.groupCode} • Shift ${grp.shift}'
                        : 'All Batches',
                    onTap: () => _pickBatchSheet(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _compactDropdownPill(
                    c,
                    icon: Icons.layers_rounded,
                    accent: const Color(0xFF5B2EFF),
                    label: _selectedSyllabusId == null
                        ? 'All Modules (${mods.length})'
                        : (() {
                            final m = mods
                                .where((x) => x.id == _selectedSyllabusId)
                                .firstOrNull;
                            return m != null
                                ? 'Unit ${m.unitNo}: ${m.title}'
                                : 'All Modules';
                          })(),
                    onTap: () => _pickModuleSheet(mods),
                  ),
                ),
              ],
            ),
          ),

          // 3. CONNECTED 6-STAGE INTERACTIVE PIPELINE STEPPER
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: c.cardBg,
              border: Border(
                top: BorderSide(color: c.borderSubtle),
                bottom: BorderSide(color: c.borderSubtle),
              ),
            ),
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              scrollDirection: Axis.horizontal,
              itemCount: 6,
              separatorBuilder: (_, _) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Icon(Icons.chevron_right_rounded,
                    size: 15, color: c.textMuted),
              ),
              itemBuilder: (_, idx) {
                final active = idx == _stage;
                return InkWell(
                  onTap: () => setState(() => _stage = idx),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color:
                          active ? const Color(0xFF0B2347) : c.subtleSurface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: active
                            ? const Color(0xFF0B2347)
                            : c.borderStrong,
                      ),
                    ),
                    child: Text(
                      pillLabels[idx],
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: active ? Colors.white : c.textPrimary,
                        fontFeatures: ErpTypography.tabular,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // 4. STAGE BODY
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? ErpEmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Could Not Load CTEVT Academic Data',
                        subtitle: _error!,
                        actionLabel: 'Retry',
                        onAction: _load,
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: _buildActiveStageBody(
                          c: c,
                          course: crs,
                          group: grp,
                          modules: mods,
                          workPlans: scopedWps,
                          lessonPlans: scopedLps,
                          logBooks: scopedLogs,
                          evaluations: scopedEvals,
                          batchStudents: batchStudents,
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _compactDropdownPill(
    ErpColors c, {
    required IconData icon,
    required Color accent,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: c.subtleSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.borderStrong),
        ),
        child: Row(
          children: [
            Icon(icon, size: 15.5, color: accent),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.8,
                  fontWeight: FontWeight.w800,
                  color: c.textPrimary,
                ),
              ),
            ),
            Icon(Icons.arrow_drop_down_rounded, size: 18, color: c.textMuted),
          ],
        ),
      ),
    );
  }

  void _pickBatchSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.all_inclusive_rounded),
              title: const Text('All Batches',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              trailing: _selectedGroupId == null
                  ? const Icon(Icons.check_circle_rounded,
                      color: Color(0xFF059669))
                  : null,
              onTap: () {
                setState(() => _selectedGroupId = null);
                Navigator.pop(ctx);
              },
            ),
            for (final g in _groups)
              ListTile(
                leading: const Icon(Icons.groups_rounded),
                title: Text('${g.groupCode} (Shift ${g.shift})',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(
                  _courses
                          .where((c) => c.id == g.courseId)
                          .firstOrNull
                          ?.title ??
                      'Vocational Batch',
                ),
                trailing: _selectedGroupId == g.id
                    ? const Icon(Icons.check_circle_rounded,
                        color: Color(0xFF059669))
                    : null,
                onTap: () {
                  setState(() {
                    _selectedGroupId = g.id;
                    if (g.courseId != null) _selectedCourseId = g.courseId;
                    _selectedSyllabusId = null;
                  });
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _pickModuleSheet(List<SyllabusModel> mods) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.layers_clear_outlined),
              title: Text('All Modules (${mods.length})',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              trailing: _selectedSyllabusId == null
                  ? const Icon(Icons.check_circle_rounded,
                      color: Color(0xFF5B2EFF))
                  : null,
              onTap: () {
                setState(() => _selectedSyllabusId = null);
                Navigator.pop(ctx);
              },
            ),
            for (final m in mods)
              ListTile(
                leading: CircleAvatar(
                  radius: 15,
                  backgroundColor: const Color(0xFFEDE9FE),
                  child: Text('U${m.unitNo}',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF5B21B6))),
                ),
                title: Text(m.title,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(
                    'Total ${m.resolvedTotalHours}h (Theory ${m.theoryHours}h • Practical ${m.practicalHours}h)'),
                trailing: _selectedSyllabusId == m.id
                    ? const Icon(Icons.check_circle_rounded,
                        color: Color(0xFF5B2EFF))
                    : null,
                onTap: () {
                  setState(() => _selectedSyllabusId = m.id);
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  // ==========================================================================
  // RENDER BODY FOR EACH OF THE 6 STAGES
  // ==========================================================================
  Widget _buildActiveStageBody({
    required ErpColors c,
    required CourseModel? course,
    required TrainingGroupModel? group,
    required List<SyllabusModel> modules,
    required List<WorkPlanModel> workPlans,
    required List<LessonPlanModel> lessonPlans,
    required List<LogBookModel> logBooks,
    required List<EvaluationModel> evaluations,
    required List<StudentModel> batchStudents,
  }) {
    // ------------------------------------------------------------------------
    // STAGE 0: 1. COURSE CURRICULUM & SYLLABUS MODULES
    // ------------------------------------------------------------------------
    if (_stage == 0) {
      final visibleMods = _selectedSyllabusId == null
          ? modules
          : modules.where((m) => m.id == _selectedSyllabusId).toList();
      final totH = course?.totalHours ?? 390;
      final thH = course?.theoryHours ?? 90;
      final prH = course?.practicalHours ?? 300;

      return ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
        children: [
          // Course Curriculum Hero Card
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '◇ CTEVT ${course?.level ?? 'Level-1'} Curriculum',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF6EE7B7),
                        ),
                      ),
                    ),
                    const Spacer(),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFF59E0B),
                        foregroundColor: const Color(0xFF0F172A),
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: _loadStandard390hPreset,
                      icon: const Icon(Icons.bolt_rounded, size: 16),
                      label: const Text('390h Preset',
                          style: TextStyle(
                              fontSize: 11.2, fontWeight: FontWeight.w900)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  course?.title ?? 'CTEVT Vocational Course',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _darkMetricBox('Total Hours', '$totH hrs', Colors.white),
                    const SizedBox(width: 8),
                    _darkMetricBox(
                        'Theory', '$thH hrs', const Color(0xFFC4B5FD)),
                    const SizedBox(width: 8),
                    _darkMetricBox(
                        'Practical', '$prH hrs', const Color(0xFF6EE7B7)),
                  ],
                ),
              ],
            ),
          ),

          if (visibleMods.isEmpty)
            ErpEmptyState(
              icon: Icons.layers_outlined,
              title: 'No Curriculum Modules Yet',
              subtitle:
                  'Tap "390h Preset" above to load a complete 7-unit CTEVT curriculum or add a custom module.',
              actionLabel: 'Load 390h Preset',
              onAction: _loadStandard390hPreset,
            )
          else
            for (final m in visibleMods)
              Builder(builder: (_) {
                final modLogs = _logBooks
                    .where((lb) =>
                        (_selectedGroupId == null ||
                            lb.groupId == _selectedGroupId) &&
                        _resolveModuleForLog(lb)?.id == m.id)
                    .toList();
                final loggedHrs = modLogs
                    .fold<double>(0, (s, l) => s + l.durationHours)
                    .round();
                final plannedSess = _workPlans
                    .where((w) =>
                        (_selectedGroupId == null ||
                            w.groupId == _selectedGroupId) &&
                        w.syllabusId == m.id)
                    .length;

                return CtevtModuleRefCard(
                  codePill: 'MOD-0${m.unitNo}',
                  courseTitle: course?.title ?? 'CTEVT Program',
                  unitNo: m.unitNo,
                  unitTitle: m.title,
                  totalHours: m.resolvedTotalHours,
                  theoryHours: m.theoryHours,
                  practicalHours: m.practicalHours,
                  loggedHours: loggedHrs,
                  plannedSessions: plannedSess,
                  tiles: [
                    CtevtTileSpec(
                      label: 'Outcomes',
                      icon: Icons.track_changes_rounded,
                      lightBg: const Color(0xFFF5F3FF),
                      lightBorder: const Color(0xFFDDD6FE),
                      accentColor: const Color(0xFF6D28D9),
                      popupTitle: 'Learning Outcomes (Unit ${m.unitNo})',
                      popupBody: m.learningOutcome ??
                          'Achieve theoretical and practical mastery in ${m.title}.',
                    ),
                    CtevtTileSpec(
                      label: 'Tasks',
                      icon: Icons.handyman_rounded,
                      lightBg: const Color(0xFFECFDF5),
                      lightBorder: const Color(0xFFA7F3D0),
                      accentColor: const Color(0xFF059669),
                      popupTitle: 'Module Key Tasks',
                      popupBody: m.keyTasks.isEmpty
                          ? 'Core practical workshop operations for ${m.title}.'
                          : 'Key practical competencies covered in this module:',
                      bulletItems: m.keyTasks,
                    ),
                    CtevtTileSpec(
                      label: 'Tools',
                      icon: Icons.inventory_2_outlined,
                      lightBg: const Color(0xFFFFFBEB),
                      lightBorder: const Color(0xFFFDE68A),
                      accentColor: const Color(0xFFD97706),
                      popupTitle: 'Tools, Equipment & Materials',
                      popupBody: m.toolsAndMaterials ??
                          'Standard CTEVT lab tools, PPE & consumables.',
                    ),
                    CtevtTileSpec(
                      label: 'Criteria',
                      icon: Icons.fact_check_outlined,
                      lightBg: const Color(0xFFEFF6FF),
                      lightBorder: const Color(0xFFBFDBFE),
                      accentColor: const Color(0xFF2563EB),
                      popupTitle: 'Assessment Criteria',
                      popupBody:
                          '20% Theory + 80% Practical Evaluation Rubric:',
                      bulletItems: m.resolvedCriteriaList,
                    ),
                    CtevtTileSpec(
                      label: 'Syllabus',
                      icon: Icons.menu_book_rounded,
                      lightBg: const Color(0xFFFDF2F8),
                      lightBorder: const Color(0xFFFBCFE8),
                      accentColor: const Color(0xFFDB2777),
                      popupTitle: 'CTEVT Weightage & Hours',
                      popupBody:
                          'Total: ${m.resolvedTotalHours} Hours\nTheory: ${m.theoryHours} Hours\nPractical: ${m.practicalHours} Hours\nLogged in Log Book: $loggedHrs Hours',
                    ),
                  ],
                  onView: () => showErpAcademicDetailSheet(
                    context,
                    screenTitle: 'Syllabus Module – Detail',
                    screenSubtitle: course?.title ?? 'CTEVT Curriculum',
                    categoryPill: 'Unit ${m.unitNo}',
                    heroTitle: m.title,
                    heroBadges: [
                      ErpStatusBadge(
                        label: 'Total: ${m.resolvedTotalHours}h',
                        tone: ErpTone.purple,
                      ),
                      ErpStatusBadge(
                        label: 'Theory: ${m.theoryHours}h',
                        tone: ErpTone.info,
                      ),
                      ErpStatusBadge(
                        label: 'Practical: ${m.practicalHours}h',
                        tone: ErpTone.success,
                      ),
                    ],
                    steps: [
                      ErpAcademicStep(
                        stepBadge: 'Outcomes',
                        stepSubtitle: 'Competency',
                        nepaliAndEnglishTitle:
                            'सिकाइ उपलब्धि (Learning Outcomes)',
                        content: m.learningOutcome ?? m.title,
                        icon: Icons.track_changes_rounded,
                        tone: ErpTone.purple,
                      ),
                      ErpAcademicStep(
                        stepBadge: 'Tools',
                        stepSubtitle: 'Lab Aids',
                        nepaliAndEnglishTitle:
                            'औजार तथा सामग्री (Tools & Materials)',
                        content:
                            m.toolsAndMaterials ?? 'Standard Workshop Equipment',
                        icon: Icons.handyman_rounded,
                        tone: ErpTone.info,
                      ),
                      ErpAcademicStep(
                        stepBadge: 'Criteria',
                        stepSubtitle: '20T + 80P',
                        nepaliAndEnglishTitle:
                            'मूल्याङ्कन मापदण्ड (Assessment Criteria)',
                        content: m.resolvedCriteriaList.join('\n'),
                        icon: Icons.fact_check_rounded,
                        tone: ErpTone.success,
                      ),
                    ],
                    editButtonLabel: 'Edit Module',
                    onEdit: () => _openModuleForm(m),
                    onDelete: () => _deleteModule(m),
                  ),
                  onEdit: () => _openModuleForm(m),
                  onDelete: () => _deleteModule(m),
                  onOpenWorkPlan: () {
                    setState(() {
                      _selectedSyllabusId = m.id;
                      _stage = 1;
                    });
                    _openWorkPlanForm(prefillModule: m);
                  },
                );
              }),
        ],
      );
    }

    // ------------------------------------------------------------------------
    // STAGE 1: 2. WORK PLAN (EXACT IMAGE 1!)
    // ------------------------------------------------------------------------
    if (_stage == 1) {
      final filtered = _wpStatusFilter == 'All'
          ? workPlans
          : workPlans.where((w) => w.status == _wpStatusFilter).toList();

      return ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 90),
        children: [
          Row(
            children: [
              for (final st in ['All', 'Pending', 'Completed'])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    selected: _wpStatusFilter == st,
                    label: Text(st,
                        style: const TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w800)),
                    onSelected: (_) => setState(() => _wpStatusFilter = st),
                  ),
                ),
              const Spacer(),
              FilledButton.tonalIcon(
                onPressed: _autoScheduleWorkPlans,
                icon: const Icon(Icons.bolt_rounded, size: 16),
                label: const Text('Auto-Schedule',
                    style:
                        TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (filtered.isEmpty)
            ErpEmptyState(
              icon: Icons.event_note_outlined,
              title: 'No Daily Work Plans Yet',
              subtitle:
                  'Tap "Auto-Schedule" to generate daily theory & practical sessions from Syllabus Modules automatically.',
              actionLabel: 'Auto-Schedule Sessions',
              onAction: _autoScheduleWorkPlans,
            )
          else
            for (final wp in filtered)
              Builder(builder: (_) {
                final syl = _resolveModuleForWorkPlan(wp);
                final linkedLp = _lessonPlans
                    .where((lp) => lp.workPlanId == wp.id)
                    .firstOrNull;
                final bs = NepaliDateHelper.toBsShort(wp.planDate);
                final pos = _computeSessionPosition(wp, syl);
                final unitBadge =
                    syl != null ? 'Unit ${syl.unitNo}' : 'Unit 1';
                final unitTitle =
                    syl?.title ?? 'Daily Training Activity Session';

                return CtevtWorkPlanRefCard(
                  codePill: wp.shortCode,
                  isLinked: syl != null || linkedLp != null,
                  bsDate: bs,
                  adDate: wp.planDate,
                  dayPillText: 'Day ${pos.$1}',
                  durationText: '${wp.plannedHours} hrs',
                  status: wp.status,
                  onStatusChanged: (next) async {
                    await widget.settings.api.upsertWorkPlan(
                      WorkPlanModel(
                        id: wp.id,
                        groupId: wp.groupId,
                        syllabusId: wp.syllabusId,
                        planDate: wp.planDate,
                        dayName: wp.dayName,
                        theoryAspect: wp.theoryAspect,
                        practicalAspect: wp.practicalAspect,
                        plannedHours: wp.plannedHours,
                        status: next,
                      ),
                    );
                    _load();
                  },
                  unitBadge: unitBadge,
                  unitTitle: unitTitle,
                  sessionIndex: pos.$1,
                  totalSessions: pos.$2,
                  fiveTiles: [
                    CtevtTileSpec(
                      label: 'Theory',
                      icon: Icons.menu_book_rounded,
                      lightBg: const Color(0xFFF5F3FF),
                      lightBorder: const Color(0xFFDDD6FE),
                      accentColor: const Color(0xFF6D28D9),
                      popupTitle: 'Planned Theory Activities',
                      popupBody: wp.theoryAspect ??
                          'Core concepts & safety guidelines for $unitTitle.',
                    ),
                    CtevtTileSpec(
                      label: 'Practical',
                      icon: Icons.handyman_rounded,
                      lightBg: const Color(0xFFECFDF5),
                      lightBorder: const Color(0xFFA7F3D0),
                      accentColor: const Color(0xFF059669),
                      popupTitle: 'Planned Practical Activities',
                      popupBody: wp.practicalAspect ??
                          'Supervised hands-on workshop drill for $unitTitle.',
                    ),
                    CtevtTileSpec(
                      label: 'Objective',
                      icon: Icons.track_changes_rounded,
                      lightBg: const Color(0xFFEFF6FF),
                      lightBorder: const Color(0xFFBFDBFE),
                      accentColor: const Color(0xFF2563EB),
                      popupTitle: 'Daily Learning Objective',
                      popupBody: linkedLp?.objectives ??
                          syl?.learningOutcome ??
                          'Master operational competency for $unitTitle.',
                    ),
                    CtevtTileSpec(
                      label: 'Materials',
                      icon: Icons.inventory_2_outlined,
                      lightBg: const Color(0xFFFFFBEB),
                      lightBorder: const Color(0xFFFDE68A),
                      accentColor: const Color(0xFFD97706),
                      popupTitle: 'Required Materials & Tools',
                      popupBody: linkedLp?.materialsNeeded ??
                          syl?.toolsAndMaterials ??
                          'Standard workshop equipment, PPE & practice consumables.',
                    ),
                    CtevtTileSpec(
                      label: 'Method',
                      icon: Icons.groups_rounded,
                      lightBg: const Color(0xFFEFF6FF),
                      lightBorder: const Color(0xFFBFDBFE),
                      accentColor: const Color(0xFF1D4ED8),
                      popupTitle: 'Instructional Method',
                      popupBody: linkedLp != null
                          ? linkedLp.fourSteps.join('\n• ')
                          : '15m Intro Briefing → 30m Live Demo → 60m Lab Practice → 15m Check.',
                    ),
                  ],
                  assessmentTile: CtevtTileSpec(
                    label: 'Assessment',
                    icon: Icons.fact_check_outlined,
                    lightBg: const Color(0xFFECFDF5),
                    lightBorder: const Color(0xFFA7F3D0),
                    accentColor: const Color(0xFF059669),
                    popupTitle: 'Session Assessment Plan',
                    popupBody: linkedLp?.assessmentMethod ??
                        syl?.assessmentCriteria ??
                        'Direct practical observation checklist & oral safety questioning.',
                  ),
                  onView: () => showErpAcademicDetailSheet(
                    context,
                    screenTitle: 'Work Plan – Detail',
                    screenSubtitle: '${wp.shortCode} • $bs BS (${wp.planDate})',
                    categoryPill: unitBadge,
                    heroTitle: unitTitle,
                    heroBadges: [
                      ErpStatusBadge(label: wp.status),
                      ErpStatusBadge(
                        label: '${wp.plannedHours} hrs',
                        tone: ErpTone.purple,
                      ),
                      ErpStatusBadge(
                        label: 'Session ${pos.$1}/${pos.$2}',
                        tone: ErpTone.info,
                      ),
                    ],
                    steps: [
                      ErpAcademicStep(
                        stepBadge: 'Theory',
                        stepSubtitle: 'Planned',
                        nepaliAndEnglishTitle:
                            'सैद्धान्तिक क्रियाकलाप (Theory Activities)',
                        content: wp.theoryAspect ?? unitTitle,
                        icon: Icons.menu_book_rounded,
                        tone: ErpTone.purple,
                      ),
                      ErpAcademicStep(
                        stepBadge: 'Practical',
                        stepSubtitle: 'Hands-on',
                        nepaliAndEnglishTitle:
                            'प्रयोगात्मक अभ्यास (Practical Activities)',
                        content: wp.practicalAspect ?? unitTitle,
                        icon: Icons.handyman_rounded,
                        tone: ErpTone.success,
                      ),
                    ],
                    editButtonLabel: 'Edit Work Plan',
                    onEdit: () => _openWorkPlanForm(existing: wp),
                    onDelete: () => _deleteWorkPlan(wp),
                  ),
                  onEdit: () => _openWorkPlanForm(existing: wp),
                  onDelete: () => _deleteWorkPlan(wp),
                  onOpenLessonPlan: () {
                    setState(() => _stage = 2);
                    if (linkedLp != null) {
                      _openLessonPlanForm(existing: linkedLp);
                    } else {
                      _openLessonPlanForm(prefillWorkPlan: wp);
                    }
                  },
                  onOpenLogBook: () {
                    setState(() => _stage = 3);
                    _openLogBookForm(
                      prefillWorkPlan: wp,
                      prefillLesson: linkedLp,
                    );
                  },
                );
              }),
        ],
      );
    }

    // ------------------------------------------------------------------------
    // STAGE 2: 3. 4-STEP LESSON PLAN (EXACT IMAGE 2!)
    // ------------------------------------------------------------------------
    if (_stage == 2) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
        children: [
          if (lessonPlans.isEmpty)
            ErpEmptyState(
              icon: Icons.assignment_outlined,
              title: 'No 4-Step Lesson Plans Yet',
              subtitle:
                  'Create a CTEVT 4-Step Instructional Plan (Intro • Demo • Practice • Check) or tap "Lesson Plan" from any Work Plan card.',
              actionLabel: 'Create Lesson Plan',
              onAction: () => _openLessonPlanForm(),
            )
          else
            for (final lp in lessonPlans)
              Builder(builder: (_) {
                final wp = _workPlans
                    .where((w) => w.id == lp.workPlanId)
                    .firstOrNull;
                final syl = _resolveModuleForWorkPlan(wp);
                final lpGrp =
                    _groups.where((g) => g.id == lp.groupId).firstOrNull ??
                        group;
                final bs = wp != null
                    ? NepaliDateHelper.toBsShort(wp.planDate)
                    : NepaliDateHelper.toBsShort(
                        DateTime.now().toIso8601String());
                final pos = _computeSessionPosition(wp, syl);
                final steps = lp.fourSteps;

                return CtevtLessonPlanRefCard(
                  codePill: lp.shortCode,
                  isLinked: wp != null,
                  unitBadge: syl != null ? 'Unit ${syl.unitNo}' : 'Unit 1',
                  unitTitle: syl?.title ?? lp.objectives,
                  bsDate: bs,
                  durationText: '${wp?.plannedHours ?? 2} hrs',
                  shiftLabel: 'Shift ${lpGrp?.shift ?? 'A'}',
                  fourSteps: [
                    (
                      'Intro',
                      LessonPlanModel.extractMinutesBadge(steps[0], '15m'),
                      steps[0],
                    ),
                    (
                      'Demo',
                      LessonPlanModel.extractMinutesBadge(steps[1], '30m'),
                      steps[1],
                    ),
                    (
                      'Practice',
                      LessonPlanModel.extractMinutesBadge(steps[2], '60m'),
                      steps[2],
                    ),
                    (
                      'Check',
                      LessonPlanModel.extractMinutesBadge(steps[3], '15m'),
                      steps[3],
                    ),
                  ],
                  fiveTiles: [
                    CtevtTileSpec(
                      label: 'Objectives',
                      showCornerChevron: false,
                      icon: Icons.track_changes_rounded,
                      lightBg: const Color(0xFFF5F3FF),
                      lightBorder: const Color(0xFFDDD6FE),
                      accentColor: const Color(0xFF7C3AED),
                      popupTitle: 'Learning Objectives',
                      popupBody: lp.objectives,
                    ),
                    CtevtTileSpec(
                      label: 'Method',
                      showCornerChevron: false,
                      icon: Icons.layers_rounded,
                      lightBg: const Color(0xFFEFF6FF),
                      lightBorder: const Color(0xFFBFDBFE),
                      accentColor: const Color(0xFF2563EB),
                      popupTitle: '4-Step Teaching Methodology',
                      popupBody: steps.join('\n\n'),
                    ),
                    CtevtTileSpec(
                      label: 'Assessment',
                      showCornerChevron: false,
                      icon: Icons.fact_check_outlined,
                      lightBg: const Color(0xFFECFDF5),
                      lightBorder: const Color(0xFFA7F3D0),
                      accentColor: const Color(0xFF059669),
                      popupTitle: 'Assessment Plan',
                      popupBody: lp.assessmentMethod ??
                          'Direct practical observation & oral Q&A.',
                    ),
                    CtevtTileSpec(
                      label: 'Materials',
                      showCornerChevron: false,
                      icon: Icons.inventory_2_outlined,
                      lightBg: const Color(0xFFFFFBEB),
                      lightBorder: const Color(0xFFFDE68A),
                      accentColor: const Color(0xFFEA580C),
                      popupTitle: 'Materials & Teaching Aids',
                      popupBody: lp.materialsNeeded ??
                          syl?.toolsAndMaterials ??
                          'Standard workshop equipment & PPE.',
                    ),
                    CtevtTileSpec(
                      label: 'Homework',
                      showCornerChevron: false,
                      icon: Icons.menu_book_outlined,
                      lightBg: const Color(0xFFFDF2F8),
                      lightBorder: const Color(0xFFFBCFE8),
                      accentColor: const Color(0xFFC026D3),
                      popupTitle: 'Homework / Practice',
                      popupBody: lp.homework ??
                          'Practice SOP steps and prepare workstation log.',
                    ),
                  ],
                  sessionIndex: pos.$1,
                  totalSessions: pos.$2,
                  onView: () => showErpAcademicDetailSheet(
                    context,
                    screenTitle: 'Lesson Plan – Detail',
                    screenSubtitle: 'CTEVT 4-Step Instructional Plan',
                    categoryPill:
                        syl != null ? 'Unit ${syl.unitNo}' : '4-Step Plan',
                    heroTitle: lp.objectives,
                    heroBadges: [
                      const ErpStatusBadge(
                          label: '4-Step Plan', tone: ErpTone.purple),
                      if (wp != null)
                        const ErpStatusBadge(
                            label: 'Linked ✓', tone: ErpTone.success),
                    ],
                    steps: [
                      ErpAcademicStep(
                        stepBadge: 'Step 1',
                        stepSubtitle: 'Intro (15m)',
                        nepaliAndEnglishTitle:
                            'सिकाइ उद्देश्य र परिचय (Objectives & Intro)',
                        content: '${lp.objectives}\n• ${steps[0]}',
                        icon: Icons.track_changes_rounded,
                        tone: ErpTone.purple,
                      ),
                      ErpAcademicStep(
                        stepBadge: 'Step 2',
                        stepSubtitle: 'Demo & Lab',
                        nepaliAndEnglishTitle:
                            'प्रदर्शन र अभ्यास (Demo 30m + Practice 60m)',
                        content: '${steps[1]}\n${steps[2]}',
                        icon: Icons.play_circle_fill_rounded,
                        tone: ErpTone.info,
                      ),
                      ErpAcademicStep(
                        stepBadge: 'Step 3',
                        stepSubtitle: 'Assessment',
                        nepaliAndEnglishTitle:
                            'मूल्याङ्कन (Assessment & Check 15m)',
                        content:
                            '${lp.assessmentMethod ?? 'Direct Observation'}\n• ${steps[3]}',
                        icon: Icons.fact_check_rounded,
                        tone: ErpTone.success,
                      ),
                      ErpAcademicStep(
                        stepBadge: 'Step 4',
                        stepSubtitle: 'Aids & HW',
                        nepaliAndEnglishTitle:
                            'सामग्री र गृहकार्य (Materials & Homework)',
                        content:
                            'Materials: ${lp.materialsNeeded ?? 'Standard Tools'}',
                        secondaryTitle: 'Homework / Practice',
                        secondaryContent: lp.homework,
                        icon: Icons.flag_rounded,
                        tone: ErpTone.warning,
                      ),
                    ],
                    editButtonLabel: 'Edit Lesson Plan',
                    onEdit: () => _openLessonPlanForm(existing: lp),
                    onDelete: () => _deleteLessonPlan(lp),
                  ),
                  onEdit: () => _openLessonPlanForm(existing: lp),
                  onDelete: () => _deleteLessonPlan(lp),
                  onOpenLogBook: () {
                    setState(() => _stage = 3);
                    _openLogBookForm(
                      prefillWorkPlan: wp,
                      prefillLesson: lp,
                    );
                  },
                );
              }),
        ],
      );
    }

    // ------------------------------------------------------------------------
    // STAGE 3: 4. DAILY CLASS & LAB LOG BOOK (EXACT IMAGE 3!)
    // ------------------------------------------------------------------------
    if (_stage == 3) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
        children: [
          if (logBooks.isEmpty)
            ErpEmptyState(
              icon: Icons.auto_stories_outlined,
              title: 'No Daily Class & Lab Logs Yet',
              subtitle:
                  'Record daily theory & practical hours, auto-synced trainee participation, materials used, and lab evidence photos.',
              actionLabel: 'Add Daily Log Book',
              onAction: () => _openLogBookForm(),
            )
          else
            for (final lb in logBooks)
              Builder(builder: (_) {
                final syl = _resolveModuleForLog(lb);
                final lbGrp =
                    _groups.where((g) => g.id == lb.groupId).firstOrNull ??
                        group;
                final bs = NepaliDateHelper.toBsShort(lb.deliveryDate);
                final attFallback =
                    _computeAttendanceCounts(lb.groupId, lb.deliveryDate);
                final pres = lb.totalStudents > 0
                    ? lb.presentCount
                    : attFallback.$1;
                final tot = lb.totalStudents > 0
                    ? lb.totalStudents
                    : (attFallback.$2 > 0 ? attFallback.$2 : 20);
                final pct =
                    tot > 0 ? ((pres / tot) * 100).round().clamp(0, 100) : 100;
                final unitBadge =
                    syl != null ? 'Unit ${syl.unitNo}' : 'Unit 1';
                final unitTitle = syl?.title ?? lb.topicsCovered;

                final remarksTile = CtevtTileSpec(
                  label: 'Remarks',
                  icon: Icons.chat_outlined,
                  lightBg: const Color(0xFFF5F3FF),
                  lightBorder: const Color(0xFFDDD6FE),
                  accentColor: const Color(0xFF6D28D9),
                  popupTitle: 'Trainer Remarks',
                  popupBody: lb.cleanRemarks.isNotEmpty
                      ? lb.cleanRemarks
                      : 'Session delivered smoothly according to CTEVT plan.',
                );

                return CtevtLogBookRefCard(
                  codePill: lb.shortCode,
                  isDelivered: lb.isDelivered,
                  unitBadge: unitBadge,
                  unitTitle: unitTitle,
                  bsDate: bs,
                  durationText: '${lb.durationHours.toStringAsFixed(1)} hrs',
                  shiftLabel:
                      'Shift ${lb.shift.isNotEmpty ? lb.shift : (lbGrp?.shift ?? 'A')}',
                  sessionText: lb.sessionLabel.isNotEmpty
                      ? 'Session ${lb.sessionLabel.replaceAll(' ', '')}'
                      : 'Delivered',
                  fiveTiles: [
                    CtevtTileSpec(
                      label: 'Theory',
                      subValue: '${lb.theoryHours.toStringAsFixed(1)}h ✓',
                      showCornerChevron: false,
                      icon: Icons.menu_book_rounded,
                      lightBg: const Color(0xFFF5F3FF),
                      lightBorder: const Color(0xFFDDD6FE),
                      accentColor: const Color(0xFF6D28D9),
                      popupTitle:
                          'Theory Completed (${lb.theoryHours.toStringAsFixed(1)} hrs)',
                      popupBody: lb.topicsCovered,
                    ),
                    CtevtTileSpec(
                      label: 'Practical',
                      subValue: '${lb.practicalHours.toStringAsFixed(1)}h ✓',
                      showCornerChevron: false,
                      icon: Icons.science_outlined,
                      lightBg: const Color(0xFFECFDF5),
                      lightBorder: const Color(0xFFA7F3D0),
                      accentColor: const Color(0xFF059669),
                      popupTitle:
                          'Practical Completed (${lb.practicalHours.toStringAsFixed(1)} hrs)',
                      popupBody: (lb.skillsLearned != null &&
                              lb.skillsLearned!.trim().isNotEmpty)
                          ? lb.skillsLearned!
                          : lb.topicsCovered,
                    ),
                    CtevtTileSpec(
                      label: 'Participation',
                      subValue: '$pres/$tot',
                      showCornerChevron: false,
                      icon: Icons.groups_rounded,
                      lightBg: const Color(0xFFEFF6FF),
                      lightBorder: const Color(0xFFBFDBFE),
                      accentColor: const Color(0xFF2563EB),
                      popupTitle: 'Student Participation ($pct%)',
                      popupBody:
                          'Present Trainees: $pres / $tot ($pct% Attendance)\nBatch: ${lbGrp?.groupCode ?? 'Batch'} • Date: $bs BS (${lb.deliveryDate})',
                    ),
                    CtevtTileSpec(
                      label: 'Materials',
                      subValue: 'Used',
                      showCornerChevron: false,
                      icon: Icons.inventory_2_outlined,
                      lightBg: const Color(0xFFFFFBEB),
                      lightBorder: const Color(0xFFFDE68A),
                      accentColor: const Color(0xFFEA580C),
                      popupTitle: 'Materials & Tools Used',
                      popupBody: (lb.materialsUsed != null &&
                              lb.materialsUsed!.trim().isNotEmpty)
                          ? lb.materialsUsed!
                          : (syl?.toolsAndMaterials ??
                              'Standard lab tools & consumables'),
                    ),
                    CtevtTileSpec(
                      label: 'Evidence',
                      subValue: lb.evidenceUrls.isEmpty
                          ? 'Add'
                          : '${lb.evidenceUrls.length} Photo',
                      showCornerChevron: false,
                      icon: Icons.photo_camera_outlined,
                      lightBg: const Color(0xFFFDF4FF),
                      lightBorder: const Color(0xFFF5D0FE),
                      accentColor: const Color(0xFF9333EA),
                      popupTitle:
                          'Evidence / Lab Photos (${lb.evidenceUrls.length})',
                      popupBody: lb.evidenceUrls.isEmpty
                          ? 'No photos uploaded yet. Tap "Edit Details" below to upload from Camera or Gallery.'
                          : 'Tap any photo below to inspect full screen:',
                      photoUrls: lb.evidenceUrls,
                    ),
                  ],
                  onShowRemarks: () => showCtevtTileQuickSheet(
                    context,
                    tile: remarksTile,
                    unitSubtitle: '$unitBadge • $unitTitle',
                    onEdit: () => _openLogBookForm(existing: lb),
                  ),
                  onOpenEvaluation: () {
                    setState(() {
                      if (syl != null) _selectedSyllabusId = syl.id;
                      _stage = 4;
                    });
                  },
                  onView: () => showErpAcademicDetailSheet(
                    context,
                    screenTitle: 'Daily Class & Lab Log Book',
                    screenSubtitle: '${lb.shortCode} • $bs BS (${lb.deliveryDate})',
                    categoryPill: unitBadge,
                    heroTitle: unitTitle,
                    heroBadges: [
                      ErpStatusBadge(
                        label: lb.isDelivered ? 'Delivered ✓' : 'Draft',
                        tone:
                            lb.isDelivered ? ErpTone.success : ErpTone.warning,
                      ),
                      ErpStatusBadge(
                        label: '${lb.durationHours.toStringAsFixed(1)} hrs',
                        tone: ErpTone.purple,
                      ),
                      ErpStatusBadge(
                        label: 'Present: $pres/$tot ($pct%)',
                        tone: ErpTone.info,
                      ),
                    ],
                    steps: [
                      ErpAcademicStep(
                        stepBadge: 'Theory',
                        stepSubtitle: '${lb.theoryHours.toStringAsFixed(1)} hrs',
                        nepaliAndEnglishTitle:
                            'सैद्धान्तिक सम्पन्न (Theory Completed)',
                        content: lb.topicsCovered,
                        icon: Icons.menu_book_rounded,
                        tone: ErpTone.purple,
                      ),
                      ErpAcademicStep(
                        stepBadge: 'Practical',
                        stepSubtitle:
                            '${lb.practicalHours.toStringAsFixed(1)} hrs',
                        nepaliAndEnglishTitle:
                            'प्रयोगात्मक सम्पन्न (Practical Completed)',
                        content: lb.skillsLearned ?? lb.topicsCovered,
                        secondaryTitle: 'Materials Used',
                        secondaryContent: lb.materialsUsed,
                        icon: Icons.science_outlined,
                        tone: ErpTone.success,
                      ),
                      ErpAcademicStep(
                        stepBadge: 'Remarks',
                        stepSubtitle: '$pct% Present',
                        nepaliAndEnglishTitle:
                            'सहभागिता र प्रशिक्षक टिप्पणी (Participation & Remarks)',
                        content:
                            'Participation: $pres / $tot Trainees ($pct%)\n${lb.cleanRemarks}',
                        icon: Icons.chat_rounded,
                        tone: ErpTone.info,
                      ),
                    ],
                    editButtonLabel: 'Edit Log Book',
                    onEdit: () => _openLogBookForm(existing: lb),
                    onDelete: () => _deleteLogBook(lb),
                  ),
                  onEdit: () => _openLogBookForm(existing: lb),
                  onDelete: () => _deleteLogBook(lb),
                );
              }),
        ],
      );
    }

    // ------------------------------------------------------------------------
    // STAGE 4: 5. COMPETENCY EVALUATION SCORECARD
    // ------------------------------------------------------------------------
    if (_stage == 4) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 90),
        children: [
          Row(
            children: [
              Text(
                '${evaluations.length} Evaluations Recorded',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: c.textSecondary,
                ),
              ),
              const Spacer(),
              FilledButton.tonalIcon(
                onPressed: _openBulkEvaluationSheet,
                icon: const Icon(Icons.bolt_rounded, size: 16),
                label: const Text('Bulk Score Batch',
                    style:
                        TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (evaluations.isEmpty)
            ErpEmptyState(
              icon: Icons.fact_check_outlined,
              title: 'No Competency Evaluations Yet',
              subtitle:
                  'Score Theory (/20) + Practical (/80), check performance criteria, or use "Bulk Score Batch" to score all trainees at once.',
              actionLabel: 'Bulk Score Batch',
              onAction: _openBulkEvaluationSheet,
            )
          else
            for (final ev in evaluations)
              Builder(builder: (_) {
                final st =
                    _students.where((s) => s.id == ev.studentId).firstOrNull;
                final syl =
                    _syllabi.where((s) => s.id == ev.syllabusId).firstOrNull;
                final critList = ev.criteriaChecked.isNotEmpty
                    ? ev.criteriaChecked
                    : (syl?.resolvedCriteriaList ?? const []);
                final isComp = ev.competencyStatus == 'Competent';

                return CtevtEvaluationRefCard(
                  codePill: ev.shortCode,
                  isCompetent: isComp,
                  studentName: st?.name ?? 'Trainee',
                  studentTgid: st?.tgid ?? 'TGID',
                  unitBadge: syl != null ? 'Unit ${syl.unitNo}' : 'Unit 1',
                  unitTitle: syl?.title ?? 'Module Competency Assessment',
                  theoryMarks: ev.theoryMarks,
                  practicalMarks: ev.practicalMarks,
                  totalMarks: ev.totalMarks,
                  grade: ev.grade,
                  fiveTiles: [
                    CtevtTileSpec(
                      label: 'Theory',
                      subValue: '${ev.theoryMarks.toStringAsFixed(0)}/20',
                      showCornerChevron: false,
                      icon: Icons.menu_book_rounded,
                      lightBg: const Color(0xFFF5F3FF),
                      lightBorder: const Color(0xFFDDD6FE),
                      accentColor: const Color(0xFF6D28D9),
                      popupTitle: 'Theory Evaluation (/20 Marks)',
                      popupBody:
                          'Scored ${ev.theoryMarks.toStringAsFixed(1)} out of 20 (${((ev.theoryMarks / 20) * 100).toStringAsFixed(0)}%).',
                    ),
                    CtevtTileSpec(
                      label: 'Practical',
                      subValue: '${ev.practicalMarks.toStringAsFixed(0)}/80',
                      showCornerChevron: false,
                      icon: Icons.science_outlined,
                      lightBg: const Color(0xFFECFDF5),
                      lightBorder: const Color(0xFFA7F3D0),
                      accentColor: const Color(0xFF059669),
                      popupTitle: 'Practical Evaluation (/80 Marks)',
                      popupBody:
                          'Scored ${ev.practicalMarks.toStringAsFixed(1)} out of 80 (${((ev.practicalMarks / 80) * 100).toStringAsFixed(0)}%).',
                    ),
                    CtevtTileSpec(
                      label: 'Criteria',
                      subValue: '${critList.length} Met',
                      showCornerChevron: false,
                      icon: Icons.checklist_rounded,
                      lightBg: const Color(0xFFEFF6FF),
                      lightBorder: const Color(0xFFBFDBFE),
                      accentColor: const Color(0xFF2563EB),
                      popupTitle: 'Performance Criteria Verified',
                      popupBody: 'Verified CTEVT performance rubric items:',
                      bulletItems: critList,
                    ),
                    CtevtTileSpec(
                      label: 'Grade',
                      subValue: '${ev.totalMarks.toStringAsFixed(0)}%',
                      showCornerChevron: false,
                      icon: Icons.workspace_premium_rounded,
                      lightBg: const Color(0xFFFFFBEB),
                      lightBorder: const Color(0xFFFDE68A),
                      accentColor: const Color(0xFFD97706),
                      popupTitle: 'Total Marks & CTEVT Grade',
                      popupBody:
                          'Total Score: ${ev.totalMarks.toStringAsFixed(1)} / 100\nGrade: ${ev.grade}\nCompetency Status: ${ev.competencyStatus}',
                    ),
                    CtevtTileSpec(
                      label: 'Remarks',
                      subValue: 'View',
                      showCornerChevron: false,
                      icon: Icons.rate_review_outlined,
                      lightBg: const Color(0xFFFDF2F8),
                      lightBorder: const Color(0xFFFBCFE8),
                      accentColor: const Color(0xFF9333EA),
                      popupTitle:
                          'Evaluator Remarks (${ev.evaluatorName ?? 'Trainer'})',
                      popupBody: ev.cleanRemarks.isNotEmpty
                          ? ev.cleanRemarks
                          : 'Competency evaluated per CTEVT standard.',
                    ),
                  ],
                  onView: () => _openEvaluationForm(existing: ev),
                  onEdit: () => _openEvaluationForm(existing: ev),
                  onDelete: () => _deleteEvaluation(ev),
                  onOpenProgress: () => setState(() => _stage = 5),
                );
              }),
        ],
      );
    }

    // ------------------------------------------------------------------------
    // STAGE 5: 6. TRAINING PROGRESS & FINAL ASSESSMENT REPORT
    // ------------------------------------------------------------------------
    final totalCourseHrs = course?.totalHours ?? 390;
    final batchLogs = _logBooks
        .where(
            (l) => _selectedGroupId == null || l.groupId == _selectedGroupId)
        .toList();
    final loggedHrs =
        batchLogs.fold<double>(0, (s, l) => s + l.durationHours).round();
    final loggedPracHrs =
        batchLogs.fold<double>(0, (s, l) => s + l.practicalHours).round();

    final avgTheoryPct = evaluations.isEmpty
        ? 0.0
        : (evaluations.fold<double>(0, (s, e) => s + e.theoryMarks) /
                (evaluations.length * 20.0)) *
            100.0;
    final avgPracPct = evaluations.isEmpty
        ? 0.0
        : (evaluations.fold<double>(0, (s, e) => s + e.practicalMarks) /
                (evaluations.length * 80.0)) *
            100.0;

    int completedModuleCount = 0;
    for (final m in modules) {
      final mHrs = batchLogs
          .where((l) => _resolveModuleForLog(l)?.id == m.id)
          .fold<double>(0, (s, l) => s + l.durationHours);
      if (mHrs >= m.resolvedTotalHours * 0.8) completedModuleCount++;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
      children: [
        // 2x2 Summary KPI Grid
        Row(
          children: [
            Expanded(
              child: _progressKpiTile(
                c,
                label: 'Module Completion',
                value: '$completedModuleCount / ${modules.length} Units',
                sub: '$loggedHrs / ${totalCourseHrs}h Logged',
                accent: const Color(0xFF4F46E5),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _progressKpiTile(
                c,
                label: 'Learning (Theory)',
                value: '${avgTheoryPct.toStringAsFixed(1)}%',
                sub: 'Avg Theory Mastery',
                accent: const Color(0xFF7C3AED),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _progressKpiTile(
                c,
                label: 'Practical Progress',
                value: '${loggedPracHrs}h Lab',
                sub: '${avgPracPct.toStringAsFixed(1)}% Practical Avg',
                accent: const Color(0xFF059669),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _progressKpiTile(
                c,
                label: 'Enrolled Trainees',
                value: '${batchStudents.length}',
                sub: 'Final Transcripts',
                accent: const Color(0xFFD97706),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Unit-by-Unit Curriculum Completion Bars
        if (modules.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: c.cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Unit-wise Curriculum Delivery Progress',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                for (final m in modules) ...[
                  Builder(builder: (_) {
                    final mHrs = batchLogs
                        .where((l) => _resolveModuleForLog(l)?.id == m.id)
                        .fold<double>(0, (s, l) => s + l.durationHours)
                        .round();
                    final tot = m.resolvedTotalHours;
                    final frac =
                        tot > 0 ? (mHrs / tot).clamp(0.0, 1.0) : 0.0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Unit ${m.unitNo}: ${m.title}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '$mHrs / ${tot}h (${(frac * 100).round()}%)',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF059669),
                                  fontFeatures: ErpTypography.tabular,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: frac,
                              minHeight: 6,
                              backgroundColor: c.subtleSurface,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                  Color(0xFF059669)),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),

        // Student Final Assessment Cards
        if (batchStudents.isEmpty)
          const ErpEmptyState(
            icon: Icons.school_outlined,
            title: 'No Trainees Found for Selected Filter',
            subtitle:
                'Enroll trainees into a batch to generate live CTEVT Training Progress & Final Assessment Report Cards.',
          )
        else
          for (final st in batchStudents)
            Builder(builder: (_) {
              final stuEvals =
                  _evaluations.where((e) => e.studentId == st.id).toList();
              final stuAtt =
                  _attendances.where((a) => a.studentId == st.id).toList();
              final attPct = stuAtt.isEmpty
                  ? 100.0
                  : ((stuAtt.where((a) => a.status == 'present').length +
                              stuAtt.where((a) => a.status == 'late').length *
                                  0.5) /
                          stuAtt.length) *
                      100.0;
              final stTheoryPct = stuEvals.isEmpty
                  ? 0.0
                  : (stuEvals.fold<double>(0, (s, e) => s + e.theoryMarks) /
                          (stuEvals.length * 20.0)) *
                      100.0;
              final stPracPct = stuEvals.isEmpty
                  ? 0.0
                  : (stuEvals.fold<double>(0, (s, e) => s + e.practicalMarks) /
                          (stuEvals.length * 80.0)) *
                      100.0;
              final stAvgTot = stuEvals.isEmpty
                  ? 0.0
                  : stuEvals.fold<double>(0, (s, e) => s + e.totalMarks) /
                      stuEvals.length;
              final stGrade = stuEvals.isEmpty
                  ? 'In Progress'
                  : (stAvgTot >= 80
                      ? 'Distinction • ${stAvgTot.round()}%'
                      : (stAvgTot >= 65
                          ? 'First Div • ${stAvgTot.round()}%'
                          : 'Competent • ${stAvgTot.round()}%'));
              final compUnits = stuEvals
                  .where((e) => e.mastered || e.totalMarks >= 50)
                  .length;
              final ojt =
                  _ojts.where((o) => o.studentId == st.id).firstOrNull;
              final stGrp =
                  _groups.where((g) => g.id == st.groupId).firstOrNull ?? group;
              final stCrs = _courses
                      .where((x) => x.id == stGrp?.courseId)
                      .firstOrNull ??
                  course;
              final certReady = attPct >= 80 &&
                  modules.isNotEmpty &&
                  compUnits >= modules.length;

              void openReport() => _showFinalAssessmentTranscript(
                    student: st,
                    group: stGrp,
                    course: stCrs,
                    modules: modules,
                    studentEvals: stuEvals,
                    attPct: attPct,
                    loggedHrs: loggedHrs,
                    totalCourseHrs: totalCourseHrs,
                    ojt: ojt,
                  );

              return CtevtTrainingProgressRefCard(
                codePill:
                    'TP-${st.tgid.replaceAll(RegExp(r'[^0-9]'), '').padLeft(3, '0')}',
                isCertificateReady: certReady,
                studentName: st.name,
                studentTgid: st.tgid,
                courseTitle: stCrs?.title ?? 'CTEVT Vocational Course',
                batchLabel: stGrp?.groupCode ?? 'Batch',
                gradeBadge: stGrade,
                completedUnits: compUnits,
                totalUnits: modules.length,
                avgTheoryPct: stTheoryPct,
                avgPracticalPct: stPracPct,
                attendancePct: attPct,
                loggedHours: loggedHrs,
                totalCourseHours: totalCourseHrs,
                fiveTiles: [
                  CtevtTileSpec(
                    label: 'Modules',
                    subValue: '$compUnits/${modules.length}',
                    showCornerChevron: false,
                    icon: Icons.layers_rounded,
                    lightBg: const Color(0xFFF5F3FF),
                    lightBorder: const Color(0xFFDDD6FE),
                    accentColor: const Color(0xFF6D28D9),
                    popupTitle: 'Module Completion (${st.name})',
                    popupBody:
                        '$compUnits of ${modules.length} Curriculum Modules mastered.\nLogged Batch Hours: $loggedHrs / $totalCourseHrs hrs.',
                  ),
                  CtevtTileSpec(
                    label: 'Learning',
                    subValue: '${stTheoryPct.round()}%',
                    showCornerChevron: false,
                    icon: Icons.track_changes_rounded,
                    lightBg: const Color(0xFFEFF6FF),
                    lightBorder: const Color(0xFFBFDBFE),
                    accentColor: const Color(0xFF2563EB),
                    popupTitle: 'Learning Achievement (Theory)',
                    popupBody:
                        'Average Theory Score: ${stTheoryPct.toStringAsFixed(1)}% across ${stuEvals.length} evaluated units.',
                  ),
                  CtevtTileSpec(
                    label: 'Practical',
                    subValue: '${stPracPct.round()}%',
                    showCornerChevron: false,
                    icon: Icons.science_outlined,
                    lightBg: const Color(0xFFECFDF5),
                    lightBorder: const Color(0xFFA7F3D0),
                    accentColor: const Color(0xFF059669),
                    popupTitle: 'Practical Lab Progress',
                    popupBody:
                        'Average Practical Competency: ${stPracPct.toStringAsFixed(1)}% • Attendance: ${attPct.toStringAsFixed(1)}%.',
                  ),
                  CtevtTileSpec(
                    label: 'OJT',
                    subValue: ojt?.status ?? 'Pending',
                    showCornerChevron: false,
                    icon: Icons.work_outline_rounded,
                    lightBg: const Color(0xFFFFFBEB),
                    lightBorder: const Color(0xFFFDE68A),
                    accentColor: const Color(0xFFD97706),
                    popupTitle: 'Industry OJT Status',
                    popupBody: ojt != null
                        ? 'Status: ${ojt.status}\nPeriod: ${ojt.startDate} to ${ojt.endDate}\nSupervisor: ${ojt.relatedPerson ?? 'Assigned'}'
                        : 'Industry OJT deployment scheduled after classroom completion.',
                  ),
                  CtevtTileSpec(
                    label: 'Report',
                    subValue: certReady ? 'Ready ✓' : 'Open',
                    showCornerChevron: false,
                    icon: Icons.workspace_premium_rounded,
                    lightBg: const Color(0xFFFDF2F8),
                    lightBorder: const Color(0xFFFBCFE8),
                    accentColor: const Color(0xFF9333EA),
                    popupTitle: 'Final Assessment Report',
                    popupBody: '',
                    onCustomTap: openReport,
                  ),
                ],
                onViewFinalReport: openReport,
                onOpenUnits: () => setState(() => _stage = 0),
                onOpenMarks: () => _openEvaluationForm(prefillStudent: st),
              );
            }),
      ],
    );
  }

  Widget _darkMetricBox(String label, String val, Color valueColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                color: Colors.white70,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              val,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
                color: valueColor,
                fontFeatures: ErpTypography.tabular,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _progressKpiTile(
    ErpColors c, {
    required String label,
    required String value,
    required String sub,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11.2,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w900,
              color: c.textPrimary,
              fontFeatures: ErpTypography.tabular,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: c.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _HubGoldWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFF5B700)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(0, size.height)
      ..quadraticBezierTo(
          size.width * 0.45, size.height * 0.95, size.width * 0.72, size.height * 0.38)
      ..quadraticBezierTo(
          size.width * 0.88, size.height * 0.08, size.width, size.height * 0.14)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
