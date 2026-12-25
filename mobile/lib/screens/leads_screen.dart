import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../utils/nepali_date_helper.dart';

class LeadsScreen extends StatefulWidget {
  final AppSettings settings;
  const LeadsScreen({super.key, required this.settings});

  @override
  State<LeadsScreen> createState() => _LeadsScreenState();
}

class _LeadsScreenState extends State<LeadsScreen> {
  bool _loading = true;
  String? _error;
  List<LeadModel> _leads = [];
  List<CourseModel> _courses = [];
  String _search = '';
  String _statusFilter = 'All';

  static const _statuses = [
    'All',
    'New',
    'Contacted',
    'Visiting',
    'Admitted',
    'Dropped'
  ];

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
        widget.settings.api.fetchLeads(),
        widget.settings.api.fetchCourses(),
      ]);
      if (!mounted) return;
      setState(() {
        _leads = res[0] as List<LeadModel>;
        _courses = res[1] as List<CourseModel>;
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

  Future<void> _importFromPhoneContacts() async {
    try {
      final granted =
          await FlutterContacts.requestPermission(readonly: true);
      if (!granted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Contacts permission denied.')),
          );
        }
        return;
      }
      final contacts = await FlutterContacts.getContacts(withProperties: true);
      final withPhones =
          contacts.where((c) => c.phones.isNotEmpty).toList();
      if (!mounted) return;

      final existingPhones = _leads
          .map((l) => l.phone.replaceAll(RegExp(r'[^0-9]'), ''))
          .toSet();
      final selectedIds = <String>{};

      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setSheet) => DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.78,
            builder: (_, scrollCtrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Import Phone Contacts (${withPhones.length})',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16)),
                      FilledButton(
                        onPressed: selectedIds.isEmpty
                            ? null
                            : () => Navigator.pop(ctx),
                        child: Text('Import (${selectedIds.length})'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    controller: scrollCtrl,
                    itemCount: withPhones.length,
                    itemBuilder: (_, i) {
                      final c = withPhones[i];
                      final phone = c.phones.first.number;
                      final clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
                      final isDup = existingPhones.contains(clean);
                      final checked = selectedIds.contains(c.id);
                      return CheckboxListTile(
                        value: checked,
                        onChanged: isDup
                            ? null
                            : (v) => setSheet(() {
                                  if (v == true) {
                                    selectedIds.add(c.id);
                                  } else {
                                    selectedIds.remove(c.id);
                                  }
                                }),
                        title: Text(c.displayName),
                        subtitle: Text(isDup
                            ? '$phone (Already in CRM)'
                            : phone),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      if (selectedIds.isEmpty) return;
      int imported = 0;
      for (final c in withPhones.where((x) => selectedIds.contains(x.id))) {
        final lead = LeadModel(
          id: 'LEAD-${DateTime.now().millisecondsSinceEpoch}-$imported',
          name: c.displayName,
          phone: c.phones.first.number,
          email: c.emails.isNotEmpty ? c.emails.first.address : null,
          source: 'Phone Contact',
          status: 'New',
          priority: 'Medium',
        );
        await widget.settings.api.upsertLead(lead);
        imported++;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported $imported contact(s) to CRM Leads!')),
        );
        _load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Contact import error: $e')),
        );
      }
    }
  }

  Future<void> _openLeadForm([LeadModel? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String status = existing?.status ?? 'New';
    String priority = existing?.priority ?? 'Medium';
    String source = existing?.source ?? 'Walk-in';
    String? courseId = existing?.courseId;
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
                  existing == null ? 'Add New CRM Lead' : 'Edit Lead',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone *'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: status,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: _statuses
                            .where((s) => s != 'All')
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) => setSheet(() => status = v ?? 'New'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: priority,
                        decoration:
                            const InputDecoration(labelText: 'Priority'),
                        items: ['Low', 'Medium', 'High', 'Urgent']
                            .map((p) =>
                                DropdownMenuItem(value: p, child: Text(p)))
                            .toList(),
                        onChanged: (v) =>
                            setSheet(() => priority = v ?? 'Medium'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_courses.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: _courses.any((c) => c.id == courseId)
                        ? courseId
                        : null,
                    decoration:
                        const InputDecoration(labelText: 'Interested Course'),
                    items: [
                      const DropdownMenuItem<String?>(
                          value: null, child: Text('Not Selected')),
                      ..._courses.map((c) => DropdownMenuItem<String?>(
                            value: c.id,
                            child: Text(c.title,
                                overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (v) => setSheet(() => courseId = v),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: addressCtrl,
                  decoration: const InputDecoration(labelText: 'Address'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (nameCtrl.text.trim().isEmpty ||
                              phoneCtrl.text.trim().isEmpty) {
                            return;
                          }
                          setSheet(() => saving = true);
                          try {
                            final model = LeadModel(
                              id: existing?.id ??
                                  'LEAD-${DateTime.now().millisecondsSinceEpoch}',
                              name: nameCtrl.text.trim(),
                              phone: phoneCtrl.text.trim(),
                              email: emailCtrl.text.trim(),
                              address: addressCtrl.text.trim(),
                              source: source,
                              status: status,
                              priority: priority,
                              courseId: courseId,
                              notes: notesCtrl.text.trim(),
                            );
                            await widget.settings.api.upsertLead(model);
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
                  child: Text(saving ? 'Saving...' : 'Save Lead'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _convertLeadToStudent(LeadModel lead) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Convert Lead to Student?'),
        content: Text(
            'Enroll "${lead.name}" (${lead.phone}) as an Active Student and mark this lead as Admitted?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Enroll Now')),
        ],
      ),
    );
    if (ok != true) return;

    final now = DateTime.now();
    final matchedCourse =
        _courses.where((c) => c.id == lead.courseId).firstOrNull;
    final student = StudentModel(
      id: 'STU-${now.millisecondsSinceEpoch}',
      tgid: 'GETS-${now.year}-${now.millisecondsSinceEpoch % 10000}',
      name: lead.name,
      phone: lead.phone,
      email: lead.email,
      currentAddress: lead.address,
      feeAmount: matchedCourse?.price ?? 0,
      feePaid: 0,
      admissionDate: now.toIso8601String().substring(0, 10),
      status: 'Active',
    );
    await widget.settings.api.upsertStudent(student);
    await widget.settings.api.upsertLead(LeadModel(
      id: lead.id,
      organizationId: lead.organizationId,
      courseId: lead.courseId,
      name: lead.name,
      phone: lead.phone,
      email: lead.email,
      address: lead.address,
      source: lead.source,
      status: 'Admitted',
      priority: lead.priority,
      counselor: lead.counselor,
      followUpDate: lead.followUpDate,
      notes: lead.notes,
    ));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${lead.name} enrolled as Student (${student.tgid})!')),
      );
    }
    _load();
  }

  Future<void> _deleteLead(LeadModel lead) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Lead?'),
        content: Text('Delete "${lead.name}" permanently from cloud CRM?'),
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
    if (confirm != true) return;
    await widget.settings.api.deleteLead(lead.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _leads.where((l) {
      if (_statusFilter != 'All' && l.status != _statusFilter) return false;
      if (_search.isNotEmpty) {
        final q = _search.toLowerCase();
        return l.name.toLowerCase().contains(q) ||
            l.phone.toLowerCase().contains(q) ||
            (l.address ?? '').toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Leads CRM (${filtered.length})'),
        actions: [
          IconButton(
            tooltip: 'Import Phone Contacts',
            icon: const Icon(Icons.contacts_rounded),
            onPressed: _importFromPhoneContacts,
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openLeadForm(),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add Lead'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Search lead name, phone, address...',
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemBuilder: (_, i) {
                final st = _statuses[i];
                return FilterChip(
                  selected: _statusFilter == st,
                  label: Text(st),
                  onSelected: (_) => setState(() => _statusFilter = st),
                );
              },
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemCount: _statuses.length,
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
                          ? const Center(child: Text('No leads found.'))
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                              itemCount: filtered.length,
                              itemBuilder: (_, i) {
                                final l = filtered[i];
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
                                            Expanded(
                                              child: Text(l.name,
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      fontSize: 15)),
                                            ),
                                            Chip(
                                              label: Text(l.status,
                                                  style: const TextStyle(
                                                      fontSize: 11)),
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                          ],
                                        ),
                                        Text('${l.phone} • ${l.source}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall),
                                        if (l.notes != null &&
                                            l.notes!.isNotEmpty)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(top: 4),
                                            child: Text(l.notes!,
                                                maxLines: 2,
                                                overflow:
                                                    TextOverflow.ellipsis),
                                          ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            IconButton(
                                              tooltip: 'Call',
                                              icon: const Icon(
                                                  Icons.call_rounded,
                                                  color: Colors.green),
                                              onPressed: () =>
                                                  QuickActions.call(l.phone),
                                            ),
                                            IconButton(
                                              tooltip: 'WhatsApp',
                                              icon: const Icon(
                                                  Icons.chat_rounded,
                                                  color: Color(0xFF16A34A)),
                                              onPressed: () =>
                                                  QuickActions.whatsApp(
                                                      l.phone),
                                            ),
                                            IconButton(
                                              tooltip: 'SMS',
                                              icon: const Icon(
                                                  Icons.sms_rounded,
                                                  color: Colors.blue),
                                              onPressed: () =>
                                                  QuickActions.sms(l.phone),
                                            ),
                                            const Spacer(),
                                            if (l.status != 'Admitted')
                                              IconButton(
                                                tooltip: 'Convert to Student',
                                                icon: const Icon(
                                                    Icons.how_to_reg_rounded,
                                                    color: Color(0xFF059669)),
                                                onPressed: () =>
                                                    _convertLeadToStudent(l),
                                              ),
                                            IconButton(
                                              tooltip: 'Edit',
                                              icon: const Icon(
                                                  Icons.edit_rounded),
                                              onPressed: () =>
                                                  _openLeadForm(l),
                                            ),
                                            IconButton(
                                              tooltip: 'Delete',
                                              icon: const Icon(
                                                  Icons.delete_outline_rounded,
                                                  color: Colors.redAccent),
                                              onPressed: () => _deleteLead(l),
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
