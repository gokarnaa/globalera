import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../theme/erp_tokens.dart';
import '../utils/nepali_date_helper.dart';
import '../widgets/erp_academic_cards.dart';
import '../widgets/erp_entity_card.dart';

// 1. CTEVT DAILY LOG BOOK (Premium Ribbon Card + Step 1–4 Detail View + Sectioned Form)
class CtevtLogBookScreen extends StatefulWidget {
  final AppSettings settings;
  final String? filterTrainerId;
  const CtevtLogBookScreen({
    super.key,
    required this.settings,
    this.filterTrainerId,
  });

  @override
  State<CtevtLogBookScreen> createState() => _CtevtLogBookScreenState();
}

class _CtevtLogBookScreenState extends State<CtevtLogBookScreen> {
  bool _loading = true;
  List<TrainingGroupModel> _groups = [];
  List<LessonPlanModel> _lessonPlans = [];
  List<LogBookModel> _logs = [];
  String? _selectedGroupId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      widget.settings.api.fetchGroups(),
      widget.settings.api.fetchLessonPlans(),
      widget.settings.api.fetchLogBooks(),
    ]);
    final allGroups = res[0] as List<TrainingGroupModel>;
    final groups = (widget.filterTrainerId != null &&
            widget.filterTrainerId!.isNotEmpty)
        ? allGroups
            .where((g) => g.trainerId == widget.filterTrainerId)
            .toList()
        : allGroups;
    if (!mounted) return;
    setState(() {
      _groups = groups;
      _lessonPlans = res[1] as List<LessonPlanModel>;
      _logs = res[2] as List<LogBookModel>;
      _loading = false;
    });
  }

  Future<void> _updateLogDeliveryStatus(
      LogBookModel lb, bool delivered) async {
    await widget.settings.api.upsertLogBook(LogBookModel(
      id: lb.id,
      lessonPlanId: lb.lessonPlanId,
      groupId: lb.groupId,
      deliveryDate: lb.deliveryDate,
      topicsCovered: lb.topicsCovered,
      materialsUsed: lb.materialsUsed,
      skillsLearned: lb.skillsLearned,
      actualHours: lb.actualHours,
      isDelivered: delivered,
      trainerNotes: lb.trainerNotes,
    ));
    _load();
  }

  Future<void> _openLogForm([LogBookModel? existing]) async {
    String? groupId = existing?.groupId ??
        _selectedGroupId ??
        (_groups.isNotEmpty ? _groups.first.id : null);
    String? lessonPlanId = existing?.lessonPlanId;
    final topicsCtrl =
        TextEditingController(text: existing?.topicsCovered ?? '');
    final skillsCtrl =
        TextEditingController(text: existing?.skillsLearned ?? '');
    final materialsCtrl =
        TextEditingController(text: existing?.materialsUsed ?? '');
    final hoursCtrl =
        TextEditingController(text: '${existing?.actualHours ?? 2}');
    final notesCtrl = TextEditingController(
      text: existing?.trainerNotes ??
          'All enrolled trainees attended and actively participated in practical execution.',
    );
    bool isDelivered = existing?.isDelivered ?? true;
    DateTime picked =
        DateTime.tryParse(existing?.deliveryDate ?? '') ?? DateTime.now();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final batchLessons = _lessonPlans
              .where((lp) => groupId == null || lp.groupId == groupId)
              .toList();
          final validLpId = batchLessons.any((lp) => lp.id == lessonPlanId)
              ? lessonPlanId
              : null;
          final grp = _groups.where((g) => g.id == groupId).firstOrNull;

          return ErpFormSheetShell(
            title: existing == null
                ? 'Add CTEVT Daily Log Book'
                : 'Edit Daily Log Book',
            subtitle: grp != null
                ? '${grp.groupCode} (Shift ${grp.shift}) • Instructional Delivery Log'
                : 'Daily Class & Lab Execution Log',
            icon: Icons.auto_stories_rounded,
            primaryLabel: existing == null ? 'Save Log Entry' : 'Update Log',
            onDelete: existing != null ? () => _deleteLog(existing) : null,
            onSave: () async {
              if (topicsCtrl.text.trim().isEmpty) return;
              await widget.settings.api.upsertLogBook(LogBookModel(
                id: existing?.id ??
                    'LOG-${DateTime.now().millisecondsSinceEpoch}',
                lessonPlanId: lessonPlanId,
                groupId: groupId,
                deliveryDate: picked.toIso8601String().substring(0, 10),
                topicsCovered: topicsCtrl.text.trim(),
                skillsLearned: skillsCtrl.text.trim(),
                materialsUsed: materialsCtrl.text.trim(),
                actualHours: int.tryParse(hoursCtrl.text.trim()) ?? 2,
                isDelivered: isDelivered,
                trainerNotes: notesCtrl.text.trim(),
              ));
              if (ctx.mounted) Navigator.pop(ctx);
              _load();
            },
            children: [
              ErpFormSectionCard(
                title: 'Batch & Lesson Plan Link',
                icon: Icons.layers_rounded,
                children: [
                  if (_groups.isNotEmpty) ...[
                    DropdownButtonFormField<String?>(
                      initialValue: _groups.any((g) => g.id == groupId)
                          ? groupId
                          : null,
                      decoration:
                          const InputDecoration(labelText: 'Training Batch *'),
                      items: _groups
                          .map((g) => DropdownMenuItem<String?>(
                                value: g.id,
                                child:
                                    Text('${g.groupCode} (Shift ${g.shift})'),
                              ))
                          .toList(),
                      onChanged: (v) => setSheet(() {
                        groupId = v;
                        lessonPlanId = null;
                      }),
                    ),
                    const SizedBox(height: 10),
                  ],
                  DropdownButtonFormField<String?>(
                    initialValue: validLpId,
                    decoration: const InputDecoration(
                        labelText: 'Link Lesson Plan (Auto-fills Topics)'),
                    items: [
                      const DropdownMenuItem<String?>(
                          value: null, child: Text('Manual / No Lesson Plan')),
                      ...batchLessons.map((lp) => DropdownMenuItem<String?>(
                            value: lp.id,
                            child: Text(lp.objectives,
                                overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (v) {
                      final pickedLp =
                          batchLessons.where((x) => x.id == v).firstOrNull;
                      setSheet(() {
                        lessonPlanId = v;
                        if (pickedLp != null) {
                          if (topicsCtrl.text.trim().isEmpty) {
                            topicsCtrl.text = pickedLp.objectives;
                          }
                          if (materialsCtrl.text.trim().isEmpty &&
                              pickedLp.materialsNeeded != null) {
                            materialsCtrl.text = pickedLp.materialsNeeded!;
                          }
                        }
                      });
                    },
                  ),
                ],
              ),
              ErpFormSectionCard(
                title: 'Delivery Schedule',
                icon: Icons.calendar_month_rounded,
                tone: ErpTone.info,
                children: [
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
                            NepaliDateHelper.formatDualDate(picked),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: hoursCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Hours *', suffixText: 'hrs'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              ErpFormSectionCard(
                title: 'Delivered Content & Practical Execution',
                icon: Icons.menu_book_rounded,
                tone: ErpTone.success,
                children: [
                  TextField(
                    controller: topicsCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                        labelText: 'Topics Covered (सिकाइएको विषय) *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: skillsCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        labelText: 'Practical Skills Learned (प्रयोगात्मक सीप)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: materialsCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Tools & Materials Used'),
                  ),
                ],
              ),
              ErpFormSectionCard(
                title: 'Status & Trainer Notes',
                icon: Icons.info_outline_rounded,
                tone: ErpTone.neutral,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Session Delivered Successfully',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    value: isDelivered,
                    onChanged: (v) => setSheet(() => isDelivered = v),
                  ),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Trainer Remarks'),
                  ),
                ],
              ),
              const ErpTipBanner(
                text:
                    'Tip: आज सिकाइएको मुख्य विषयवस्तु, प्रयोगात्मक सीप र प्रयोग गरिएका औजारहरू स्पष्ट उल्लेख गर्नुहोस्।',
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteLog(LogBookModel lb) async {
    final ok = await ErpConfirmDialog.confirmDelete(
      context,
      title: 'Delete Daily Log Entry?',
      itemName: lb.topicsCovered,
    );
    if (!ok) return;
    await widget.settings.api.deleteLogBook(lb.id);
    _load();
  }

  void _showLogDetail(
      LogBookModel lb, TrainingGroupModel? grp, LessonPlanModel? lp) {
    final bsDate = NepaliDateHelper.toBsShort(lb.deliveryDate);
    showErpAcademicDetailSheet(
      context,
      screenTitle: 'Daily Log Book – Detail',
      screenSubtitle: 'CTEVT Daily Instructional Delivery Record',
      categoryPill: grp != null ? 'Batch ${grp.groupCode}' : 'Daily Log',
      heroTitle: lb.topicsCovered,
      heroBadges: [
        ErpStatusBadge(
          label: lb.isDelivered ? 'Delivered ✓' : 'Draft',
          tone: lb.isDelivered ? ErpTone.success : ErpTone.warning,
        ),
        ErpStatusBadge(
          label: '${lb.actualHours} Hours',
          tone: ErpTone.purple,
          icon: Icons.access_time_rounded,
        ),
        if (lp != null)
          const ErpStatusBadge(
            label: 'Lesson Plan Linked ✓',
            tone: ErpTone.info,
            icon: Icons.link_rounded,
          ),
      ],
      summaryFields: [
        ErpCardField(
          label: 'Date',
          value: '$bsDate BS (${lb.deliveryDate})',
          icon: Icons.calendar_today_rounded,
        ),
        if (grp != null)
          ErpCardField(
            label: 'Shift',
            value: 'Shift ${grp.shift}',
            icon: Icons.groups_rounded,
          ),
      ],
      steps: [
        ErpAcademicStep(
          stepBadge: 'Step 1',
          stepSubtitle: 'Topics Covered',
          nepaliAndEnglishTitle: 'सिकाइएको विषयवस्तु (Topics Covered)',
          content: lb.topicsCovered,
          icon: Icons.auto_stories_rounded,
          tone: ErpTone.purple,
          filterCategory: 'Topics & Skills',
        ),
        if (lb.skillsLearned != null && lb.skillsLearned!.trim().isNotEmpty)
          ErpAcademicStep(
            stepBadge: 'Step 2',
            stepSubtitle: 'Practical Skills',
            nepaliAndEnglishTitle:
                'प्रयोगात्मक सीप अभ्यास (Practical Skills Learned)',
            content: lb.skillsLearned!,
            icon: Icons.precision_manufacturing_rounded,
            tone: ErpTone.success,
            filterCategory: 'Topics & Skills',
          ),
        if (lb.materialsUsed != null && lb.materialsUsed!.trim().isNotEmpty)
          ErpAcademicStep(
            stepBadge: 'Step 3',
            stepSubtitle: 'Tools & Aids',
            nepaliAndEnglishTitle:
                'प्रयोग गरिएका औजार र सामग्री (Materials Used)',
            content: lb.materialsUsed!,
            icon: Icons.handyman_rounded,
            tone: ErpTone.info,
            filterCategory: 'Materials & Notes',
          ),
        if ((lb.trainerNotes != null && lb.trainerNotes!.trim().isNotEmpty) ||
            lp != null)
          ErpAcademicStep(
            stepBadge: 'Step 4',
            stepSubtitle: 'Remarks & Link',
            nepaliAndEnglishTitle: 'प्रशिक्षक टिप्पणी (Trainer Remarks)',
            content: (lb.trainerNotes != null &&
                    lb.trainerNotes!.trim().isNotEmpty)
                ? lb.trainerNotes!
                : 'Session completed according to schedule.',
            secondaryTitle:
                lp != null ? 'Linked CTEVT Lesson Plan Objective' : null,
            secondaryContent: lp?.objectives,
            icon: Icons.flag_rounded,
            tone: ErpTone.warning,
            filterCategory: 'Materials & Notes',
          ),
      ],
      editButtonLabel: 'Edit Log Book',
      onEdit: () => _openLogForm(lb),
      onDelete: () => _deleteLog(lb),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trainerGroupIds = _groups.map((g) => g.id).toSet();
    final scopedLogs = (widget.filterTrainerId != null &&
            widget.filterTrainerId!.isNotEmpty)
        ? _logs
            .where(
                (l) => l.groupId != null && trainerGroupIds.contains(l.groupId))
            .toList()
        : _logs;
    final visibleLogs = _selectedGroupId == null
        ? scopedLogs
        : scopedLogs.where((l) => l.groupId == _selectedGroupId).toList();
    final totalHours =
        visibleLogs.fold<int>(0, (sum, item) => sum + item.actualHours);
    final linkedCount = visibleLogs
        .where((l) => l.lessonPlanId != null && l.lessonPlanId!.isNotEmpty)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Text('CTEVT Daily Log Book (${visibleLogs.length})'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openLogForm(),
        icon: const Icon(Icons.note_add_rounded),
        label: const Text('Add Log'),
      ),
      body: Column(
        children: [
          ErpKpiStrip(
            items: [
              ErpKpiItem(
                label: 'Log Entries',
                value: '${visibleLogs.length}',
                icon: Icons.auto_stories_rounded,
                tone: ErpTone.brand,
              ),
              ErpKpiItem(
                label: 'Delivered Hrs',
                value: '${totalHours}h',
                icon: Icons.timer_rounded,
                tone: ErpTone.success,
              ),
              ErpKpiItem(
                label: 'Plan Linked',
                value: '$linkedCount',
                icon: Icons.link_rounded,
                tone: ErpTone.purple,
              ),
            ],
          ),
          if (_groups.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: DropdownButtonFormField<String?>(
                initialValue: _selectedGroupId,
                decoration: const InputDecoration(labelText: 'Filter by Batch'),
                items: [
                  const DropdownMenuItem<String?>(
                      value: null, child: Text('All Batches')),
                  ..._groups.map((g) => DropdownMenuItem<String?>(
                        value: g.id,
                        child: Text('${g.groupCode} (Shift ${g.shift})'),
                      )),
                ],
                onChanged: (v) => setState(() => _selectedGroupId = v),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : visibleLogs.isEmpty
                      ? ErpEmptyState(
                          icon: Icons.auto_stories_outlined,
                          title: 'No Daily Log Book Entries Yet',
                          subtitle:
                              'Record daily topics covered, practical skills learned, and tools used per CTEVT standards.',
                          actionLabel: 'Add First Log Entry',
                          onAction: () => _openLogForm(),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                          itemCount: visibleLogs.length,
                          itemBuilder: (_, i) {
                            final lb = visibleLogs[i];
                            final grp = _groups
                                .where((g) => g.id == lb.groupId)
                                .firstOrNull;
                            final lp = _lessonPlans
                                .where((p) => p.id == lb.lessonPlanId)
                                .firstOrNull;
                            final bs =
                                NepaliDateHelper.toBsShort(lb.deliveryDate);
                            final dt = DateTime.tryParse(lb.deliveryDate);
                            final dayStr = dt != null
                                ? '${DateFormat('EEEE').format(dt)} • ${lb.deliveryDate}'
                                : lb.deliveryDate;

                            return ErpWorkPlanCard(
                              dateTitle: '$bs BS',
                              daySubtitle: dayStr,
                              hoursLabel: '${lb.actualHours} hrs',
                              statusLabel:
                                  lb.isDelivered ? 'Delivered' : 'Draft',
                              statusTone: lb.isDelivered
                                  ? ErpTone.success
                                  : ErpTone.warning,
                              statusOptions: const ['Delivered', 'Draft'],
                              onStatusChanged: (st) =>
                                  _updateLogDeliveryStatus(
                                      lb, st == 'Delivered'),
                              ribbonBadge: grp?.groupCode ?? 'Daily Log',
                              ribbonIcon: Icons.auto_stories_rounded,
                              unitTitle: lb.topicsCovered,
                              primaryStripLabel: 'Skills',
                              primaryStripIcon:
                                  Icons.precision_manufacturing_rounded,
                              primaryStripText: (lb.skillsLearned != null &&
                                      lb.skillsLearned!.trim().isNotEmpty)
                                  ? lb.skillsLearned!
                                  : lb.topicsCovered,
                              primaryStripTone: ErpTone.success,
                              secondaryStripLabel: 'Materials',
                              secondaryStripIcon: Icons.handyman_rounded,
                              secondaryStripText: (lb.materialsUsed != null &&
                                      lb.materialsUsed!.trim().isNotEmpty)
                                  ? lb.materialsUsed!
                                  : (lb.trainerNotes ??
                                      'Standard Workshop Tools'),
                              secondaryStripTone: ErpTone.purple,
                              footerPillText:
                                  lp != null ? 'Plan Linked ✓' : 'Manual Log',
                              footerMetricLabel: 'Delivered',
                              footerMetricValue: '${lb.actualHours} hrs',
                              onView: () => _showLogDetail(lb, grp, lp),
                              onEdit: () => _openLogForm(lb),
                              onDelete: () => _deleteLog(lb),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}

// 2. WORK PLAN & CTEVT SYLLABUS (100% Reference #1, #3 & #4 Design!)
class WorkPlanSyllabusScreen extends StatefulWidget {
  final AppSettings settings;
  const WorkPlanSyllabusScreen({super.key, required this.settings});

  @override
  State<WorkPlanSyllabusScreen> createState() => _WorkPlanSyllabusScreenState();
}

class _WorkPlanSyllabusScreenState extends State<WorkPlanSyllabusScreen> {
  bool _loading = true;
  List<WorkPlanModel> _plans = [];
  List<SyllabusModel> _syllabi = [];
  List<CourseModel> _courses = [];
  List<TrainingGroupModel> _groups = [];
  String? _selectedGroupId;
  String? _selectedCourseId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      widget.settings.api.fetchWorkPlans(),
      widget.settings.api.fetchSyllabi(),
      widget.settings.api.fetchCourses(),
      widget.settings.api.fetchGroups(),
    ]);
    if (!mounted) return;
    setState(() {
      _plans = res[0] as List<WorkPlanModel>;
      _syllabi = res[1] as List<SyllabusModel>;
      _courses = res[2] as List<CourseModel>;
      _groups = res[3] as List<TrainingGroupModel>;
      _loading = false;
    });
  }

  Future<void> _updatePlanStatus(WorkPlanModel wp, String nextStatus) async {
    await widget.settings.api.upsertWorkPlan(WorkPlanModel(
      id: wp.id,
      groupId: wp.groupId,
      syllabusId: wp.syllabusId,
      planDate: wp.planDate,
      dayName: wp.dayName,
      theoryAspect: wp.theoryAspect,
      practicalAspect: wp.practicalAspect,
      plannedHours: wp.plannedHours,
      status: nextStatus,
    ));
    _load();
  }

  Future<void> _duplicateWorkPlan(WorkPlanModel wp) async {
    final nextDt =
        (DateTime.tryParse(wp.planDate) ?? DateTime.now()).add(const Duration(days: 1));
    await widget.settings.api.upsertWorkPlan(WorkPlanModel(
      id: 'WP-${DateTime.now().millisecondsSinceEpoch}',
      groupId: wp.groupId,
      syllabusId: wp.syllabusId,
      planDate: nextDt.toIso8601String().substring(0, 10),
      dayName: DateFormat('EEEE').format(nextDt),
      theoryAspect: wp.theoryAspect,
      practicalAspect: wp.practicalAspect,
      plannedHours: wp.plannedHours,
      status: 'Pending',
    ));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Work Plan session duplicated!')),
      );
    }
    _load();
  }

  Future<void> _openWorkPlanForm([WorkPlanModel? existing]) async {
    String? groupId = existing?.groupId ??
        _selectedGroupId ??
        (_groups.isNotEmpty ? _groups.first.id : null);
    String? syllabusId = existing?.syllabusId;
    DateTime picked =
        DateTime.tryParse(existing?.planDate ?? '') ?? DateTime.now();
    final theoryCtrl = TextEditingController(text: existing?.theoryAspect ?? '');
    final practicalCtrl =
        TextEditingController(text: existing?.practicalAspect ?? '');
    final hoursCtrl =
        TextEditingController(text: '${existing?.plannedHours ?? 2}');
    String status = existing?.status ?? 'Pending';
    final checklist = <String>{
      if ((existing?.theoryAspect ?? '').isNotEmpty) 'Theory Defined',
      if ((existing?.practicalAspect ?? '').isNotEmpty) 'Practical Defined',
      'Time Allocated',
    };

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final grp = _groups.where((g) => g.id == groupId).firstOrNull;
          final crs = _courses.where((c) => c.id == grp?.courseId).firstOrNull;
          final courseSyllabi = grp?.courseId == null
              ? _syllabi
              : _syllabi.where((s) => s.courseId == grp!.courseId).toList();
          final validSylId =
              courseSyllabi.any((s) => s.id == syllabusId) ? syllabusId : null;
          final pickedSyl =
              courseSyllabi.where((s) => s.id == validSylId).firstOrNull;
          final unitSessions = validSylId == null
              ? 1
              : _plans.where((p) => p.syllabusId == validSylId).length +
                  (existing == null ? 1 : 0);

          return ErpFormSheetShell(
            title: existing == null ? 'Create Work Plan' : 'Edit Work Plan',
            subtitle:
                '${crs?.title ?? grp?.groupCode ?? 'CTEVT Course'} • Daily Class Execution Plan',
            icon: Icons.event_note_rounded,
            primaryLabel:
                existing == null ? 'Save Work Plan' : 'Update Work Plan',
            onDelete: existing != null
                ? () => _deleteWorkPlan(
                    existing, pickedSyl?.title ?? 'Work Plan Session')
                : null,
            onSave: () async {
              await widget.settings.api.upsertWorkPlan(WorkPlanModel(
                id: existing?.id ??
                    'WP-${DateTime.now().millisecondsSinceEpoch}',
                groupId: groupId,
                syllabusId: validSylId,
                planDate: picked.toIso8601String().substring(0, 10),
                dayName: DateFormat('EEEE').format(picked),
                theoryAspect: theoryCtrl.text.trim(),
                practicalAspect: practicalCtrl.text.trim(),
                plannedHours: int.tryParse(hoursCtrl.text.trim()) ?? 2,
                status: status,
              ));
              if (ctx.mounted) Navigator.pop(ctx);
              _load();
            },
            children: [
              // Unit Overview Summary Strip (Matches Reference #1)
              if (pickedSyl != null)
                ErpFormSectionCard(
                  title: 'Unit Overview',
                  icon: Icons.school_rounded,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        ErpStatusBadge(
                          label: 'Unit ${pickedSyl.unitNo}',
                          tone: ErpTone.purple,
                          icon: Icons.layers_rounded,
                        ),
                        ErpStatusBadge(
                          label: 'Total Hours: ${pickedSyl.totalHours} hrs',
                          tone: ErpTone.info,
                          icon: Icons.access_time_rounded,
                        ),
                        ErpStatusBadge(
                          label: 'Sessions: $unitSessions',
                          tone: ErpTone.success,
                          icon: Icons.format_list_numbered_rounded,
                        ),
                      ],
                    ),
                  ],
                ),

              ErpFormSectionCard(
                title: 'Lesson / Unit Information',
                icon: Icons.layers_rounded,
                children: [
                  if (_groups.isNotEmpty) ...[
                    DropdownButtonFormField<String?>(
                      initialValue: _groups.any((g) => g.id == groupId)
                          ? groupId
                          : null,
                      decoration:
                          const InputDecoration(labelText: 'Training Batch *'),
                      items: _groups
                          .map((g) => DropdownMenuItem<String?>(
                                value: g.id,
                                child:
                                    Text('${g.groupCode} (Shift ${g.shift})'),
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
                    initialValue: validSylId,
                    decoration:
                        const InputDecoration(labelText: 'Syllabus Unit *'),
                    items: [
                      const DropdownMenuItem<String?>(
                          value: null, child: Text('Select Syllabus Unit')),
                      ...courseSyllabi.map((s) => DropdownMenuItem<String?>(
                            value: s.id,
                            child: Text(
                                'Unit ${s.unitNo}: ${s.title} (${s.totalHours} hrs)',
                                overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (v) => setSheet(() => syllabusId = v),
                  ),
                ],
              ),

              ErpFormSectionCard(
                title: 'Plan Schedule',
                icon: Icons.calendar_month_rounded,
                tone: ErpTone.info,
                children: [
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
                            '${NepaliDateHelper.toBsShort(picked.toIso8601String())} BS • ${DateFormat('EEEE').format(picked)}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: hoursCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Planned *',
                            suffixText: 'hrs',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              ErpFormSectionCard(
                title: 'Lesson Content (Theory & Practical)',
                icon: Icons.menu_book_rounded,
                tone: ErpTone.brand,
                children: [
                  TextField(
                    controller: theoryCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Theoretical Aspect *',
                      hintText:
                          'Theoretical knowledge, safety rules & concepts...',
                      prefixIcon: Icon(Icons.menu_book_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: practicalCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Practical Aspect *',
                      hintText:
                          'Hands-on tool handling & lab execution tasks...',
                      prefixIcon: Icon(Icons.handyman_outlined),
                    ),
                  ),
                ],
              ),

              ErpFormSectionCard(
                title: 'Plan Focus Checklist & Delivery Status',
                icon: Icons.track_changes_rounded,
                tone: ErpTone.success,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      'Theory Defined',
                      'Practical Defined',
                      'Time Allocated',
                      'Tools Ready',
                      'Safety Included',
                    ]
                        .map(
                          (item) => FilterChip(
                            selected: checklist.contains(item),
                            label: Text(item,
                                style: const TextStyle(fontSize: 11.5)),
                            onSelected: (sel) => setSheet(() {
                              if (sel) {
                                checklist.add(item);
                              } else {
                                checklist.remove(item);
                              }
                            }),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration:
                        const InputDecoration(labelText: 'Delivery Status'),
                    items: ['Pending', 'Completed', 'Rescheduled']
                        .map(
                            (st) => DropdownMenuItem(value: st, child: Text(st)))
                        .toList(),
                    onChanged: (v) => setSheet(() => status = v ?? 'Pending'),
                  ),
                ],
              ),

              const ErpTipBanner(
                text:
                    'Tip: Theory मा सिकाउने विषय र Practical मा गर्ने अभ्यास स्पष्ट र संक्षिप्त रूपमा लेख्नुहोस्।',
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openSyllabusForm([SyllabusModel? existing]) async {
    String? courseId = existing?.courseId ??
        _selectedCourseId ??
        (_courses.isNotEmpty ? _courses.first.id : null);
    final existingUnits = _syllabi.where((s) => s.courseId == courseId).length;
    final unitCtrl =
        TextEditingController(text: '${existing?.unitNo ?? existingUnits + 1}');
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final theoryCtrl =
        TextEditingController(text: '${existing?.theoryHours ?? 10}');
    final practicalCtrl =
        TextEditingController(text: '${existing?.practicalHours ?? 30}');
    final outcomeCtrl =
        TextEditingController(text: existing?.learningOutcome ?? '');
    final toolsCtrl =
        TextEditingController(text: existing?.toolsAndMaterials ?? '');
    final assessCtrl =
        TextEditingController(text: existing?.assessmentCriteria ?? '');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final crs = _courses.where((c) => c.id == courseId).firstOrNull;
          return ErpFormSheetShell(
            title: existing == null
                ? 'Add CTEVT Syllabus Unit'
                : 'Edit Syllabus Unit',
            subtitle:
                '${crs?.title ?? 'CTEVT Curriculum'} • Unit Weightage & Competencies',
            icon: Icons.menu_book_rounded,
            primaryLabel:
                existing == null ? 'Save Syllabus Unit' : 'Update Unit',
            onDelete: existing != null ? () => _deleteSyllabus(existing) : null,
            onSave: () async {
              if (titleCtrl.text.trim().isEmpty) return;
              final th = int.tryParse(theoryCtrl.text.trim()) ?? 0;
              final pr = int.tryParse(practicalCtrl.text.trim()) ?? 0;
              await widget.settings.api.upsertSyllabus(SyllabusModel(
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
                assessmentCriteria: assessCtrl.text.trim(),
              ));
              if (ctx.mounted) Navigator.pop(ctx);
              _load();
            },
            children: [
              ErpFormSectionCard(
                title: 'Course & Unit Identity',
                icon: Icons.layers_rounded,
                children: [
                  if (_courses.isNotEmpty) ...[
                    DropdownButtonFormField<String?>(
                      initialValue: _courses.any((c) => c.id == courseId)
                          ? courseId
                          : null,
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
                  ],
                  Row(
                    children: [
                      SizedBox(
                        width: 90,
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
                          decoration:
                              const InputDecoration(labelText: 'Unit Title *'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              ErpFormSectionCard(
                title: 'CTEVT Hours Allocation (20% Theory / 80% Practical)',
                icon: Icons.schedule_rounded,
                tone: ErpTone.info,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: theoryCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Theory Hours', suffixText: 'hrs'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: practicalCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Practical Hours', suffixText: 'hrs'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              ErpFormSectionCard(
                title: 'Competency Outcomes, Tools & Assessment',
                icon: Icons.verified_outlined,
                tone: ErpTone.success,
                children: [
                  TextField(
                    controller: outcomeCtrl,
                    maxLines: 3,
                    decoration:
                        const InputDecoration(labelText: 'Learning Outcomes'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: toolsCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        labelText: 'Tools, Equipment & Materials'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: assessCtrl,
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Assessment Criteria'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteWorkPlan(WorkPlanModel wp, String label) async {
    final ok = await ErpConfirmDialog.confirmDelete(
      context,
      title: 'Delete Work Plan Session?',
      itemName: label,
    );
    if (!ok) return;
    await widget.settings.api.deleteWorkPlan(wp.id);
    _load();
  }

  Future<void> _deleteSyllabus(SyllabusModel s) async {
    final ok = await ErpConfirmDialog.confirmDelete(
      context,
      title: 'Delete Syllabus Unit?',
      itemName: 'Unit ${s.unitNo}: ${s.title}',
    );
    if (!ok) return;
    await widget.settings.api.deleteSyllabus(s.id);
    _load();
  }

  void _showWorkPlanDetail(
    WorkPlanModel wp,
    TrainingGroupModel? grp,
    SyllabusModel? syl,
    String sessionCounter,
  ) {
    final bs = NepaliDateHelper.toBsShort(wp.planDate);
    final unitTitle = syl != null
        ? 'Unit ${syl.unitNo}: ${syl.title}'
        : (wp.practicalAspect?.isNotEmpty == true
            ? wp.practicalAspect!
            : 'Daily Class Execution Plan');

    showErpAcademicDetailSheet(
      context,
      screenTitle: 'Work Plan – Detail',
      screenSubtitle: 'Daily Class Execution Plan',
      categoryPill: syl != null ? 'Unit ${syl.unitNo}' : 'Work Plan',
      heroTitle: unitTitle,
      heroBadges: [
        ErpStatusBadge(label: wp.status),
        ErpStatusBadge(
          label: '${wp.plannedHours} Hours',
          tone: ErpTone.purple,
          icon: Icons.access_time_rounded,
        ),
        ErpStatusBadge(
          label: sessionCounter,
          tone: ErpTone.info,
          icon: Icons.layers_rounded,
        ),
      ],
      summaryFields: [
        ErpCardField(
          label: 'Planned Date',
          value: '$bs BS (${wp.planDate} • ${wp.dayName})',
          icon: Icons.calendar_today_rounded,
        ),
        if (grp != null)
          ErpCardField(
            label: 'Batch',
            value: '${grp.groupCode} (Shift ${grp.shift})',
            icon: Icons.groups_rounded,
          ),
      ],
      steps: [
        ErpAcademicStep(
          stepBadge: 'Theory',
          stepSubtitle: 'Conceptual Plan',
          nepaliAndEnglishTitle: 'सैद्धान्तिक पक्ष (Theoretical Aspect)',
          content: (wp.theoryAspect != null && wp.theoryAspect!.trim().isNotEmpty)
              ? wp.theoryAspect!
              : 'Fundamental concepts and safety procedures for $unitTitle.',
          icon: Icons.menu_book_rounded,
          tone: ErpTone.purple,
          filterCategory: 'Theory & Practical',
        ),
        ErpAcademicStep(
          stepBadge: 'Practical',
          stepSubtitle: 'Hands-on Lab',
          nepaliAndEnglishTitle: 'प्रयोगात्मक अभ्यास (Practical Aspect)',
          content: (wp.practicalAspect != null &&
                  wp.practicalAspect!.trim().isNotEmpty)
              ? wp.practicalAspect!
              : 'Guided workshop tool handling and supervised practical execution.',
          icon: Icons.handyman_rounded,
          tone: ErpTone.success,
          filterCategory: 'Theory & Practical',
        ),
        if (syl != null)
          ErpAcademicStep(
            stepBadge: 'Unit ${syl.unitNo}',
            stepSubtitle: '${syl.totalHours}h Curriculum',
            nepaliAndEnglishTitle: 'पाठ्यक्रम सिकाइ उपलब्धि (Unit Outcomes)',
            content: (syl.learningOutcome != null &&
                    syl.learningOutcome!.trim().isNotEmpty)
                ? syl.learningOutcome!
                : syl.title,
            secondaryTitle: (syl.toolsAndMaterials != null &&
                    syl.toolsAndMaterials!.trim().isNotEmpty)
                ? 'Required Tools & Materials'
                : null,
            secondaryContent: syl.toolsAndMaterials,
            icon: Icons.school_rounded,
            tone: ErpTone.info,
            filterCategory: 'Syllabus Unit',
          ),
      ],
      editButtonLabel: 'Edit Work Plan',
      onEdit: () => _openWorkPlanForm(wp),
      onDuplicate: () => _duplicateWorkPlan(wp),
      onDelete: () => _deleteWorkPlan(wp, unitTitle),
    );
  }

  void _showSyllabusDetail(SyllabusModel s, CourseModel? course) {
    final total =
        s.totalHours > 0 ? s.totalHours : (s.theoryHours + s.practicalHours);
    showErpAcademicDetailSheet(
      context,
      screenTitle: 'CTEVT Syllabus – Detail',
      screenSubtitle: course?.title ?? 'CTEVT Vocational Curriculum',
      categoryPill: 'Unit ${s.unitNo}',
      heroTitle: s.title,
      heroBadges: [
        ErpStatusBadge(
          label: 'Total: $total hrs',
          tone: ErpTone.purple,
          icon: Icons.timer_outlined,
        ),
        ErpStatusBadge(
          label: 'Theory: ${s.theoryHours}h',
          tone: ErpTone.info,
          icon: Icons.menu_book_outlined,
        ),
        ErpStatusBadge(
          label: 'Practical: ${s.practicalHours}h',
          tone: ErpTone.success,
          icon: Icons.handyman_outlined,
        ),
      ],
      steps: [
        ErpAcademicStep(
          stepBadge: 'Step 1',
          stepSubtitle: 'Competencies',
          nepaliAndEnglishTitle: 'सिकाइ उपलब्धिहरू (Learning Outcomes)',
          content: (s.learningOutcome != null &&
                  s.learningOutcome!.trim().isNotEmpty)
              ? s.learningOutcome!
              : 'Trainees will achieve theoretical and practical mastery in ${s.title}.',
          icon: Icons.track_changes_rounded,
          tone: ErpTone.purple,
          filterCategory: 'Outcomes',
        ),
        if (s.toolsAndMaterials != null &&
            s.toolsAndMaterials!.trim().isNotEmpty)
          ErpAcademicStep(
            stepBadge: 'Step 2',
            stepSubtitle: 'Lab Equipment',
            nepaliAndEnglishTitle: 'औजार तथा सामग्री (Tools & Materials)',
            content: s.toolsAndMaterials!,
            icon: Icons.handyman_rounded,
            tone: ErpTone.info,
            filterCategory: 'Tools & Assessment',
          ),
        if (s.assessmentCriteria != null &&
            s.assessmentCriteria!.trim().isNotEmpty)
          ErpAcademicStep(
            stepBadge: 'Step 3',
            stepSubtitle: 'Verification',
            nepaliAndEnglishTitle: 'मूल्याङ्कन मापदण्ड (Assessment Criteria)',
            content: s.assessmentCriteria!,
            icon: Icons.fact_check_rounded,
            tone: ErpTone.success,
            filterCategory: 'Tools & Assessment',
          ),
      ],
      editButtonLabel: 'Edit Unit',
      onEdit: () => _openSyllabusForm(s),
      onDelete: () => _deleteSyllabus(s),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visiblePlans = _selectedGroupId == null
        ? _plans
        : _plans.where((p) => p.groupId == _selectedGroupId).toList();
    final completedPlans =
        visiblePlans.where((p) => p.status == 'Completed').length;
    final plannedHrs =
        visiblePlans.fold<int>(0, (sum, p) => sum + p.plannedHours);

    final visibleSyllabi = (_selectedCourseId == null
            ? _syllabi
            : _syllabi.where((s) => s.courseId == _selectedCourseId).toList())
      ..sort((a, b) => a.unitNo.compareTo(b.unitNo));
    final totalTheory =
        visibleSyllabi.fold<int>(0, (sum, s) => sum + s.theoryHours);
    final totalPrac =
        visibleSyllabi.fold<int>(0, (sum, s) => sum + s.practicalHours);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Work Plan & CTEVT Syllabus'),
          actions: [
            IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _load),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: 'Work Plan (${visiblePlans.length})'),
              Tab(text: 'Syllabus (${visibleSyllabi.length})'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  // TAB 1: WORK PLAN (Exact Reference #3 Ribbon Card!)
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: () => _openWorkPlanForm(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Session'),
                    ),
                    body: Column(
                      children: [
                        ErpKpiStrip(
                          items: [
                            ErpKpiItem(
                              label: 'Sessions',
                              value: '${visiblePlans.length}',
                              icon: Icons.event_note_rounded,
                              tone: ErpTone.purple,
                            ),
                            ErpKpiItem(
                              label: 'Completed',
                              value: '$completedPlans',
                              icon: Icons.task_alt_rounded,
                              tone: ErpTone.success,
                            ),
                            ErpKpiItem(
                              label: 'Planned Hrs',
                              value: '${plannedHrs}h',
                              icon: Icons.schedule_rounded,
                              tone: ErpTone.info,
                            ),
                          ],
                        ),
                        if (_groups.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                            child: DropdownButtonFormField<String?>(
                              initialValue: _selectedGroupId,
                              decoration: const InputDecoration(
                                  labelText: 'Filter by Training Batch'),
                              items: [
                                const DropdownMenuItem<String?>(
                                    value: null, child: Text('All Batches')),
                                ..._groups.map((g) => DropdownMenuItem<String?>(
                                      value: g.id,
                                      child: Text(
                                          '${g.groupCode} (Shift ${g.shift})'),
                                    )),
                              ],
                              onChanged: (v) =>
                                  setState(() => _selectedGroupId = v),
                            ),
                          ),
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: _load,
                            child: visiblePlans.isEmpty
                                ? ErpEmptyState(
                                    icon: Icons.event_note_outlined,
                                    title: 'No Work Plan Sessions Yet',
                                    subtitle:
                                        'Break down syllabus units into scheduled daily theory and practical sessions.',
                                    actionLabel: 'Add Session',
                                    onAction: () => _openWorkPlanForm(),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 4, 16, 92),
                                    itemCount: visiblePlans.length,
                                    itemBuilder: (_, i) {
                                      final wp = visiblePlans[i];
                                      final grp = _groups
                                          .where((g) => g.id == wp.groupId)
                                          .firstOrNull;
                                      final syl = _syllabi
                                          .where((s) => s.id == wp.syllabusId)
                                          .firstOrNull;
                                      final bs = NepaliDateHelper.toBsShort(
                                          wp.planDate);

                                      final sameUnitList = wp.syllabusId == null
                                          ? [wp]
                                          : visiblePlans
                                              .where((x) =>
                                                  x.syllabusId == wp.syllabusId)
                                              .toList();
                                      final pos = sameUnitList.indexOf(wp) + 1;
                                      final estTotal = syl != null &&
                                              wp.plannedHours > 0
                                          ? (syl.totalHours / wp.plannedHours)
                                              .ceil()
                                          : sameUnitList.length;
                                      final sessionText =
                                          '$pos / ${estTotal < pos ? pos : estTotal} Sessions';
                                      final unitHeading = syl?.title ??
                                          (wp.practicalAspect?.isNotEmpty ==
                                                  true
                                              ? wp.practicalAspect!
                                              : 'Daily Training Execution');

                                      return ErpWorkPlanCard(
                                        dateTitle: '${wp.planDate} ($bs BS)',
                                        daySubtitle: wp.dayName.isNotEmpty
                                            ? '${wp.dayName}${grp != null ? ' • ${grp.groupCode}' : ''}'
                                            : (grp?.groupCode ?? 'Class Day'),
                                        hoursLabel: '${wp.plannedHours} hrs',
                                        statusLabel: wp.status,
                                        statusOptions: const [
                                          'Pending',
                                          'Completed',
                                          'Rescheduled'
                                        ],
                                        onStatusChanged: (st) =>
                                            _updatePlanStatus(wp, st),
                                        ribbonBadge: syl != null
                                            ? 'Unit ${syl.unitNo}'
                                            : 'Session',
                                        unitTitle: unitHeading,
                                        primaryStripLabel: 'Theory',
                                        primaryStripIcon:
                                            Icons.menu_book_rounded,
                                        primaryStripText:
                                            (wp.theoryAspect != null &&
                                                    wp.theoryAspect!
                                                        .trim()
                                                        .isNotEmpty)
                                                ? wp.theoryAspect!
                                                : 'Fundamental theory & safety briefing',
                                        primaryStripTone: ErpTone.purple,
                                        secondaryStripLabel: 'Practical',
                                        secondaryStripIcon:
                                            Icons.handyman_rounded,
                                        secondaryStripText:
                                            (wp.practicalAspect != null &&
                                                    wp.practicalAspect!
                                                        .trim()
                                                        .isNotEmpty)
                                                ? wp.practicalAspect!
                                                : 'Hands-on practical skill execution',
                                        secondaryStripTone: ErpTone.success,
                                        footerPillText: sessionText,
                                        footerMetricLabel: 'Unit Hours',
                                        footerMetricValue: syl != null
                                            ? '${syl.totalHours} hrs'
                                            : '${wp.plannedHours} hrs',
                                        onView: () => _showWorkPlanDetail(
                                            wp, grp, syl, sessionText),
                                        onDuplicate: () =>
                                            _duplicateWorkPlan(wp),
                                        onEdit: () => _openWorkPlanForm(wp),
                                        onDelete: () =>
                                            _deleteWorkPlan(wp, unitHeading),
                                      );
                                    },
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // TAB 2: CTEVT SYLLABUS (Ribbon Unit Card!)
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: () => _openSyllabusForm(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Unit'),
                    ),
                    body: Column(
                      children: [
                        ErpKpiStrip(
                          items: [
                            ErpKpiItem(
                              label: 'Units',
                              value: '${visibleSyllabi.length}',
                              icon: Icons.view_module_rounded,
                              tone: ErpTone.purple,
                            ),
                            ErpKpiItem(
                              label: 'Theory',
                              value: '${totalTheory}h',
                              icon: Icons.menu_book_rounded,
                              tone: ErpTone.info,
                            ),
                            ErpKpiItem(
                              label: 'Practical',
                              value: '${totalPrac}h',
                              icon: Icons.precision_manufacturing_rounded,
                              tone: ErpTone.success,
                            ),
                          ],
                        ),
                        if (_courses.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                            child: DropdownButtonFormField<String?>(
                              initialValue: _selectedCourseId,
                              decoration: const InputDecoration(
                                  labelText: 'Filter by Course Curriculum'),
                              items: [
                                const DropdownMenuItem<String?>(
                                    value: null, child: Text('All Courses')),
                                ..._courses
                                    .map((c) => DropdownMenuItem<String?>(
                                          value: c.id,
                                          child: Text(c.title,
                                              overflow: TextOverflow.ellipsis),
                                        )),
                              ],
                              onChanged: (v) =>
                                  setState(() => _selectedCourseId = v),
                            ),
                          ),
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: _load,
                            child: visibleSyllabi.isEmpty
                                ? ErpEmptyState(
                                    icon: Icons.menu_book_outlined,
                                    title: 'No CTEVT Syllabus Units Found',
                                    subtitle:
                                        'Add unit-wise theory/practical hours, learning outcomes, and required tools.',
                                    actionLabel: 'Add Syllabus Unit',
                                    onAction: () => _openSyllabusForm(),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 4, 16, 92),
                                    itemCount: visibleSyllabi.length,
                                    itemBuilder: (_, i) {
                                      final s = visibleSyllabi[i];
                                      final crs = _courses
                                          .where((c) => c.id == s.courseId)
                                          .firstOrNull;
                                      final tot = s.totalHours > 0
                                          ? s.totalHours
                                          : (s.theoryHours + s.practicalHours);
                                      final pracPct = tot > 0
                                          ? ((s.practicalHours / tot) * 100)
                                              .round()
                                          : 80;

                                      return ErpWorkPlanCard(
                                        dateTitle:
                                            crs?.title ?? 'CTEVT Curriculum',
                                        daySubtitle:
                                            'Theory ${s.theoryHours}h + Practical ${s.practicalHours}h',
                                        hoursLabel: '$tot hrs',
                                        statusLabel: '$pracPct% Practical',
                                        statusTone: ErpTone.success,
                                        ribbonBadge: 'Unit ${s.unitNo}',
                                        unitTitle: s.title,
                                        primaryStripLabel: 'Outcomes',
                                        primaryStripIcon:
                                            Icons.track_changes_rounded,
                                        primaryStripText:
                                            (s.learningOutcome != null &&
                                                    s.learningOutcome!
                                                        .trim()
                                                        .isNotEmpty)
                                                ? s.learningOutcome!
                                                : 'Mastery of ${s.title}',
                                        primaryStripTone: ErpTone.purple,
                                        secondaryStripLabel: 'Tools',
                                        secondaryStripIcon:
                                            Icons.handyman_rounded,
                                        secondaryStripText:
                                            (s.toolsAndMaterials != null &&
                                                    s.toolsAndMaterials!
                                                        .trim()
                                                        .isNotEmpty)
                                                ? s.toolsAndMaterials!
                                                : (s.assessmentCriteria ??
                                                    'Standard CTEVT Lab Equipment'),
                                        secondaryStripTone: ErpTone.teal,
                                        footerPillText:
                                            'Theory: ${s.theoryHours}h',
                                        footerMetricLabel: 'Practical',
                                        footerMetricValue:
                                            '${s.practicalHours} hrs',
                                        onView: () =>
                                            _showSyllabusDetail(s, crs),
                                        onEdit: () => _openSyllabusForm(s),
                                        onDelete: () => _deleteSyllabus(s),
                                      );
                                    },
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

// 3. COMPETENCY EVALUATIONS MATRIX (Reference #2 Academic Card + Step Detail)
class CompetencyEvaluationScreen extends StatefulWidget {
  final AppSettings settings;
  const CompetencyEvaluationScreen({super.key, required this.settings});

  @override
  State<CompetencyEvaluationScreen> createState() =>
      _CompetencyEvaluationScreenState();
}

class _CompetencyEvaluationScreenState
    extends State<CompetencyEvaluationScreen> {
  bool _loading = true;
  List<TrainingGroupModel> _groups = [];
  List<EvaluationModel> _evals = [];
  List<StudentModel> _students = [];
  List<SyllabusModel> _syllabi = [];
  String? _selectedGroupId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      widget.settings.api.fetchGroups(),
      widget.settings.api.fetchEvaluations(),
      widget.settings.api.fetchStudents(),
      widget.settings.api.fetchSyllabi(),
    ]);
    if (!mounted) return;
    setState(() {
      _groups = res[0] as List<TrainingGroupModel>;
      _evals = res[1] as List<EvaluationModel>;
      _students = res[2] as List<StudentModel>;
      _syllabi = res[3] as List<SyllabusModel>;
      _loading = false;
    });
  }

  Future<void> _toggleCompetency(EvaluationModel e) async {
    await widget.settings.api.upsertEvaluation(
      EvaluationModel(
        id: e.id,
        groupId: e.groupId,
        studentId: e.studentId,
        syllabusId: e.syllabusId,
        mastered: !e.mastered,
        areasToImprove: e.areasToImprove,
        trainerPlan: e.trainerPlan,
        evaluatorName: widget.settings.session?.name ?? e.evaluatorName,
        evaluatedAt: DateTime.now().toIso8601String().substring(0, 10),
      ),
    );
    _load();
  }

  Future<void> _openEvalForm([EvaluationModel? existing]) async {
    String? groupId = existing?.groupId ??
        _selectedGroupId ??
        (_groups.isNotEmpty ? _groups.first.id : null);
    String? studentId = existing?.studentId;
    String? syllabusId = existing?.syllabusId;
    bool mastered = existing?.mastered ?? true;
    final improveCtrl =
        TextEditingController(text: existing?.areasToImprove ?? '');
    final planCtrl = TextEditingController(
      text: existing?.trainerPlan ??
          'Provide supervised practice on operational precision.',
    );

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
          final courseSyllabi = grp?.courseId == null
              ? _syllabi
              : _syllabi.where((s) => s.courseId == grp!.courseId).toList();
          final validStuId =
              batchStudents.any((s) => s.id == studentId) ? studentId : null;
          final validSylId =
              courseSyllabi.any((s) => s.id == syllabusId) ? syllabusId : null;

          return ErpFormSheetShell(
            title: existing == null
                ? 'Record Competency Evaluation'
                : 'Edit Evaluation',
            subtitle:
                '${grp?.groupCode ?? 'CTEVT Batch'} • Unit Competency Matrix',
            icon: Icons.assessment_rounded,
            primaryLabel: 'Save Evaluation',
            onSave: () async {
              if (studentId == null || syllabusId == null) return;
              await widget.settings.api.upsertEvaluation(
                EvaluationModel(
                  id: existing?.id ??
                      'EVL-${DateTime.now().millisecondsSinceEpoch}',
                  groupId: groupId,
                  studentId: studentId,
                  syllabusId: syllabusId,
                  mastered: mastered,
                  areasToImprove: improveCtrl.text.trim(),
                  trainerPlan: planCtrl.text.trim(),
                  evaluatorName: widget.settings.session?.name ?? 'Trainer',
                  evaluatedAt: DateTime.now().toIso8601String().substring(0, 10),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
              _load();
            },
            children: [
              ErpFormSectionCard(
                title: 'Batch, Trainee & Unit',
                icon: Icons.layers_rounded,
                children: [
                  if (_groups.isNotEmpty) ...[
                    DropdownButtonFormField<String?>(
                      initialValue: _groups.any((g) => g.id == groupId)
                          ? groupId
                          : null,
                      decoration:
                          const InputDecoration(labelText: 'Training Batch *'),
                      items: _groups
                          .map((g) => DropdownMenuItem<String?>(
                                value: g.id,
                                child:
                                    Text('${g.groupCode} (Shift ${g.shift})'),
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
                    initialValue: validStuId,
                    decoration: const InputDecoration(labelText: 'Trainee *'),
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
                    initialValue: validSylId,
                    decoration:
                        const InputDecoration(labelText: 'Syllabus Unit *'),
                    items: courseSyllabi
                        .map((s) => DropdownMenuItem<String?>(
                              value: s.id,
                              child: Text('U${s.unitNo}: ${s.title}',
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) => setSheet(() => syllabusId = v),
                  ),
                ],
              ),
              ErpFormSectionCard(
                title: 'Competency Outcome & Action Plan',
                icon: Icons.verified_outlined,
                tone: ErpTone.success,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Competency Mastered (Pass)',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                    value: mastered,
                    onChanged: (v) => setSheet(() => mastered = v),
                  ),
                  TextField(
                    controller: improveCtrl,
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Areas to Improve'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: planCtrl,
                    maxLines: 3,
                    decoration:
                        const InputDecoration(labelText: 'Trainer Action Plan'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  void _showEvalDetail(
    EvaluationModel e,
    StudentModel? st,
    SyllabusModel? sy,
    TrainingGroupModel? grp,
  ) {
    final bs = NepaliDateHelper.toBsShort(e.evaluatedAt);
    showErpAcademicDetailSheet(
      context,
      screenTitle: 'Competency Evaluation – Detail',
      screenSubtitle: '${st?.name ?? 'Trainee'} (${st?.tgid ?? ''})',
      categoryPill: sy != null ? 'Unit ${sy.unitNo}' : 'Assessment',
      heroTitle: sy != null
          ? 'Unit ${sy.unitNo}: ${sy.title}'
          : 'CTEVT Practical Competency Assessment',
      heroBadges: [
        ErpStatusBadge(
          label: e.mastered ? 'Competent ✓' : 'Needs Practice (NYC)',
          tone: e.mastered ? ErpTone.success : ErpTone.warning,
        ),
        ErpStatusBadge(
          label: '$bs BS',
          tone: ErpTone.info,
          icon: Icons.calendar_today_rounded,
        ),
      ],
      summaryFields: [
        ErpCardField(
          label: 'Trainee',
          value: '${st?.name ?? 'Trainee'} (${st?.tgid ?? '—'})',
          icon: Icons.person_outline_rounded,
        ),
        ErpCardField(
          label: 'Evaluator',
          value: e.evaluatorName ?? 'Trainer',
          icon: Icons.verified_user_outlined,
        ),
      ],
      steps: [
        if (e.areasToImprove != null && e.areasToImprove!.trim().isNotEmpty)
          ErpAcademicStep(
            stepBadge: 'Observation',
            stepSubtitle: 'Skill Gaps',
            nepaliAndEnglishTitle: 'सुधार गर्नुपर्ने पक्ष (Areas to Improve)',
            content: e.areasToImprove!,
            icon: Icons.trending_up_rounded,
            tone: ErpTone.warning,
          ),
        ErpAcademicStep(
          stepBadge: 'Action Plan',
          stepSubtitle: 'Coaching',
          nepaliAndEnglishTitle: 'प्रशिक्षक कार्ययोजना (Trainer Action Plan)',
          content: (e.trainerPlan != null && e.trainerPlan!.trim().isNotEmpty)
              ? e.trainerPlan!
              : 'Continue guided practical sessions.',
          icon: Icons.psychology_rounded,
          tone: ErpTone.purple,
        ),
      ],
      editButtonLabel: 'Edit Evaluation',
      onEdit: () => _openEvalForm(e),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _selectedGroupId == null
        ? _evals
        : _evals.where((e) => e.groupId == _selectedGroupId).toList();
    final competentCount = visible.where((e) => e.mastered).length;
    final nycCount = visible.length - competentCount;

    return Scaffold(
      appBar: AppBar(
        title: Text('Competency Evaluations (${visible.length})'),
        actions: [
          IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEvalForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Evaluate'),
      ),
      body: Column(
        children: [
          ErpKpiStrip(
            items: [
              ErpKpiItem(
                label: 'Evaluated',
                value: '${visible.length}',
                icon: Icons.assessment_rounded,
                tone: ErpTone.brand,
              ),
              ErpKpiItem(
                label: 'Competent',
                value: '$competentCount',
                icon: Icons.verified_rounded,
                tone: ErpTone.success,
              ),
              ErpKpiItem(
                label: 'Needs Practice',
                value: '$nycCount',
                icon: Icons.pending_actions_rounded,
                tone: ErpTone.warning,
              ),
            ],
          ),
          if (_groups.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: DropdownButtonFormField<String?>(
                initialValue: _selectedGroupId,
                decoration:
                    const InputDecoration(labelText: 'Filter by Batch'),
                items: [
                  const DropdownMenuItem<String?>(
                      value: null, child: Text('All Batches')),
                  ..._groups.map((g) => DropdownMenuItem<String?>(
                        value: g.id,
                        child: Text('${g.groupCode} (Shift ${g.shift})'),
                      )),
                ],
                onChanged: (v) => setState(() => _selectedGroupId = v),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : visible.isEmpty
                      ? ErpEmptyState(
                          icon: Icons.assessment_outlined,
                          title: 'No Competency Evaluations Recorded',
                          subtitle:
                              'Assess trainee mastery per CTEVT syllabus unit with improvement plans.',
                          actionLabel: 'Record Evaluation',
                          onAction: () => _openEvalForm(),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                          itemCount: visible.length,
                          itemBuilder: (_, i) {
                            final e = visible[i];
                            final st = _students
                                .where((s) => s.id == e.studentId)
                                .firstOrNull;
                            final sy = _syllabi
                                .where((s) => s.id == e.syllabusId)
                                .firstOrNull;
                            final grp = _groups
                                .where((g) => g.id == e.groupId)
                                .firstOrNull;
                            final bs =
                                NepaliDateHelper.toBsShort(e.evaluatedAt);

                            return ErpLessonPlanCard(
                              headerTitle: st?.name ?? 'Trainee Assessment',
                              headerSubtitle:
                                  '${st?.tgid ?? 'Trainee'} • CTEVT Unit Evaluation',
                              headerIcon: Icons.assessment_rounded,
                              badgeLabel: e.mastered
                                  ? 'Competent ✓'
                                  : 'Needs Practice',
                              badgeTone: e.mastered
                                  ? ErpTone.success
                                  : ErpTone.warning,
                              objectiveText: sy != null
                                  ? 'Unit ${sy.unitNo}: ${sy.title}'
                                  : 'Practical Skill Mastery Assessment',
                              primaryTag: grp?.groupCode ?? 'Batch',
                              secondaryTag: sy != null
                                  ? '${sy.totalHours}h Unit'
                                  : 'CTEVT Matrix',
                              metaLeft: 'Evaluated: $bs BS',
                              metaMiddle: e.evaluatorName ?? 'Trainer',
                              metaRightPill:
                                  grp != null ? 'Shift ${grp.shift}' : null,
                              box1Label: 'Status (Tap Toggle)',
                              box1Value:
                                  e.mastered ? 'Mastered' : 'Needs Practice',
                              box1Icon: Icons.verified_outlined,
                              box1Tone: e.mastered
                                  ? ErpTone.success
                                  : ErpTone.warning,
                              box2Label: 'Evaluator',
                              box2Value: e.evaluatorName ?? 'Certified Trainer',
                              box2Icon: Icons.person_outline_rounded,
                              box2Tone: ErpTone.info,
                              row1Title: 'Areas to Improve',
                              row1Subtitle: e.areasToImprove,
                              row1Icon: Icons.trending_up_rounded,
                              row2Title: 'Trainer Action Plan',
                              row2Subtitle: e.trainerPlan,
                              row2Icon: Icons.psychology_outlined,
                              onView: () => _showEvalDetail(e, st, sy, grp),
                              onEdit: () => _openEvalForm(e),
                              onDuplicate: () => _toggleCompetency(e),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}

// 4. LIVE BIOMETRIC ATTENDANCE MONITOR
class LiveBiometricMonitorScreen extends StatefulWidget {
  final AppSettings settings;
  const LiveBiometricMonitorScreen({super.key, required this.settings});

  @override
  State<LiveBiometricMonitorScreen> createState() =>
      _LiveBiometricMonitorScreenState();
}

class _LiveBiometricMonitorScreenState
    extends State<LiveBiometricMonitorScreen> {
  bool _loading = true;
  List<BiometricLogModel> _logs = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await widget.settings.api.fetchBiometricLogs();
    if (!mounted) return;
    setState(() {
      _logs = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Live Biometric Monitor (${_logs.length})'),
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
              child: _logs.isEmpty
                  ? const ErpEmptyState(
                      icon: Icons.fingerprint_rounded,
                      title: 'No Biometric Punch Logs Yet',
                      subtitle:
                          'Fingerprint & RFID attendance punches from ZKTeco / cloud devices appear here automatically.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _logs.length,
                      itemBuilder: (_, i) {
                        final b = _logs[i];
                        final bs = NepaliDateHelper.toBsShort(b.date);
                        return ErpEntityCard(
                          title: b.userName,
                          code: '#${b.biometricId}',
                          subtitle: b.userType,
                          statusLabel: b.time,
                          tone: ErpTone.success,
                          avatarIcon: Icons.fingerprint_rounded,
                          avatarBadge: '#${b.biometricId}',
                          fields: [
                            ErpCardField(
                              label: 'Punch Date',
                              value: '$bs BS',
                              icon: Icons.calendar_today_rounded,
                            ),
                            ErpCardField(
                              label: 'Verify Mode',
                              value: b.verifyMode,
                              icon: Icons.verified_user_outlined,
                            ),
                          ],
                        );
                      },
                    ),
            ),
    );
  }
}
