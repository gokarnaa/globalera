import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../utils/nepali_date_helper.dart';
import 'map_screen.dart';
import 'settings_screen.dart';

class MoreScreen extends StatelessWidget {
  final AppSettings settings;
  const MoreScreen({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        'Courses & Batches',
        'CTEVT curricula, hours, fees & active batches',
        Icons.menu_book_rounded,
        const Color(0xFF2563EB),
        () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => _CoursesBatchesPage(settings: settings)),
            ),
      ),
      (
        'Fee Payments & Receipts',
        'View receipts & record new fee collection',
        Icons.receipt_long_rounded,
        const Color(0xFF059669),
        () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => _PaymentsPage(settings: settings)),
            ),
      ),
      (
        'Issued Certificates',
        'Verified CTEVT certificates & issue dates',
        Icons.workspace_premium_rounded,
        const Color(0xFFD97706),
        () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => _CertificatesPage(settings: settings)),
            ),
      ),
      (
        'Trainers Directory',
        'Instructors with 1-tap Call & WhatsApp',
        Icons.badge_rounded,
        const Color(0xFF7C3AED),
        () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => _TrainersPage(settings: settings)),
            ),
      ),
      (
        'Campus & OJT Map',
        'Built-in Map / Satellite / Hybrid / Terrain & Search',
        Icons.map_rounded,
        const Color(0xFF0D9488),
        () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MapScreen()),
            ),
      ),
      (
        'Settings, Themes & OTA Update',
        '4 Themes, Fingerprint/PIN lock, Server URL & APK Update',
        Icons.settings_rounded,
        const Color(0xFF475569),
        () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => SettingsScreen(settings: settings)),
            ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('More Modules')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final item = items[i];
          return Card(
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: CircleAvatar(
                backgroundColor: item.$4.withValues(alpha: 0.14),
                child: Icon(item.$3, color: item.$4),
              ),
              title: Text(item.$1,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(item.$2),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: item.$5,
            ),
          );
        },
      ),
    );
  }
}

class _CoursesBatchesPage extends StatelessWidget {
  final AppSettings settings;
  const _CoursesBatchesPage({required this.settings});

  @override
  Widget build(BuildContext context) {
    final nf = NumberFormat('#,##0');
    return Scaffold(
      appBar: AppBar(title: const Text('Courses & Batches')),
      body: FutureBuilder(
        future: Future.wait([
          settings.api.fetchCourses(),
          settings.api.fetchGroups(),
        ]),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final courses = snap.data![0] as List<CourseModel>;
          final groups = snap.data![1] as List<TrainingGroupModel>;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Courses (${courses.length})',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              ...courses.map((c) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(c.title,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                          '${c.level} • ${c.durationValue} ${c.durationUnit} (${c.totalHours} hrs)'),
                      trailing: Text('NPR ${nf.format(c.price)}',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  )),
              const SizedBox(height: 16),
              Text('Training Batches (${groups.length})',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              ...groups.map((g) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text('${g.groupCode} • Shift ${g.shift}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                          '${g.startTime} - ${g.endTime} • ${NepaliDateHelper.toBsShort(g.startDate)} BS'),
                      trailing: Chip(label: Text(g.status)),
                    ),
                  )),
            ],
          );
        },
      ),
    );
  }
}

class _PaymentsPage extends StatefulWidget {
  final AppSettings settings;
  const _PaymentsPage({required this.settings});

  @override
  State<_PaymentsPage> createState() => _PaymentsPageState();
}

class _PaymentsPageState extends State<_PaymentsPage> {
  bool _loading = true;
  List<PaymentModel> _payments = [];
  List<StudentModel> _students = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      widget.settings.api.fetchPayments(),
      widget.settings.api.fetchStudents(),
    ]);
    if (!mounted) return;
    setState(() {
      _payments = res[0] as List<PaymentModel>;
      _students = res[1] as List<StudentModel>;
      _loading = false;
    });
  }

  Future<void> _addPayment() async {
    String? studentId = _students.isNotEmpty ? _students.first.id : null;
    final amountCtrl = TextEditingController();
    final remarksCtrl = TextEditingController();
    String method = 'Cash';
    bool saving = false;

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
              const Text('Record Fee Payment',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              if (_students.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: studentId,
                  decoration: const InputDecoration(labelText: 'Student'),
                  items: _students
                      .map((s) => DropdownMenuItem(
                          value: s.id, child: Text('${s.name} (${s.tgid})')))
                      .toList(),
                  onChanged: (v) => setSheet(() => studentId = v),
                ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Amount Paid (NPR) *'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: method,
                decoration: const InputDecoration(labelText: 'Method'),
                items: ['Cash', 'eSewa / Fonepay', 'Bank Transfer', 'Cheque']
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (v) => setSheet(() => method = v ?? 'Cash'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: remarksCtrl,
                decoration: const InputDecoration(labelText: 'Remarks'),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
                        if (amt <= 0) return;
                        setSheet(() => saving = true);
                        final now = DateTime.now();
                        final p = PaymentModel(
                          id: 'PAY-${now.millisecondsSinceEpoch}',
                          receiptNo: 'RCP-${now.millisecondsSinceEpoch % 100000}',
                          studentId: studentId,
                          amount: amt,
                          netAmount: amt,
                          paymentDate: now.toIso8601String().substring(0, 10),
                          paymentMethod: method,
                          remarks: remarksCtrl.text.trim(),
                        );
                        await widget.settings.api.addPayment(p);
                        if (ctx.mounted) Navigator.pop(ctx);
                        _load();
                      },
                child: Text(saving ? 'Saving...' : 'Save Receipt'),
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
    return Scaffold(
      appBar: AppBar(title: const Text('Fee Payments & Ledger')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPayment,
        icon: const Icon(Icons.add_card_rounded),
        label: const Text('Collect Fee'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              itemCount: _payments.length,
              itemBuilder: (_, i) {
                final p = _payments[i];
                final st =
                    _students.where((s) => s.id == p.studentId).firstOrNull;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(st?.name ?? p.receiptNo,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        '${p.receiptNo} • ${p.paymentMethod} • ${NepaliDateHelper.toBsShort(p.paymentDate)} BS'),
                    trailing: Text('NPR ${nf.format(p.netAmount)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF059669))),
                  ),
                );
              },
            ),
    );
  }
}

class _CertificatesPage extends StatelessWidget {
  final AppSettings settings;
  const _CertificatesPage({required this.settings});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Issued Certificates')),
      body: FutureBuilder(
        future: Future.wait([
          settings.api.fetchCertificates(),
          settings.api.fetchStudents(),
        ]),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final certs = snap.data![0] as List<CertificateModel>;
          final students = snap.data![1] as List<StudentModel>;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: certs.length,
            itemBuilder: (_, i) {
              final c = certs[i];
              final st =
                  students.where((s) => s.id == c.studentId).firstOrNull;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.workspace_premium_rounded,
                      color: Color(0xFFD97706)),
                  title: Text(st?.name ?? c.certificateNo,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                      '${c.certificateNo} • Issued ${NepaliDateHelper.toBsShort(c.issueDate)} BS'),
                  trailing: Chip(label: Text(c.status)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _TrainersPage extends StatelessWidget {
  final AppSettings settings;
  const _TrainersPage({required this.settings});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trainers Directory')),
      body: FutureBuilder<List<TrainerModel>>(
        future: settings.api.fetchTrainers(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final list = snap.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final t = list[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                      child: Text(t.name.isNotEmpty ? t.name[0] : 'T')),
                  title: Text(t.name,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${t.specialization ?? 'Instructor'} • ${t.phone}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.call_rounded, color: Colors.green),
                        onPressed: () => QuickActions.call(t.phone),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chat_rounded,
                            color: Color(0xFF16A34A)),
                        onPressed: () => QuickActions.whatsApp(t.phone),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
