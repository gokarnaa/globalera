import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../services/live_chat_service.dart';
import '../utils/nepali_date_helper.dart';

// 1. EXPENSES & FINANCE SUMMARY
class ExpensesFinanceScreen extends StatefulWidget {
  final AppSettings settings;
  const ExpensesFinanceScreen({super.key, required this.settings});

  @override
  State<ExpensesFinanceScreen> createState() => _ExpensesFinanceScreenState();
}

class _ExpensesFinanceScreenState extends State<ExpensesFinanceScreen> {
  bool _loading = true;
  List<ExpenseModel> _expenses = [];
  List<PaymentModel> _payments = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      widget.settings.api.fetchExpenses(),
      widget.settings.api.fetchPayments(),
    ]);
    if (!mounted) return;
    setState(() {
      _expenses = res[0] as List<ExpenseModel>;
      _payments = res[1] as List<PaymentModel>;
      _loading = false;
    });
  }

  Future<void> _addExpense() async {
    final amountCtrl = TextEditingController();
    final paidToCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String category = 'Lab Materials';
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
              const Text('Record Operating Expense',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  'Lab Materials',
                  'Rent & Utilities',
                  'Staff / Trainer',
                  'Marketing / Ads',
                  'Stationery',
                  'Maintenance',
                  'General'
                ]
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) =>
                    setSheet(() => category = v ?? 'Lab Materials'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount (NPR) *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: paidToCtrl,
                decoration:
                    const InputDecoration(labelText: 'Paid To / Vendor'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: method,
                decoration: const InputDecoration(labelText: 'Payment Method'),
                items: ['Cash', 'Bank Transfer', 'eSewa / Fonepay', 'Cheque']
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (v) => setSheet(() => method = v ?? 'Cash'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(labelText: 'Description'),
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
                        await widget.settings.api.upsertExpense(ExpenseModel(
                          id: 'EXP-${now.millisecondsSinceEpoch}',
                          expenseDate: now.toIso8601String().substring(0, 10),
                          category: category,
                          amount: amt,
                          paymentMethod: method,
                          paidTo: paidToCtrl.text.trim(),
                          description: descCtrl.text.trim(),
                        ));
                        if (ctx.mounted) Navigator.pop(ctx);
                        _load();
                      },
                child: Text(saving ? 'Saving...' : 'Save Expense'),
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
    final income = _payments.fold<double>(0, (s, p) => s + p.netAmount);
    final expense = _expenses.fold<double>(0, (s, e) => s + e.amount);
    final net = income - expense;

    return Scaffold(
      appBar: AppBar(title: const Text('Expenses & Finance')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addExpense,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Expense'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Income',
                                    style: TextStyle(fontSize: 11)),
                                Text('NPR ${nf.format(income)}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF059669))),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Expenses',
                                    style: TextStyle(fontSize: 11)),
                                Text('NPR ${nf.format(expense)}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: Colors.redAccent)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Net',
                                    style: TextStyle(fontSize: 11)),
                                Text('NPR ${nf.format(net)}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ..._expenses.map((e) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(e.category,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                              '${e.paidTo ?? e.description ?? e.paymentMethod} • ${NepaliDateHelper.toBsShort(e.expenseDate)} BS'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('NPR ${nf.format(e.amount)}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: Colors.redAccent)),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded,
                                    size: 20),
                                onPressed: () async {
                                  await widget.settings.api.deleteExpense(e.id);
                                  _load();
                                },
                              ),
                            ],
                          ),
                        ),
                      )),
                ],
              ),
            ),
    );
  }
}

// 2. NOTICE BOARD (CRUD / Read-Only)
class NoticesScreen extends StatefulWidget {
  final AppSettings settings;
  final bool readOnly;
  const NoticesScreen({
    super.key,
    required this.settings,
    this.readOnly = false,
  });

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  bool _loading = true;
  List<NoticeModel> _notices = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await widget.settings.api.fetchNotices();
    if (!mounted) return;
    setState(() {
      _notices = list;
      _loading = false;
    });
  }

  Future<void> _addNotice() async {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    String target = 'ALL';
    bool urgent = false;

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
              const Text('Publish Notice',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Notice Title *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: contentCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Details *'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: target,
                decoration: const InputDecoration(labelText: 'Target Audience'),
                items: ['ALL', 'STUDENT', 'TRAINER', 'STAFF']
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (v) => setSheet(() => target = v ?? 'ALL'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Mark as Urgent'),
                value: urgent,
                onChanged: (v) => setSheet(() => urgent = v),
              ),
              FilledButton(
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty ||
                      contentCtrl.text.trim().isEmpty) {
                    return;
                  }
                  final now = DateTime.now();
                  await widget.settings.api.upsertNotice(NoticeModel(
                    id: 'NOT-${now.millisecondsSinceEpoch}',
                    title: titleCtrl.text.trim(),
                    content: contentCtrl.text.trim(),
                    targetRole: target,
                    publishDate: now.toIso8601String().substring(0, 10),
                    isUrgent: urgent,
                    createdBy: widget.settings.session?.name ?? 'Admin',
                  ));
                  if (ctx.mounted) Navigator.pop(ctx);
                  _load();
                },
                child: const Text('Publish Notice'),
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
      appBar: AppBar(title: const Text('Notice Board')),
      floatingActionButton: widget.readOnly
          ? null
          : FloatingActionButton.extended(
              onPressed: _addNotice,
              icon: const Icon(Icons.campaign_rounded),
              label: const Text('Post Notice'),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              itemCount: _notices.length,
              itemBuilder: (_, i) {
                final n = _notices[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: Icon(
                      Icons.campaign_rounded,
                      color: n.isUrgent ? Colors.redAccent : Colors.amber[800],
                    ),
                    title: Text(n.title,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(n.content),
                        const SizedBox(height: 4),
                        Text(
                          '${n.targetRole} • ${NepaliDateHelper.toBsShort(n.publishDate)} BS',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    trailing: widget.readOnly
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.delete_outline_rounded,
                                size: 20),
                            onPressed: () async {
                              await widget.settings.api.deleteNotice(n.id);
                              _load();
                            },
                          ),
                  ),
                );
              },
            ),
    );
  }
}

// 3. ACADEMIC CALENDAR & HOLIDAYS (BS + AD)
class HolidaysScreen extends StatefulWidget {
  final AppSettings settings;
  final bool readOnly;
  const HolidaysScreen({
    super.key,
    required this.settings,
    this.readOnly = false,
  });

  @override
  State<HolidaysScreen> createState() => _HolidaysScreenState();
}

class _HolidaysScreenState extends State<HolidaysScreen> {
  bool _loading = true;
  List<HolidayModel> _holidays = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await widget.settings.api.fetchHolidays();
    if (!mounted) return;
    setState(() {
      _holidays = list;
      _loading = false;
    });
  }

  Future<void> _addHoliday() async {
    final nameCtrl = TextEditingController();
    DateTime picked = DateTime.now();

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
              const Text('Add Holiday',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration:
                    const InputDecoration(labelText: 'Holiday / Festival Name *'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final d = await showDatePicker(
                    context: ctx,
                    initialDate: picked,
                    firstDate: DateTime(2024),
                    lastDate: DateTime(2030),
                  );
                  if (d != null) setSheet(() => picked = d);
                },
                icon: const Icon(Icons.event_rounded),
                label: Text(NepaliDateHelper.formatDualDate(picked)),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  final iso = picked.toIso8601String().substring(0, 10);
                  await widget.settings.api.upsertHoliday(HolidayModel(
                    id: 'HOL-${DateTime.now().millisecondsSinceEpoch}',
                    name: nameCtrl.text.trim(),
                    startDate: iso,
                    endDate: iso,
                  ));
                  if (ctx.mounted) Navigator.pop(ctx);
                  _load();
                },
                child: const Text('Save Holiday'),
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
      appBar: AppBar(title: const Text('Academic Calendar & Holidays')),
      floatingActionButton: widget.readOnly
          ? null
          : FloatingActionButton.extended(
              onPressed: _addHoliday,
              icon: const Icon(Icons.event_busy_rounded),
              label: const Text('Add Holiday'),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              itemCount: _holidays.length,
              itemBuilder: (_, i) {
                final h = _holidays[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(Icons.event_rounded,
                        color: Color(0xFFD97706)),
                    title: Text(h.name,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        '${NepaliDateHelper.toBsShort(h.startDate)} BS (${h.startDate})'),
                    trailing: widget.readOnly
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.delete_outline_rounded,
                                size: 20),
                            onPressed: () async {
                              await widget.settings.api.deleteHoliday(h.id);
                              _load();
                            },
                          ),
                  ),
                );
              },
            ),
    );
  }
}

// 4. USER ACCESS MANAGER (Admin/Staff/Trainer/Student OTP Access)
class UsersAccessScreen extends StatefulWidget {
  final AppSettings settings;
  const UsersAccessScreen({super.key, required this.settings});

  @override
  State<UsersAccessScreen> createState() => _UsersAccessScreenState();
}

class _UsersAccessScreenState extends State<UsersAccessScreen> {
  bool _loading = true;
  List<UserAccountModel> _users = [];
  String _roleFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await widget.settings.api.fetchUsers();
    if (!mounted) return;
    setState(() {
      _users = list;
      _loading = false;
    });
  }

  Future<void> _openUserForm([UserAccountModel? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    String role = existing?.role ?? 'STAFF';
    String status = existing?.status ?? 'Active';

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
              Text(existing == null ? 'Add App User' : 'Edit User Access',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration:
                    const InputDecoration(labelText: '10-Digit Mobile (OTP) *'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: role,
                      decoration: const InputDecoration(labelText: 'Role'),
                      items: ['ADMIN', 'STAFF', 'TRAINER', 'STUDENT']
                          .map(
                              (r) => DropdownMenuItem(value: r, child: Text(r)))
                          .toList(),
                      onChanged: (v) => setSheet(() => role = v ?? 'STAFF'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: status,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: ['Active', 'Suspended', 'Inactive']
                          .map(
                              (s) => DropdownMenuItem(value: s, child: Text(s)))
                          .toList(),
                      onChanged: (v) => setSheet(() => status = v ?? 'Active'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  final phone = phoneCtrl.text.trim();
                  if (name.isEmpty || phone.isEmpty) return;
                  final now = DateTime.now().millisecondsSinceEpoch;
                  await widget.settings.api.upsertUser(UserAccountModel(
                    id: existing?.id ?? 'USR-$now',
                    username:
                        existing?.username ?? 'u_${phone.replaceAll(RegExp(r'[^0-9]'), '')}',
                    name: name,
                    phone: phone,
                    role: role,
                    status: status,
                  ));
                  if (ctx.mounted) Navigator.pop(ctx);
                  _load();
                },
                child: const Text('Save User Access'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _roleFilter == 'ALL'
        ? _users
        : _users.where((u) => u.role == _roleFilter).toList();

    return Scaffold(
      appBar: AppBar(title: Text('User Access (${filtered.length})')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openUserForm(),
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Add User'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              scrollDirection: Axis.horizontal,
              children: ['ALL', 'ADMIN', 'STAFF', 'TRAINER', 'STUDENT']
                  .map((r) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          selected: _roleFilter == r,
                          label: Text(r),
                          onSelected: (_) => setState(() => _roleFilter = r),
                        ),
                      ))
                  .toList(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final u = filtered[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(u.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${u.phone} • ${u.status}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Chip(
                                label: Text(u.role,
                                    style: const TextStyle(fontSize: 11)),
                                visualDensity: VisualDensity.compact,
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit_rounded, size: 20),
                                onPressed: () => _openUserForm(u),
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
    );
  }
}

// 5. AAKASH SMS BROADCAST HUB
class SmsBroadcastScreen extends StatefulWidget {
  final AppSettings settings;
  const SmsBroadcastScreen({super.key, required this.settings});

  @override
  State<SmsBroadcastScreen> createState() => _SmsBroadcastScreenState();
}

class _SmsBroadcastScreenState extends State<SmsBroadcastScreen> {
  final _toCtrl = TextEditingController();
  final _msgCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _toCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_toCtrl.text.trim().isEmpty || _msgCtrl.text.trim().isEmpty) return;
    setState(() => _sending = true);
    try {
      await LiveChatService.sendAakashSms(
        settings: widget.settings,
        to: _toCtrl.text.trim(),
        text: _msgCtrl.text.trim(),
      );
      _msgCtrl.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('SMS queued successfully via Aakash SMS!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('SMS error: $e')));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Aakash SMS Broadcast')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Send Direct or Bulk SMS',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 6),
                  Text(
                    'Enter one 10-digit number or comma-separated numbers (e.g. 98XXXXXXXX, 97XXXXXXXX).',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _toCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Recipient Mobile Number(s) *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _msgCtrl,
                    maxLines: 4,
                    decoration:
                        const InputDecoration(labelText: 'SMS Message *'),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send_rounded),
                    label: Text(_sending ? 'Sending...' : 'Send via Aakash SMS'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
