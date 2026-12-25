import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../utils/nepali_date_helper.dart';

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
    if (groupId == null) return 'Unassigned';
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
                if (_groups.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue:
                        _groups.any((g) => g.id == groupId) ? groupId : null,
                    decoration:
                        const InputDecoration(labelText: 'Training Batch'),
                    items: [
                      const DropdownMenuItem<String?>(
                          value: null, child: Text('Unassigned')),
                      ..._groups.map((g) => DropdownMenuItem<String?>(
                            value: g.id,
                            child: Text('${g.groupCode} (Shift ${g.shift})'),
                          )),
                    ],
                    onChanged: (v) => setSheet(() => groupId = v),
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
                  initialValue: status,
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
                              email: emailCtrl.text.trim(),
                              currentAddress: addressCtrl.text.trim(),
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

  Future<void> _deleteStudent(StudentModel student) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Student?'),
        content: Text('Remove "${student.name}" (${student.tgid})?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    await widget.settings.api.deleteStudent(student.id);
    _load();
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

    return Scaffold(
      appBar: AppBar(
        title: Text('Students (${filtered.length})'),
        actions: [
          IconButton(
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Search trainee name, TGID, phone...',
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          SizedBox(
            height: 40,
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
                      ? Center(child: Text(_error!))
                      : filtered.isEmpty
                          ? const Center(child: Text('No students found.'))
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                              itemCount: filtered.length,
                              itemBuilder: (_, i) {
                                final s = filtered[i];
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            CircleAvatar(
                                              child: Text(s.name.isNotEmpty
                                                  ? s.name[0].toUpperCase()
                                                  : 'S'),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(s.name,
                                                      style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          fontSize: 15)),
                                                  Text(
                                                      '${s.tgid} • ${_groupLabel(s.groupId)}',
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .bodySmall),
                                                ],
                                              ),
                                            ),
                                            Chip(
                                              label: Text(s.status,
                                                  style: const TextStyle(
                                                      fontSize: 11)),
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Admission: ${NepaliDateHelper.toBsShort(s.admissionDate)} BS (${s.admissionDate})  •  Due: NPR ${nf.format(s.feeDue)}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                        Row(
                                          children: [
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.call_rounded,
                                                  color: Colors.green),
                                              onPressed: () =>
                                                  QuickActions.call(s.phone),
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.chat_rounded,
                                                  color: Color(0xFF16A34A)),
                                              onPressed: () =>
                                                  QuickActions.whatsApp(
                                                      s.phone),
                                            ),
                                            const Spacer(),
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.edit_rounded),
                                              onPressed: () =>
                                                  _openStudentForm(s),
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.delete_outline_rounded,
                                                  color: Colors.redAccent),
                                              onPressed: () =>
                                                  _deleteStudent(s),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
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
