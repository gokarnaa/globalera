import 'package:flutter/material.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../utils/nepali_date_helper.dart';

// 1. CTEVT DAILY LOG BOOK (Admin + Trainer shared)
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
      _logs = res[1] as List<LogBookModel>;
      _loading = false;
    });
  }

  Future<void> _addLogEntry() async {
    String? groupId = _selectedGroupId ?? (_groups.isNotEmpty ? _groups.first.id : null);
    final topicsCtrl = TextEditingController();
    final skillsCtrl = TextEditingController();
    final materialsCtrl = TextEditingController();
    final hoursCtrl = TextEditingController(text: '2');
    final notesCtrl = TextEditingController();
    DateTime picked = DateTime.now();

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
                const Text('Add CTEVT Daily Log Book Entry',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                if (_groups.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: groupId,
                    decoration:
                        const InputDecoration(labelText: 'Training Batch'),
                    items: _groups
                        .map((g) => DropdownMenuItem<String?>(
                              value: g.id,
                              child: Text('${g.groupCode} (Shift ${g.shift})'),
                            ))
                        .toList(),
                    onChanged: (v) => setSheet(() => groupId = v),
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
                  decoration:
                      const InputDecoration(labelText: 'Practical Skills Taught'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: materialsCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Materials Used'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 90,
                      child: TextField(
                        controller: hoursCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Hours'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Trainer Notes'),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () async {
                    if (topicsCtrl.text.trim().isEmpty) return;
                    await widget.settings.api.upsertLogBook(LogBookModel(
                      id: 'LOG-${DateTime.now().millisecondsSinceEpoch}',
                      groupId: groupId,
                      deliveryDate: picked.toIso8601String().substring(0, 10),
                      topicsCovered: topicsCtrl.text.trim(),
                      skillsLearned: skillsCtrl.text.trim(),
                      materialsUsed: materialsCtrl.text.trim(),
                      actualHours: int.tryParse(hoursCtrl.text.trim()) ?? 2,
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
        ),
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
        onPressed: _addLogEntry,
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
                                ],
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline_rounded,
                                    size: 20),
                                onPressed: () async {
                                  await widget.settings.api
                                      .deleteLogBook(lb.id);
                                  _load();
                                },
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

// 2. WORK PLAN & SYLLABUS VIEWER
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

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Work Plan & Syllabus'),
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
                  _plans.isEmpty
                      ? const Center(child: Text('No work plan sessions yet.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _plans.length,
                          itemBuilder: (_, i) {
                            final wp = _plans[i];
                            final grp = _groups
                                .where((g) => g.id == wp.groupId)
                                .firstOrNull;
                            final done = wp.status == 'Completed';
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: CheckboxListTile(
                                value: done,
                                onChanged: (_) => _togglePlanStatus(wp),
                                title: Text(
                                    wp.practicalAspect ??
                                        wp.theoryAspect ??
                                        'Training Session',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                subtitle: Text(
                                    '${grp?.groupCode ?? ''} • ${NepaliDateHelper.toBsShort(wp.planDate)} BS • ${wp.plannedHours} hrs'),
                              ),
                            );
                          },
                        ),
                  _syllabi.isEmpty
                      ? const Center(child: Text('No syllabus units found.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _syllabi.length,
                          itemBuilder: (_, i) {
                            final s = _syllabi[i];
                            final course = _courses
                                .where((c) => c.id == s.courseId)
                                .firstOrNull;
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: CircleAvatar(
                                    child: Text('U${s.unitNo}')),
                                title: Text(s.title,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                subtitle: Text(
                                    '${course?.title ?? ''} • Theory ${s.theoryHours}h + Practical ${s.practicalHours}h (${s.totalHours}h)'),
                              ),
                            );
                          },
                        ),
                ],
              ),
      ),
    );
  }
}

// 3. COMPETENCY EVALUATIONS MATRIX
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
  List<EvaluationModel> _evals = [];
  List<StudentModel> _students = [];
  List<SyllabusModel> _syllabi = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      widget.settings.api.fetchEvaluations(),
      widget.settings.api.fetchStudents(),
      widget.settings.api.fetchSyllabi(),
    ]);
    if (!mounted) return;
    setState(() {
      _evals = res[0] as List<EvaluationModel>;
      _students = res[1] as List<StudentModel>;
      _syllabi = res[2] as List<SyllabusModel>;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Competency Evaluations'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _evals.isEmpty
              ? const Center(child: Text('No competency evaluations yet.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _evals.length,
                  itemBuilder: (_, i) {
                    final e = _evals[i];
                    final st = _students
                        .where((s) => s.id == e.studentId)
                        .firstOrNull;
                    final sy = _syllabi
                        .where((s) => s.id == e.syllabusId)
                        .firstOrNull;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: SwitchListTile(
                        value: e.mastered,
                        onChanged: (v) async {
                          await widget.settings.api.upsertEvaluation(
                            EvaluationModel(
                              id: e.id,
                              groupId: e.groupId,
                              studentId: e.studentId,
                              syllabusId: e.syllabusId,
                              mastered: v,
                              areasToImprove: e.areasToImprove,
                              evaluatorName:
                                  widget.settings.session?.name ?? e.evaluatorName,
                              evaluatedAt: DateTime.now()
                                  .toIso8601String()
                                  .substring(0, 10),
                            ),
                          );
                          _load();
                        },
                        title: Text(st?.name ?? 'Trainee',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                            '${sy?.title ?? 'Unit'} • ${e.mastered ? 'Competent' : 'In Progress'}'),
                      ),
                    );
                  },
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
