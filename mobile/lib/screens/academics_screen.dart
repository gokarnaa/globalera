import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../utils/nepali_date_helper.dart';

// 1. CTEVT DAILY LOG BOOK (Web-Exact: Linked to Batch + Lesson Plan with Auto-Fill + Full CRUD)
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
      _selectedGroupId ??= groups.isNotEmpty ? groups.first.id : null;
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
    final topicsCtrl = TextEditingController(text: existing?.topicsCovered ?? '');
    final skillsCtrl = TextEditingController(text: existing?.skillsLearned ?? '');
    final materialsCtrl =
        TextEditingController(text: existing?.materialsUsed ?? '');
    final hoursCtrl =
        TextEditingController(text: '${existing?.actualHours ?? 2}');
    final notesCtrl = TextEditingController(
      text: existing?.trainerNotes ??
          'All enrolled trainees attended and actively participated in practical execution.',
    );
    bool isDelivered = existing?.isDelivered ?? true;
    DateTime picked = DateTime.tryParse(existing?.deliveryDate ?? '') ??
        DateTime.now();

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
                      initialValue: groupId,
                      decoration:
                          const InputDecoration(labelText: 'Training Batch *'),
                      items: _groups
                          .map((g) => DropdownMenuItem<String?>(
                                value: g.id,
                                child: Text('${g.groupCode} (Shift ${g.shift})'),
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
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Topics Covered *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: skillsCtrl,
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
                              labelText: 'Materials Used'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 90,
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

  @override
  Widget build(BuildContext context) {
    final visibleLogs = _selectedGroupId == null
        ? _logs
        : _logs.where((l) => l.groupId == _selectedGroupId).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('CTEVT Daily Log Book'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openLogForm(),
        icon: const Icon(Icons.note_add_rounded),
        label: const Text('Add Log'),
      ),
      body: Column(
        children: [
          if (_groups.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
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
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : visibleLogs.isEmpty
                    ? const Center(child: Text('No log book entries yet.'))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                        itemCount: visibleLogs.length,
                        itemBuilder: (_, i) {
                          final lb = visibleLogs[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              title: Text(lb.topicsCovered,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                      '${NepaliDateHelper.toBsShort(lb.deliveryDate)} BS (${lb.deliveryDate}) • ${lb.actualHours} hrs'),
                                  if (lb.skillsLearned != null &&
                                      lb.skillsLearned!.isNotEmpty)
                                    Text('Skills: ${lb.skillsLearned}'),
                                  if (lb.materialsUsed != null &&
                                      lb.materialsUsed!.isNotEmpty)
                                    Text('Materials: ${lb.materialsUsed}'),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_rounded,
                                        size: 20),
                                    onPressed: () => _openLogForm(lb),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 20),
                                    onPressed: () async {
                                      await widget.settings.api
                                          .deleteLogBook(lb.id);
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
    );
  }
}

// 2. WORK PLAN & CTEVT SYLLABUS (Web-Exact Full CRUD for Both Tabs)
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
    final courses = res[2] as List<CourseModel>;
    final groups = res[3] as List<TrainingGroupModel>;
    setState(() {
      _plans = res[0] as List<WorkPlanModel>;
      _syllabi = res[1] as List<SyllabusModel>;
      _courses = courses;
      _groups = groups;
      _selectedGroupId ??= groups.isNotEmpty ? groups.first.id : null;
      _selectedCourseId ??= courses.isNotEmpty ? courses.first.id : null;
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
                      initialValue: groupId,
                      decoration:
                          const InputDecoration(labelText: 'Training Batch *'),
                      items: _groups
                          .map((g) => DropdownMenuItem<String?>(
                                value: g.id,
                                child: Text('${g.groupCode} (Shift ${g.shift})'),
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
                    decoration:
                        const InputDecoration(labelText: 'Theory Aspect'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: practicalCtrl,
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
                    initialValue: courseId,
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
                  maxLines: 2,
                  decoration:
                      const InputDecoration(labelText: 'Learning Outcome'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: toolsCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Tools & Materials'),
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

  @override
  Widget build(BuildContext context) {
    final visiblePlans = _selectedGroupId == null
        ? _plans
        : _plans.where((p) => p.groupId == _selectedGroupId).toList();
    final visibleSyllabi = _selectedCourseId == null
        ? _syllabi
        : _syllabi.where((s) => s.courseId == _selectedCourseId).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Work Plan & Syllabus'),
          actions: [
            IconButton(
                icon: const Icon(Icons.refresh_rounded), onPressed: _load),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Work Plan'),
              Tab(text: 'CTEVT Syllabus'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  // TAB 1: WORK PLAN (Full CRUD)
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: () => _openWorkPlanForm(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Session'),
                    ),
                    body: Column(
                      children: [
                        if (_groups.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                            child: DropdownButtonFormField<String?>(
                              initialValue: _selectedGroupId,
                              decoration: const InputDecoration(
                                  labelText: 'Select Training Batch'),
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
                          child: visiblePlans.isEmpty
                              ? const Center(
                                  child: Text('No work plan sessions yet.'))
                              : ListView.builder(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 6, 16, 90),
                                  itemCount: visiblePlans.length,
                                  itemBuilder: (_, i) {
                                    final wp = visiblePlans[i];
                                    final syl = _syllabi
                                        .where((s) => s.id == wp.syllabusId)
                                        .firstOrNull;
                                    final done = wp.status == 'Completed';
                                    return Card(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      child: ListTile(
                                        leading: Checkbox(
                                          value: done,
                                          onChanged: (_) =>
                                              _togglePlanStatus(wp),
                                        ),
                                        title: Text(
                                          wp.practicalAspect?.isNotEmpty == true
                                              ? wp.practicalAspect!
                                              : (wp.theoryAspect?.isNotEmpty ==
                                                      true
                                                  ? wp.theoryAspect!
                                                  : (syl?.title ??
                                                      'Training Session')),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700),
                                        ),
                                        subtitle: Text(
                                            '${NepaliDateHelper.toBsShort(wp.planDate)} BS (${wp.dayName}) • ${wp.plannedHours}h${syl != null ? ' • U${syl.unitNo}' : ''}'),
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.edit_rounded,
                                                  size: 20),
                                              onPressed: () =>
                                                  _openWorkPlanForm(wp),
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.delete_outline_rounded,
                                                  size: 20),
                                              onPressed: () async {
                                                await widget.settings.api
                                                    .deleteWorkPlan(wp.id);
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

                  // TAB 2: CTEVT SYLLABUS (Full CRUD)
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: () => _openSyllabusForm(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Unit'),
                    ),
                    body: Column(
                      children: [
                        if (_courses.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                            child: DropdownButtonFormField<String?>(
                              initialValue: _selectedCourseId,
                              decoration: const InputDecoration(
                                  labelText: 'Select Course Curriculum'),
                              items: [
                                const DropdownMenuItem<String?>(
                                    value: null, child: Text('All Courses')),
                                ..._courses.map(
                                    (c) => DropdownMenuItem<String?>(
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
                          child: visibleSyllabi.isEmpty
                              ? const Center(
                                  child: Text('No syllabus units found.'))
                              : ListView.builder(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 6, 16, 90),
                                  itemCount: visibleSyllabi.length,
                                  itemBuilder: (_, i) {
                                    final s = visibleSyllabi[i];
                                    return Card(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      child: ListTile(
                                        leading: CircleAvatar(
                                            child: Text('U${s.unitNo}')),
                                        title: Text(s.title,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700)),
                                        subtitle: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                                'Theory ${s.theoryHours}h + Practical ${s.practicalHours}h (${s.totalHours}h)'),
                                            if (s.toolsAndMaterials != null &&
                                                s.toolsAndMaterials!.isNotEmpty)
                                              Text(
                                                  'Tools: ${s.toolsAndMaterials}',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis),
                                          ],
                                        ),
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.edit_rounded,
                                                  size: 20),
                                              onPressed: () =>
                                                  _openSyllabusForm(s),
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.delete_outline_rounded,
                                                  size: 20),
                                              onPressed: () async {
                                                await widget.settings.api
                                                    .deleteSyllabus(s.id);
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
                ],
              ),
      ),
    );
  }
}

// 3. COMPETENCY EVALUATIONS MATRIX (Web-Exact: Batch/Student Filter + Full Add/Edit/Delete)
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
    final groups = res[0] as List<TrainingGroupModel>;
    setState(() {
      _groups = groups;
      _selectedGroupId ??= groups.isNotEmpty ? groups.first.id : null;
      _evals = res[1] as List<EvaluationModel>;
      _students = res[2] as List<StudentModel>;
      _syllabi = res[3] as List<SyllabusModel>;
      _loading = false;
    });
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
                      initialValue: groupId,
                      decoration:
                          const InputDecoration(labelText: 'Training Batch *'),
                      items: _groups
                          .map((g) => DropdownMenuItem<String?>(
                                value: g.id,
                                child: Text('${g.groupCode} (Shift ${g.shift})'),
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
                    decoration:
                        const InputDecoration(labelText: 'Areas to Improve'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: planCtrl,
                    maxLines: 2,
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

  @override
  Widget build(BuildContext context) {
    final visible = _selectedGroupId == null
        ? _evals
        : _evals.where((e) => e.groupId == _selectedGroupId).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Competency Evaluations'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEvalForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Evaluate'),
      ),
      body: Column(
        children: [
          if (_groups.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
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
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : visible.isEmpty
                    ? const Center(
                        child: Text('No competency evaluations yet.'))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
                        itemCount: visible.length,
                        itemBuilder: (_, i) {
                          final e = visible[i];
                          final st = _students
                              .where((s) => s.id == e.studentId)
                              .firstOrNull;
                          final sy = _syllabi
                              .where((s) => s.id == e.syllabusId)
                              .firstOrNull;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              title: Text(st?.name ?? 'Trainee',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      '${sy?.title ?? 'Unit'} • ${e.mastered ? 'Competent' : 'Needs Practice'}'),
                                  if (e.trainerPlan != null &&
                                      e.trainerPlan!.isNotEmpty)
                                    Text('Plan: ${e.trainerPlan}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Switch(
                                    value: e.mastered,
                                    onChanged: (v) async {
                                      await widget.settings.api
                                          .upsertEvaluation(
                                        EvaluationModel(
                                          id: e.id,
                                          groupId: e.groupId,
                                          studentId: e.studentId,
                                          syllabusId: e.syllabusId,
                                          mastered: v,
                                          areasToImprove: e.areasToImprove,
                                          trainerPlan: e.trainerPlan,
                                          evaluatorName:
                                              widget.settings.session?.name ??
                                                  e.evaluatorName,
                                          evaluatedAt: DateTime.now()
                                              .toIso8601String()
                                              .substring(0, 10),
                                        ),
                                      );
                                      _load();
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit_rounded,
                                        size: 20),
                                    onPressed: () => _openEvalForm(e),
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
        title: const Text('Live Biometric Monitor'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _logs.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 80),
                        Center(child: Text('No biometric punch logs yet.')),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _logs.length,
                      itemBuilder: (_, i) {
                        final b = _logs[i];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.fingerprint_rounded),
                            ),
                            title: Text(b.userName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                            subtitle: Text(
                                '${b.userType} • ID: ${b.biometricId} • ${NepaliDateHelper.toBsShort(b.date)} BS'),
                            trailing: Chip(label: Text(b.time)),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
