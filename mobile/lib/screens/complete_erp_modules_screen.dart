import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../theme/erp_tokens.dart';
import '../utils/nepali_date_helper.dart';
import '../widgets/erp_academic_cards.dart';
import '../widgets/erp_detail_sheet.dart';
import '../widgets/erp_entity_card.dart';

// 1. OCCUPATIONS MASTER (2-Tier Card + Full 360° Detail Sheet + Search + CRUD)
class OccupationsScreen extends StatefulWidget {
  final AppSettings settings;
  const OccupationsScreen({super.key, required this.settings});

  @override
  State<OccupationsScreen> createState() => _OccupationsScreenState();
}

class _OccupationsScreenState extends State<OccupationsScreen> {
  bool _loading = true;
  List<OccupationModel> _items = [];
  String _search = '';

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
          child: SingleChildScrollView(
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
                          decoration: const InputDecoration(
                              labelText: 'CTEVT / Trade Code')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: [
                          'Vocational',
                          'Hospitality',
                          'Healthcare',
                          'IT',
                          'Beauty & Fashion'
                        ].contains(category)
                            ? category
                            : 'Vocational',
                        decoration:
                            const InputDecoration(labelText: 'Sector / Category'),
                        items: [
                          'Vocational',
                          'Hospitality',
                          'Healthcare',
                          'IT',
                          'Beauty & Fashion'
                        ]
                            .map((c) =>
                                DropdownMenuItem(value: c, child: Text(c)))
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
                    maxLines: 3,
                    decoration: const InputDecoration(
                        labelText: 'Occupation Scope & Description')),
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
      ),
    );
  }

  Future<void> _deleteOccupation(OccupationModel o) async {
    final ok = await ErpConfirmDialog.confirmDelete(
      context,
      title: 'Delete Occupation?',
      itemName: o.name,
    );
    if (!ok) return;
    await widget.settings.api.deleteOccupation(o.id);
    _load();
  }

  void _showOccupationDetail(OccupationModel o) {
    showErpDetailSheet(
      context,
      title: o.name,
      code: (o.code != null && o.code!.isNotEmpty) ? o.code : o.id,
      subtitle: o.category,
      statusLabel: o.status,
      avatarIcon: Icons.category_rounded,
      chips: [
        ErpDetailChip(
          label: 'Sector: ${o.category}',
          icon: Icons.layers_outlined,
          tone: ErpTone.info,
        ),
        if (o.code != null && o.code!.isNotEmpty)
          ErpDetailChip(
            label: 'Code: ${o.code}',
            icon: Icons.qr_code_2_rounded,
            tone: ErpTone.brand,
          ),
      ],
      fields: [
        ErpCardField(
          label: 'Occupation Title',
          value: o.name,
          icon: Icons.work_outline_rounded,
          fullWidth: true,
        ),
        ErpCardField(
          label: 'Trade Sector',
          value: o.category,
          icon: Icons.domain_rounded,
        ),
        ErpCardField(
          label: 'Trade Code',
          value: (o.code != null && o.code!.isNotEmpty) ? o.code! : 'Standard',
          icon: Icons.tag_rounded,
        ),
      ],
      sections: [
        ErpDetailSection(
          title: 'Occupation Profile & Competency Scope',
          content: (o.description != null && o.description!.trim().isNotEmpty)
              ? o.description!
              : 'CTEVT aligned vocational occupation under the ${o.category} sector.',
          icon: Icons.description_outlined,
          tone: ErpTone.brand,
        ),
      ],
      onEdit: () => _openForm(o),
      onDelete: () => _deleteOccupation(o),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _items.where((o) {
      if (_search.isEmpty) return true;
      final q = _search.toLowerCase();
      return o.name.toLowerCase().contains(q) ||
          o.category.toLowerCase().contains(q) ||
          (o.code ?? '').toLowerCase().contains(q);
    }).toList();
    final sectors = _items.map((e) => e.category).toSet().length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Occupations Master (${filtered.length})'),
        actions: [
          IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Trade'),
      ),
      body: Column(
        children: [
          ErpKpiStrip(
            items: [
              ErpKpiItem(
                label: 'Occupations',
                value: '${_items.length}',
                icon: Icons.category_rounded,
                tone: ErpTone.brand,
              ),
              ErpKpiItem(
                label: 'Sectors',
                value: '$sectors',
                icon: Icons.domain_rounded,
                tone: ErpTone.info,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Search occupation name, code, sector...',
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : filtered.isEmpty
                      ? ErpEmptyState(
                          icon: Icons.category_outlined,
                          title: _search.isNotEmpty
                              ? 'No Matching Occupations'
                              : 'No Vocational Occupations Added',
                          subtitle: _search.isNotEmpty
                              ? 'Try clearing your search keyword.'
                              : 'Define CTEVT vocational trades and occupational sectors.',
                          actionLabel:
                              _search.isNotEmpty ? null : 'Add First Occupation',
                          onAction: _search.isNotEmpty ? null : () => _openForm(),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                          itemCount: filtered.length,
                          itemBuilder: (_, i) {
                            final o = filtered[i];
                            return ErpEntityCard(
                              title: o.name,
                              code: (o.code != null && o.code!.isNotEmpty)
                                  ? o.code
                                  : null,
                              subtitle: o.category,
                              statusLabel: o.status,
                              avatarIcon: Icons.category_rounded,
                              onTap: () => _showOccupationDetail(o),
                              fields: [
                                ErpCardField(
                                  label: 'Sector',
                                  value: o.category,
                                  icon: Icons.domain_outlined,
                                ),
                                ErpCardField(
                                  label: 'Trade Code',
                                  value: (o.code != null && o.code!.isNotEmpty)
                                      ? o.code!
                                      : 'CTEVT Trade',
                                  icon: Icons.qr_code_rounded,
                                ),
                              ],
                              previewLabel: (o.description != null &&
                                      o.description!.trim().isNotEmpty)
                                  ? 'Scope & Description'
                                  : null,
                              previewText: o.description,
                              actions: [
                                ErpCardAction(
                                  label: 'Edit Occupation',
                                  icon: Icons.edit_outlined,
                                  tone: ErpTone.info,
                                  onTap: () => _openForm(o),
                                ),
                                ErpCardAction(
                                  label: 'Delete Occupation',
                                  icon: Icons.delete_outline_rounded,
                                  tone: ErpTone.danger,
                                  onTap: () => _deleteOccupation(o),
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

// 2. ADMISSIONS & FEE AGREEMENTS (2-Tier Card + Full 360° Contract View + CRUD)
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

  Future<void> _openAdmissionForm([AdmissionModel? existing]) async {
    String? studentId = existing?.studentId ??
        (_students.isNotEmpty ? _students.first.id : null);
    String? courseId =
        existing?.courseId ?? (_courses.isNotEmpty ? _courses.first.id : null);
    final totalCtrl = TextEditingController(
      text: existing != null
          ? existing.totalFee.toStringAsFixed(0)
          : (_courses.isNotEmpty
              ? _courses.first.price.toStringAsFixed(0)
              : '15000'),
    );
    final discCtrl = TextEditingController(
        text: existing != null ? existing.discount.toStringAsFixed(0) : '0');
    String plan = existing?.paymentPlan ?? 'INSTALLMENT_2';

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
                        ? 'New Admission Agreement'
                        : 'Edit Admission Agreement',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                if (_students.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: _students.any((s) => s.id == studentId)
                        ? studentId
                        : null,
                    decoration: const InputDecoration(labelText: 'Trainee *'),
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
                          decoration: const InputDecoration(
                              labelText: 'Total Fee (NPR)')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                          controller: discCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Discount (NPR)')),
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
                      id: existing?.id ?? 'ADM-${now.millisecondsSinceEpoch}',
                      studentId: studentId,
                      courseId: courseId,
                      agreementNo: existing?.agreementNo ??
                          'AGR-${now.year}-${now.millisecondsSinceEpoch % 10000}',
                      agreementDate: existing?.agreementDate ??
                          now.toIso8601String().substring(0, 10),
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

  void _showAdmissionDetail(
    AdmissionModel a,
    StudentModel? st,
    CourseModel? cr,
  ) {
    final nf = NumberFormat('#,##0');
    final bs = NepaliDateHelper.toBsShort(a.agreementDate);
    showErpDetailSheet(
      context,
      title: st?.name ?? a.agreementNo,
      code: a.agreementNo,
      subtitle: st?.tgid,
      statusLabel: a.status,
      tone: ErpTone.success,
      chips: [
        if (cr != null)
          ErpDetailChip(
            label: cr.title,
            icon: Icons.school_rounded,
            tone: ErpTone.brand,
          ),
        ErpDetailChip(
          label: 'Signed: $bs BS (${a.agreementDate})',
          icon: Icons.event_available_rounded,
          tone: ErpTone.info,
        ),
        ErpDetailChip(
          label: a.paymentPlan,
          icon: Icons.payments_outlined,
          tone: ErpTone.teal,
        ),
      ],
      fields: [
        ErpCardField(
          label: 'Standard Course Fee',
          value: 'NPR ${nf.format(a.totalFee)}',
          icon: Icons.sell_outlined,
        ),
        ErpCardField(
          label: 'Scholarship / Discount',
          value: 'NPR ${nf.format(a.discount)}',
          icon: Icons.discount_outlined,
        ),
        ErpCardField(
          label: 'Net Agreed Fee (13% VAT Incl.)',
          value: 'NPR ${nf.format(a.agreedFee)}',
          icon: Icons.account_balance_wallet_outlined,
          valueColor: const Color(0xFF059669),
          fullWidth: true,
        ),
      ],
      sections: [
        ErpDetailSection(
          title: 'Institutional Fee Policy (२-किस्ता नियम)',
          content: a.paymentPlan == 'INSTALLMENT_2'
              ? '50% First Installment due at Admission (NPR ${nf.format(a.agreedFee / 2)}).\n50% Second Installment due within 1 Month prior to OJT deployment and Certificate issuance.'
              : 'Payment Plan: ${a.paymentPlan} • Agreed Contract Fee: NPR ${nf.format(a.agreedFee)}.',
          icon: Icons.gavel_rounded,
          tone: ErpTone.brand,
        ),
      ],
      onEdit: () => _openAdmissionForm(a),
      onCall: (st != null && st.phone.isNotEmpty)
          ? () => QuickActions.call(st.phone)
          : null,
      onWhatsApp: (st != null && st.phone.isNotEmpty)
          ? () => QuickActions.whatsApp(st.phone)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final nf = NumberFormat('#,##0');
    final totalAgreed =
        _admissions.fold<double>(0, (sum, a) => sum + a.agreedFee);

    return Scaffold(
      appBar: AppBar(
        title: Text('Admissions & Agreements (${_admissions.length})'),
        actions: [
          IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAdmissionForm(),
        icon: const Icon(Icons.how_to_reg_rounded),
        label: const Text('New Agreement'),
      ),
      body: Column(
        children: [
          ErpKpiStrip(
            items: [
              ErpKpiItem(
                label: 'Agreements',
                value: '${_admissions.length}',
                icon: Icons.how_to_reg_rounded,
                tone: ErpTone.brand,
              ),
              ErpKpiItem(
                label: 'Contract Value',
                value: 'NPR ${nf.format(totalAgreed)}',
                icon: Icons.payments_rounded,
                tone: ErpTone.success,
              ),
            ],
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _admissions.isEmpty
                      ? ErpEmptyState(
                          icon: Icons.how_to_reg_outlined,
                          title: 'No Admission Agreements Yet',
                          subtitle:
                              'Create formal trainee fee agreements with 2-installment or scholarship plans.',
                          actionLabel: 'Create Agreement',
                          onAction: () => _openAdmissionForm(),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
                          itemCount: _admissions.length,
                          itemBuilder: (_, i) {
                            final a = _admissions[i];
                            final st = _students
                                .where((s) => s.id == a.studentId)
                                .firstOrNull;
                            final cr = _courses
                                .where((c) => c.id == a.courseId)
                                .firstOrNull;
                            final bs =
                                NepaliDateHelper.toBsShort(a.agreementDate);

                            return ErpEntityCard(
                              title: st?.name ?? a.agreementNo,
                              code: a.agreementNo,
                              subtitle: st?.tgid,
                              statusLabel: a.paymentPlan.replaceAll('_', ' '),
                              tone: ErpTone.success,
                              onTap: () => _showAdmissionDetail(a, st, cr),
                              fields: [
                                ErpCardField(
                                  label: 'Enrolled Course',
                                  value: cr?.title ?? 'Vocational Program',
                                  icon: Icons.school_outlined,
                                  fullWidth: true,
                                ),
                                ErpCardField(
                                  label: 'Agreed Net Fee',
                                  value: 'NPR ${nf.format(a.agreedFee)}',
                                  icon: Icons.payments_outlined,
                                  valueColor: const Color(0xFF059669),
                                ),
                                ErpCardField(
                                  label: 'Agreement Date',
                                  value: '$bs BS',
                                  icon: Icons.event_outlined,
                                ),
                              ],
                              highlight: a.discount > 0
                                  ? ErpCardHighlight(
                                      text:
                                          'Scholarship / Discount Applied: NPR ${nf.format(a.discount)}',
                                      icon: Icons.stars_rounded,
                                      tone: ErpTone.info,
                                    )
                                  : null,
                              actions: [
                                if (st != null && st.phone.isNotEmpty)
                                  ErpCardAction(
                                    label: 'Call Trainee',
                                    icon: Icons.call_rounded,
                                    tone: ErpTone.success,
                                    onTap: () => QuickActions.call(st.phone),
                                  ),
                                ErpCardAction(
                                  label: 'Edit Agreement',
                                  icon: Icons.edit_outlined,
                                  tone: ErpTone.info,
                                  onTap: () => _openAdmissionForm(a),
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

// 3. CTEVT 4-STEP LESSON PLAN (100% Reference #2 Card + Reference #4 Step 1-4 Detail + Duplicate)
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
  List<CourseModel> _courses = [];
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
      widget.settings.api.fetchCourses(),
    ]);
    if (!mounted) return;
    setState(() {
      _plans = res[0] as List<LessonPlanModel>;
      _groups = res[1] as List<TrainingGroupModel>;
      _workPlans = res[2] as List<WorkPlanModel>;
      _courses = res[3] as List<CourseModel>;
      _loading = false;
    });
  }

  Future<void> _duplicateLessonPlan(LessonPlanModel lp) async {
    await widget.settings.api.upsertLessonPlan(LessonPlanModel(
      id: 'LP-${DateTime.now().millisecondsSinceEpoch}',
      workPlanId: lp.workPlanId,
      groupId: lp.groupId,
      objectives: '${lp.objectives} (Copy)',
      materialsNeeded: lp.materialsNeeded,
      methodology: lp.methodology,
      assessmentMethod: lp.assessmentMethod,
      homework: lp.homework,
      notes: lp.notes,
    ));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('4-Step Lesson Plan duplicated!')),
      );
    }
    _load();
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
        text: existing?.assessmentMethod ?? 'Direct Observation');
    final hwCtrl = TextEditingController(text: existing?.homework ?? '');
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
          final grp = _groups.where((g) => g.id == groupId).firstOrNull;
          final crs = _courses.where((c) => c.id == grp?.courseId).firstOrNull;

          return ErpFormSheetShell(
            title: existing == null
                ? 'Create CTEVT Lesson Plan'
                : 'Edit CTEVT Lesson Plan',
            subtitle:
                '${crs?.title ?? grp?.groupCode ?? 'CTEVT Program'} • 4-Step Instructional Plan',
            icon: Icons.assignment_rounded,
            primaryLabel:
                existing == null ? 'Save Lesson Plan' : 'Update Lesson Plan',
            onDelete:
                existing != null ? () => _deleteLessonPlan(existing) : null,
            onSave: () async {
              if (objCtrl.text.trim().isEmpty) return;
              await widget.settings.api.upsertLessonPlan(LessonPlanModel(
                id: existing?.id ??
                    'LP-${DateTime.now().millisecondsSinceEpoch}',
                workPlanId: validWpId,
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
            children: [
              ErpFormSectionCard(
                title: 'Batch & Work Plan Session Link',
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
                        workPlanId = null;
                      }),
                    ),
                    const SizedBox(height: 10),
                  ],
                  DropdownButtonFormField<String?>(
                    initialValue: validWpId,
                    decoration: const InputDecoration(
                        labelText: 'Link Work Plan Session'),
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
                ],
              ),
              ErpFormSectionCard(
                title: 'Step 1 & 2 • Objectives & Teaching Methodology',
                icon: Icons.track_changes_rounded,
                tone: ErpTone.brand,
                children: [
                  TextField(
                      controller: objCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                          labelText:
                              'Step 1: Learning Objectives (सिकाइ उद्देश्यहरू) *')),
                  const SizedBox(height: 10),
                  TextField(
                      controller: methCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                          labelText:
                              'Step 2: Learning Activities & Methodology')),
                  const SizedBox(height: 10),
                  TextField(
                      controller: matCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                          labelText: 'Tools, Equipment & Teaching Aids')),
                ],
              ),
              ErpFormSectionCard(
                title: 'Step 3 & 4 • Assessment & Consolidation',
                icon: Icons.fact_check_rounded,
                tone: ErpTone.success,
                children: [
                  TextField(
                      controller: assCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Step 3: Assessment & Verification Method')),
                  const SizedBox(height: 10),
                  TextField(
                      controller: hwCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                          labelText:
                              'Step 4: Consolidation / Homework / Practice')),
                  const SizedBox(height: 10),
                  TextField(
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                          labelText: 'Next Lesson / Trainer Notes')),
                ],
              ),
              const ErpTipBanner(
                text:
                    'Tip: CTEVT 4-Step ढाँचा अनुसार सिकाइ उद्देश्य, शिक्षण गतिविधि, मूल्याङ्कन विधि र गृहकार्य स्पष्ट खुलाउनुहोस्।',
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

  void _showLessonPlanDetail(
    LessonPlanModel lp,
    TrainingGroupModel? grp,
    WorkPlanModel? wp,
    CourseModel? crs,
  ) {
    showErpAcademicDetailSheet(
      context,
      screenTitle: 'Lesson Plan – Detail',
      screenSubtitle: 'CTEVT 4-Step Instructional Plan',
      categoryPill: '📋 Lesson',
      heroTitle: lp.objectives,
      heroBadges: [
        const ErpStatusBadge(
          label: '4-Step Plan',
          tone: ErpTone.purple,
          icon: Icons.layers_rounded,
        ),
        ErpStatusBadge(
          label: wp != null ? 'Linked ✓' : 'Standalone',
          tone: wp != null ? ErpTone.success : ErpTone.info,
          icon: Icons.link_rounded,
        ),
        if (grp != null)
          ErpStatusBadge(
            label: '${grp.groupCode} (Shift ${grp.shift})',
            tone: ErpTone.brand,
            icon: Icons.groups_rounded,
          ),
      ],
      summaryFields: [
        if (crs != null)
          ErpCardField(
            label: 'Course',
            value: crs.title,
            icon: Icons.school_rounded,
          ),
        if (wp != null)
          ErpCardField(
            label: 'Session',
            value:
                '${NepaliDateHelper.toBsShort(wp.planDate)} BS (${wp.plannedHours}h)',
            icon: Icons.calendar_today_rounded,
          ),
      ],
      steps: [
        ErpAcademicStep(
          stepBadge: 'Step 1',
          stepSubtitle: 'Learning Objectives',
          nepaliAndEnglishTitle: 'सिकाइ उद्देश्यहरू (Learning Objectives)',
          content: lp.objectives,
          icon: Icons.track_changes_rounded,
          tone: ErpTone.purple,
          filterCategory: 'Lesson Content',
        ),
        ErpAcademicStep(
          stepBadge: 'Step 2',
          stepSubtitle: 'Learning Activities',
          nepaliAndEnglishTitle: 'सिकाइ गतिविधि (Learning Activities)',
          content: (lp.methodology != null && lp.methodology!.trim().isNotEmpty)
              ? lp.methodology!
              : 'Demonstration, guided hands-on practice & coaching',
          secondaryTitle: (lp.materialsNeeded != null &&
                  lp.materialsNeeded!.trim().isNotEmpty)
              ? 'Tools, Equipment & Materials (शैक्षिक सामग्री)'
              : null,
          secondaryContent: lp.materialsNeeded,
          icon: Icons.play_arrow_rounded,
          tone: ErpTone.info,
          filterCategory: 'Materials & Aids',
        ),
        ErpAcademicStep(
          stepBadge: 'Step 3',
          stepSubtitle: 'Assessment',
          nepaliAndEnglishTitle: 'मूल्याङ्कन विधि र मापदण्ड (Assessment)',
          content: (lp.assessmentMethod != null &&
                  lp.assessmentMethod!.trim().isNotEmpty)
              ? lp.assessmentMethod!
              : 'Direct practical observation & oral questioning',
          icon: Icons.fact_check_rounded,
          tone: ErpTone.success,
          filterCategory: 'Assessment',
        ),
        if ((lp.homework != null && lp.homework!.trim().isNotEmpty) ||
            (lp.notes != null && lp.notes!.trim().isNotEmpty))
          ErpAcademicStep(
            stepBadge: 'Step 4',
            stepSubtitle: 'Consolidation',
            nepaliAndEnglishTitle: 'समापन / एकीकरण (Consolidation & Practice)',
            content: (lp.homework != null && lp.homework!.trim().isNotEmpty)
                ? lp.homework!
                : 'Recap of key safety steps and practical procedures.',
            secondaryTitle:
                (lp.notes != null && lp.notes!.trim().isNotEmpty)
                    ? 'अर्को पाठ / प्रशिक्षक नोट्स (Trainer Notes)'
                    : null,
            secondaryContent: lp.notes,
            icon: Icons.flag_rounded,
            tone: ErpTone.warning,
            filterCategory: 'Notes',
          ),
      ],
      editButtonLabel: 'Edit Lesson Plan',
      onEdit: () => _openLessonPlanForm(lp),
      onDuplicate: () => _duplicateLessonPlan(lp),
      onDelete: () => _deleteLessonPlan(lp),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _selectedGroupId == null
        ? _plans
        : _plans.where((p) => p.groupId == _selectedGroupId).toList();
    final linkedWpCount = visible
        .where((p) => p.workPlanId != null && p.workPlanId!.isNotEmpty)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Text('CTEVT Lesson Plans (${visible.length})'),
        actions: [
          IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openLessonPlanForm(),
        icon: const Icon(Icons.assignment_add),
        label: const Text('New Lesson'),
      ),
      body: Column(
        children: [
          ErpKpiStrip(
            items: [
              ErpKpiItem(
                label: 'Lesson Plans',
                value: '${visible.length}',
                icon: Icons.assignment_rounded,
                tone: ErpTone.purple,
              ),
              ErpKpiItem(
                label: 'WorkPlan Linked',
                value: '$linkedWpCount',
                icon: Icons.link_rounded,
                tone: ErpTone.success,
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
                          icon: Icons.assignment_outlined,
                          title: 'No CTEVT Lesson Plans Yet',
                          subtitle:
                              'Prepare 4-step objectives, tools, methodology, and assessment criteria for each session.',
                          actionLabel: 'Create Lesson Plan',
                          onAction: () => _openLessonPlanForm(),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                          itemCount: visible.length,
                          itemBuilder: (_, i) {
                            final lp = visible[i];
                            final grp = _groups
                                .where((g) => g.id == lp.groupId)
                                .firstOrNull;
                            final crs = _courses
                                .where((c) => c.id == grp?.courseId)
                                .firstOrNull;
                            final wp = _workPlans
                                .where((w) => w.id == lp.workPlanId)
                                .firstOrNull;

                            return ErpLessonPlanCard(
                              badgeLabel: wp != null ? 'Linked ✓' : '4-Step',
                              badgeTone:
                                  wp != null ? ErpTone.success : ErpTone.purple,
                              objectiveText: lp.objectives,
                              primaryTag: crs?.title ??
                                  grp?.groupCode ??
                                  'CTEVT Program',
                              secondaryTag: '4-Step Plan',
                              metaLeft: wp != null
                                  ? 'Session: ${NepaliDateHelper.toBsShort(wp.planDate)} BS'
                                  : 'Batch: ${grp?.groupCode ?? 'All'}',
                              metaMiddle:
                                  'Duration: ${wp?.plannedHours ?? 2} Hours',
                              metaRightPill:
                                  grp != null ? 'Shift ${grp.shift}' : null,
                              box1Label: 'Methodology',
                              box1Value:
                                  lp.methodology ?? 'Demonstration + Practical',
                              box2Label: 'Assessment',
                              box2Value:
                                  lp.assessmentMethod ?? 'Direct observation',
                              row1Title: 'Materials & Aids',
                              row1Subtitle: lp.materialsNeeded,
                              row2Title: 'Homework / Practice',
                              row2Subtitle: lp.homework ?? lp.notes,
                              onView: () =>
                                  _showLessonPlanDetail(lp, grp, wp, crs),
                              onEdit: () => _openLessonPlanForm(lp),
                              onDuplicate: () => _duplicateLessonPlan(lp),
                              onDelete: () => _deleteLessonPlan(lp),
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

// 4. FINANCE FULL SUITE (Trainer Payouts, Cash Closing, Vendors/Parties — 2-Tier Cards)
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
    final remarksCtrl = TextEditingController();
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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Disburse Trainer Payout',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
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
                const SizedBox(height: 10),
                TextField(
                    controller: remarksCtrl,
                    decoration: const InputDecoration(labelText: 'Remarks')),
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
                      remarks: remarksCtrl.text.trim(),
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
        child: SingleChildScrollView(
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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Add Vendor / Party',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextField(
                    controller: nameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Party Name *')),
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
                          decoration:
                              const InputDecoration(labelText: 'Phone')),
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
          actions: [
            IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _load),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: 'Payouts (${_payouts.length})'),
              Tab(text: 'Cash (${_closings.length})'),
              Tab(text: 'Vendors (${_parties.length})'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  // 1. Payouts
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: _addPayout,
                      icon: const Icon(Icons.payments_rounded),
                      label: const Text('Add Payout'),
                    ),
                    body: _payouts.isEmpty
                        ? ErpEmptyState(
                            icon: Icons.payments_outlined,
                            title: 'No Trainer Payouts Yet',
                            subtitle:
                                'Disburse trainer salaries or batch commissions with voucher tracking.',
                            actionLabel: 'Disburse Payout',
                            onAction: _addPayout,
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                            itemCount: _payouts.length,
                            itemBuilder: (_, i) {
                              final p = _payouts[i];
                              final tr = _trainers
                                  .where((t) => t.id == p.trainerId)
                                  .firstOrNull;
                              final bs =
                                  NepaliDateHelper.toBsShort(p.payoutDate);
                              return ErpEntityCard(
                                title: tr?.name ?? 'Certified Trainer',
                                code: p.voucherNo,
                                subtitle: p.payoutType,
                                statusLabel: 'NPR ${nf.format(p.amount)}',
                                tone: ErpTone.success,
                                avatarIcon: Icons.payments_rounded,
                                onTap: () => showErpDetailSheet(
                                  context,
                                  title: tr?.name ?? p.voucherNo,
                                  code: p.voucherNo,
                                  statusLabel: p.payoutType,
                                  tone: ErpTone.success,
                                  fields: [
                                    ErpCardField(
                                      label: 'Amount Disbursed',
                                      value: 'NPR ${nf.format(p.amount)}',
                                      icon: Icons.payments_outlined,
                                    ),
                                    ErpCardField(
                                      label: 'Payout Date',
                                      value: '$bs BS (${p.payoutDate})',
                                      icon: Icons.event_outlined,
                                    ),
                                    ErpCardField(
                                      label: 'Method',
                                      value: p.paymentMethod,
                                      icon: Icons.account_balance_outlined,
                                    ),
                                  ],
                                  sections: [
                                    if (p.remarks != null &&
                                        p.remarks!.trim().isNotEmpty)
                                      ErpDetailSection(
                                        title: 'Voucher Remarks',
                                        content: p.remarks!,
                                      ),
                                  ],
                                ),
                                fields: [
                                  ErpCardField(
                                    label: 'Payout Date',
                                    value: '$bs BS',
                                    icon: Icons.event_outlined,
                                  ),
                                  ErpCardField(
                                    label: 'Payment Mode',
                                    value: p.paymentMethod,
                                    icon: Icons.account_balance_outlined,
                                  ),
                                ],
                              );
                            },
                          ),
                  ),

                  // 2. Cash Closing
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: _addCashClosing,
                      icon: const Icon(Icons.point_of_sale_rounded),
                      label: const Text('Close Cash'),
                    ),
                    body: _closings.isEmpty
                        ? ErpEmptyState(
                            icon: Icons.point_of_sale_outlined,
                            title: 'No Cash Closings Logged',
                            subtitle:
                                'Reconcile daily counter opening, inflow, outflow, and physical cash.',
                            actionLabel: 'Close Counter Cash',
                            onAction: _addCashClosing,
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                            itemCount: _closings.length,
                            itemBuilder: (_, i) {
                              final c = _closings[i];
                              final bs =
                                  NepaliDateHelper.toBsShort(c.closingDate);
                              final balanced = c.variance == 0;
                              return ErpEntityCard(
                                title: '$bs BS • ${c.closingTime}',
                                code: c.cashierName ?? 'Counter',
                                statusLabel: balanced
                                    ? 'Balanced ✓'
                                    : 'Var: ${nf.format(c.variance)}',
                                tone:
                                    balanced ? ErpTone.success : ErpTone.warning,
                                avatarIcon: Icons.point_of_sale_rounded,
                                fields: [
                                  ErpCardField(
                                    label: 'Expected Cash',
                                    value: 'NPR ${nf.format(c.expectedCash)}',
                                    icon: Icons.calculate_outlined,
                                  ),
                                  ErpCardField(
                                    label: 'Physical Cash',
                                    value: 'NPR ${nf.format(c.physicalCash)}',
                                    icon: Icons.account_balance_wallet_outlined,
                                  ),
                                  ErpCardField(
                                    label: 'Cash Inflow',
                                    value: '+ NPR ${nf.format(c.cashInflow)}',
                                    icon: Icons.south_west_rounded,
                                  ),
                                  ErpCardField(
                                    label: 'Cash Outflow',
                                    value: '- NPR ${nf.format(c.cashOutflow)}',
                                    icon: Icons.north_east_rounded,
                                  ),
                                ],
                              );
                            },
                          ),
                  ),

                  // 3. Vendors / Parties
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: _addParty,
                      icon: const Icon(Icons.store_rounded),
                      label: const Text('Add Vendor'),
                    ),
                    body: _parties.isEmpty
                        ? ErpEmptyState(
                            icon: Icons.storefront_outlined,
                            title: 'No Vendors / Parties Yet',
                            subtitle:
                                'Track lab material suppliers, landlords, and payable balances.',
                            actionLabel: 'Add Vendor',
                            onAction: _addParty,
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                            itemCount: _parties.length,
                            itemBuilder: (_, i) {
                              final p = _parties[i];
                              final hasDue = p.currentDue > 0;
                              return ErpEntityCard(
                                title: p.name,
                                subtitle: p.category.replaceAll('_', ' '),
                                statusLabel: hasDue
                                    ? 'Due: NPR ${nf.format(p.currentDue)}'
                                    : 'Cleared',
                                tone: hasDue ? ErpTone.warning : ErpTone.success,
                                avatarIcon: Icons.storefront_rounded,
                                fields: [
                                  ErpCardField(
                                    label: 'Category',
                                    value: p.category.replaceAll('_', ' '),
                                    icon: Icons.category_outlined,
                                  ),
                                  ErpCardField(
                                    label: 'Phone',
                                    value: (p.phone != null &&
                                            p.phone!.isNotEmpty)
                                        ? p.phone!
                                        : '—',
                                    icon: Icons.phone_outlined,
                                  ),
                                ],
                                actions: [
                                  if (p.phone != null && p.phone!.isNotEmpty)
                                    ErpCardAction(
                                      label: 'Call Vendor',
                                      icon: Icons.call_rounded,
                                      tone: ErpTone.success,
                                      onTap: () => QuickActions.call(p.phone!),
                                    ),
                                  if (p.phone != null && p.phone!.isNotEmpty)
                                    ErpCardAction(
                                      label: 'WhatsApp Vendor',
                                      icon: Icons.chat_rounded,
                                      tone: ErpTone.teal,
                                      onTap: () =>
                                          QuickActions.whatsApp(p.phone!),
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

// 5. REFERRAL PARTNERS / AGENTS (2-Tier Card + Full 360° Sheet + CRUD)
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
        child: SingleChildScrollView(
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
                        decoration:
                            const InputDecoration(labelText: 'Phone *')),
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Referral Agents (${_agents.length})'),
        actions: [
          IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addAgent,
        icon: const Icon(Icons.handshake_rounded),
        label: const Text('Add Agent'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _agents.isEmpty
              ? ErpEmptyState(
                  icon: Icons.handshake_outlined,
                  title: 'No Referral Agents Yet',
                  subtitle:
                      'Register referral partners and track commission rates.',
                  actionLabel: 'Add Referral Agent',
                  onAction: _addAgent,
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                  itemCount: _agents.length,
                  itemBuilder: (_, i) {
                    final a = _agents[i];
                    return ErpEntityCard(
                      title: a.name,
                      code: a.code,
                      statusLabel: a.status,
                      tone: ErpTone.purple,
                      fields: [
                        ErpCardField(
                          label: 'Mobile',
                          value: a.phone,
                          icon: Icons.phone_outlined,
                        ),
                        ErpCardField(
                          label: 'Commission Rate',
                          value: '${a.commissionRate.toStringAsFixed(0)}%',
                          icon: Icons.percent_rounded,
                        ),
                      ],
                      actions: [
                        ErpCardAction(
                          label: 'Call Agent',
                          icon: Icons.call_rounded,
                          tone: ErpTone.success,
                          onTap: () => QuickActions.call(a.phone),
                        ),
                        ErpCardAction(
                          label: 'WhatsApp Agent',
                          icon: Icons.chat_rounded,
                          tone: ErpTone.teal,
                          onTap: () => QuickActions.whatsApp(a.phone),
                        ),
                      ],
                    );
                  },
                ),
    );
  }
}
