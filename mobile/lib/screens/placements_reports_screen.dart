import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../theme/erp_tokens.dart';
import '../utils/nepali_date_helper.dart';
import '../widgets/erp_detail_sheet.dart';
import '../widgets/erp_entity_card.dart';

// 1. PARTNER EMPLOYERS (2-Tier Card + Full 360° Sheet + Edit/Add)
class EmployersScreen extends StatefulWidget {
  final AppSettings settings;
  const EmployersScreen({super.key, required this.settings});

  @override
  State<EmployersScreen> createState() => _EmployersScreenState();
}

class _EmployersScreenState extends State<EmployersScreen> {
  bool _loading = true;
  List<EmployerModel> _employers = [];
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await widget.settings.api.fetchEmployers();
    if (!mounted) return;
    setState(() {
      _employers = list;
      _loading = false;
    });
  }

  Future<void> _openEmployerForm([EmployerModel? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final personCtrl =
        TextEditingController(text: existing?.contactPerson ?? '');
    final industryCtrl = TextEditingController(text: existing?.industry ?? '');
    final locCtrl = TextEditingController(text: existing?.location ?? '');
    bool mou = existing?.mouSigned ?? false;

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
                        ? 'Add Partner Employer'
                        : 'Edit Partner Employer',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Company / Employer *')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                          controller: personCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Contact Person')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                          controller: phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration:
                              const InputDecoration(labelText: 'Phone *')),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                          controller: industryCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Industry')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                          controller: locCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Location')),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Formal MoU Signed'),
                  value: mou,
                  onChanged: (v) => setSheet(() => mou = v),
                ),
                FilledButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty ||
                        phoneCtrl.text.trim().isEmpty) {
                      return;
                    }
                    await widget.settings.api.upsertEmployer(EmployerModel(
                      id: existing?.id ??
                          'EMP-${DateTime.now().millisecondsSinceEpoch}',
                      name: nameCtrl.text.trim(),
                      phone: phoneCtrl.text.trim(),
                      contactPerson: personCtrl.text.trim(),
                      industry: industryCtrl.text.trim(),
                      location: locCtrl.text.trim(),
                      mouSigned: mou,
                    ));
                    if (ctx.mounted) Navigator.pop(ctx);
                    _load();
                  },
                  child: const Text('Save Employer'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showEmployerDetail(EmployerModel e) {
    showErpDetailSheet(
      context,
      title: e.name,
      code: e.id,
      subtitle: e.industry,
      statusLabel: e.mouSigned ? 'MoU Signed' : 'Partner',
      tone: e.mouSigned ? ErpTone.success : ErpTone.info,
      avatarIcon: Icons.business_rounded,
      fields: [
        ErpCardField(
          label: 'Industry Sector',
          value: e.industry ?? 'Industry Partner',
          icon: Icons.domain_outlined,
        ),
        ErpCardField(
          label: 'Location',
          value: e.location ?? 'Kathmandu',
          icon: Icons.place_outlined,
        ),
        ErpCardField(
          label: 'Contact Person',
          value: e.contactPerson ?? 'HR / Supervisor',
          icon: Icons.person_outline_rounded,
        ),
        ErpCardField(
          label: 'Contact Phone',
          value: e.phone,
          icon: Icons.phone_outlined,
        ),
      ],
      onEdit: () => _openEmployerForm(e),
      onCall: () => QuickActions.call(e.phone),
      onWhatsApp: () => QuickActions.whatsApp(e.phone),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _employers.where((e) {
      if (_search.isEmpty) return true;
      final q = _search.toLowerCase();
      return e.name.toLowerCase().contains(q) ||
          (e.industry ?? '').toLowerCase().contains(q) ||
          (e.location ?? '').toLowerCase().contains(q);
    }).toList();
    final mouCount = _employers.where((e) => e.mouSigned).length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Partner Employers (${filtered.length})'),
        actions: [
          IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEmployerForm(),
        icon: const Icon(Icons.business_rounded),
        label: const Text('Add Employer'),
      ),
      body: Column(
        children: [
          ErpKpiStrip(
            items: [
              ErpKpiItem(
                label: 'Employers',
                value: '${_employers.length}',
                icon: Icons.business_rounded,
                tone: ErpTone.brand,
              ),
              ErpKpiItem(
                label: 'MoU Signed',
                value: '$mouCount',
                icon: Icons.verified_rounded,
                tone: ErpTone.success,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Search employer, industry, location...',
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
                          icon: Icons.business_outlined,
                          title: 'No Partner Employers Found',
                          subtitle:
                              'Add industry hosts for OJT deployments and graduate job placements.',
                          actionLabel: 'Add Employer',
                          onAction: () => _openEmployerForm(),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                          itemCount: filtered.length,
                          itemBuilder: (_, i) {
                            final e = filtered[i];
                            return ErpEntityCard(
                              title: e.name,
                              subtitle: e.industry ?? 'Industry Host',
                              topPillLabel:
                                  e.mouSigned ? 'MoU Signed ✓' : 'Partner',
                              topPillIcon: Icons.verified_outlined,
                              primaryActionTone: e.mouSigned
                                  ? ErpTone.success
                                  : ErpTone.info,
                              tags: [
                                ErpCardTag(
                                  label: e.location ?? 'Kathmandu',
                                  icon: Icons.place_outlined,
                                  tone: ErpTone.success,
                                ),
                                ErpCardTag(
                                  label: e.phone,
                                  icon: Icons.call_rounded,
                                  tone: ErpTone.purple,
                                ),
                              ],
                              commActions: [
                                ErpCommAction.call(
                                    () => QuickActions.call(e.phone)),
                                ErpCommAction.sms(
                                    () => QuickActions.sms(e.phone)),
                                ErpCommAction.whatsApp(
                                    () => QuickActions.whatsApp(e.phone)),
                              ],
                              statusLabel:
                                  e.mouSigned ? 'MoU Signed' : 'Active Partner',
                              tone: e.mouSigned
                                  ? ErpTone.success
                                  : ErpTone.info,
                              avatarIcon: Icons.business_rounded,
                              onTap: () => _showEmployerDetail(e),
                              fields: [
                                ErpCardField(
                                  label: 'Location',
                                  value: e.location ?? 'Kathmandu',
                                  icon: Icons.place_outlined,
                                ),
                                ErpCardField(
                                  label: 'Contact',
                                  value: e.contactPerson ?? e.phone,
                                  icon: Icons.person_outline_rounded,
                                ),
                              ],
                              actions: [
                                ErpCardAction(
                                  label: 'Edit Employer',
                                  icon: Icons.edit_outlined,
                                  tone: ErpTone.info,
                                  onTap: () => _openEmployerForm(e),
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

// 2. OJT & EMPLOYMENT PLACEMENTS (EPP) — 2-Tier Card + Full 360° Sheet + Fee Gate + 3M/6M Retention
class OjtPlacementsScreen extends StatefulWidget {
  final AppSettings settings;
  const OjtPlacementsScreen({super.key, required this.settings});

  @override
  State<OjtPlacementsScreen> createState() => _OjtPlacementsScreenState();
}

class _OjtPlacementsScreenState extends State<OjtPlacementsScreen> {
  bool _loading = true;
  List<OjtRecordModel> _ojts = [];
  List<PlacementModel> _placements = [];
  List<StudentModel> _students = [];
  List<EmployerModel> _employers = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      widget.settings.api.fetchOjts(),
      widget.settings.api.fetchPlacements(),
      widget.settings.api.fetchStudents(),
      widget.settings.api.fetchEmployers(),
    ]);
    if (!mounted) return;
    setState(() {
      _ojts = res[0] as List<OjtRecordModel>;
      _placements = res[1] as List<PlacementModel>;
      _students = res[2] as List<StudentModel>;
      _employers = res[3] as List<EmployerModel>;
      _loading = false;
    });
  }

  Future<void> _openOjtForm([OjtRecordModel? existing]) async {
    String? studentId = existing?.studentId ??
        (_students.isNotEmpty ? _students.first.id : null);
    String? employerId = existing?.employerId ??
        (_employers.isNotEmpty ? _employers.first.id : null);
    final firstEmp = _employers.where((e) => e.id == employerId).firstOrNull;
    final personCtrl = TextEditingController(
        text: existing?.relatedPerson ?? firstEmp?.contactPerson ?? '');
    final phoneCtrl = TextEditingController(
        text: existing?.contactNumber ?? firstEmp?.phone ?? '');
    final remarksCtrl = TextEditingController(text: existing?.remarks ?? '');
    String status = existing?.status ?? 'Ongoing';
    DateTime startDt =
        DateTime.tryParse(existing?.startDate ?? '') ?? DateTime.now();
    DateTime endDt = DateTime.tryParse(existing?.endDate ?? '') ??
        DateTime.now().add(const Duration(days: 30));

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
                Text(existing == null ? 'Deploy Trainee to OJT' : 'Edit OJT',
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
                              child: Text(
                                '${s.name} (${s.tgid})${s.feeDue > 0 ? ' • Fee Due' : ''}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (v) => setSheet(() => studentId = v),
                  ),
                const SizedBox(height: 10),
                if (_employers.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: _employers.any((e) => e.id == employerId)
                        ? employerId
                        : null,
                    decoration:
                        const InputDecoration(labelText: 'Host Employer *'),
                    items: _employers
                        .map((e) => DropdownMenuItem<String?>(
                              value: e.id,
                              child: Text(e.name,
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) {
                      final emp =
                          _employers.where((x) => x.id == v).firstOrNull;
                      setSheet(() {
                        employerId = v;
                        if (emp != null) {
                          personCtrl.text = emp.contactPerson ?? '';
                          phoneCtrl.text = emp.phone;
                        }
                      });
                    },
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
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                          controller: personCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Supervisor / Contact')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                          controller: phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration:
                              const InputDecoration(labelText: 'Phone')),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: ['Ongoing', 'Completed', 'Dropped']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) => setSheet(() => status = v ?? 'Ongoing'),
                ),
                const SizedBox(height: 10),
                TextField(
                    controller: remarksCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        labelText: 'Supervisor Remarks & Tasks')),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () async {
                    if (studentId == null || employerId == null) return;
                    // Strict Web Institutional Rule: Check 2nd installment fee clearance
                    final stu =
                        _students.where((s) => s.id == studentId).firstOrNull;
                    if (existing == null && stu != null && stu.feeDue > 0) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'OJT Blocked: ${stu.name} has unpaid fee due of NPR ${stu.feeDue.toStringAsFixed(0)}. Clear fees first.',
                            ),
                          ),
                        );
                      }
                      return;
                    }
                    await widget.settings.api.upsertOjt(OjtRecordModel(
                      id: existing?.id ??
                          'OJT-${DateTime.now().millisecondsSinceEpoch}',
                      studentId: studentId,
                      employerId: employerId,
                      startDate: startDt.toIso8601String().substring(0, 10),
                      endDate: endDt.toIso8601String().substring(0, 10),
                      relatedPerson: personCtrl.text.trim(),
                      contactNumber: phoneCtrl.text.trim(),
                      status: status,
                      remarks: remarksCtrl.text.trim(),
                    ));
                    if (ctx.mounted) Navigator.pop(ctx);
                    _load();
                  },
                  child: const Text('Save OJT Record'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openPlacementForm([PlacementModel? existing]) async {
    String? studentId = existing?.studentId ??
        (_students.isNotEmpty ? _students.first.id : null);
    String? employerId = existing?.employerId;
    final jobCtrl = TextEditingController(text: existing?.targetJob ?? '');
    final locCtrl =
        TextEditingController(text: existing?.preferredLocation ?? 'Kathmandu');
    final salaryCtrl = TextEditingController(
        text: existing != null
            ? existing.actualSalary.toStringAsFixed(0)
            : '25000');
    String empType = existing?.employmentType ?? 'Full-Time Employee';
    String status = existing?.status ?? 'Placed';
    bool ret3 = existing?.retention3MonthVerified ?? false;
    bool ret6 = existing?.retention6MonthVerified ?? false;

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
                        ? 'Add Graduate Placement (EPP)'
                        : 'Edit Placement',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                if (_students.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: _students.any((s) => s.id == studentId)
                        ? studentId
                        : null,
                    decoration: const InputDecoration(labelText: 'Graduate *'),
                    items: _students
                        .map((s) => DropdownMenuItem<String?>(
                              value: s.id,
                              child: Text('${s.name} (${s.tgid})'),
                            ))
                        .toList(),
                    onChanged: (v) => setSheet(() => studentId = v),
                  ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  initialValue: _employers.any((e) => e.id == employerId)
                      ? employerId
                      : null,
                  decoration: const InputDecoration(labelText: 'Employer'),
                  items: [
                    const DropdownMenuItem<String?>(
                        value: null, child: Text('Self-Employed / Other')),
                    ..._employers.map((e) => DropdownMenuItem<String?>(
                          value: e.id,
                          child: Text(e.name, overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (v) => setSheet(() => employerId = v),
                ),
                const SizedBox(height: 10),
                TextField(
                    controller: jobCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Target Job Title *')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                          controller: locCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Location')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                          controller: salaryCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Salary (NPR)')),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: empType,
                        decoration: const InputDecoration(labelText: 'Type'),
                        items: [
                          'Full-Time Employee',
                          'Part-Time',
                          'Self-Employed',
                          'Foreign Employment'
                        ]
                            .map((t) =>
                                DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (v) => setSheet(
                            () => empType = v ?? 'Full-Time Employee'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: status,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: [
                          'Planned',
                          'Interviewing',
                          'Placed',
                          'Self-Employed'
                        ]
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) =>
                            setSheet(() => status = v ?? 'Placed'),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('3-Month Retention Verified'),
                  value: ret3,
                  onChanged: (v) => setSheet(() => ret3 = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('6-Month Retention Verified'),
                  value: ret6,
                  onChanged: (v) => setSheet(() => ret6 = v),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () async {
                    if (studentId == null || jobCtrl.text.trim().isEmpty) {
                      return;
                    }
                    await widget.settings.api.upsertPlacement(PlacementModel(
                      id: existing?.id ??
                          'PLC-${DateTime.now().millisecondsSinceEpoch}',
                      studentId: studentId,
                      employerId: employerId,
                      targetJob: jobCtrl.text.trim(),
                      preferredLocation: locCtrl.text.trim(),
                      actualSalary:
                          double.tryParse(salaryCtrl.text.trim()) ?? 0,
                      employmentType: empType,
                      status: status,
                      retention3MonthVerified: ret3,
                      retention6MonthVerified: ret6,
                    ));
                    if (ctx.mounted) Navigator.pop(ctx);
                    _load();
                  },
                  child: const Text('Save Placement'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _updateOjtStatus(OjtRecordModel o, String nextStatus) async {
    await widget.settings.api.upsertOjt(OjtRecordModel(
      id: o.id,
      studentId: o.studentId,
      employerId: o.employerId,
      startDate: o.startDate,
      endDate: o.endDate,
      relatedPerson: o.relatedPerson,
      contactNumber: o.contactNumber,
      status: nextStatus,
      remarks: o.remarks,
    ));
    _load();
  }

  Future<void> _updatePlacementStatus(
      PlacementModel p, String nextStatus) async {
    await widget.settings.api.upsertPlacement(PlacementModel(
      id: p.id,
      studentId: p.studentId,
      employerId: p.employerId,
      targetJob: p.targetJob,
      preferredLocation: p.preferredLocation,
      actualSalary: p.actualSalary,
      employmentType: p.employmentType,
      status: nextStatus,
      retention3MonthVerified: p.retention3MonthVerified,
      retention6MonthVerified: p.retention6MonthVerified,
    ));
    _load();
  }

  Future<void> _deleteOjt(OjtRecordModel o, String label) async {
    final ok = await ErpConfirmDialog.confirmDelete(
      context,
      title: 'Delete OJT Record?',
      itemName: label,
    );
    if (!ok) return;
    await widget.settings.api.deleteOjt(o.id);
    _load();
  }

  Future<void> _deletePlacement(PlacementModel p, String label) async {
    final ok = await ErpConfirmDialog.confirmDelete(
      context,
      title: 'Delete Placement Record?',
      itemName: label,
    );
    if (!ok) return;
    await widget.settings.api.deletePlacement(p.id);
    _load();
  }

  void _showOjtDetail(
      OjtRecordModel o, StudentModel? st, EmployerModel? emp) {
    final startBs = NepaliDateHelper.toBsShort(o.startDate);
    final endBs = NepaliDateHelper.toBsShort(o.endDate);
    final contactPhone = (o.contactNumber != null && o.contactNumber!.isNotEmpty)
        ? o.contactNumber!
        : (emp?.phone ?? '');

    showErpDetailSheet(
      context,
      title: st?.name ?? 'Trainee OJT',
      code: st?.tgid ?? o.id,
      subtitle: emp?.name ?? 'Host Industry',
      statusLabel: o.status,
      chips: [
        ErpDetailChip(
          label: '$startBs → $endBs BS',
          icon: Icons.date_range_rounded,
          tone: ErpTone.info,
        ),
        if (emp?.location != null && emp!.location!.isNotEmpty)
          ErpDetailChip(
            label: emp.location!,
            icon: Icons.place_outlined,
            tone: ErpTone.teal,
          ),
      ],
      fields: [
        ErpCardField(
          label: 'Host Industry',
          value: emp?.name ?? 'Partner Employer',
          icon: Icons.business_outlined,
          fullWidth: true,
        ),
        ErpCardField(
          label: 'Supervisor',
          value: o.relatedPerson ?? emp?.contactPerson ?? 'HR Supervisor',
          icon: Icons.supervisor_account_outlined,
        ),
        ErpCardField(
          label: 'Supervisor Phone',
          value: contactPhone.isNotEmpty ? contactPhone : '—',
          icon: Icons.phone_outlined,
        ),
        ErpCardField(
          label: 'Start Date',
          value: '$startBs BS (${o.startDate})',
          icon: Icons.play_arrow_rounded,
        ),
        ErpCardField(
          label: 'End Date',
          value: '$endBs BS (${o.endDate})',
          icon: Icons.flag_outlined,
        ),
      ],
      sections: [
        if (o.remarks != null && o.remarks!.trim().isNotEmpty)
          ErpDetailSection(
            title: 'OJT Supervision Notes & Tasks',
            content: o.remarks!,
            icon: Icons.notes_rounded,
            tone: ErpTone.purple,
          ),
      ],
      onEdit: () => _openOjtForm(o),
      onDelete: () => _deleteOjt(o, st?.name ?? o.id),
      onCall:
          contactPhone.isNotEmpty ? () => QuickActions.call(contactPhone) : null,
      onWhatsApp: contactPhone.isNotEmpty
          ? () => QuickActions.whatsApp(contactPhone)
          : null,
    );
  }

  void _showPlacementDetail(
      PlacementModel p, StudentModel? st, EmployerModel? emp) {
    final nf = NumberFormat('#,##0');
    showErpDetailSheet(
      context,
      title: st?.name ?? 'Graduate Placement',
      code: st?.tgid ?? p.id,
      subtitle: p.targetJob,
      statusLabel: p.status,
      chips: [
        ErpDetailChip(
          label: p.employmentType,
          icon: Icons.work_outline_rounded,
          tone: ErpTone.brand,
        ),
        ErpDetailChip(
          label: p.retention3MonthVerified
              ? '3-Month Retention Verified ✓'
              : '3-Month Verification Pending',
          icon: p.retention3MonthVerified
              ? Icons.verified_rounded
              : Icons.schedule_rounded,
          tone:
              p.retention3MonthVerified ? ErpTone.success : ErpTone.neutral,
        ),
        ErpDetailChip(
          label: p.retention6MonthVerified
              ? '6-Month Retention Verified ✓'
              : '6-Month Verification Pending',
          icon: p.retention6MonthVerified
              ? Icons.verified_rounded
              : Icons.schedule_rounded,
          tone:
              p.retention6MonthVerified ? ErpTone.success : ErpTone.neutral,
        ),
      ],
      fields: [
        ErpCardField(
          label: 'Job Role / Designation',
          value: p.targetJob,
          icon: Icons.badge_outlined,
          fullWidth: true,
        ),
        ErpCardField(
          label: 'Employer',
          value: emp?.name ?? 'Self-Employed / Enterprise',
          icon: Icons.business_outlined,
        ),
        ErpCardField(
          label: 'Work Location',
          value: p.preferredLocation ?? emp?.location ?? 'Kathmandu',
          icon: Icons.place_outlined,
        ),
        ErpCardField(
          label: 'Monthly Salary',
          value: 'NPR ${nf.format(p.actualSalary)}',
          icon: Icons.payments_outlined,
          valueColor: const Color(0xFF059669),
          fullWidth: true,
        ),
      ],
      onEdit: () => _openPlacementForm(p),
      onDelete: () =>
          _deletePlacement(p, '${st?.name ?? 'Graduate'} - ${p.targetJob}'),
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
    final ongoingOjts = _ojts.where((o) => o.status == 'Ongoing').length;
    final ret3Count =
        _placements.where((p) => p.retention3MonthVerified).length;
    final ret6Count =
        _placements.where((p) => p.retention6MonthVerified).length;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Industry OJT & Placements'),
          actions: [
            IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _load),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: 'OJT (${_ojts.length})'),
              Tab(text: 'Placements / EPP (${_placements.length})'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  // TAB 1: OJT
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: () => _openOjtForm(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add OJT'),
                    ),
                    body: Column(
                      children: [
                        ErpKpiStrip(
                          items: [
                            ErpKpiItem(
                              label: 'Total OJT',
                              value: '${_ojts.length}',
                              icon: Icons.work_history_rounded,
                              tone: ErpTone.purple,
                            ),
                            ErpKpiItem(
                              label: 'Ongoing',
                              value: '$ongoingOjts',
                              icon: Icons.play_circle_outline_rounded,
                              tone: ErpTone.info,
                            ),
                          ],
                        ),
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: _load,
                            child: _ojts.isEmpty
                                ? ErpEmptyState(
                                    icon: Icons.work_history_outlined,
                                    title: 'No OJT Deployments Yet',
                                    subtitle:
                                        'Assign fee-cleared trainees to partner employers for On-the-Job Training.',
                                    actionLabel: 'Deploy Trainee to OJT',
                                    onAction: () => _openOjtForm(),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 6, 16, 92),
                                    itemCount: _ojts.length,
                                    itemBuilder: (_, i) {
                                      final o = _ojts[i];
                                      final st = _students
                                          .where((s) => s.id == o.studentId)
                                          .firstOrNull;
                                      final emp = _employers
                                          .where((e) => e.id == o.employerId)
                                          .firstOrNull;
                                      final startBs = NepaliDateHelper.toBsShort(
                                          o.startDate);
                                      final endBs =
                                          NepaliDateHelper.toBsShort(o.endDate);
                                      final supPhone = (o.contactNumber !=
                                                  null &&
                                              o.contactNumber!.isNotEmpty)
                                          ? o.contactNumber!
                                          : (emp?.phone ?? '');

                                      return ErpEntityCard(
                                        title: st?.name ?? 'Trainee',
                                        code: st?.tgid,
                                        subtitle: emp?.name ?? 'Host Industry',
                                        topPillLabel: '$startBs BS',
                                        topPillIcon: Icons.date_range_rounded,
                                        commActions: supPhone.isNotEmpty
                                            ? [
                                                ErpCommAction.call(() =>
                                                    QuickActions.call(
                                                        supPhone)),
                                                ErpCommAction.sms(() =>
                                                    QuickActions.sms(supPhone)),
                                                ErpCommAction.whatsApp(() =>
                                                    QuickActions.whatsApp(
                                                        supPhone)),
                                              ]
                                            : const [],
                                        statusLabel: o.status,
                                        statusOptions: const [
                                          'Ongoing',
                                          'Completed',
                                          'Dropped'
                                        ],
                                        onStatusChanged: (stName) =>
                                            _updateOjtStatus(o, stName),
                                        onTap: () =>
                                            _showOjtDetail(o, st, emp),
                                        fields: [
                                          ErpCardField(
                                            label: 'Host Employer',
                                            value: emp?.name ?? 'Industry Host',
                                            icon: Icons.business_rounded,
                                          ),
                                          ErpCardField(
                                            label: 'Supervisor',
                                            value: o.relatedPerson ??
                                                emp?.contactPerson ??
                                                'Supervisor',
                                            icon: Icons.person_rounded,
                                          ),
                                          ErpCardField(
                                            label: 'Start (BS)',
                                            value: '$startBs BS',
                                          ),
                                          ErpCardField(
                                            label: 'End (BS)',
                                            value: '$endBs BS',
                                          ),
                                        ],
                                        previewLabel: (o.remarks != null &&
                                                o.remarks!.trim().isNotEmpty)
                                            ? 'Supervision Remarks'
                                            : null,
                                        previewText: o.remarks,
                                        actions: [
                                          ErpCardAction(
                                            label: 'Edit OJT',
                                            icon: Icons.edit_outlined,
                                            tone: ErpTone.info,
                                            onTap: () => _openOjtForm(o),
                                          ),
                                          ErpCardAction(
                                            label: 'Delete OJT',
                                            icon: Icons.delete_outline_rounded,
                                            tone: ErpTone.danger,
                                            onTap: () => _deleteOjt(
                                                o, st?.name ?? o.id),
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

                  // TAB 2: EMPLOYMENT PLACEMENTS (EPP)
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: () => _openPlacementForm(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Placement'),
                    ),
                    body: Column(
                      children: [
                        ErpKpiStrip(
                          items: [
                            ErpKpiItem(
                              label: 'Placements',
                              value: '${_placements.length}',
                              icon: Icons.work_rounded,
                              tone: ErpTone.brand,
                            ),
                            ErpKpiItem(
                              label: '3M Retained',
                              value: '$ret3Count',
                              icon: Icons.verified_rounded,
                              tone: ErpTone.success,
                            ),
                            ErpKpiItem(
                              label: '6M Retained',
                              value: '$ret6Count',
                              icon: Icons.workspace_premium_rounded,
                              tone: ErpTone.teal,
                            ),
                          ],
                        ),
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: _load,
                            child: _placements.isEmpty
                                ? ErpEmptyState(
                                    icon: Icons.work_outline_rounded,
                                    title: 'No Graduate Placements Yet',
                                    subtitle:
                                        'Record graduate job placements, monthly salaries, and 3/6-month retention checks.',
                                    actionLabel: 'Add Graduate Placement',
                                    onAction: () => _openPlacementForm(),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 6, 16, 92),
                                    itemCount: _placements.length,
                                    itemBuilder: (_, i) {
                                      final p = _placements[i];
                                      final st = _students
                                          .where((s) => s.id == p.studentId)
                                          .firstOrNull;
                                      final emp = _employers
                                          .where((e) => e.id == p.employerId)
                                          .firstOrNull;

                                      return ErpEntityCard(
                                        title: st?.name ?? 'Graduate',
                                        code: st?.tgid,
                                        subtitle: p.targetJob,
                                        topPillLabel:
                                            'NPR ${nf.format(p.actualSalary)}',
                                        topPillIcon: Icons.payments_rounded,
                                        primaryActionTone: ErpTone.success,
                                        commActions:
                                            (st != null && st.phone.isNotEmpty)
                                                ? [
                                                    ErpCommAction.call(() =>
                                                        QuickActions.call(
                                                            st.phone)),
                                                    ErpCommAction.sms(() =>
                                                        QuickActions.sms(
                                                            st.phone)),
                                                    ErpCommAction.whatsApp(() =>
                                                        QuickActions.whatsApp(
                                                            st.phone)),
                                                  ]
                                                : const [],
                                        statusLabel: p.status,
                                        statusOptions: const [
                                          'Planned',
                                          'Interviewing',
                                          'Placed',
                                          'Self-Employed'
                                        ],
                                        onStatusChanged: (stName) =>
                                            _updatePlacementStatus(p, stName),
                                        onTap: () =>
                                            _showPlacementDetail(p, st, emp),
                                        fields: [
                                          ErpCardField(
                                            label: 'Employer',
                                            value: emp?.name ?? p.employmentType,
                                            icon: Icons.business_rounded,
                                          ),
                                          ErpCardField(
                                            label: 'Location',
                                            value: p.preferredLocation ??
                                                emp?.location ??
                                                'Kathmandu',
                                            icon: Icons.place_rounded,
                                          ),
                                          ErpCardField(
                                            label: 'Monthly Salary',
                                            value:
                                                'NPR ${nf.format(p.actualSalary)}',
                                            valueColor: const Color(0xFF059669),
                                          ),
                                          ErpCardField(
                                            label: 'Type',
                                            value: p.employmentType,
                                          ),
                                        ],
                                        highlight: (p.retention3MonthVerified ||
                                                p.retention6MonthVerified)
                                            ? ErpCardHighlight(
                                                text: [
                                                  if (p.retention3MonthVerified)
                                                    '3-Month Retained ✓',
                                                  if (p.retention6MonthVerified)
                                                    '6-Month Retained ✓',
                                                ].join('  •  '),
                                                icon: Icons.verified_rounded,
                                                tone: ErpTone.success,
                                              )
                                            : null,
                                        actions: [
                                          ErpCardAction(
                                            label: 'Edit Placement',
                                            icon: Icons.edit_outlined,
                                            tone: ErpTone.info,
                                            onTap: () => _openPlacementForm(p),
                                          ),
                                          ErpCardAction(
                                            label: 'Delete Placement',
                                            icon: Icons.delete_outline_rounded,
                                            tone: ErpTone.danger,
                                            onTap: () => _deletePlacement(
                                                p,
                                                '${st?.name ?? 'Graduate'} - ${p.targetJob}'),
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

// 3. EXECUTIVE REPORTS, ANALYTICS & AUDIT TRAIL
class ReportsAnalyticsScreen extends StatefulWidget {
  final AppSettings settings;
  const ReportsAnalyticsScreen({super.key, required this.settings});

  @override
  State<ReportsAnalyticsScreen> createState() => _ReportsAnalyticsScreenState();
}

class _ReportsAnalyticsScreenState extends State<ReportsAnalyticsScreen> {
  bool _loading = true;
  List<LeadModel> _leads = [];
  List<StudentModel> _students = [];
  List<PaymentModel> _payments = [];
  List<ExpenseModel> _expenses = [];
  List<CertificateModel> _certs = [];
  List<PlacementModel> _placements = [];
  List<AuditLogModel> _audits = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      widget.settings.api.fetchLeads(),
      widget.settings.api.fetchStudents(),
      widget.settings.api.fetchPayments(),
      widget.settings.api.fetchExpenses(),
      widget.settings.api.fetchCertificates(),
      widget.settings.api.fetchPlacements(),
      widget.settings.api.fetchAuditLogs(),
    ]);
    if (!mounted) return;
    setState(() {
      _leads = res[0] as List<LeadModel>;
      _students = res[1] as List<StudentModel>;
      _payments = res[2] as List<PaymentModel>;
      _expenses = res[3] as List<ExpenseModel>;
      _certs = res[4] as List<CertificateModel>;
      _placements = res[5] as List<PlacementModel>;
      _audits = res[6] as List<AuditLogModel>;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final nf = NumberFormat('#,##0');
    final admitted = _leads.where((l) => l.status == 'Admitted').length;
    final convRate = _leads.isEmpty ? 0.0 : (admitted / _leads.length) * 100;
    final income = _payments.fold<double>(0, (s, p) => s + p.netAmount);
    final expense = _expenses.fold<double>(0, (s, e) => s + e.amount);
    final net = income - expense;
    final placed = _placements
        .where((p) => p.status == 'Placed' || p.status == 'Self-Employed')
        .length;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Reports & Audit Trail'),
          actions: [
            IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _load),
          ],
          bottom: TabBar(
            tabs: [
              const Tab(text: 'Executive Analytics'),
              Tab(text: 'Audit Trail (${_audits.length})'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        ErpEntityCard(
                          title: 'CRM Lead Conversion Funnel',
                          statusLabel: '${convRate.toStringAsFixed(1)}%',
                          tone: ErpTone.info,
                          avatarIcon: Icons.trending_up_rounded,
                          fields: [
                            ErpCardField(
                              label: 'Total Inquiries',
                              value: '${_leads.length}',
                              icon: Icons.contact_phone_outlined,
                            ),
                            ErpCardField(
                              label: 'Admitted Trainees',
                              value: '$admitted',
                              icon: Icons.how_to_reg_outlined,
                            ),
                          ],
                          progress: ErpCardProgress(
                            label: 'Conversion Rate',
                            trailingText: '${convRate.toStringAsFixed(1)}%',
                            fraction: (convRate / 100).clamp(0.0, 1.0),
                            tone: ErpTone.info,
                          ),
                        ),
                        ErpEntityCard(
                          title: 'Institutional Financial Surplus',
                          statusLabel: net >= 0 ? 'Surplus' : 'Deficit',
                          tone: net >= 0 ? ErpTone.success : ErpTone.danger,
                          avatarIcon: Icons.account_balance_rounded,
                          fields: [
                            ErpCardField(
                              label: 'Fee Collection',
                              value: 'NPR ${nf.format(income)}',
                              icon: Icons.south_west_rounded,
                              valueColor: const Color(0xFF059669),
                            ),
                            ErpCardField(
                              label: 'Operating Expenses',
                              value: 'NPR ${nf.format(expense)}',
                              icon: Icons.north_east_rounded,
                              valueColor: const Color(0xFFE11D48),
                            ),
                            ErpCardField(
                              label: 'Net Balance',
                              value: 'NPR ${nf.format(net)}',
                              icon: Icons.account_balance_wallet_outlined,
                              fullWidth: true,
                            ),
                          ],
                        ),
                        ErpEntityCard(
                          title: 'Graduation & Employment Outcomes',
                          statusLabel: '$placed Placed',
                          tone: ErpTone.purple,
                          avatarIcon: Icons.workspace_premium_rounded,
                          fields: [
                            ErpCardField(
                              label: 'Enrolled Trainees',
                              value: '${_students.length}',
                              icon: Icons.school_outlined,
                            ),
                            ErpCardField(
                              label: 'Certificates Issued',
                              value: '${_certs.length}',
                              icon: Icons.workspace_premium_outlined,
                            ),
                            ErpCardField(
                              label: 'Employed / Self-Employed',
                              value: '$placed Graduates',
                              icon: Icons.work_outline_rounded,
                              fullWidth: true,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _audits.isEmpty
                      ? const ErpEmptyState(
                          icon: Icons.shield_outlined,
                          title: 'No Security Audit Logs Yet',
                          subtitle:
                              'Authorized ERP operations and administrative actions appear here.',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _audits.length,
                          itemBuilder: (_, i) {
                            final a = _audits[i];
                            return ErpEntityCard(
                              title: a.action,
                              code: a.entity,
                              statusLabel: a.timestamp.length >= 10
                                  ? a.timestamp.substring(0, 10)
                                  : a.timestamp,
                              tone: ErpTone.neutral,
                              avatarIcon: Icons.history_edu_rounded,
                              previewText: a.details,
                            );
                          },
                        ),
                ],
              ),
      ),
    );
  }
}
