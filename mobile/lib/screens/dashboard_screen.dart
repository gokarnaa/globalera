import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../services/live_chat_service.dart';
import '../utils/nepali_date_helper.dart';

class DashboardScreen extends StatefulWidget {
  final AppSettings settings;
  final void Function(int tabIndex) onNavigateTab;

  const DashboardScreen({
    super.key,
    required this.settings,
    required this.onNavigateTab,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
  String? _error;
  List<LeadModel> _leads = [];
  List<StudentModel> _students = [];
  List<CourseModel> _courses = [];
  List<TrainingGroupModel> _groups = [];
  List<PaymentModel> _payments = [];
  List<CertificateModel> _certificates = [];
  String _replyMode = 'ai';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = widget.settings.api;
      final results = await Future.wait([
        api.fetchLeads(),
        api.fetchStudents(),
        api.fetchCourses(),
        api.fetchGroups(),
        api.fetchPayments(),
        api.fetchCertificates(),
        LiveChatService.fetchGlobalReplyMode(widget.settings),
      ]);
      if (!mounted) return;
      final modeTuple = results[6] as (String, Map<String, dynamic>);
      setState(() {
        _leads = results[0] as List<LeadModel>;
        _students = results[1] as List<StudentModel>;
        _courses = results[2] as List<CourseModel>;
        _groups = results[3] as List<TrainingGroupModel>;
        _payments = results[4] as List<PaymentModel>;
        _certificates = results[5] as List<CertificateModel>;
        _replyMode = modeTuple.$1;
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
    final cs = Theme.of(context).colorScheme;
    final totalCollected =
        _payments.fold<double>(0, (sum, p) => sum + p.netAmount);
    final activeStudents =
        _students.where((s) => s.status == 'Active').length;
    final hotLeads = _leads
        .where((l) => l.status == 'New' || l.status == 'Visiting')
        .length;
    final currency = NumberFormat('#,##0');

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Global Era ERP',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            Text('Prabidhik School • TVET Suite',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadData,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 60),
                      Icon(Icons.cloud_off_rounded,
                          size: 56, color: cs.error),
                      const SizedBox(height: 12),
                      Text('Connection Error',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(_error!,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 16),
                      Center(
                        child: FilledButton.icon(
                          onPressed: _loadData,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Retry'),
                        ),
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Dual BS + AD Hero Banner
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [cs.primary, cs.primary.withValues(alpha: 0.78)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.calendar_today_rounded,
                                    color: Colors.amberAccent, size: 16),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    NepaliDateHelper.formatDualToday(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Live Cloud Sync Active',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: () => widget.onNavigateTab(1),
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: _replyMode == 'ai'
                                          ? const Color(0xFF6366F1)
                                          : _replyMode == 'bot'
                                              ? const Color(0xFF0284C7)
                                              : const Color(0xFFD97706),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _replyMode == 'ai'
                                              ? Icons.auto_awesome_rounded
                                              : _replyMode == 'bot'
                                                  ? Icons.smart_toy_rounded
                                                  : Icons.person_rounded,
                                          size: 13,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          _replyMode == 'ai'
                                              ? 'AI Mode'
                                              : _replyMode == 'bot'
                                                  ? 'Bot Mode'
                                                  : 'Manual',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_courses.length} Courses • ${_groups.length} Batches • ${_certificates.length} Certificates Issued',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // KPI 2x2 Grid
                      GridView.count(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        childAspectRatio: 1.55,
                        children: [
                          _KpiCard(
                            title: 'CRM Leads',
                            value: '${_leads.length}',
                            subtitle: '$hotLeads New / Visiting',
                            icon: Icons.contact_phone_rounded,
                            color: const Color(0xFF2563EB),
                            onTap: () => widget.onNavigateTab(2),
                          ),
                          _KpiCard(
                            title: 'Students',
                            value: '${_students.length}',
                            subtitle: '$activeStudents Active',
                            icon: Icons.school_rounded,
                            color: const Color(0xFF059669),
                            onTap: () => widget.onNavigateTab(3),
                          ),
                          _KpiCard(
                            title: 'Live Chat',
                            value: 'WA + FB',
                            subtitle: 'Inbox & AI Bot',
                            icon: Icons.forum_rounded,
                            color: const Color(0xFF16A34A),
                            onTap: () => widget.onNavigateTab(1),
                          ),
                          _KpiCard(
                            title: 'Fee Collected',
                            value: 'NPR ${currency.format(totalCollected)}',
                            subtitle: '${_payments.length} Receipts',
                            icon: Icons.account_balance_wallet_rounded,
                            color: const Color(0xFF7C3AED),
                            onTap: () => widget.onNavigateTab(4),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Recent Inquiries',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800)),
                          TextButton(
                            onPressed: () => widget.onNavigateTab(2),
                            child: const Text('View All'),
                          ),
                        ],
                      ),
                      ..._leads.take(4).map(
                            (l) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: cs.primaryContainer,
                                  child: Text(
                                    l.name.isNotEmpty
                                        ? l.name[0].toUpperCase()
                                        : 'L',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: cs.primary),
                                  ),
                                ),
                                title: Text(l.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                subtitle: Text('${l.phone} • ${l.source}'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Chip(
                                      label: Text(l.status,
                                          style: const TextStyle(fontSize: 11)),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.call_rounded,
                                          size: 20),
                                      onPressed: () =>
                                          QuickActions.call(l.phone),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                    ],
                  ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title,
                      style: Theme.of(context)
                          .textTheme
                          .labelMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  Icon(icon, size: 20, color: color),
                ],
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              Text(subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
