import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../utils/nepali_date_helper.dart';

// 1. OCCUPATIONS MASTER (CRUD)
class OccupationsScreen extends StatefulWidget {
  final AppSettings settings;
  const OccupationsScreen({super.key, required this.settings});

  @override
  State<OccupationsScreen> createState() => _OccupationsScreenState();
}

class _OccupationsScreenState extends State<OccupationsScreen> {
  bool _loading = true;
  List<OccupationModel> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await widget.settings.api.fetchOccupations();
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  Future<void> _openForm([OccupationModel? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    String category = existing?.category ?? 'Vocational';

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
              Text(existing == null ? 'Add Occupation' : 'Edit Occupation',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(
                  controller: nameCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Occupation Name *')),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                        controller: codeCtrl,
                        decoration: const InputDecoration(labelText: 'Code')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: ['Vocational', 'Hospitality', 'Healthcare', 'IT', 'Beauty & Fashion']
                          .map(
                              (c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) =>
                          setSheet(() => category = v ?? 'Vocational'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Description')),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  await widget.settings.api.upsertOccupation(OccupationModel(
                    id: existing?.id ??
                        'OCC-${DateTime.now().millisecondsSinceEpoch}',
                    name: nameCtrl.text.trim(),
                    code: codeCtrl.text.trim(),
                    category: category,
                    description: descCtrl.text.trim(),
                  ));
                  if (ctx.mounted) Navigator.pop(ctx);
                  _load();
                },
                child: const Text('Save Occupation'),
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
      appBar: AppBar(title: Text('Occupations Master (${_items.length})')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Trade'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              itemCount: _items.length,
              itemBuilder: (_, i) {
                final o = _items[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(o.name,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('${o.category} ${o.code != null ? '• ${o.code}' : ''}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_rounded, size: 20),
                          onPressed: () => _openForm(o),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 20),
                          onPressed: () async {
                            await widget.settings.api.deleteOccupation(o.id);
                            _load();
                          },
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

// 2. ADMISSIONS & FEE AGREEMENTS (CRUD)
class AdmissionsScreen extends StatefulWidget {
  final AppSettings settings;
  const AdmissionsScreen({super.key, required this.settings});

  @override
  State<AdmissionsScreen> createState() => _AdmissionsScreenState();
}

class _AdmissionsScreenState extends State<AdmissionsScreen> {
  bool _loading = true;
  List<AdmissionModel> _admissions = [];
  List<StudentModel> _students = [];
  List<CourseModel> _courses = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      widget.settings.api.fetchAdmissions(),
      widget.settings.api.fetchStudents(),
      widget.settings.api.fetchCourses(),
    ]);
    if (!mounted) return;
    setState(() {
      _admissions = res[0] as List<AdmissionModel>;
      _students = res[1] as List<StudentModel>;
      _courses = res[2] as List<CourseModel>;
      _loading = false;
    });
  }

  Future<void> _addAdmission() async {
    String? studentId = _students.isNotEmpty ? _students.first.id : null;
    String? courseId = _courses.isNotEmpty ? _courses.first.id : null;
    final totalCtrl = TextEditingController(
        text: _courses.isNotEmpty
            ? _courses.first.price.toStringAsFixed(0)
            : '15000');
    final discCtrl = TextEditingController(text: '0');
    String plan = 'INSTALLMENT_2';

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
                const Text('New Admission Agreement',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                if (_students.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: studentId,
                    decoration: const InputDecoration(labelText: 'Student'),
                    items: _students
                        .map((s) => DropdownMenuItem<String?>(
                              value: s.id,
                              child: Text('${s.name} (${s.tgid})'),
                            ))
                        .toList(),
                    onChanged: (v) => setSheet(() => studentId = v),
                  ),
                const SizedBox(height: 10),
                if (_courses.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: courseId,
                    decoration: const InputDecoration(labelText: 'Course'),
                    items: _courses
                        .map((c) => DropdownMenuItem<String?>(
                              value: c.id,
                              child: Text(c.title,
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) {
                      final c = _courses.where((x) => x.id == v).firstOrNull;
                      setSheet(() {
                        courseId = v;
                        if (c != null) {
                          totalCtrl.text = c.price.toStringAsFixed(0);
                        }
                      });
                    },
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                          controller: totalCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Total Fee')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                          controller: discCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Discount')),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: plan,
                  decoration: const InputDecoration(labelText: 'Payment Plan'),
                  items: ['INSTALLMENT_2', 'FULL_PAYMENT', 'SCHOLARSHIP']
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) =>
                      setSheet(() => plan = v ?? 'INSTALLMENT_2'),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () async {
                    final tot = double.tryParse(totalCtrl.text.trim()) ?? 0;
                    final disc = double.tryParse(discCtrl.text.trim()) ?? 0;
                    final agreed = (tot - disc) < 0 ? 0.0 : (tot - disc);
                    final now = DateTime.now();
                    await widget.settings.api.upsertAdmission(AdmissionModel(
                      id: 'ADM-${now.millisecondsSinceEpoch}',
                      studentId: studentId,
                      courseId: courseId,
                      agreementNo: 'AGR-${now.year}-${now.millisecondsSinceEpoch % 10000}',
                      agreementDate: now.toIso8601String().substring(0, 10),
                      totalFee: tot,
                      discount: disc,
                      agreedFee: agreed,
                      paymentPlan: plan,
                    ));
                    if (ctx.mounted) Navigator.pop(ctx);
                    _load();
                  },
                  child: const Text('Save Agreement'),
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
    return Scaffold(
      appBar: AppBar(title: Text('Admissions (${_admissions.length})')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addAdmission,
        icon: const Icon(Icons.how_to_reg_rounded),
        label: const Text('New Agreement'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _admissions.isEmpty
              ? const Center(child: Text('No admission agreements yet.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                  itemCount: _admissions.length,
                  itemBuilder: (_, i) {
                    final a = _admissions[i];
                    final st = _students
                        .where((s) => s.id == a.studentId)
                        .firstOrNull;
                    final cr = _courses
                        .where((c) => c.id == a.courseId)
                        .firstOrNull;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(st?.name ?? a.agreementNo,
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text(
                            '${a.agreementNo} • ${cr?.title ?? ''} • ${NepaliDateHelper.toBsShort(a.agreementDate)} BS'),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('NPR ${nf.format(a.agreedFee)}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF059669))),
                            Text(a.paymentPlan,
                                style: const TextStyle(fontSize: 10)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

// 3. CTEVT 4-STEP LESSON PLAN (Web-Exact: Linked to Batch + Work Plan + Full CRUD)
class LessonPlanScreen extends StatefulWidget {
  final AppSettings settings;
  const LessonPlanScreen({super.key, required this.settings});

  @override
  State<LessonPlanScreen> createState() => _LessonPlanScreenState();
}

class _LessonPlanScreenState extends State<LessonPlanScreen> {
  bool _loading = true;
  List<LessonPlanModel> _plans = [];
  List<TrainingGroupModel> _groups = [];
  List<WorkPlanModel> _workPlans = [];
  String? _selectedGroupId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      widget.settings.api.fetchLessonPlans(),
      widget.settings.api.fetchGroups(),
      widget.settings.api.fetchWorkPlans(),
    ]);
    if (!mounted) return;
    final groups = res[1] as List<TrainingGroupModel>;
    setState(() {
      _plans = res[0] as List<LessonPlanModel>;
      _groups = groups;
      _workPlans = res[2] as List<WorkPlanModel>;
      _selectedGroupId ??= groups.isNotEmpty ? groups.first.id : null;
      _loading = false;
    });
  }

  Future<void> _openLessonPlanForm([LessonPlanModel? existing]) async {
    String? groupId = existing?.groupId ??
        _selectedGroupId ??
        (_groups.isNotEmpty ? _groups.first.id : null);
    String? workPlanId = existing?.workPlanId;
    final objCtrl = TextEditingController(text: existing?.objectives ?? '');
    final matCtrl =
        TextEditingController(text: existing?.materialsNeeded ?? '');
    final methCtrl = TextEditingController(
        text: existing?.methodology ?? 'Demonstration + Practical');
    final assCtrl = TextEditingController(
        text: existing?.assessmentMethod ?? 'Practical Observation');
    final hwCtrl = TextEditingController(text: existing?.homework ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final batchWps = _workPlans
              .where((w) => groupId == null || w.groupId == groupId)
              .toList();
          final validWpId =
              batchWps.any((w) => w.id == workPlanId) ? workPlanId : null;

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
                          ? 'Create CTEVT Lesson Plan'
                          : 'Edit Lesson Plan',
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
                        workPlanId = null;
                      }),
                    ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String?>(
                    initialValue: validWpId,
                    decoration:
                        const InputDecoration(labelText: 'Link Work Plan Session'),
                    items: [
                      const DropdownMenuItem<String?>(
                          value: null, child: Text('No Work Plan Link')),
                      ...batchWps.map((w) => DropdownMenuItem<String?>(
                            value: w.id,
                            child: Text(
                              '${NepaliDateHelper.toBsShort(w.planDate)} • ${w.practicalAspect ?? w.theoryAspect ?? 'Session'}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          )),
                    ],
                    onChanged: (v) => setSheet(() => workPlanId = v),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                      controller: objCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                          labelText: 'Learning Objectives *')),
                  const SizedBox(height: 10),
                  TextField(
                      controller: matCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Tools & Materials Needed')),
                  const SizedBox(height: 10),
                  TextField(
                      controller: methCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Methodology')),
                  const SizedBox(height: 10),
                  TextField(
                      controller: assCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Assessment Method')),
                  const SizedBox(height: 10),
                  TextField(
                      controller: hwCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Homework / Practice')),
                  const SizedBox(height: 10),
                  TextField(
                      controller: notesCtrl,
                      decoration: const InputDecoration(labelText: 'Notes')),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () async {
                      if (objCtrl.text.trim().isEmpty) return;
                      await widget.settings.api
                          .upsertLessonPlan(LessonPlanModel(
                        id: existing?.id ??
                            'LP-${DateTime.now().millisecondsSinceEpoch}',
                        workPlanId: workPlanId,
                        groupId: groupId,
                        objectives: objCtrl.text.trim(),
                        materialsNeeded: matCtrl.text.trim(),
                        methodology: methCtrl.text.trim(),
                        assessmentMethod: assCtrl.text.trim(),
                        homework: hwCtrl.text.trim(),
                        notes: notesCtrl.text.trim(),
                      ));
                      if (ctx.mounted) Navigator.pop(ctx);
                      _load();
                    },
                    child: const Text('Save Lesson Plan'),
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
        ? _plans
        : _plans.where((p) => p.groupId == _selectedGroupId).toList();

    return Scaffold(
      appBar: AppBar(title: Text('CTEVT Lesson Plans (${visible.length})')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openLessonPlanForm(),
        icon: const Icon(Icons.assignment_add),
        label: const Text('New Lesson'),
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
                    ? const Center(child: Text('No lesson plans created yet.'))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
                        itemCount: visible.length,
                        itemBuilder: (_, i) {
                          final lp = visible[i];
                          final grp = _groups
                              .where((g) => g.id == lp.groupId)
                              .firstOrNull;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              title: Text(lp.objectives,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800)),
                              subtitle: Text(
                                  '${grp?.groupCode ?? ''} • ${lp.methodology ?? ''} • ${lp.assessmentMethod ?? ''}'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_rounded,
                                        size: 20),
                                    onPressed: () => _openLessonPlanForm(lp),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 20),
                                    onPressed: () async {
                                      await widget.settings.api
                                          .deleteLessonPlan(lp.id);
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

// 4. FINANCE FULL SUITE (Trainer Payouts, Cash Closing, Vendors/Parties)
class FinanceFullSuiteScreen extends StatefulWidget {
  final AppSettings settings;
  const FinanceFullSuiteScreen({super.key, required this.settings});

  @override
  State<FinanceFullSuiteScreen> createState() => _FinanceFullSuiteScreenState();
}

class _FinanceFullSuiteScreenState extends State<FinanceFullSuiteScreen> {
  bool _loading = true;
  List<TrainerPayoutModel> _payouts = [];
  List<TrainerModel> _trainers = [];
  List<CashClosingModel> _closings = [];
  List<PartyModel> _parties = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      widget.settings.api.fetchTrainerPayouts(),
      widget.settings.api.fetchTrainers(),
      widget.settings.api.fetchCashClosings(),
      widget.settings.api.fetchParties(),
    ]);
    if (!mounted) return;
    setState(() {
      _payouts = res[0] as List<TrainerPayoutModel>;
      _trainers = res[1] as List<TrainerModel>;
      _closings = res[2] as List<CashClosingModel>;
      _parties = res[3] as List<PartyModel>;
      _loading = false;
    });
  }

  Future<void> _addPayout() async {
    String? trainerId = _trainers.isNotEmpty ? _trainers.first.id : null;
    final amtCtrl = TextEditingController();
    String type = 'COMMISSION';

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
              const Text('Disburse Trainer Payout',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              if (_trainers.isNotEmpty)
                DropdownButtonFormField<String?>(
                  initialValue: trainerId,
                  decoration: const InputDecoration(labelText: 'Trainer'),
                  items: _trainers
                      .map((t) => DropdownMenuItem<String?>(
                          value: t.id, child: Text(t.name)))
                      .toList(),
                  onChanged: (v) => setSheet(() => trainerId = v),
                ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Payout Type'),
                items: ['COMMISSION', 'SALARY']
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) => setSheet(() => type = v ?? 'COMMISSION'),
              ),
              const SizedBox(height: 10),
              TextField(
                  controller: amtCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Amount (NPR) *')),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () async {
                  final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                  if (amt <= 0) return;
                  final now = DateTime.now();
                  await widget.settings.api
                      .upsertTrainerPayout(TrainerPayoutModel(
                    id: 'TPAY-${now.millisecondsSinceEpoch}',
                    voucherNo: 'PV-${now.millisecondsSinceEpoch % 100000}',
                    trainerId: trainerId,
                    payoutType: type,
                    amount: amt,
                    payoutDate: now.toIso8601String().substring(0, 10),
                  ));
                  if (ctx.mounted) Navigator.pop(ctx);
                  _load();
                },
                child: const Text('Save Payout Voucher'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addCashClosing() async {
    final openCtrl = TextEditingController(text: '0');
    final inCtrl = TextEditingController(text: '0');
    final outCtrl = TextEditingController(text: '0');
    final physCtrl = TextEditingController(text: '0');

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
            const Text('Daily Counter Cash Closing',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                      controller: openCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Opening Cash')),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                      controller: inCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Cash Inflow')),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                      controller: outCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Cash Outflow')),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                      controller: physCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Physical Cash')),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                final op = double.tryParse(openCtrl.text.trim()) ?? 0;
                final inf = double.tryParse(inCtrl.text.trim()) ?? 0;
                final out = double.tryParse(outCtrl.text.trim()) ?? 0;
                final phy = double.tryParse(physCtrl.text.trim()) ?? 0;
                final exp = op + inf - out;
                final now = DateTime.now();
                await widget.settings.api.upsertCashClosing(CashClosingModel(
                  id: 'CC-${now.millisecondsSinceEpoch}',
                  closingDate: now.toIso8601String().substring(0, 10),
                  closingTime: DateFormat('HH:mm').format(now),
                  openingCash: op,
                  cashInflow: inf,
                  cashOutflow: out,
                  expectedCash: exp,
                  physicalCash: phy,
                  variance: phy - exp,
                  cashierName: widget.settings.session?.name ?? 'Admin',
                ));
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              },
              child: const Text('Save Cash Closing'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addParty() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final dueCtrl = TextEditingController(text: '0');
    String cat = 'TECHNICAL_SUPPLIER';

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
              const Text('Add Vendor / Party',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Party Name *')),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: cat,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  'LANDLORD',
                  'TECHNICAL_SUPPLIER',
                  'TAILORING_SUPPLIER',
                  'BEAUTICIAN_SUPPLIER',
                  'BAKERY_SUPPLIER',
                  'UTILITY_SERVICE',
                  'STATIONERY_MEDIA'
                ]
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) =>
                    setSheet(() => cat = v ?? 'TECHNICAL_SUPPLIER'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'Phone')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                        controller: dueCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Due (NPR)')),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  await widget.settings.api.upsertParty(PartyModel(
                    id: 'PTY-${DateTime.now().millisecondsSinceEpoch}',
                    category: cat,
                    name: nameCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                    currentDue: double.tryParse(dueCtrl.text.trim()) ?? 0,
                  ));
                  if (ctx.mounted) Navigator.pop(ctx);
                  _load();
                },
                child: const Text('Save Party'),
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
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Payouts, Cash & Vendors'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Payouts'),
              Tab(text: 'Cash Closing'),
              Tab(text: 'Vendors'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: _addPayout,
                      icon: const Icon(Icons.payments_rounded),
                      label: const Text('Add Payout'),
                    ),
                    body: _payouts.isEmpty
                        ? const Center(child: Text('No trainer payouts yet.'))
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                            itemCount: _payouts.length,
                            itemBuilder: (_, i) {
                              final p = _payouts[i];
                              final tr = _trainers
                                  .where((t) => t.id == p.trainerId)
                                  .firstOrNull;
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  title: Text(tr?.name ?? p.voucherNo,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800)),
                                  subtitle: Text(
                                      '${p.voucherNo} • ${p.payoutType} • ${NepaliDateHelper.toBsShort(p.payoutDate)} BS'),
                                  trailing: Text('NPR ${nf.format(p.amount)}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800)),
                                ),
                              );
                            },
                          ),
                  ),
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: _addCashClosing,
                      icon: const Icon(Icons.point_of_sale_rounded),
                      label: const Text('Close Cash'),
                    ),
                    body: _closings.isEmpty
                        ? const Center(child: Text('No cash closings yet.'))
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                            itemCount: _closings.length,
                            itemBuilder: (_, i) {
                              final c = _closings[i];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  title: Text(
                                      '${NepaliDateHelper.toBsShort(c.closingDate)} BS (${c.closingTime})',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800)),
                                  subtitle: Text(
                                      'Expected: NPR ${nf.format(c.expectedCash)} • Physical: NPR ${nf.format(c.physicalCash)}'),
                                  trailing: Chip(
                                    label: Text(
                                        'Var: ${nf.format(c.variance)}',
                                        style: const TextStyle(fontSize: 11)),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: _addParty,
                      icon: const Icon(Icons.store_rounded),
                      label: const Text('Add Vendor'),
                    ),
                    body: _parties.isEmpty
                        ? const Center(child: Text('No vendors/parties yet.'))
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                            itemCount: _parties.length,
                            itemBuilder: (_, i) {
                              final p = _parties[i];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  title: Text(p.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800)),
                                  subtitle: Text(
                                      '${p.category} • Due: NPR ${nf.format(p.currentDue)}'),
                                  trailing: p.phone != null && p.phone!.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.call_rounded,
                                              color: Colors.green),
                                          onPressed: () =>
                                              QuickActions.call(p.phone!),
                                        )
                                      : null,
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

// 5. REFERRAL PARTNERS / AGENTS (CRUD)
class AgentsScreen extends StatefulWidget {
  final AppSettings settings;
  const AgentsScreen({super.key, required this.settings});

  @override
  State<AgentsScreen> createState() => _AgentsScreenState();
}

class _AgentsScreenState extends State<AgentsScreen> {
  bool _loading = true;
  List<AgentModel> _agents = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await widget.settings.api.fetchAgents();
    if (!mounted) return;
    setState(() {
      _agents = list;
      _loading = false;
    });
  }

  Future<void> _addAgent() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final rateCtrl = TextEditingController(text: '10');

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
            const Text('Add Referral Agent',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Agent Name *')),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Phone *')),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 110,
                  child: TextField(
                      controller: rateCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Comm. %')),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty ||
                    phoneCtrl.text.trim().isEmpty) {
                  return;
                }
                final now = DateTime.now().millisecondsSinceEpoch;
                await widget.settings.api.upsertAgent(AgentModel(
                  id: 'AGT-$now',
                  code: 'AG-${now % 10000}',
                  name: nameCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                  commissionRate: double.tryParse(rateCtrl.text.trim()) ?? 10,
                ));
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              },
              child: const Text('Save Agent'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Referral Agents (${_agents.length})')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addAgent,
        icon: const Icon(Icons.handshake_rounded),
        label: const Text('Add Agent'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _agents.isEmpty
              ? const Center(child: Text('No referral agents yet.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                  itemCount: _agents.length,
                  itemBuilder: (_, i) {
                    final a = _agents[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(a.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text(
                            '${a.code} • ${a.phone} • ${a.commissionRate.toStringAsFixed(0)}% Commission'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.call_rounded,
                                  color: Colors.green),
                              onPressed: () => QuickActions.call(a.phone),
                            ),
                            IconButton(
                              icon: const Icon(Icons.chat_rounded,
                                  color: Color(0xFF16A34A)),
                              onPressed: () => QuickActions.whatsApp(a.phone),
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
