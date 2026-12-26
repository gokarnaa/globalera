import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../theme/erp_tokens.dart';
import '../utils/nepali_date_helper.dart';
import '../widgets/erp_detail_sheet.dart';
import '../widgets/erp_entity_card.dart';

class StudentsScreen extends StatefulWidget {
  final AppSettings settings;
  const StudentsScreen({super.key, required this.settings});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  bool _loading = true;
  String? _error;
  List<StudentModel> _students = [];
  List<TrainingGroupModel> _groups = [];
  String _search = '';
  String _statusFilter = 'All';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await Future.wait([
        widget.settings.api.fetchStudents(),
        widget.settings.api.fetchGroups(),
      ]);
      if (!mounted) return;
      setState(() {
        _students = res[0] as List<StudentModel>;
        _groups = res[1] as List<TrainingGroupModel>;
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

  String _groupLabel(String? groupId) {
    if (groupId == null || groupId.isEmpty) return 'Unassigned Batch';
    final g = _groups.where((x) => x.id == groupId).firstOrNull;
    return g == null ? groupId : '${g.groupCode} (Shift ${g.shift})';
  }

  Future<void> _openStudentForm([StudentModel? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final tgidCtrl = TextEditingController(
      text: existing?.tgid ??
          'GETS-${DateTime.now().year}-${(DateTime.now().millisecondsSinceEpoch % 10000)}',
    );
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final bioCtrl = TextEditingController(text: existing?.biometricId ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final addressCtrl =
        TextEditingController(text: existing?.currentAddress ?? '');
    final feeCtrl = TextEditingController(
        text: existing != null ? existing.feeAmount.toStringAsFixed(0) : '0');
    final paidCtrl = TextEditingController(
        text: existing != null ? existing.feePaid.toStringAsFixed(0) : '0');
    String status = existing?.status ?? 'Active';
    String? groupId = existing?.groupId;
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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'Enroll New Student' : 'Edit Student',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name *'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: tgidCtrl,
                        decoration:
                            const InputDecoration(labelText: 'TGID *'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration:
                            const InputDecoration(labelText: 'Phone *'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        initialValue: _groups.any((g) => g.id == groupId)
                            ? groupId
                            : null,
                        decoration:
                            const InputDecoration(labelText: 'Training Batch'),
                        items: [
                          const DropdownMenuItem<String?>(
                              value: null, child: Text('Unassigned')),
                          ..._groups.map((g) => DropdownMenuItem<String?>(
                                value: g.id,
                                child: Text('${g.groupCode} (Shift ${g.shift})',
                                    overflow: TextOverflow.ellipsis),
                              )),
                        ],
                        onChanged: (v) => setSheet(() => groupId = v),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 118,
                      child: TextField(
                        controller: bioCtrl,
                        decoration: const InputDecoration(
                            labelText: 'Machine ID'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: feeCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Total Fee (NPR)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: paidCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Paid (NPR)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue:
                      ['Active', 'Completed', 'OJT', 'Placed', 'Dropout']
                              .contains(status)
                          ? status
                          : 'Active',
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: ['Active', 'Completed', 'OJT', 'Placed', 'Dropout']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) => setSheet(() => status = v ?? 'Active'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: addressCtrl,
                  decoration: const InputDecoration(labelText: 'Address'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (nameCtrl.text.trim().isEmpty ||
                              phoneCtrl.text.trim().isEmpty ||
                              tgidCtrl.text.trim().isEmpty) {
                            return;
                          }
                          setSheet(() => saving = true);
                          try {
                            final model = StudentModel(
                              id: existing?.id ??
                                  'STU-${DateTime.now().millisecondsSinceEpoch}',
                              groupId: groupId,
                              tgid: tgidCtrl.text.trim(),
                              name: nameCtrl.text.trim(),
                              phone: phoneCtrl.text.trim(),
                              biometricId: bioCtrl.text.trim(),
                              email: emailCtrl.text.trim(),
                              currentAddress: addressCtrl.text.trim(),
                              fatherName: existing?.fatherName,
                              guardianContact: existing?.guardianContact,
                              feeAmount:
                                  double.tryParse(feeCtrl.text.trim()) ?? 0,
                              feePaid:
                                  double.tryParse(paidCtrl.text.trim()) ?? 0,
                              admissionDate: existing?.admissionDate ??
                                  DateTime.now()
                                      .toIso8601String()
                                      .substring(0, 10),
                              status: status,
                            );
                            await widget.settings.api.upsertStudent(model);
                            if (ctx.mounted) Navigator.pop(ctx);
                            _load();
                          } catch (e) {
                            setSheet(() => saving = false);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Save error: $e')),
                              );
                            }
                          }
                        },
                  child: Text(saving ? 'Saving...' : 'Save Student'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _updateStudentStatus(
      StudentModel s, String nextStatus) async {
    await widget.settings.api.upsertStudent(StudentModel(
      id: s.id,
      organizationId: s.organizationId,
      groupId: s.groupId,
      tgid: s.tgid,
      name: s.name,
      phone: s.phone,
      email: s.email,
      biometricId: s.biometricId,
      gender: s.gender,
      dateOfBirth: s.dateOfBirth,
      currentAddress: s.currentAddress,
      fatherName: s.fatherName,
      guardianContact: s.guardianContact,
      feeAmount: s.feeAmount,
      feePaid: s.feePaid,
      admissionDate: s.admissionDate,
      photoUrl: s.photoUrl,
      status: nextStatus,
    ));
    _load();
  }

  Future<void> _deleteStudent(StudentModel student) async {
    final ok = await ErpConfirmDialog.confirmDelete(
      context,
      title: 'Delete Student?',
      itemName: '${student.name} (${student.tgid})',
    );
    if (!ok) return;
    await widget.settings.api.deleteStudent(student.id);
    _load();
  }

  void _showStudentDetail(StudentModel s) {
    final nf = NumberFormat('#,##0');
    final bs = NepaliDateHelper.toBsShort(s.admissionDate);
    showErpDetailSheet(
      context,
      title: s.name,
      code: s.tgid,
      subtitle: _groupLabel(s.groupId),
      statusLabel: s.status,
      chips: [
        ErpDetailChip(
          label: 'Admitted: $bs BS (${s.admissionDate})',
          icon: Icons.event_available_rounded,
          tone: ErpTone.info,
        ),
        if (s.biometricId != null && s.biometricId!.isNotEmpty)
          ErpDetailChip(
            label: 'Machine ID: #${s.biometricId}',
            icon: Icons.fingerprint_rounded,
            tone: ErpTone.teal,
          ),
      ],
      fields: [
        ErpCardField(
          label: 'Mobile Number',
          value: s.phone,
          icon: Icons.phone_outlined,
        ),
        ErpCardField(
          label: 'Training Batch',
          value: _groupLabel(s.groupId),
          icon: Icons.groups_outlined,
        ),
        ErpCardField(
          label: 'Total Agreed Fee',
          value: 'NPR ${nf.format(s.feeAmount)}',
          icon: Icons.sell_outlined,
        ),
        ErpCardField(
          label: 'Fee Paid',
          value: 'NPR ${nf.format(s.feePaid)}',
          icon: Icons.check_circle_outline_rounded,
          valueColor: const Color(0xFF059669),
        ),
        ErpCardField(
          label: 'Remaining Fee Due',
          value: s.feeDue > 0 ? 'NPR ${nf.format(s.feeDue)}' : 'Cleared ✓',
          icon: Icons.account_balance_wallet_outlined,
          valueColor:
              s.feeDue > 0 ? const Color(0xFFE11D48) : const Color(0xFF059669),
          fullWidth: true,
        ),
        if (s.currentAddress != null && s.currentAddress!.isNotEmpty)
          ErpCardField(
            label: 'Current Address',
            value: s.currentAddress!,
            icon: Icons.place_outlined,
            fullWidth: true,
          ),
        if (s.fatherName != null && s.fatherName!.isNotEmpty)
          ErpCardField(
            label: 'Guardian Name',
            value: s.fatherName!,
            icon: Icons.family_restroom_rounded,
          ),
        if (s.guardianContact != null && s.guardianContact!.isNotEmpty)
          ErpCardField(
            label: 'Guardian Phone',
            value: s.guardianContact!,
            icon: Icons.call_outlined,
          ),
      ],
      onCall: () => QuickActions.call(s.phone),
      onWhatsApp: () => QuickActions.whatsApp(s.phone),
      onEdit: () => _openStudentForm(s),
      onDelete: () => _deleteStudent(s),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nf = NumberFormat('#,##0');
    final filtered = _students.where((s) {
      if (_statusFilter != 'All' && s.status != _statusFilter) return false;
      if (_search.isNotEmpty) {
        final q = _search.toLowerCase();
        return s.name.toLowerCase().contains(q) ||
            s.tgid.toLowerCase().contains(q) ||
            s.phone.toLowerCase().contains(q);
      }
      return true;
    }).toList();
    final activeCount = _students.where((s) => s.status == 'Active').length;
    final totalDue = _students.fold<double>(0, (sum, s) => sum + s.feeDue);

    return Scaffold(
      appBar: AppBar(
        title: Text('Students (${filtered.length})'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openStudentForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Enroll'),
      ),
      body: Column(
        children: [
          ErpKpiStrip(
            items: [
              ErpKpiItem(
                label: 'Trainees',
                value: '${_students.length}',
                icon: Icons.school_rounded,
                tone: ErpTone.brand,
              ),
              ErpKpiItem(
                label: 'Active',
                value: '$activeCount',
                icon: Icons.verified_user_rounded,
                tone: ErpTone.success,
              ),
              ErpKpiItem(
                label: 'Fee Due',
                value: 'NPR ${nf.format(totalDue)}',
                icon: Icons.payments_rounded,
                tone: totalDue > 0 ? ErpTone.warning : ErpTone.success,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Search trainee name, TGID, phone...',
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          SizedBox(
            height: 38,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: ['All', 'Active', 'Completed', 'OJT', 'Placed']
                  .map(
                    (st) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        selected: _statusFilter == st,
                        label: Text(st),
                        onSelected: (_) => setState(() => _statusFilter = st),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? ErpEmptyState(
                          icon: Icons.cloud_off_rounded,
                          title: 'Could Not Load Students',
                          subtitle: _error!,
                          actionLabel: 'Retry',
                          onAction: _load,
                        )
                      : filtered.isEmpty
                          ? ErpEmptyState(
                              icon: Icons.school_outlined,
                              title: (_search.isNotEmpty ||
                                      _statusFilter != 'All')
                                  ? 'No Trainees Match Current Filter'
                                  : 'No Enrolled Trainees Yet',
                              subtitle: (_search.isNotEmpty ||
                                      _statusFilter != 'All')
                                  ? 'Reset filters or search by a different TGID/name.'
                                  : 'Enroll trainees directly or convert admitted CRM leads.',
                              actionLabel:
                                  (_search.isNotEmpty || _statusFilter != 'All')
                                      ? 'Reset Filter'
                                      : 'Enroll Trainee',
                              onAction:
                                  (_search.isNotEmpty || _statusFilter != 'All')
                                      ? () => setState(() {
                                            _search = '';
                                            _statusFilter = 'All';
                                          })
                                      : () => _openStudentForm(),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                              itemCount: filtered.length,
                              itemBuilder: (_, i) {
                                final s = filtered[i];
                                final bs = NepaliDateHelper.toBsShort(
                                    s.admissionDate);
                                final feeRatio = s.feeAmount > 0
                                    ? (s.feePaid / s.feeAmount)
                                    : 1.0;

                                return ErpEntityCard(
                                  title: s.name,
                                  code: s.tgid,
                                  subtitle: s.tgid,
                                  avatarBadge: (s.biometricId != null &&
                                          s.biometricId!.isNotEmpty)
                                      ? '#${s.biometricId}'
                                      : '#${i + 1}',
                                  topPillLabel: s.feeDue > 0
                                      ? 'Due: ${nf.format(s.feeDue)}'
                                      : 'Fee Cleared ✓',
                                  topPillIcon: s.feeDue > 0
                                      ? Icons.payments_outlined
                                      : Icons.verified_rounded,
                                  primaryActionTone: s.feeDue > 0
                                      ? ErpTone.warning
                                      : ErpTone.success,
                                  tags: [
                                    ErpCardTag(
                                      label: _groupLabel(s.groupId),
                                      icon: Icons.groups_rounded,
                                      tone: ErpTone.success,
                                    ),
                                    ErpCardTag(
                                      label: s.phone,
                                      icon: Icons.call_rounded,
                                      tone: ErpTone.purple,
                                      onTap: () => QuickActions.call(s.phone),
                                    ),
                                  ],
                                  commActions: [
                                    ErpCommAction.call(
                                        () => QuickActions.call(s.phone)),
                                    ErpCommAction.sms(
                                        () => QuickActions.sms(s.phone)),
                                    ErpCommAction.whatsApp(
                                        () => QuickActions.whatsApp(s.phone)),
                                  ],
                                  statusLabel: s.status,
                                  statusOptions: const [
                                    'Active',
                                    'OJT',
                                    'Completed',
                                    'Placed',
                                    'Dropout'
                                  ],
                                  onStatusChanged: (st) =>
                                      _updateStudentStatus(s, st),
                                  onTap: () => _showStudentDetail(s),
                                  fields: [
                                    ErpCardField(
                                      label: 'Training Batch',
                                      value: _groupLabel(s.groupId),
                                      icon: Icons.school_rounded,
                                    ),
                                    ErpCardField(
                                      label: 'Admitted (BS)',
                                      value: '$bs BS',
                                      icon: Icons.event_available_rounded,
                                    ),
                                    ErpCardField(
                                      label: 'TGID',
                                      value: s.tgid,
                                    ),
                                    ErpCardField(
                                      label: 'Total Fee',
                                      value: 'NPR ${nf.format(s.feeAmount)}',
                                    ),
                                    ErpCardField(
                                      label: 'Paid',
                                      value: 'NPR ${nf.format(s.feePaid)}',
                                      valueColor: const Color(0xFF059669),
                                    ),
                                    ErpCardField(
                                      label: 'Balance',
                                      value: s.feeDue > 0
                                          ? 'NPR ${nf.format(s.feeDue)}'
                                          : 'Cleared ✓',
                                      valueColor: s.feeDue > 0
                                          ? const Color(0xFFE11D48)
                                          : const Color(0xFF059669),
                                    ),
                                  ],
                                  progress: s.feeAmount > 0
                                      ? ErpCardProgress(
                                          label: 'Fee Installment Progress',
                                          trailingText:
                                              '${(feeRatio.clamp(0.0, 1.0) * 100).round()}% Paid',
                                          fraction: feeRatio,
                                          tone: s.feeDue > 0
                                              ? ErpTone.warning
                                              : ErpTone.success,
                                        )
                                      : null,
                                  actions: [
                                    ErpCardAction(
                                      label: 'Edit Trainee',
                                      icon: Icons.edit_outlined,
                                      tone: ErpTone.info,
                                      onTap: () => _openStudentForm(s),
                                    ),
                                    ErpCardAction(
                                      label: 'Delete Trainee',
                                      icon: Icons.delete_outline_rounded,
                                      tone: ErpTone.danger,
                                      onTap: () => _deleteStudent(s),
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
