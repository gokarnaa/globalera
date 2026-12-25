import 'dart:async';
import 'package:flutter/material.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../utils/nepali_date_helper.dart';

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
  String? _error;
  List<TrainingGroupModel> _groups = [];
  List<StudentModel> _allStudents = [];
  String? _selectedGroupId;
  DateTime _selectedDate = DateTime.now();
  Map<String, AttendanceModel> _recordByStudentId = {};
  Map<String, BiometricLogModel> _bioByBioId = {};
  final Set<String> _savingIds = {};
  Timer? _bioPollTimer;

  String get _isoDate => _selectedDate.toIso8601String().substring(0, 10);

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
          bioMap[key] = b; // keep earliest punch of day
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
        if (recMap.containsKey(s.id)) continue; // keep existing manual/saved status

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
        // Persist automatically in background
        unawaited(widget.settings.api.upsertAttendance(autoAtt).catchError((_) {}));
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
    // Cycle: null/absent -> present -> absent -> late -> present
    final nextStatus = current == null
        ? 'present'
        : current == 'present'
            ? 'absent'
            : current == 'absent'
                ? 'late'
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

  @override
  Widget build(BuildContext context) {
    final batchStudents = _selectedGroupId == null
        ? <StudentModel>[]
        : _allStudents.where((s) => s.groupId == _selectedGroupId).toList();
    final presentCount = _recordByStudentId.values
        .where((r) => r.status == 'present')
        .length;
    final lateCount =
        _recordByStudentId.values.where((r) => r.status == 'late').length;
    final absentCount =
        _recordByStudentId.values.where((r) => r.status == 'absent').length;

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Daily Attendance',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            Text('Biometric Auto-Sync • Tap P → A → L',
                style: TextStyle(fontSize: 11)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Pick Date',
            icon: const Icon(Icons.calendar_month_rounded),
            onPressed: _pickDate,
          ),
          IconButton(
            tooltip: 'Sync Biometric & Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _loadDayAttendance(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            child: Column(
              children: [
                if (_groups.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: _selectedGroupId,
                    decoration: const InputDecoration(
                        labelText: 'Select Training Batch'),
                    items: _groups
                        .map((g) => DropdownMenuItem(
                              value: g.id,
                              child: Text('${g.groupCode} (Shift ${g.shift})'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      setState(() => _selectedGroupId = v);
                      _loadDayAttendance();
                    },
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.event_rounded, size: 17),
                        label: Text(
                          NepaliDateHelper.formatDualDate(_selectedDate),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Chip(
                      label: Text('P:$presentCount  A:$absentCount  L:$lateCount',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 11.5)),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Executive Navy Table Header (matching globalera.com.np)
          Container(
            color: const Color(0xFF0F2E5A),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: const Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Text('S.N.',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 11)),
                ),
                Expanded(
                  child: Text('TRAINEE NAME',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 11)),
                ),
                Text('STATUS (CYCLE P → A → L)',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 10.5)),
              ],
            ),
          ),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : batchStudents.isEmpty
                        ? const Center(
                            child: Text('No trainees assigned to this batch.'))
                        : RefreshIndicator(
                            onRefresh: () => _loadDayAttendance(),
                            child: ListView.separated(
                              itemCount: batchStudents.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (_, i) {
                                final s = batchStudents[i];
                                final rec = _recordByStudentId[s.id];
                                final status = rec?.status;
                                final remarks = rec?.remarks ?? '';
                                final isBio =
                                    remarks.toLowerCase().contains('biometric') ||
                                        (s.biometricId != null &&
                                            _bioByBioId.containsKey(
                                                s.biometricId!.trim()) &&
                                            !remarks
                                                .toLowerCase()
                                                .contains('manual'));

                                final circleColor = status == 'present'
                                    ? const Color(0xFF15803D)
                                    : status == 'absent'
                                        ? const Color(0xFFDC2626)
                                        : status == 'late'
                                            ? const Color(0xFFD97706)
                                            : const Color(0xFF94A3B8);
                                final letter = status == 'present'
                                    ? 'P'
                                    : status == 'absent'
                                        ? 'A'
                                        : status == 'late'
                                            ? 'L'
                                            : '—';
                                final statusLabel = status == 'present'
                                    ? 'Present'
                                    : status == 'absent'
                                        ? 'Absent'
                                        : status == 'late'
                                            ? 'Late'
                                            : 'Not Marked';
                                final sourceLabel = remarks.isNotEmpty
                                    ? remarks
                                    : isBio
                                        ? 'Biometric (On-time)'
                                        : 'Tap to mark';

                                return InkWell(
                                  onTap: () => _cycleStatus(s),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                                    child: Row(
                                      children: [
                                        SizedBox(
                                          width: 24,
                                          child: Text('${i + 1}',
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF64748B))),
                                        ),
                                        CircleAvatar(
                                          radius: 19,
                                          backgroundColor:
                                              const Color(0xFF1D4ED8),
                                          child: Text(
                                            s.name.isNotEmpty
                                                ? s.name[0].toUpperCase()
                                                : 'S',
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(s.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      fontSize: 14)),
                                              const SizedBox(height: 2),
                                              Text('${s.tgid} • ${s.phone}',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      fontSize: 11.5,
                                                      color:
                                                          Color(0xFF64748B))),
                                              if (s.biometricId != null &&
                                                  s.biometricId!.isNotEmpty)
                                                Container(
                                                  margin: const EdgeInsets.only(
                                                      top: 3),
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 6,
                                                      vertical: 1.5),
                                                  decoration: BoxDecoration(
                                                    color: const Color(
                                                        0xFFEFF6FF),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      const Icon(
                                                          Icons
                                                              .fingerprint_rounded,
                                                          size: 11,
                                                          color: Color(
                                                              0xFF1E3A8A)),
                                                      const SizedBox(width: 3),
                                                      Text(
                                                        'Machine ID: #${s.biometricId}',
                                                        style: const TextStyle(
                                                          fontSize: 10,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color:
                                                              Color(0xFF1E3A8A),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),

                                        // Big Circle P / A / L Tap-to-Cycle Button
                                        _savingIds.contains(s.id)
                                            ? const SizedBox(
                                                width: 42,
                                                height: 42,
                                                child: Center(
                                                  child:
                                                      CircularProgressIndicator(
                                                          strokeWidth: 2),
                                                ),
                                              )
                                            : Container(
                                                width: 42,
                                                height: 42,
                                                decoration: BoxDecoration(
                                                  color: circleColor,
                                                  shape: BoxShape.circle,
                                                ),
                                                alignment: Alignment.center,
                                                child: Text(
                                                  letter,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 16,
                                                  ),
                                                ),
                                              ),
                                        const SizedBox(width: 8),

                                        // Status + Biometric/Manual Source Pills
                                        SizedBox(
                                          width: 102,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: circleColor.withValues(
                                                      alpha: 0.14),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  statusLabel,
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: circleColor,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 5,
                                                        vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: isBio
                                                      ? const Color(0xFFDCFCE7)
                                                      : const Color(0xFFEFF6FF),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  sourceLabel,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: isBio
                                                        ? const Color(
                                                            0xFF15803D)
                                                        : const Color(
                                                            0xFF1D4ED8),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              const Text(
                                                'Tap to cycle',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                    fontSize: 9,
                                                    color: Color(0xFF94A3B8)),
                                              ),
                                            ],
                                          ),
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
