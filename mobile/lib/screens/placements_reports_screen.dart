import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../utils/nepali_date_helper.dart';

// 1. PARTNER EMPLOYERS (CRUD)
class EmployersScreen extends StatefulWidget {
  final AppSettings settings;
  const EmployersScreen({super.key, required this.settings});

  @override
  State<EmployersScreen> createState() => _EmployersScreenState();
}

class _EmployersScreenState extends State<EmployersScreen> {
  bool _loading = true;
  List<EmployerModel> _employers = [];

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

  Future<void> _addEmployer() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final industryCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    bool mou = false;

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
              const Text('Add Partner Employer',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(
                  controller: nameCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Company / Employer *')),
              const SizedBox(height: 10),
              TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone *')),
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
                title: const Text('MoU Signed'),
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
                    id: 'EMP-${DateTime.now().millisecondsSinceEpoch}',
                    name: nameCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Partner Employers (${_employers.length})')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addEmployer,
        icon: const Icon(Icons.business_rounded),
        label: const Text('Add Employer'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              itemCount: _employers.length,
              itemBuilder: (_, i) {
                final e = _employers[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(e.name,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(
                        '${e.industry ?? 'Industry'} • ${e.location ?? ''} ${e.mouSigned ? '• MoU Signed' : ''}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon:
                              const Icon(Icons.call_rounded, color: Colors.green),
                          onPressed: () => QuickActions.call(e.phone),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chat_rounded,
                              color: Color(0xFF16A34A)),
                          onPressed: () => QuickActions.whatsApp(e.phone),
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

// 2. OJT & PLACEMENTS (EPP) — Web-Exact Full CRUD + Employer Auto-Fill + Fee Gate + 3m/6m Retention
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
    final firstEmp =
        _employers.where((e) => e.id == employerId).firstOrNull;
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
                                '${s.name} (${s.tgid})${s.feeDue > 0 ? ' • Due' : ''}',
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
                    decoration: const InputDecoration(labelText: 'Remarks')),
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
                          decoration: const InputDecoration(
                              labelText: 'Salary (NPR)')),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: empType,
                        decoration:
                            const InputDecoration(labelText: 'Type'),
                        items: [
                          'Full-Time Employee',
                          'Part-Time',
                          'Self-Employed',
                          'Foreign Employment'
                        ]
                            .map((t) =>
                                DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (v) =>
                            setSheet(() => empType = v ?? 'Full-Time Employee'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: status,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: ['Planned', 'Interviewing', 'Placed', 'Self-Employed']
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
                    if (studentId == null || jobCtrl.text.trim().isEmpty) return;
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

  @override
  Widget build(BuildContext context) {
    final nf = NumberFormat('#,##0');
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Industry OJT & Placements'),
          bottom: TabBar(
            tabs: [
              Tab(text: 'OJT Records (${_ojts.length})'),
              Tab(text: 'Placements / EPP (${_placements.length})'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: () => _openOjtForm(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add OJT'),
                    ),
                    body: _ojts.isEmpty
                        ? const Center(child: Text('No OJT records yet.'))
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                            itemCount: _ojts.length,
                            itemBuilder: (_, i) {
                              final o = _ojts[i];
                              final st = _students
                                  .where((s) => s.id == o.studentId)
                                  .firstOrNull;
                              final emp = _employers
                                  .where((e) => e.id == o.employerId)
                                  .firstOrNull;
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  title: Text(st?.name ?? 'Trainee',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800)),
                                  subtitle: Text(
                                      '${emp?.name ?? 'Host Industry'} • ${NepaliDateHelper.toBsShort(o.startDate)} → ${NepaliDateHelper.toBsShort(o.endDate)} BS • ${o.status}'),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit_rounded,
                                            size: 20),
                                        onPressed: () => _openOjtForm(o),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 20),
                                        onPressed: () async {
                                          await widget.settings.api
                                              .deleteOjt(o.id);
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
                  Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: () => _openPlacementForm(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Placement'),
                    ),
                    body: _placements.isEmpty
                        ? const Center(
                            child: Text('No graduate placements yet.'))
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                            itemCount: _placements.length,
                            itemBuilder: (_, i) {
                              final p = _placements[i];
                              final st = _students
                                  .where((s) => s.id == p.studentId)
                                  .firstOrNull;
                              final emp = _employers
                                  .where((e) => e.id == p.employerId)
                                  .firstOrNull;
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  title: Text(
                                      '${st?.name ?? 'Graduate'} — ${p.targetJob}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800)),
                                  subtitle: Text(
                                      '${emp?.name ?? p.preferredLocation ?? ''} • NPR ${nf.format(p.actualSalary)} • ${p.status}${p.retention3MonthVerified ? ' • 3M✓' : ''}${p.retention6MonthVerified ? ' • 6M✓' : ''}'),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit_rounded,
                                            size: 20),
                                        onPressed: () => _openPlacementForm(p),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 20),
                                        onPressed: () async {
                                          await widget.settings.api
                                              .deletePlacement(p.id);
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
    final convRate =
        _leads.isEmpty ? 0.0 : (admitted / _leads.length) * 100;
    final income = _payments.fold<double>(0, (s, p) => s + p.netAmount);
    final expense = _expenses.fold<double>(0, (s, e) => s + e.amount);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Reports & Audit Trail'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Executive Analytics'),
              Tab(text: 'Audit Trail'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.trending_up_rounded,
                              color: Color(0xFF2563EB)),
                          title: const Text('Lead Conversion Rate'),
                          subtitle:
                              Text('$admitted admitted out of ${_leads.length} leads'),
                          trailing: Text('${convRate.toStringAsFixed(1)}%',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w900, fontSize: 18)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.account_balance_rounded,
                              color: Color(0xFF059669)),
                          title: const Text('Financial Net Surplus'),
                          subtitle: Text(
                              'Income: NPR ${nf.format(income)} • Expenses: NPR ${nf.format(expense)}'),
                          trailing: Text('NPR ${nf.format(income - expense)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w900, fontSize: 15)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.workspace_premium_rounded,
                              color: Color(0xFFD97706)),
                          title: const Text('Certificates & Placements'),
                          subtitle: Text(
                              '${_students.length} Total Students • ${_certs.length} Certified • ${_placements.length} Placed'),
                        ),
                      ),
                    ],
                  ),
                  _audits.isEmpty
                      ? const Center(child: Text('No audit trail entries yet.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _audits.length,
                          itemBuilder: (_, i) {
                            final a = _audits[i];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: const Icon(Icons.security_rounded,
                                    size: 20),
                                title: Text('${a.action} • ${a.entity}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                subtitle: Text(a.details ?? a.timestamp),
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
