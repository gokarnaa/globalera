import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../utils/nepali_date_helper.dart';
import 'settings_screen.dart';

class StudentPortalScreen extends StatefulWidget {
  final AppSettings settings;
  const StudentPortalScreen({super.key, required this.settings});

  @override
  State<StudentPortalScreen> createState() => _StudentPortalScreenState();
}

class _StudentPortalScreenState extends State<StudentPortalScreen> {
  int _tab = 0;
  bool _loading = true;
  String? _error;
  StudentModel? _me;
  TrainingGroupModel? _myGroup;
  CourseModel? _myCourse;
  List<PaymentModel> _myPayments = [];
  List<CertificateModel> _myCertificates = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _clean10(String raw) {
    final d = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return d.length > 10 ? d.substring(d.length - 10) : d;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final session = widget.settings.session!;
      final api = widget.settings.api;
      final res = await Future.wait([
        api.fetchStudents(),
        api.fetchGroups(),
        api.fetchCourses(),
        api.fetchPayments(),
        api.fetchCertificates(),
      ]);

      final students = res[0] as List<StudentModel>;
      final groups = res[1] as List<TrainingGroupModel>;
      final courses = res[2] as List<CourseModel>;
      final payments = res[3] as List<PaymentModel>;
      final certs = res[4] as List<CertificateModel>;

      StudentModel? me;
      if (session.studentId != null && session.studentId!.isNotEmpty) {
        me = students.where((s) => s.id == session.studentId).firstOrNull;
      }
      me ??= students
          .where((s) => _clean10(s.phone) == _clean10(session.phone))
          .firstOrNull;

      final group = me?.groupId == null
          ? null
          : groups.where((g) => g.id == me!.groupId).firstOrNull;
      final course = group?.courseId == null
          ? null
          : courses.where((c) => c.id == group!.courseId).firstOrNull;

      if (!mounted) return;
      setState(() {
        _me = me;
        _myGroup = group;
        _myCourse = course;
        _myPayments = me == null
            ? []
            : payments.where((p) => p.studentId == me!.id).toList();
        _myCertificates = me == null
            ? []
            : certs.where((c) => c.studentId == me!.id).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.settings.session!;
    final nf = NumberFormat('#,##0');
    final cs = Theme.of(context).colorScheme;

    Widget body;
    if (_tab == 3) {
      body = SettingsScreen(settings: widget.settings);
    } else if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_error != null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    } else if (_tab == 0) {
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [cs.primary, cs.primary.withValues(alpha: 0.78)],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    NepaliDateHelper.formatDualToday(),
                    style: const TextStyle(
                        color: Colors.amberAccent,
                        fontWeight: FontWeight.w700,
                        fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _me?.name ?? session.name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 20),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'TGID: ${_me?.tgid ?? '—'} • ${_me?.status ?? 'Active'}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: ListTile(
                leading: const Icon(Icons.menu_book_rounded),
                title: Text(_myCourse?.title ?? 'Enrolled Training'),
                subtitle: Text(_myGroup != null
                    ? 'Batch ${_myGroup!.groupCode} • Shift ${_myGroup!.shift} (${_myGroup!.startTime} - ${_myGroup!.endTime})'
                    : 'Batch not assigned yet'),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Fee Paid',
                              style: TextStyle(fontSize: 12)),
                          const SizedBox(height: 4),
                          Text(
                            'NPR ${nf.format(_me?.feePaid ?? 0)}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
                                color: Color(0xFF059669)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Fee Due', style: TextStyle(fontSize: 12)),
                          const SizedBox(height: 4),
                          Text(
                            'NPR ${nf.format(_me?.feeDue ?? 0)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 17,
                              color: (_me?.feeDue ?? 0) > 0
                                  ? Colors.redAccent
                                  : const Color(0xFF059669),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    } else if (_tab == 1) {
      body = RefreshIndicator(
        onRefresh: _load,
        child: _myPayments.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 80),
                  Center(child: Text('No fee receipts recorded yet.')),
                ],
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _myPayments.length,
                itemBuilder: (_, i) {
                  final p = _myPayments[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.receipt_long_rounded,
                          color: Color(0xFF059669)),
                      title: Text(p.receiptNo,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                          '${p.paymentMethod} • ${NepaliDateHelper.toBsShort(p.paymentDate)} BS'),
                      trailing: Text('NPR ${nf.format(p.netAmount)}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF059669))),
                    ),
                  );
                },
              ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        child: _myCertificates.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 80),
                  Center(child: Text('No certificate issued yet.')),
                ],
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _myCertificates.length,
                itemBuilder: (_, i) {
                  final c = _myCertificates[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.workspace_premium_rounded,
                          color: Color(0xFFD97706)),
                      title: Text(c.certificateNo,
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text(
                          'Issued: ${NepaliDateHelper.toBsShort(c.issueDate)} BS • ${c.gradeDivision}'),
                      trailing: Chip(label: Text(c.status)),
                    ),
                  );
                },
              ),
      );
    }

    return Scaffold(
      appBar: _tab == 3
          ? null
          : AppBar(
              title: const Text('Student Portal'),
              actions: [
                IconButton(
                    icon: const Icon(Icons.refresh_rounded), onPressed: _load),
              ],
            ),
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'My Home'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'My Fees'),
          NavigationDestination(
              icon: Icon(Icons.workspace_premium_outlined),
              selectedIcon: Icon(Icons.workspace_premium_rounded),
              label: 'Certificates'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'Settings'),
        ],
      ),
    );
  }
}
