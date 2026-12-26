import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../services/live_chat_service.dart';
import '../theme/erp_tokens.dart';
import '../utils/nepali_date_helper.dart';
import '../widgets/erp_detail_sheet.dart';
import '../widgets/erp_entity_card.dart';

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
    final c = ErpColors.of(context);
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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Global Era ERP',
                style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    color: c.textPrimary)),
            Text('Prabidhik School • TVET Suite',
                style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: c.textMuted)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Dashboard',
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
                ? ErpEmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'Cloud Sync Connection Error',
                    subtitle: _error!,
                    actionLabel: 'Retry Sync',
                    onAction: _loadData,
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Executive Navy BS + AD Hero Banner (WCAG AAA contrast in all 4 themes)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F2E5A),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color:
                                const Color(0xFFF59E0B).withValues(alpha: 0.45),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.calendar_today_rounded,
                                    color: Color(0xFFFCD34D), size: 15),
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
                            const SizedBox(height: 11),
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Live Cloud Sync Active',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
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
                                          ? const Color(0xFF4F46E5)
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
                            const SizedBox(height: 5),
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
                      const SizedBox(height: 14),

                      // KPI 2x2 Grid
                      GridView.count(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        childAspectRatio: 1.52,
                        children: [
                          _KpiCard(
                            title: 'CRM Leads',
                            value: '${_leads.length}',
                            subtitle: '$hotLeads New / Visiting',
                            icon: Icons.contact_phone_rounded,
                            tone: ErpTone.info,
                            onTap: () => widget.onNavigateTab(2),
                          ),
                          _KpiCard(
                            title: 'Students',
                            value: '${_students.length}',
                            subtitle: '$activeStudents Active',
                            icon: Icons.school_rounded,
                            tone: ErpTone.success,
                            onTap: () => widget.onNavigateTab(3),
                          ),
                          _KpiCard(
                            title: 'Live Chat',
                            value: 'WA + FB',
                            subtitle: 'Inbox & AI Bot',
                            icon: Icons.forum_rounded,
                            tone: ErpTone.teal,
                            onTap: () => widget.onNavigateTab(1),
                          ),
                          _KpiCard(
                            title: 'Fee Collected',
                            value: 'NPR ${currency.format(totalCollected)}',
                            subtitle: '${_payments.length} Receipts',
                            icon: Icons.account_balance_wallet_rounded,
                            tone: ErpTone.purple,
                            onTap: () => widget.onNavigateTab(4),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Recent Inquiries',
                              style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w900,
                                  color: c.textPrimary)),
                          TextButton(
                            onPressed: () => widget.onNavigateTab(2),
                            child: const Text('View All'),
                          ),
                        ],
                      ),
                      ..._leads.take(4).map((l) {
                        final course = _courses
                            .where((x) => x.id == l.courseId)
                            .firstOrNull;
                        return ErpEntityCard(
                          title: l.name,
                          code: l.priority.toUpperCase(),
                          subtitle: l.source,
                          statusLabel: l.status,
                          commActions: [
                            ErpCommAction.call(
                                () => QuickActions.call(l.phone)),
                            ErpCommAction.sms(() => QuickActions.sms(l.phone)),
                            ErpCommAction.whatsApp(
                                () => QuickActions.whatsApp(l.phone)),
                          ],
                          onTap: () => showErpDetailSheet(
                            context,
                            title: l.name,
                            code: l.priority.toUpperCase(),
                            subtitle: l.source,
                            statusLabel: l.status,
                            fields: [
                              ErpCardField(
                                label: 'Phone',
                                value: l.phone,
                                icon: Icons.phone_outlined,
                              ),
                              ErpCardField(
                                label: 'Course Interest',
                                value: course?.title ?? 'General Counseling',
                                icon: Icons.school_outlined,
                              ),
                            ],
                            sections: [
                              if (l.notes != null &&
                                  l.notes!.trim().isNotEmpty)
                                ErpDetailSection(
                                  title: 'Counselor Notes',
                                  content: l.notes!,
                                ),
                            ],
                            onCall: () => QuickActions.call(l.phone),
                            onWhatsApp: () => QuickActions.whatsApp(l.phone),
                          ),
                          fields: [
                            ErpCardField(
                              label: 'Mobile',
                              value: l.phone,
                              icon: Icons.phone_outlined,
                            ),
                            ErpCardField(
                              label: 'Course',
                              value: course?.title ?? 'Vocational',
                              icon: Icons.school_outlined,
                            ),
                          ],
                          actions: [
                            ErpCardAction(
                              label: 'Call Lead',
                              icon: Icons.call_rounded,
                              tone: ErpTone.success,
                              onTap: () => QuickActions.call(l.phone),
                            ),
                            ErpCardAction(
                              label: 'WhatsApp Lead',
                              icon: Icons.chat_rounded,
                              tone: ErpTone.teal,
                              onTap: () => QuickActions.whatsApp(l.phone),
                            ),
                          ],
                        );
                      }),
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
  final ErpTone tone;
  final VoidCallback onTap;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.tone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final p = c.tone(tone);
    return Container(
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(title, style: ErpTypography.fieldLabel(c)),
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: p.softBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icon, size: 16, color: p.fg),
                    ),
                  ],
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: c.textPrimary,
                    fontFeatures: ErpTypography.tabular,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: c.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
