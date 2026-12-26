import 'dart:async';
import 'package:flutter/material.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../theme/erp_tokens.dart';
import '../utils/nepali_date_helper.dart';
import '../widgets/erp_entity_card.dart';

class AttendanceScreen extends StatefulWidget {
  final AppSettings settings;
  final String? filterTrainerId;

  const AttendanceScreen({
    super.key,
    required this.settings,
    this.filterTrainerId,
  });

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  bool _loading = true;
  bool _submittingAll = false;
  String? _error;
  List<TrainingGroupModel> _groups = [];
  List<CourseModel> _courses = [];
  List<StudentModel> _allStudents = [];
  String? _selectedGroupId;
  DateTime _selectedDate = DateTime.now();
  Map<String, AttendanceModel> _recordByStudentId = {};
  Map<String, BiometricLogModel> _bioByBioId = {};
  final Set<String> _savingIds = {};
  Timer? _bioPollTimer;

  bool _showSearch = false;
  String _searchQuery = '';
  String _statusFilter = 'ALL'; // ALL | present | late | absent
  String _lastMarkAllLabel = 'P';

  String get _isoDate => _selectedDate.toIso8601String().substring(0, 10);

  bool get _isToday {
    final now = DateTime.now();
    return now.year == _selectedDate.year &&
        now.month == _selectedDate.month &&
        now.day == _selectedDate.day;
  }

  @override
  void initState() {
    super.initState();
    _loadInitial();
    _bioPollTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _loadDayAttendance(silent: true),
    );
  }

  @override
  void dispose() {
    _bioPollTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await Future.wait([
        widget.settings.api.fetchGroups(),
        widget.settings.api.fetchStudents(),
        widget.settings.api.fetchCourses(),
      ]);
      if (!mounted) return;
      final allGroups = res[0] as List<TrainingGroupModel>;
      _groups = (widget.filterTrainerId != null &&
              widget.filterTrainerId!.isNotEmpty)
          ? allGroups
              .where((g) => g.trainerId == widget.filterTrainerId)
              .toList()
          : allGroups;
      _allStudents = res[1] as List<StudentModel>;
      _courses = res[2] as List<CourseModel>;
      _selectedGroupId ??= _groups.isNotEmpty ? _groups.first.id : null;
      await _loadDayAttendance();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  int? _parseMinutes(String hhmm) {
    final m = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(hhmm);
    if (m == null) return null;
    final h = int.tryParse(m.group(1)!) ?? 0;
    final min = int.tryParse(m.group(2)!) ?? 0;
    return h * 60 + min;
  }

  Future<void> _loadDayAttendance({bool silent = false}) async {
    if (_selectedGroupId == null) {
      if (!silent && mounted) setState(() => _loading = false);
      return;
    }
    if (!silent) setState(() => _loading = true);
    try {
      final res = await Future.wait([
        widget.settings.api.fetchAttendance(
          groupId: _selectedGroupId!,
          date: _isoDate,
        ),
        widget.settings.api.fetchBiometricLogsForDate(_isoDate),
      ]);
      final rows = res[0] as List<AttendanceModel>;
      final bioLogs = res[1] as List<BiometricLogModel>;

      final recMap = <String, AttendanceModel>{
        for (final r in rows) r.studentId: r,
      };
      final bioMap = <String, BiometricLogModel>{};
      for (final b in bioLogs) {
        final key = b.biometricId.trim();
        if (key.isNotEmpty && !bioMap.containsKey(key)) {
          bioMap[key] = b;
        }
      }

      // Auto-sync Biometric punches into attendances when student has no manual override yet
      final group = _groups.where((g) => g.id == _selectedGroupId).firstOrNull;
      final shiftStartMin = _parseMinutes(group?.startTime ?? '');
      final batchStudents =
          _allStudents.where((s) => s.groupId == _selectedGroupId).toList();

      for (final s in batchStudents) {
        final bioId = (s.biometricId ?? '').trim();
        if (bioId.isEmpty) continue;
        final punch = bioMap[bioId];
        if (punch == null) continue;
        if (recMap.containsKey(s.id)) continue;

        final punchMin = _parseMinutes(punch.time);
        final isLate = shiftStartMin != null &&
            punchMin != null &&
            punchMin > (shiftStartMin + 15);
        final status = isLate ? 'late' : 'present';
        final remark = isLate
            ? 'Biometric (Late ${punch.time})'
            : 'Biometric (On-time ${punch.time})';

        final autoAtt = AttendanceModel(
          id: 'ATT-${_selectedGroupId!}-${s.id}-$_isoDate',
          groupId: _selectedGroupId!,
          studentId: s.id,
          date: _isoDate,
          status: status,
          remarks: remark,
        );
        recMap[s.id] = autoAtt;
        unawaited(
            widget.settings.api.upsertAttendance(autoAtt).catchError((_) {}));
      }

      if (!mounted) return;
      setState(() {
        _recordByStudentId = recMap;
        _bioByBioId = bioMap;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _cycleStatus(StudentModel s) async {
    if (_selectedGroupId == null || _savingIds.contains(s.id)) return;
    final current = _recordByStudentId[s.id]?.status;
    // Cycle P -> L -> A -> P (matches Summary P / L / A order)
    final nextStatus = current == null
        ? 'present'
        : current == 'present'
            ? 'late'
            : current == 'late'
                ? 'absent'
                : 'present';
    final isTrainer = widget.settings.session?.isTrainer == true;
    final sourceRemark = isTrainer ? 'Trainer Manual' : 'Admin Manual';

    final att = AttendanceModel(
      id: 'ATT-${_selectedGroupId!}-${s.id}-$_isoDate',
      groupId: _selectedGroupId!,
      studentId: s.id,
      date: _isoDate,
      status: nextStatus,
      remarks: sourceRemark,
    );

    setState(() {
      _savingIds.add(s.id);
      _recordByStudentId[s.id] = att;
    });

    try {
      await widget.settings.api.upsertAttendance(att);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Sync failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _savingIds.remove(s.id));
    }
  }

  Future<void> _markAllBatch(String targetStatus) async {
    if (_selectedGroupId == null || _submittingAll) return;
    final batchStudents =
        _allStudents.where((s) => s.groupId == _selectedGroupId).toList();
    if (batchStudents.isEmpty) return;

    final isTrainer = widget.settings.session?.isTrainer == true;
    final sourceRemark = isTrainer ? 'Trainer Bulk' : 'Admin Bulk';
    final shortCode = targetStatus == 'present'
        ? 'P'
        : targetStatus == 'late'
            ? 'L'
            : 'A';

    final updated = Map<String, AttendanceModel>.from(_recordByStudentId);
    final toSave = <AttendanceModel>[];
    for (final s in batchStudents) {
      final att = AttendanceModel(
        id: 'ATT-${_selectedGroupId!}-${s.id}-$_isoDate',
        groupId: _selectedGroupId!,
        studentId: s.id,
        date: _isoDate,
        status: targetStatus,
        remarks: sourceRemark,
      );
      updated[s.id] = att;
      toSave.add(att);
    }

    setState(() {
      _lastMarkAllLabel = shortCode;
      _recordByStudentId = updated;
    });

    try {
      await Future.wait(
          toSave.map((att) => widget.settings.api.upsertAttendance(att)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Bulk mark error: $e')));
      }
    }
  }

  Future<void> _submitAllAttendance() async {
    if (_selectedGroupId == null || _submittingAll) return;
    final batchStudents =
        _allStudents.where((s) => s.groupId == _selectedGroupId).toList();
    if (batchStudents.isEmpty) return;

    setState(() => _submittingAll = true);
    final isTrainer = widget.settings.session?.isTrainer == true;
    final defaultRemark = isTrainer ? 'Trainer Manual' : 'Admin Manual';

    try {
      final updated = Map<String, AttendanceModel>.from(_recordByStudentId);
      final futures = <Future<void>>[];

      for (final s in batchStudents) {
        final existing = updated[s.id];
        final att = existing ??
            AttendanceModel(
              id: 'ATT-${_selectedGroupId!}-${s.id}-$_isoDate',
              groupId: _selectedGroupId!,
              studentId: s.id,
              date: _isoDate,
              status: 'present',
              remarks: defaultRemark,
            );
        updated[s.id] = att;
        futures.add(widget.settings.api.upsertAttendance(att));
      }

      await Future.wait(futures);
      if (!mounted) return;
      setState(() {
        _recordByStudentId = updated;
        _submittingAll = false;
      });

      final pCount = batchStudents
          .where((s) => updated[s.id]?.status == 'present')
          .length;
      final lCount =
          batchStudents.where((s) => updated[s.id]?.status == 'late').length;
      final aCount =
          batchStudents.where((s) => updated[s.id]?.status == 'absent').length;
      final bs = NepaliDateHelper.toBsShort(_isoDate);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF0D7A2B),
          content: Text(
            'Attendance submitted for $bs BS • P: $pCount, L: $lCount, A: $aCount',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submittingAll = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to submit attendance: $e')),
      );
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2023),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _loadDayAttendance();
    }
  }

  Future<void> _openBatchAndFilterSheet() async {
    final c = ErpColors.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Select Batch & Status Filter',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: c.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (_groups.isNotEmpty) ...[
                Text('TRAINING BATCH', style: ErpTypography.fieldLabel(c)),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _groups.length,
                    itemBuilder: (_, idx) {
                      final g = _groups[idx];
                      final crs = _courses
                          .where((x) => x.id == g.courseId)
                          .firstOrNull;
                      final selected = g.id == _selectedGroupId;
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          selected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          color: selected
                              ? const Color(0xFF0D7A2B)
                              : c.textMuted,
                        ),
                        title: Text(
                          '${g.groupCode}${crs != null ? ' • ${crs.title}' : ''}',
                          style: TextStyle(
                            fontWeight:
                                selected ? FontWeight.w900 : FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                            'Shift ${g.shift} • ${g.startTime} - ${g.endTime}'),
                        onTap: () {
                          Navigator.pop(ctx);
                          setState(() => _selectedGroupId = g.id);
                          _loadDayAttendance();
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Text('FILTER BY STATUS', style: ErpTypography.fieldLabel(c)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ('ALL', 'All Trainees'),
                  ('present', 'Present (P)'),
                  ('late', 'Late (L)'),
                  ('absent', 'Absent (A)'),
                ]
                    .map(
                      (pair) => ChoiceChip(
                        selected: _statusFilter == pair.$1,
                        label: Text(pair.$2),
                        onSelected: (_) {
                          setSheet(() {});
                          setState(() => _statusFilter = pair.$1);
                          Navigator.pop(ctx);
                        },
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final canPop = Navigator.of(context).canPop();
    final selectedGroup =
        _groups.where((g) => g.id == _selectedGroupId).firstOrNull;
    final selectedCourse = _courses
        .where((cr) => cr.id == selectedGroup?.courseId)
        .firstOrNull;

    final batchStudents = _selectedGroupId == null
        ? <StudentModel>[]
        : _allStudents.where((s) => s.groupId == _selectedGroupId).toList();

    final visibleStudents = batchStudents.where((s) {
      if (_statusFilter != 'ALL') {
        final st = _recordByStudentId[s.id]?.status;
        if (st != _statusFilter) return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        return s.name.toLowerCase().contains(q) ||
            s.tgid.toLowerCase().contains(q) ||
            s.phone.toLowerCase().contains(q) ||
            (s.biometricId ?? '').toLowerCase().contains(q);
      }
      return true;
    }).toList();

    // Scoped summary counts strictly for current batch
    int presentCount = 0;
    int lateCount = 0;
    int absentCount = 0;
    for (final s in batchStudents) {
      final st = _recordByStudentId[s.id]?.status;
      if (st == 'present') {
        presentCount++;
      } else if (st == 'late') {
        lateCount++;
      } else if (st == 'absent') {
        absentCount++;
      }
    }

    final batchSubtitle = selectedGroup != null
        ? '${selectedGroup.groupCode} • ${selectedCourse?.title ?? 'Shift ${selectedGroup.shift}'}'
        : 'Select Training Batch';
    final datePillText = _isToday
        ? 'Today, $_isoDate'
        : '${NepaliDateHelper.toBsShort(_isoDate)} BS ($_isoDate)';

    return Scaffold(
      backgroundColor: c.isDark
          ? Theme.of(context).scaffoldBackgroundColor
          : const Color(0xFFF3F6FB),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. EXECUTIVE NAVY HEADER WITH GOLDEN WAVE ACCENT (Exact Reference Match)
          _NavyWaveHeader(
            canPop: canPop,
            subtitle: batchSubtitle,
            showSearch: _showSearch,
            hasActiveFilter: _statusFilter != 'ALL',
            onBack: () => Navigator.maybePop(context),
            onTapBatchTitle: _groups.length > 1 ? _openBatchAndFilterSheet : null,
            onToggleSearch: () => setState(() {
              _showSearch = !_showSearch;
              if (!_showSearch) _searchQuery = '';
            }),
            onOpenFilter: _openBatchAndFilterSheet,
          ),

          // Collapsible Search Input when magnifying glass is tapped
          if (_showSearch)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
              child: TextField(
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Search trainee name, ID, phone, #machine...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () => setState(() => _searchQuery = ''),
                        )
                      : null,
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              ),
            ),

          // 2. TOP PILL CONTROLS BAR: `[📅 Today, YYYY-MM-DD ▾]` & `[👥 Mark All: P ▾]`
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Row(
              children: [
                // Date Selector Pill
                Expanded(
                  child: InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: c.cardBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: c.borderStrong),
                        boxShadow: c.isDark
                            ? null
                            : const [
                                BoxShadow(
                                  color: Color(0x100F172A),
                                  blurRadius: 10,
                                  offset: Offset(0, 3),
                                ),
                              ],
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 17,
                            color: c.isDark
                                ? const Color(0xFF93C5FD)
                                : const Color(0xFF0F2E5A),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              datePillText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.2,
                                fontWeight: FontWeight.w800,
                                color: c.textPrimary,
                                fontFeatures: ErpTypography.tabular,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_drop_down_rounded,
                            size: 22,
                            color: c.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Mark All: P / L / A Outlined Green Pill Dropdown
                PopupMenuButton<String>(
                  tooltip: 'Bulk Mark All Trainees',
                  onSelected: _markAllBatch,
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'present',
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_rounded,
                              color: Color(0xFF0D7A2B), size: 18),
                          SizedBox(width: 8),
                          Text('Mark All: Present (P)',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'late',
                      child: Row(
                        children: [
                          Icon(Icons.schedule_rounded,
                              color: Color(0xFFD97706), size: 18),
                          SizedBox(width: 8),
                          Text('Mark All: Late (L)',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'absent',
                      child: Row(
                        children: [
                          Icon(Icons.cancel_rounded,
                              color: Color(0xFFDC2626), size: 18),
                          SizedBox(width: 8),
                          Text('Mark All: Absent (A)',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: c.isDark
                          ? const Color(0x2610B981)
                          : const Color(0xFFF2FBF5),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: const Color(0xFF15803D),
                        width: 1.4,
                      ),
                      boxShadow: c.isDark
                          ? null
                          : const [
                              BoxShadow(
                                color: Color(0x0F15803D),
                                blurRadius: 8,
                                offset: Offset(0, 3),
                              ),
                            ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.groups_rounded,
                          size: 19,
                          color: c.isDark
                              ? const Color(0xFF6EE7B7)
                              : const Color(0xFF0D7A2B),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'Mark All: $_lastMarkAllLabel',
                          style: TextStyle(
                            fontSize: 13.2,
                            fontWeight: FontWeight.w900,
                            color: c.isDark
                                ? const Color(0xFF6EE7B7)
                                : const Color(0xFF0D5C20),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.arrow_drop_down_rounded,
                          size: 21,
                          color: c.isDark
                              ? const Color(0xFF6EE7B7)
                              : const Color(0xFF0D5C20),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 3. ROUNDED TRAINEE ATTENDANCE CARDS LIST
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? ErpEmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Could Not Load Attendance',
                        subtitle: _error!,
                        actionLabel: 'Retry',
                        onAction: _loadInitial,
                      )
                    : visibleStudents.isEmpty
                        ? ErpEmptyState(
                            icon: Icons.groups_outlined,
                            title: (_searchQuery.isNotEmpty ||
                                    _statusFilter != 'ALL')
                                ? 'No Trainees Match Filter'
                                : 'No Trainees in This Batch',
                            subtitle: (_searchQuery.isNotEmpty ||
                                    _statusFilter != 'ALL')
                                ? 'Reset your search or status filter to view all trainees.'
                                : 'Tap the top-right filter icon to switch to another training batch.',
                            actionLabel: (_searchQuery.isNotEmpty ||
                                    _statusFilter != 'ALL')
                                ? 'Reset Filter'
                                : (_groups.length > 1 ? 'Switch Batch' : null),
                            onAction: (_searchQuery.isNotEmpty ||
                                    _statusFilter != 'ALL')
                                ? () => setState(() {
                                      _searchQuery = '';
                                      _statusFilter = 'ALL';
                                    })
                                : (_groups.length > 1
                                    ? _openBatchAndFilterSheet
                                    : null),
                          )
                        : RefreshIndicator(
                            onRefresh: () => _loadDayAttendance(),
                            child: ListView.builder(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 2, 16, 12),
                              itemCount: visibleStudents.length,
                              itemBuilder: (_, i) {
                                final s = visibleStudents[i];
                                final serial = batchStudents.indexOf(s) + 1;
                                final rec = _recordByStudentId[s.id];
                                final status = rec?.status;
                                final remarks = rec?.remarks ?? '';
                                final isBio = remarks
                                        .toLowerCase()
                                        .contains('biometric') ||
                                    (s.biometricId != null &&
                                        _bioByBioId.containsKey(
                                            s.biometricId!.trim()) &&
                                        !remarks
                                            .toLowerCase()
                                            .contains('manual'));

                                return _TraineeAttendanceCard(
                                  serialNo: serial > 0 ? serial : (i + 1),
                                  student: s,
                                  status: status,
                                  isBiometricSynced: isBio,
                                  isSaving: _savingIds.contains(s.id),
                                  colors: c,
                                  onTap: () => _cycleStatus(s),
                                );
                              },
                            ),
                          ),
          ),

          // 4. BOTTOM SUMMARY NAVY PILL BAR + GREEN SUBMIT ATTENDANCE PILL
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Dark-Navy Summary Container (`Summary  |  [P: 4] [L: 0] [A: 0]`)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A254B),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: c.isDark
                          ? null
                          : const [
                              BoxShadow(
                                color: Color(0x280A254B),
                                blurRadius: 14,
                                offset: Offset(0, 5),
                              ),
                            ],
                    ),
                    child: Row(
                      children: [
                        const Text(
                          'Summary',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Container(
                          width: 1.5,
                          height: 24,
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _SummaryCountPill(
                                label: 'P: $presentCount',
                                bg: const Color(0xFFC6F6D5),
                                fg: const Color(0xFF065F46),
                              ),
                              const SizedBox(width: 8),
                              _SummaryCountPill(
                                label: 'L: $lateCount',
                                bg: const Color(0xFFFDE047),
                                fg: const Color(0xFF422006),
                              ),
                              const SizedBox(width: 8),
                              _SummaryCountPill(
                                label: 'A: $absentCount',
                                bg: const Color(0xFFFECDD3),
                                fg: const Color(0xFF9F1239),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 11),

                  // Centered Pill `Submit Attendance` Button
                  Center(
                    child: SizedBox(
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed:
                            (batchStudents.isEmpty || _submittingAll)
                                ? null
                                : _submitAllAttendance,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0D7A2B),
                          foregroundColor: Colors.white,
                          elevation: 3,
                          shadowColor: const Color(0x550D7A2B),
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        icon: _submittingAll
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_circle_outline_rounded,
                                size: 21),
                        label: Text(
                          _submittingAll
                              ? 'Submitting...'
                              : 'Submit Attendance',
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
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

/// Custom Executive Navy Header with Golden-Yellow Bottom-Right Wave Accent
class _NavyWaveHeader extends StatelessWidget {
  final bool canPop;
  final String subtitle;
  final bool showSearch;
  final bool hasActiveFilter;
  final VoidCallback onBack;
  final VoidCallback? onTapBatchTitle;
  final VoidCallback onToggleSearch;
  final VoidCallback onOpenFilter;

  const _NavyWaveHeader({
    required this.canPop,
    required this.subtitle,
    required this.showSearch,
    required this.hasActiveFilter,
    required this.onBack,
    required this.onTapBatchTitle,
    required this.onToggleSearch,
    required this.onOpenFilter,
  });

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    return Stack(
      children: [
        Container(
          padding: EdgeInsets.fromLTRB(
            canPop ? 8 : 16,
            topPad + 10,
            14,
            16,
          ),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF081F44), Color(0xFF0E326B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Row(
            children: [
              if (canPop)
                IconButton(
                  tooltip: 'Back',
                  icon: const Icon(Icons.arrow_back_rounded,
                      color: Colors.white, size: 24),
                  onPressed: onBack,
                ),
              const Icon(Icons.groups_rounded, color: Colors.white, size: 28),
              const SizedBox(width: 11),
              Expanded(
                child: InkWell(
                  onTap: onTapBatchTitle,
                  borderRadius: BorderRadius.circular(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Batch Attendance',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFDCE7F9),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (onTapBatchTitle != null)
                            const Icon(Icons.arrow_drop_down_rounded,
                                color: Color(0xFFFACC15), size: 18),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _HeaderCircleAction(
                tooltip: 'Search Trainee',
                icon: showSearch ? Icons.close_rounded : Icons.search_rounded,
                active: showSearch,
                onTap: onToggleSearch,
              ),
              const SizedBox(width: 8),
              _HeaderCircleAction(
                tooltip: 'Switch Batch / Filter',
                icon: Icons.filter_alt_outlined,
                active: hasActiveFilter,
                onTap: onOpenFilter,
              ),
            ],
          ),
        ),

        // Golden-Yellow Wave Ribbon on Bottom-Right Edge
        Positioned(
          right: 0,
          bottom: 0,
          width: 175,
          height: 11,
          child: IgnorePointer(
            child: CustomPaint(painter: _GoldWavePainter()),
          ),
        ),
      ],
    );
  }
}

class _HeaderCircleAction extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _HeaderCircleAction({
    required this.tooltip,
    required this.icon,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active
                ? const Color(0xFFFACC15).withValues(alpha: 0.22)
                : Colors.white.withValues(alpha: 0.08),
            border: Border.all(
              color: active
                  ? const Color(0xFFFACC15)
                  : Colors.white.withValues(alpha: 0.30),
              width: 1.3,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 20,
            color: active ? const Color(0xFFFACC15) : Colors.white,
          ),
        ),
      ),
    );
  }
}

class _GoldWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFF5B800)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(0, size.height)
      ..quadraticBezierTo(
          size.width * 0.35, 0, size.width * 0.72, size.height * 0.45)
      ..quadraticBezierTo(
          size.width * 0.88, size.height * 0.68, size.width, 0)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Individual Rounded Trainee Attendance Row Card (Exact Reference Match)
class _TraineeAttendanceCard extends StatelessWidget {
  final int serialNo;
  final StudentModel student;
  final String? status;
  final bool isBiometricSynced;
  final bool isSaving;
  final ErpColors colors;
  final VoidCallback onTap;

  const _TraineeAttendanceCard({
    required this.serialNo,
    required this.student,
    required this.status,
    required this.isBiometricSynced,
    required this.isSaving,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final circleColor = status == 'present'
        ? const Color(0xFF0D7A2B)
        : status == 'late'
            ? const Color(0xFFD97706)
            : status == 'absent'
                ? const Color(0xFFDC2626)
                : const Color(0xFF94A3B8);
    final letter = status == 'present'
        ? 'P'
        : status == 'late'
            ? 'L'
            : status == 'absent'
                ? 'A'
                : '—';

    final bioId = (student.biometricId ?? '').trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      decoration: BoxDecoration(
        color: colors.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.isDark
              ? colors.borderSubtle
              : const Color(0xFFDCE5F2),
          width: 1.1,
        ),
        boxShadow: colors.isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x0E0F2E5A),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            child: Row(
              children: [
                // 1. S.N. Soft Rounded Number Box
                Container(
                  width: 31,
                  height: 31,
                  decoration: BoxDecoration(
                    color: colors.isDark
                        ? colors.codeBg
                        : const Color(0xFFE8EEF8),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$serialNo',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: colors.isDark
                          ? colors.textPrimary
                          : const Color(0xFF0F2E5A),
                      fontFeatures: ErpTypography.tabular,
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // 2. Royal-Blue Solid Circular Avatar
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: Color(0xFF0B4BB3),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    student.name.trim().isNotEmpty
                        ? student.name.trim()[0].toUpperCase()
                        : 'S',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // 3. Name + TGID • Phone + Biometric ID Pill
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: colors.isDark
                              ? colors.textPrimary
                              : const Color(0xFF0B2246),
                          height: 1.22,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${student.tgid} • ${student.phone}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.6,
                          fontWeight: FontWeight.w600,
                          color: colors.textSecondary,
                          fontFeatures: ErpTypography.tabular,
                        ),
                      ),
                      if (bioId.isNotEmpty || isBiometricSynced) ...[
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: colors.isDark
                                ? const Color(0x293B82F6)
                                : const Color(0xFFE6EEFC),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.fingerprint_rounded,
                                size: 13.5,
                                color: colors.isDark
                                    ? const Color(0xFF93C5FD)
                                    : const Color(0xFF0B4BB3),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                bioId.isNotEmpty
                                    ? 'ID: #$bioId${isBiometricSynced ? ' ✓' : ''}'
                                    : 'Biometric Sync ✓',
                                style: TextStyle(
                                  fontSize: 11.2,
                                  fontWeight: FontWeight.w800,
                                  color: colors.isDark
                                      ? const Color(0xFF93C5FD)
                                      : const Color(0xFF0B254B),
                                  fontFeatures: ErpTypography.tabular,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // 4. Vertical Divider Line
                Container(
                  width: 1,
                  height: 48,
                  margin: const EdgeInsets.symmetric(horizontal: 13),
                  color: colors.borderStrong,
                ),

                // 5. Large Circular P / L / A Status Button
                Semantics(
                  button: true,
                  label:
                      'Attendance status for ${student.name}: $letter. Tap to cycle.',
                  child: isSaving
                      ? const SizedBox(
                          width: 52,
                          height: 52,
                          child: Center(
                            child: CircularProgressIndicator(strokeWidth: 2.4),
                          ),
                        )
                      : Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: circleColor,
                            shape: BoxShape.circle,
                            boxShadow: colors.isDark
                                ? null
                                : [
                                    BoxShadow(
                                      color:
                                          circleColor.withValues(alpha: 0.30),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            letter,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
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

class _SummaryCountPill extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;

  const _SummaryCountPill({
    required this.label,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w900,
            color: fg,
            fontFeatures: ErpTypography.tabular,
          ),
        ),
      ),
    );
  }
}
