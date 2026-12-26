import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../theme/erp_tokens.dart';
import '../utils/nepali_date_helper.dart';
import '../widgets/erp_detail_sheet.dart';
import '../widgets/erp_entity_card.dart';

// 1. CTEVT DAILY LOG BOOK (Web-Exact: Linked to Batch + Lesson Plan + 2-Tier Card & 360° Sheet)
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
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final batchLessons = _lessonPlans
              .where((lp) => groupId == null || lp.groupId == groupId)
              .toList();
          final validLpId = batchLessons.any((lp) => lp.id == lessonPlanId)
              ? lessonPlanId
              : null;

          return Padding(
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
                        ? 'Add CTEVT Daily Log Book'
                        : 'Edit Log Book Entry',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  if (_groups.isNotEmpty)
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
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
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
                    label: Text(NepaliDateHelper.formatDualDate(picked)),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: topicsCtrl,
                    maxLines: 3,
                    decoration:
                        const InputDecoration(labelText: 'Topics Covered *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: skillsCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        labelText: 'Practical Skills Learned'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: materialsCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Tools & Materials Used'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 92,
                        child: TextField(
                          controller: hoursCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Hours'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Session Delivered'),
                    value: isDelivered,
                    onChanged: (v) => setSheet(() => isDelivered = v),
                  ),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Trainer Notes'),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () async {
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
                    child: const Text('Save Log Book Entry'),
                  ),
                ],
              ),
            ),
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
    showErpDetailSheet(
      context,
      title: lb.topicsCovered,
      code: grp?.groupCode ?? lb.id,
      subtitle: '$bsDate BS (${lb.deliveryDate})',
      statusLabel: lb.isDelivered ? 'Delivered' : 'Draft',
      tone: lb.isDelivered ? ErpTone.success : ErpTone.warning,
      avatarText: '${lb.actualHours}h',
      chips: [
        if (grp != null)
          ErpDetailChip(
            label: 'Batch: ${grp.groupCode} (Shift ${grp.shift})',
            icon: Icons.groups_rounded,
            tone: ErpTone.brand,
          ),
        ErpDetailChip(
          label: 'Date: $bsDate BS • ${lb.deliveryDate} AD',
          icon: Icons.calendar_today_rounded,
          tone: ErpTone.info,
        ),
        ErpDetailChip(
          label: 'Actual Hours: ${lb.actualHours} hrs',
          icon: Icons.timer_outlined,
          tone: ErpTone.teal,
        ),
      ],
      fields: [
        ErpCardField(
          label: 'Training Batch',
          value: grp != null ? '${grp.groupCode} (Shift ${grp.shift})' : '—',
          icon: Icons.groups_outlined,
        ),
        ErpCardField(
          label: 'Delivery Hours',
          value: '${lb.actualHours} Hours',
          icon: Icons.schedule_rounded,
        ),
        ErpCardField(
          label: 'Lesson Plan Link',
          value: lp != null ? 'Linked to CTEVT Lesson Plan' : 'Manual Entry',
          icon: Icons.link_rounded,
          fullWidth: true,
        ),
      ],
      sections: [
        ErpDetailSection(
          title: 'Topics Covered (सिकाइएको मुख्य विषयवस्तु)',
          content: lb.topicsCovered,
          icon: Icons.auto_stories_rounded,
          tone: ErpTone.brand,
        ),
        if (lb.skillsLearned != null && lb.skillsLearned!.trim().isNotEmpty)
          ErpDetailSection(
            title: 'Practical Skills Learned (प्रयोगात्मक सीपहरू)',
            content: lb.skillsLearned!,
            icon: Icons.precision_manufacturing_rounded,
            tone: ErpTone.success,
          ),
        if (lb.materialsUsed != null && lb.materialsUsed!.trim().isNotEmpty)
          ErpDetailSection(
            title: 'Tools, Equipment & Materials Used (प्रयोग गरिएका सामग्री)',
            content: lb.materialsUsed!,
            icon: Icons.handyman_outlined,
            tone: ErpTone.info,
          ),
        if (lp != null)
          ErpDetailSection(
            title: 'Linked Lesson Plan Objectives',
            content:
                '${lp.objectives}${lp.methodology != null ? '\n\nMethodology: ${lp.methodology}' : ''}',
            icon: Icons.assignment_outlined,
            tone: ErpTone.purple,
          ),
        if (lb.trainerNotes != null && lb.trainerNotes!.trim().isNotEmpty)
          ErpDetailSection(
            title: 'Trainer Remarks & Attendance Note',
            content: lb.trainerNotes!,
            icon: Icons.rate_review_outlined,
            tone: ErpTone.neutral,
          ),
      ],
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
            .where((l) => l.groupId != null && trainerGroupIds.contains(l.groupId))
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

                            return ErpEntityCard(
                              title: lb.topicsCovered,
                              code: grp?.groupCode ?? 'LOG',
                              subtitle: '$bs BS (${lb.deliveryDate})',
                              statusLabel:
                                  lb.isDelivered ? 'Delivered' : 'Draft',
                              tone: lb.isDelivered
                                  ? ErpTone.success
                                  : ErpTone.warning,
                              avatarText: '${lb.actualHours}h',
                              onTap: () => _showLogDetail(lb, grp, lp),
                              fields: [
                                ErpCardField(
                                  label: 'Session Date',
                                  value: '$bs BS',
                                  icon: Icons.event_outlined,
                                ),
                                ErpCardField(
                                  label: 'Duration',
                                  value: '${lb.actualHours} Hours',
                                  icon: Icons.schedule_rounded,
                                ),
                                ErpCardField(
                                  label: 'Materials Used',
                                  value: (lb.materialsUsed != null &&
                                          lb.materialsUsed!.isNotEmpty)
                                      ? lb.materialsUsed!
                                      : 'Standard Lab Kit',
                                  icon: Icons.handyman_outlined,
                                ),
                                ErpCardField(
                                  label: 'Lesson Plan',
                                  value: lp != null ? 'Linked ✓' : 'Manual',
                                  icon: Icons.assignment_turned_in_outlined,
                                ),
                              ],
                              previewLabel: (lb.skillsLearned != null &&
                                      lb.skillsLearned!.trim().isNotEmpty)
                                  ? 'Practical Skills Learned'
                                  : 'Trainer Notes',
                              previewText: (lb.skillsLearned != null &&
                                      lb.skillsLearned!.trim().isNotEmpty)
                                  ? lb.skillsLearned
                                  : lb.trainerNotes,
                              actions: [
                                ErpCardAction(
                                  label: 'Edit Log',
                                  icon: Icons.edit_outlined,
                                  tone: ErpTone.info,
                                  onTap: () => _openLogForm(lb),
                                ),
                                ErpCardAction(
                                  label: 'Delete Log',
                                  icon: Icons.delete_outline_rounded,
                                  tone: ErpTone.danger,
                                  onTap: () => _deleteLog(lb),
                                ),
                              ],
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

// 2. WORK PLAN & CTEVT SYLLABUS (2-Tier Card + Full 360° Curriculum Reader + Full CRUD)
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

  Future<void> _togglePlanStatus(WorkPlanModel wp) async {
    final next = wp.status == 'Completed' ? 'Pending' : 'Completed';
    await widget.settings.api.upsertWorkPlan(WorkPlanModel(
      id: wp.id,
      groupId: wp.groupId,
      syllabusId: wp.syllabusId,
      planDate: wp.planDate,
      dayName: wp.dayName,
      theoryAspect: wp.theoryAspect,
      practicalAspect: wp.practicalAspect,
      plannedHours: wp.plannedHours,
      status: next,
    ));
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

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final grp = _groups.where((g) => g.id == groupId).firstOrNull;
          final courseSyllabi = grp?.courseId == null
              ? _syllabi
              : _syllabi.where((s) => s.courseId == grp!.courseId).toList();
          final validSylId =
              courseSyllabi.any((s) => s.id == syllabusId) ? syllabusId : null;

          return Padding(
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
                          ? 'Add Work Plan Session'
                          : 'Edit Work Plan Session',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  if (_groups.isNotEmpty)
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
                  DropdownButtonFormField<String?>(
                    initialValue: validSylId,
                    decoration:
                        const InputDecoration(labelText: 'Syllabus Unit'),
                    items: [
                      const DropdownMenuItem<String?>(
                          value: null, child: Text('Select Syllabus Unit')),
                      ...courseSyllabi.map((s) => DropdownMenuItem<String?>(
                            value: s.id,
                            child: Text('Unit ${s.unitNo}: ${s.title}',
                                overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (v) => setSheet(() => syllabusId = v),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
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
                    label: Text(NepaliDateHelper.formatDualDate(picked)),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: theoryCtrl,
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Theory Aspect'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: practicalCtrl,
                    maxLines: 3,
                    decoration:
                        const InputDecoration(labelText: 'Practical Aspect'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: hoursCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Planned Hours'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: status,
                          decoration:
                              const InputDecoration(labelText: 'Status'),
                          items: ['Pending', 'Completed', 'Rescheduled']
                              .map((st) => DropdownMenuItem(
                                  value: st, child: Text(st)))
                              .toList(),
                          onChanged: (v) =>
                              setSheet(() => status = v ?? 'Pending'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () async {
                      await widget.settings.api.upsertWorkPlan(WorkPlanModel(
                        id: existing?.id ??
                            'WP-${DateTime.now().millisecondsSinceEpoch}',
                        groupId: groupId,
                        syllabusId: syllabusId,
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
                    child: const Text('Save Work Plan'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openSyllabusForm([SyllabusModel? existing]) async {
    String? courseId = existing?.courseId ??
        _selectedCourseId ??
        (_courses.isNotEmpty ? _courses.first.id : null);
    final existingUnits =
        _syllabi.where((s) => s.courseId == courseId).length;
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
                        ? 'Add CTEVT Syllabus Unit'
                        : 'Edit Syllabus Unit',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                if (_courses.isNotEmpty)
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
                Row(
                  children: [
                    SizedBox(
                      width: 85,
                      child: TextField(
                        controller: unitCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Unit #'),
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
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: theoryCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Theory Hours'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: practicalCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Practical Hours'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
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
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () async {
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
                  child: const Text('Save Syllabus Unit'),
                ),
              ],
            ),
          ),
        ),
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
  ) {
    final bs = NepaliDateHelper.toBsShort(wp.planDate);
    final sessionTitle = syl != null
        ? 'Unit ${syl.unitNo}: ${syl.title}'
        : (wp.practicalAspect?.isNotEmpty == true
            ? wp.practicalAspect!
            : (wp.theoryAspect?.isNotEmpty == true
                ? wp.theoryAspect!
                : 'Training Work Plan Session'));
    final done = wp.status == 'Completed';

    showErpDetailSheet(
      context,
      title: sessionTitle,
      code: grp?.groupCode ?? wp.id,
      subtitle: '$bs BS (${wp.dayName})',
      statusLabel: wp.status,
      avatarText: syl != null ? 'U${syl.unitNo}' : '${wp.plannedHours}h',
      chips: [
        if (grp != null)
          ErpDetailChip(
            label: 'Batch: ${grp.groupCode} • Shift ${grp.shift}',
            icon: Icons.groups_rounded,
            tone: ErpTone.brand,
          ),
        ErpDetailChip(
          label: '$bs BS (${wp.planDate})',
          icon: Icons.event_rounded,
          tone: ErpTone.info,
        ),
        ErpDetailChip(
          label: '${wp.plannedHours} Planned Hours',
          icon: Icons.schedule_rounded,
          tone: ErpTone.teal,
        ),
      ],
      fields: [
        ErpCardField(
          label: 'Day of Week',
          value: wp.dayName.isEmpty ? 'Training Day' : wp.dayName,
          icon: Icons.today_rounded,
        ),
        ErpCardField(
          label: 'Planned Duration',
          value: '${wp.plannedHours} Hours',
          icon: Icons.timer_outlined,
        ),
        if (syl != null)
          ErpCardField(
            label: 'Linked CTEVT Unit',
            value: 'Unit ${syl.unitNo}: ${syl.title} (${syl.totalHours}h)',
            icon: Icons.menu_book_rounded,
            fullWidth: true,
          ),
      ],
      sections: [
        if (wp.theoryAspect != null && wp.theoryAspect!.trim().isNotEmpty)
          ErpDetailSection(
            title: 'Theory Aspect (सैद्धान्तिक शिक्षण योजना)',
            content: wp.theoryAspect!,
            icon: Icons.menu_book_outlined,
            tone: ErpTone.info,
          ),
        if (wp.practicalAspect != null && wp.practicalAspect!.trim().isNotEmpty)
          ErpDetailSection(
            title: 'Practical Aspect (प्रयोगात्मक अभ्यास योजना)',
            content: wp.practicalAspect!,
            icon: Icons.precision_manufacturing_outlined,
            tone: ErpTone.success,
          ),
        if (syl?.learningOutcome != null &&
            syl!.learningOutcome!.trim().isNotEmpty)
          ErpDetailSection(
            title: 'Unit Learning Outcome (पाठ्यक्रम उद्देश्य)',
            content: syl.learningOutcome!,
            icon: Icons.verified_outlined,
            tone: ErpTone.purple,
          ),
      ],
      onEdit: () => _openWorkPlanForm(wp),
      onDelete: () => _deleteWorkPlan(wp, sessionTitle),
      primaryActionLabel: done ? 'Mark Pending' : 'Mark Completed',
      primaryActionIcon:
          done ? Icons.replay_rounded : Icons.check_circle_outline_rounded,
      onPrimaryAction: () => _togglePlanStatus(wp),
    );
  }

  void _showSyllabusDetail(SyllabusModel s, CourseModel? course) {
    final total =
        s.totalHours > 0 ? s.totalHours : (s.theoryHours + s.practicalHours);
    showErpDetailSheet(
      context,
      title: s.title,
      code: 'UNIT-${s.unitNo}',
      subtitle: course?.title ?? 'CTEVT Curriculum',
      statusLabel: '$total Hours',
      tone: ErpTone.brand,
      avatarText: 'U${s.unitNo}',
      chips: [
        if (course != null)
          ErpDetailChip(
            label: course.title,
            icon: Icons.school_rounded,
            tone: ErpTone.brand,
          ),
        ErpDetailChip(
          label: 'Theory: ${s.theoryHours}h',
          icon: Icons.menu_book_rounded,
          tone: ErpTone.info,
        ),
        ErpDetailChip(
          label: 'Practical: ${s.practicalHours}h',
          icon: Icons.build_circle_outlined,
          tone: ErpTone.success,
        ),
      ],
      fields: [
        ErpCardField(
          label: 'Unit Number',
          value: 'Unit ${s.unitNo}',
          icon: Icons.tag_rounded,
        ),
        ErpCardField(
          label: 'Total Weightage',
          value: '$total Hours',
          icon: Icons.timer_outlined,
        ),
        ErpCardField(
          label: 'Theory Hours',
          value: '${s.theoryHours} Hours',
          icon: Icons.chrome_reader_mode_outlined,
        ),
        ErpCardField(
          label: 'Practical Hours',
          value: '${s.practicalHours} Hours',
          icon: Icons.precision_manufacturing_outlined,
        ),
      ],
      sections: [
        ErpDetailSection(
          title: 'Learning Outcomes (सिकाइ उपलब्धिहरू)',
          content: (s.learningOutcome != null &&
                  s.learningOutcome!.trim().isNotEmpty)
              ? s.learningOutcome!
              : 'Trainees will demonstrate theoretical understanding and practical competency in ${s.title}.',
          icon: Icons.lightbulb_outline_rounded,
          tone: ErpTone.brand,
        ),
        if (s.toolsAndMaterials != null &&
            s.toolsAndMaterials!.trim().isNotEmpty)
          ErpDetailSection(
            title: 'Tools, Equipment & Materials (आवश्यक औजार तथा सामग्री)',
            content: s.toolsAndMaterials!,
            icon: Icons.handyman_outlined,
            tone: ErpTone.teal,
          ),
        if (s.assessmentCriteria != null &&
            s.assessmentCriteria!.trim().isNotEmpty)
          ErpDetailSection(
            title: 'Assessment Criteria (मूल्याङ्कन मापदण्ड)',
            content: s.assessmentCriteria!,
            icon: Icons.fact_check_outlined,
            tone: ErpTone.purple,
          ),
      ],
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
                  // TAB 1: WORK PLAN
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
                              tone: ErpTone.brand,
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
                                      final done = wp.status == 'Completed';
                                      final bs = NepaliDateHelper.toBsShort(
                                          wp.planDate);
                                      final title = wp.practicalAspect
                                                  ?.isNotEmpty ==
                                              true
                                          ? wp.practicalAspect!
                                          : (wp.theoryAspect?.isNotEmpty == true
                                              ? wp.theoryAspect!
                                              : (syl?.title ??
                                                  'Training Session'));

                                      return ErpEntityCard(
                                        title: title,
                                        code: grp?.groupCode ?? 'WP',
                                        subtitle: '$bs BS • ${wp.dayName}',
                                        statusLabel: wp.status,
                                        avatarText: syl != null
                                            ? 'U${syl.unitNo}'
                                            : '${wp.plannedHours}h',
                                        onTap: () =>
                                            _showWorkPlanDetail(wp, grp, syl),
                                        fields: [
                                          ErpCardField(
                                            label: 'Planned Date',
                                            value: '$bs BS',
                                            icon: Icons.calendar_today_rounded,
                                          ),
                                          ErpCardField(
                                            label: 'Session Hours',
                                            value: '${wp.plannedHours} Hours',
                                            icon: Icons.schedule_rounded,
                                          ),
                                          if (syl != null)
                                            ErpCardField(
                                              label: 'Syllabus Unit',
                                              value:
                                                  'U${syl.unitNo}: ${syl.title}',
                                              icon: Icons.menu_book_outlined,
                                              fullWidth: true,
                                            ),
                                        ],
                                        previewLabel: (wp.theoryAspect !=
                                                    null &&
                                                wp.theoryAspect!.isNotEmpty)
                                            ? 'Theory & Practical Scope'
                                            : null,
                                        previewText: [
                                          if (wp.theoryAspect != null &&
                                              wp.theoryAspect!.isNotEmpty)
                                            'Theory: ${wp.theoryAspect}',
                                          if (wp.practicalAspect != null &&
                                              wp.practicalAspect!.isNotEmpty)
                                            'Practical: ${wp.practicalAspect}',
                                        ].join(' • '),
                                        primaryActionLabel:
                                            done ? 'Pending' : 'Complete',
                                        primaryActionIcon: done
                                            ? Icons.replay_rounded
                                            : Icons.check_rounded,
                                        primaryActionTone: done
                                            ? ErpTone.neutral
                                            : ErpTone.success,
                                        onPrimaryAction: () =>
                                            _togglePlanStatus(wp),
                                        actions: [
                                          ErpCardAction(
                                            label: 'Edit Work Plan',
                                            icon: Icons.edit_outlined,
                                            tone: ErpTone.info,
                                            onTap: () => _openWorkPlanForm(wp),
                                          ),
                                          ErpCardAction(
                                            label: 'Delete Work Plan',
                                            icon: Icons.delete_outline_rounded,
                                            tone: ErpTone.danger,
                                            onTap: () =>
                                                _deleteWorkPlan(wp, title),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // TAB 2: CTEVT SYLLABUS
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
                              tone: ErpTone.brand,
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
                                      final pracRatio = tot > 0
                                          ? (s.practicalHours / tot)
                                          : 0.8;

                                      return ErpEntityCard(
                                        title: s.title,
                                        code: 'UNIT-${s.unitNo}',
                                        subtitle: crs?.title,
                                        statusLabel: '${tot}h Total',
                                        tone: ErpTone.brand,
                                        avatarText: 'U${s.unitNo}',
                                        onTap: () =>
                                            _showSyllabusDetail(s, crs),
                                        fields: [
                                          ErpCardField(
                                            label: 'Theory Hours',
                                            value: '${s.theoryHours} Hours',
                                            icon: Icons.menu_book_outlined,
                                          ),
                                          ErpCardField(
                                            label: 'Practical Hours',
                                            value: '${s.practicalHours} Hours',
                                            icon: Icons
                                                .precision_manufacturing_outlined,
                                          ),
                                          if (s.toolsAndMaterials != null &&
                                              s.toolsAndMaterials!
                                                  .trim()
                                                  .isNotEmpty)
                                            ErpCardField(
                                              label: 'Tools & Materials',
                                              value: s.toolsAndMaterials!,
                                              icon: Icons.handyman_outlined,
                                              fullWidth: true,
                                            ),
                                        ],
                                        progress: ErpCardProgress(
                                          label: 'Practical Weightage (80/20 CTEVT)',
                                          trailingText:
                                              '${(pracRatio * 100).round()}% Practical',
                                          fraction: pracRatio,
                                          tone: ErpTone.success,
                                        ),
                                        previewLabel: (s.learningOutcome !=
                                                    null &&
                                                s.learningOutcome!
                                                    .trim()
                                                    .isNotEmpty)
                                            ? 'Learning Outcomes'
                                            : null,
                                        previewText: s.learningOutcome,
                                        actions: [
                                          ErpCardAction(
                                            label: 'Edit Unit',
                                            icon: Icons.edit_outlined,
                                            tone: ErpTone.info,
                                            onTap: () => _openSyllabusForm(s),
                                          ),
                                          ErpCardAction(
                                            label: 'Delete Unit',
                                            icon: Icons.delete_outline_rounded,
                                            tone: ErpTone.danger,
                                            onTap: () => _deleteSyllabus(s),
                                          ),
                                        ],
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

// 3. COMPETENCY EVALUATIONS MATRIX (2-Tier Card + Full 360° Sheet + Batch Filter)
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

          return Padding(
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
                          ? 'Record Competency Evaluation'
                          : 'Edit Evaluation',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  if (_groups.isNotEmpty)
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
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Competency Mastered (Pass)'),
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
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () async {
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
                          evaluatorName:
                              widget.settings.session?.name ?? 'Trainer',
                          evaluatedAt:
                              DateTime.now().toIso8601String().substring(0, 10),
                        ),
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      _load();
                    },
                    child: const Text('Save Evaluation'),
                  ),
                ],
              ),
            ),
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
    showErpDetailSheet(
      context,
      title: st?.name ?? 'Trainee Competency',
      code: st?.tgid ?? e.id,
      subtitle: grp != null ? 'Batch ${grp.groupCode}' : null,
      statusLabel: e.mastered ? 'Competent' : 'Needs Practice (NYC)',
      tone: e.mastered ? ErpTone.success : ErpTone.warning,
      chips: [
        if (sy != null)
          ErpDetailChip(
            label: 'Unit ${sy.unitNo}: ${sy.title}',
            icon: Icons.menu_book_rounded,
            tone: ErpTone.brand,
          ),
        ErpDetailChip(
          label: 'Evaluated: $bs BS',
          icon: Icons.calendar_today_rounded,
          tone: ErpTone.info,
        ),
      ],
      fields: [
        ErpCardField(
          label: 'Trainee ID',
          value: st?.tgid ?? '—',
          icon: Icons.badge_outlined,
        ),
        ErpCardField(
          label: 'Evaluator',
          value: e.evaluatorName ?? 'Certified Trainer',
          icon: Icons.person_outline_rounded,
        ),
        if (sy != null)
          ErpCardField(
            label: 'Assessed Unit',
            value: 'U${sy.unitNo}: ${sy.title} (${sy.totalHours}h)',
            icon: Icons.assignment_turned_in_outlined,
            fullWidth: true,
          ),
      ],
      sections: [
        if (e.areasToImprove != null && e.areasToImprove!.trim().isNotEmpty)
          ErpDetailSection(
            title: 'Areas to Improve (सुधार गर्नुपर्ने पक्षहरू)',
            content: e.areasToImprove!,
            icon: Icons.trending_up_rounded,
            tone: ErpTone.warning,
          ),
        if (e.trainerPlan != null && e.trainerPlan!.trim().isNotEmpty)
          ErpDetailSection(
            title: 'Trainer Action Plan (प्रशिक्षक कार्ययोजना)',
            content: e.trainerPlan!,
            icon: Icons.psychology_outlined,
            tone: ErpTone.brand,
          ),
      ],
      onEdit: () => _openEvalForm(e),
      primaryActionLabel: e.mastered ? 'Mark NYC' : 'Mark Competent',
      primaryActionIcon: Icons.swap_horiz_rounded,
      onPrimaryAction: () => _toggleCompetency(e),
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

                            return ErpEntityCard(
                              title: st?.name ?? 'Trainee',
                              code: st?.tgid,
                              subtitle: grp?.groupCode,
                              statusLabel: e.mastered
                                  ? 'Competent'
                                  : 'Needs Practice',
                              tone: e.mastered
                                  ? ErpTone.success
                                  : ErpTone.warning,
                              onTap: () => _showEvalDetail(e, st, sy, grp),
                              fields: [
                                ErpCardField(
                                  label: 'Syllabus Unit',
                                  value: sy != null
                                      ? 'U${sy.unitNo}: ${sy.title}'
                                      : 'Unit Assessment',
                                  icon: Icons.menu_book_outlined,
                                  fullWidth: true,
                                ),
                                ErpCardField(
                                  label: 'Evaluated On',
                                  value:
                                      '${NepaliDateHelper.toBsShort(e.evaluatedAt)} BS',
                                  icon: Icons.event_outlined,
                                ),
                                ErpCardField(
                                  label: 'Evaluator',
                                  value: e.evaluatorName ?? 'Trainer',
                                  icon: Icons.person_outline_rounded,
                                ),
                              ],
                              previewLabel: 'Trainer Action Plan',
                              previewText: (e.trainerPlan != null &&
                                      e.trainerPlan!.trim().isNotEmpty)
                                  ? e.trainerPlan
                                  : e.areasToImprove,
                              primaryActionLabel: e.mastered
                                  ? 'Mark NYC'
                                  : 'Mark Competent',
                              primaryActionIcon: e.mastered
                                  ? Icons.replay_rounded
                                  : Icons.verified_rounded,
                              primaryActionTone: e.mastered
                                  ? ErpTone.warning
                                  : ErpTone.success,
                              onPrimaryAction: () => _toggleCompetency(e),
                              actions: [
                                ErpCardAction(
                                  label: 'Edit Evaluation',
                                  icon: Icons.edit_outlined,
                                  tone: ErpTone.info,
                                  onTap: () => _openEvalForm(e),
                                ),
                              ],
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
                          code: 'ID #${b.biometricId}',
                          subtitle: b.userType,
                          statusLabel: b.time,
                          tone: ErpTone.success,
                          avatarIcon: Icons.fingerprint_rounded,
                          fields: [
                            ErpCardField(
                              label: 'Punch Date',
                              value: '$bs BS (${b.date})',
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
