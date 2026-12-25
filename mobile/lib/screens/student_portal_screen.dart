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
  List<AttendanceModel> _myAttendance = [];
  List<PaymentModel> _myPayments = [];
  List<CertificateModel> _myCertificates = [];
  List<NoticeModel> _notices = [];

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
        api.fetchNotices(),
      ]);

      final students = res[0] as List<StudentModel>;
      final groups = res[1] as List<TrainingGroupModel>;
      final courses = res[2] as List<CourseModel>;
      final payments = res[3] as List<PaymentModel>;
      final certs = res[4] as List<CertificateModel>;
      final notices = res[5] as List<NoticeModel>;

      StudentModel? me;
      if (session.studentId != null && session.studentId!.isNotEmpty) {
        me = students.where((s) => s.id == session.studentId).firstOrNull;
      }
      me ??= students
          .where((s) => _clean10(s.phone) == _clean10(session.phone))
          .firstOrNull;

      final attendance =
          me != null ? await api.fetchStudentAttendance(me.id) : <AttendanceModel>[];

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
        _myAttendance = attendance;
        _myPayments = me == null
            ? []
            : payments.where((p) => p.studentId == me!.id).toList();
        _myCertificates = me == null
            ? []
            : certs.where((c) => c.studentId == me!.id).toList();
        _notices = notices
            .where((n) => n.targetRole == 'ALL' || n.targetRole == 'STUDENT')
            .toList();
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

  double get _attendancePercent {
    if (_myAttendance.isEmpty) return 100;
    final p = _myAttendance.where((a) => a.status == 'present').length;
    final l = _myAttendance.where((a) => a.status == 'late').length;
    return ((p + l * 0.5) / _myAttendance.length) * 100;
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.settings.session!;
    final nf = NumberFormat('#,##0');
    final cs = Theme.of(context).colorScheme;
    final attPct = _attendancePercent;

    Widget body;
    if (_tab == 4) {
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
            // Digital Student ID Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F2E5A), Color(0xFF1E3A8A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.6),
                    width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'GLOBAL ERA TECHNICAL SCHOOL',
                        style: TextStyle(
                            color: Colors.amberAccent,
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                            letterSpacing: 0.7),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _me?.status ?? 'Active',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _me?.name ?? session.name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 20),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'TGID: ${_me?.tgid ?? '—'}  •  ${_myCourse?.title ?? 'Vocational Training'}',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    NepaliDateHelper.formatDualToday(),
                    style: const TextStyle(color: Colors.white60, fontSize: 11.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Attendance',
                              style: TextStyle(fontSize: 12)),
                          const SizedBox(height: 4),
                          Text(
                            '${attPct.toStringAsFixed(0)}%',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                              color: attPct >= 80
                                  ? const Color(0xFF059669)
                                  : Colors.redAccent,
                            ),
                          ),
                          Text('${_myAttendance.length} days logged',
                              style: Theme.of(context).textTheme.bodySmall),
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
                              fontSize: 18,
                              color: (_me?.feeDue ?? 0) > 0
                                  ? Colors.redAccent
                                  : const Color(0xFF059669),
                            ),
                          ),
                          Text('Paid: NPR ${nf.format(_me?.feePaid ?? 0)}',
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (_myGroup != null) ...[
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  leading: Icon(Icons.groups_rounded, color: cs.primary),
                  title: Text('Batch ${_myGroup!.groupCode} • Shift ${_myGroup!.shift}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                      '${_myGroup!.startTime} - ${_myGroup!.endTime} • Start ${NepaliDateHelper.toBsShort(_myGroup!.startDate)} BS'),
                ),
              ),
            ],
            if (_notices.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text('Latest Notices',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              ..._notices.take(3).map((n) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Icon(Icons.campaign_rounded,
                          color: n.isUrgent ? Colors.redAccent : Colors.amber[800]),
                      title: Text(n.title,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(n.content),
                    ),
                  )),
            ],
          ],
        ),
      );
    } else if (_tab == 1) {
      // MY ATTENDANCE TAB
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('CTEVT Attendance Progress',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                        Text('${attPct.toStringAsFixed(1)}%',
                            style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: attPct >= 80
                                    ? const Color(0xFF059669)
                                    : Colors.redAccent)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: (attPct / 100).clamp(0.0, 1.0),
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      attPct >= 80
                          ? 'Eligible for CTEVT Certificate (≥ 80% met)'
                          : 'Minimum 80% attendance is required for certificate.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (_myAttendance.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('No attendance records yet.')),
              )
            else
              ..._myAttendance.map((a) {
                final color = a.status == 'present'
                    ? const Color(0xFF059669)
                    : a.status == 'late'
                        ? Colors.orange
                        : Colors.redAccent;
                return Card(
                  margin: const EdgeInsets.only(bottom: 6),
                  child: ListTile(
                    title: Text(
                        '${NepaliDateHelper.toBsShort(a.date)} BS (${a.date})',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    trailing: Chip(
                      label: Text(a.status.toUpperCase(),
                          style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w800,
                              fontSize: 11)),
                    ),
                  ),
                );
              }),
          ],
        ),
      );
    } else if (_tab == 2) {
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
      appBar: _tab == 4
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
              icon: Icon(Icons.badge_outlined),
              selectedIcon: Icon(Icons.badge_rounded),
              label: 'My Home'),
          NavigationDestination(
              icon: Icon(Icons.fact_check_outlined),
              selectedIcon: Icon(Icons.fact_check_rounded),
              label: 'Attendance'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'My Fees'),
          NavigationDestination(
              icon: Icon(Icons.workspace_premium_outlined),
              selectedIcon: Icon(Icons.workspace_premium_rounded),
              label: 'Certs'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'Settings'),
        ],
      ),
    );
  }
}
