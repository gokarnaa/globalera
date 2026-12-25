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

// 2. OJT & PLACEMENTS (EPP)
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

  @override
  Widget build(BuildContext context) {
    final nf = NumberFormat('#,##0');
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Industry OJT & Placements'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'OJT Records'),
              Tab(text: 'Placements / EPP'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _ojts.isEmpty
                      ? const Center(child: Text('No OJT records yet.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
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
                                    '${emp?.name ?? 'Host Industry'} • ${NepaliDateHelper.toBsShort(o.startDate)} → ${NepaliDateHelper.toBsShort(o.endDate)} BS'),
                                trailing: Chip(label: Text(o.status)),
                              ),
                            );
                          },
                        ),
                  _placements.isEmpty
                      ? const Center(child: Text('No graduate placements yet.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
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
                                    '${emp?.name ?? p.preferredLocation ?? ''} • Salary: NPR ${nf.format(p.actualSalary)}'),
                                trailing: Chip(label: Text(p.status)),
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
