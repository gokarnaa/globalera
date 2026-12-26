import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../services/live_chat_service.dart';
import '../theme/erp_tokens.dart';
import '../utils/nepali_date_helper.dart';
import '../widgets/erp_detail_sheet.dart';
import '../widgets/erp_entity_card.dart';

// 1. EXPENSES & FINANCE SUMMARY (2-Tier Card + Full 360° Sheet + Confirmed Delete)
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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Record Operating Expense',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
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
                  decoration:
                      const InputDecoration(labelText: 'Amount (NPR) *'),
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
                  decoration:
                      const InputDecoration(labelText: 'Payment Method'),
                  items: ['Cash', 'Bank Transfer', 'eSewa / Fonepay', 'Cheque']
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) => setSheet(() => method = v ?? 'Cash'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final amt =
                              double.tryParse(amountCtrl.text.trim()) ?? 0;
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
      ),
    );
  }

  Future<void> _deleteExpense(ExpenseModel e) async {
    final ok = await ErpConfirmDialog.confirmDelete(
      context,
      title: 'Delete Expense?',
      itemName: '${e.category} (NPR ${e.amount.toStringAsFixed(0)})',
    );
    if (!ok) return;
    await widget.settings.api.deleteExpense(e.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final nf = NumberFormat('#,##0');
    final income = _payments.fold<double>(0, (s, p) => s + p.netAmount);
    final expense = _expenses.fold<double>(0, (s, e) => s + e.amount);
    final net = income - expense;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expenses & Finance'),
        actions: [
          IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addExpense,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Expense'),
      ),
      body: Column(
        children: [
          ErpKpiStrip(
            items: [
              ErpKpiItem(
                label: 'Income',
                value: 'NPR ${nf.format(income)}',
                icon: Icons.south_west_rounded,
                tone: ErpTone.success,
              ),
              ErpKpiItem(
                label: 'Expense',
                value: 'NPR ${nf.format(expense)}',
                icon: Icons.north_east_rounded,
                tone: ErpTone.danger,
              ),
              ErpKpiItem(
                label: 'Net',
                value: 'NPR ${nf.format(net)}',
                icon: Icons.account_balance_wallet_rounded,
                tone: net >= 0 ? ErpTone.brand : ErpTone.warning,
              ),
            ],
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: _expenses.isEmpty
                        ? ErpEmptyState(
                            icon: Icons.account_balance_wallet_outlined,
                            title: 'No Operating Expenses Recorded',
                            subtitle:
                                'Log lab consumables, rent, marketing, and utility payments.',
                            actionLabel: 'Record Expense',
                            onAction: _addExpense,
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
                            itemCount: _expenses.length,
                            itemBuilder: (_, i) {
                              final e = _expenses[i];
                              final bs =
                                  NepaliDateHelper.toBsShort(e.expenseDate);
                              return ErpEntityCard(
                                title: e.category,
                                subtitle: e.paidTo,
                                statusLabel: 'NPR ${nf.format(e.amount)}',
                                tone: ErpTone.danger,
                                avatarIcon: Icons.receipt_rounded,
                                onTap: () => showErpDetailSheet(
                                  context,
                                  title: e.category,
                                  code: e.id,
                                  subtitle: e.paidTo,
                                  statusLabel: 'NPR ${nf.format(e.amount)}',
                                  tone: ErpTone.danger,
                                  avatarIcon: Icons.receipt_rounded,
                                  fields: [
                                    ErpCardField(
                                      label: 'Paid To',
                                      value: e.paidTo ?? 'Vendor',
                                      icon: Icons.storefront_outlined,
                                    ),
                                    ErpCardField(
                                      label: 'Payment Mode',
                                      value: e.paymentMethod,
                                      icon: Icons.payments_outlined,
                                    ),
                                    ErpCardField(
                                      label: 'Date',
                                      value: '$bs BS (${e.expenseDate})',
                                      icon: Icons.event_outlined,
                                      fullWidth: true,
                                    ),
                                  ],
                                  sections: [
                                    if (e.description != null &&
                                        e.description!.trim().isNotEmpty)
                                      ErpDetailSection(
                                        title: 'Expense Description',
                                        content: e.description!,
                                      ),
                                  ],
                                  onDelete: () => _deleteExpense(e),
                                ),
                                fields: [
                                  ErpCardField(
                                    label: 'Method',
                                    value: e.paymentMethod,
                                    icon: Icons.payments_outlined,
                                  ),
                                  ErpCardField(
                                    label: 'Date',
                                    value: '$bs BS',
                                    icon: Icons.event_outlined,
                                  ),
                                ],
                                previewText: e.description,
                                actions: [
                                  ErpCardAction(
                                    label: 'Delete Expense',
                                    icon: Icons.delete_outline_rounded,
                                    tone: ErpTone.danger,
                                    onTap: () => _deleteExpense(e),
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

// 2. NOTICE BOARD (2-Tier Card + Full Announcement Sheet)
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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Publish Notice',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Notice Title *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: contentCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Details *'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: target,
                  decoration:
                      const InputDecoration(labelText: 'Target Audience'),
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
      ),
    );
  }

  Future<void> _deleteNotice(NoticeModel n) async {
    final ok = await ErpConfirmDialog.confirmDelete(
      context,
      title: 'Delete Notice?',
      itemName: n.title,
    );
    if (!ok) return;
    await widget.settings.api.deleteNotice(n.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Notice Board (${_notices.length})'),
        actions: [
          IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load),
        ],
      ),
      floatingActionButton: widget.readOnly
          ? null
          : FloatingActionButton.extended(
              onPressed: _addNotice,
              icon: const Icon(Icons.campaign_rounded),
              label: const Text('Post Notice'),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _notices.isEmpty
              ? ErpEmptyState(
                  icon: Icons.campaign_outlined,
                  title: 'No Official Notices Published',
                  subtitle:
                      'Announcements for Students, Trainers, and Staff appear here.',
                  actionLabel: widget.readOnly ? null : 'Publish Notice',
                  onAction: widget.readOnly ? null : _addNotice,
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                  itemCount: _notices.length,
                  itemBuilder: (_, i) {
                    final n = _notices[i];
                    final bs = NepaliDateHelper.toBsShort(n.publishDate);
                    return ErpEntityCard(
                      title: n.title,
                      code: 'TO: ${n.targetRole}',
                      subtitle: '$bs BS',
                      statusLabel: n.isUrgent ? 'Urgent' : 'Official',
                      tone: n.isUrgent ? ErpTone.danger : ErpTone.warning,
                      avatarIcon: Icons.campaign_rounded,
                      onTap: () => showErpDetailSheet(
                        context,
                        title: n.title,
                        code: 'TO: ${n.targetRole}',
                        subtitle: 'Published $bs BS (${n.publishDate})',
                        statusLabel: n.isUrgent ? 'Urgent' : 'Notice',
                        tone: n.isUrgent ? ErpTone.danger : ErpTone.warning,
                        avatarIcon: Icons.campaign_rounded,
                        sections: [
                          ErpDetailSection(
                            title: 'Official Announcement Details',
                            content: n.content,
                            icon: Icons.article_outlined,
                            tone: n.isUrgent ? ErpTone.danger : ErpTone.brand,
                          ),
                        ],
                        onDelete:
                            widget.readOnly ? null : () => _deleteNotice(n),
                      ),
                      previewText: n.content,
                      actions: widget.readOnly
                          ? const []
                          : [
                              ErpCardAction(
                                label: 'Delete Notice',
                                icon: Icons.delete_outline_rounded,
                                tone: ErpTone.danger,
                                onTap: () => _deleteNotice(n),
                              ),
                            ],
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
                decoration: const InputDecoration(
                    labelText: 'Holiday / Festival Name *'),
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

  Future<void> _deleteHoliday(HolidayModel h) async {
    final ok = await ErpConfirmDialog.confirmDelete(
      context,
      title: 'Delete Holiday?',
      itemName: h.name,
    );
    if (!ok) return;
    await widget.settings.api.deleteHoliday(h.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Academic Holidays (${_holidays.length})'),
        actions: [
          IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load),
        ],
      ),
      floatingActionButton: widget.readOnly
          ? null
          : FloatingActionButton.extended(
              onPressed: _addHoliday,
              icon: const Icon(Icons.event_busy_rounded),
              label: const Text('Add Holiday'),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _holidays.isEmpty
              ? ErpEmptyState(
                  icon: Icons.event_available_outlined,
                  title: 'No Holidays Scheduled',
                  subtitle:
                      'Dual Bikram Sambat (BS) and AD institute holidays appear here.',
                  actionLabel: widget.readOnly ? null : 'Add Holiday',
                  onAction: widget.readOnly ? null : _addHoliday,
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                  itemCount: _holidays.length,
                  itemBuilder: (_, i) {
                    final h = _holidays[i];
                    final bs = NepaliDateHelper.toBsShort(h.startDate);
                    return ErpEntityCard(
                      title: h.name,
                      subtitle: h.type,
                      statusLabel: '$bs BS',
                      tone: ErpTone.warning,
                      avatarIcon: Icons.event_rounded,
                      fields: [
                        ErpCardField(
                          label: 'Nepali Date (BS)',
                          value: '$bs BS',
                          icon: Icons.calendar_today_rounded,
                        ),
                        ErpCardField(
                          label: 'English Date (AD)',
                          value: h.startDate,
                          icon: Icons.event_outlined,
                        ),
                      ],
                      previewText: h.description,
                      actions: widget.readOnly
                          ? const []
                          : [
                              ErpCardAction(
                                label: 'Delete Holiday',
                                icon: Icons.delete_outline_rounded,
                                tone: ErpTone.danger,
                                onTap: () => _deleteHoliday(h),
                              ),
                            ],
                    );
                  },
                ),
    );
  }
}

// 4. USER ACCESS MANAGER (Admin/Staff/Trainer/Student OTP & PIN Access)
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
          child: SingleChildScrollView(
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
                  decoration: const InputDecoration(
                      labelText: '10-Digit Mobile (OTP/PIN) *'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: role,
                        decoration: const InputDecoration(labelText: 'Role'),
                        items: ['ADMIN', 'STAFF', 'TRAINER', 'STUDENT']
                            .map((r) =>
                                DropdownMenuItem(value: r, child: Text(r)))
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
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) =>
                            setSheet(() => status = v ?? 'Active'),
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
                      username: existing?.username ??
                          'u_${phone.replaceAll(RegExp(r'[^0-9]'), '')}',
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
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 92),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final u = filtered[i];
                      return ErpEntityCard(
                        title: u.name,
                        code: u.role,
                        subtitle: u.username,
                        statusLabel: u.status,
                        fields: [
                          ErpCardField(
                            label: 'Login Phone',
                            value: u.phone,
                            icon: Icons.phone_android_rounded,
                          ),
                          ErpCardField(
                            label: 'Portal Role',
                            value: u.role,
                            icon: Icons.admin_panel_settings_outlined,
                          ),
                        ],
                        actions: [
                          ErpCardAction(
                            label: 'Call User',
                            icon: Icons.call_rounded,
                            tone: ErpTone.success,
                            onTap: () => QuickActions.call(u.phone),
                          ),
                          ErpCardAction(
                            label: 'Edit User',
                            icon: Icons.edit_outlined,
                            tone: ErpTone.info,
                            onTap: () => _openUserForm(u),
                          ),
                        ],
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
          const SnackBar(
              content: Text('SMS queued successfully via Aakash SMS!')),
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
          ErpEntityCard(
            title: 'Aakash SMS Nepal Gateway',
            code: 'LIVE GATEWAY',
            statusLabel: 'Connected',
            tone: ErpTone.success,
            avatarIcon: Icons.sms_rounded,
            fields: const [
              ErpCardField(
                label: 'Domain Route',
                value: 'globalera.com.np/api/aakash-sms',
                icon: Icons.cloud_done_outlined,
                fullWidth: true,
              ),
            ],
          ),
          TextField(
            controller: _toCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Recipient Mobile(s) — comma separated',
              hintText: '98XXXXXXXX, 97XXXXXXXX',
              prefixIcon: Icon(Icons.phone_android_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _msgCtrl,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'SMS Message Text',
              hintText: 'Type official notice or fee/class reminder...',
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _sending ? null : _send,
            icon: const Icon(Icons.send_rounded),
            label: Text(_sending ? 'Sending...' : 'Send Aakash SMS'),
          ),
        ],
      ),
    );
  }
}
