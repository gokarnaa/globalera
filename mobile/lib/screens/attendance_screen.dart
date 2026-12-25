import 'package:flutter/material.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../utils/nepali_date_helper.dart';

class AttendanceScreen extends StatefulWidget {
  final AppSettings settings;
  const AttendanceScreen({super.key, required this.settings});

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
  Map<String, String> _statusByStudentId = {};
  final Set<String> _savingIds = {};

  String get _isoDate => _selectedDate.toIso8601String().substring(0, 10);

  @override
  void initState() {
    super.initState();
    _loadInitial();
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
      _groups = res[0] as List<TrainingGroupModel>;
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

  Future<void> _loadDayAttendance() async {
    if (_selectedGroupId == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final rows = await widget.settings.api.fetchAttendance(
        groupId: _selectedGroupId!,
        date: _isoDate,
      );
      if (!mounted) return;
      setState(() {
        _statusByStudentId = {for (final r in rows) r.studentId: r.status};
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

  Future<void> _mark(StudentModel s, String status) async {
    if (_selectedGroupId == null) return;
    setState(() {
      _savingIds.add(s.id);
      _statusByStudentId[s.id] = status;
    });
    try {
      final att = AttendanceModel(
        id: 'ATT-${_selectedGroupId!}-${s.id}-$_isoDate',
        groupId: _selectedGroupId!,
        studentId: s.id,
        date: _isoDate,
        status: status,
      );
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
    final presentCount =
        _statusByStudentId.values.where((v) => v == 'present').length;
    final lateCount =
        _statusByStudentId.values.where((v) => v == 'late').length;
    final absentCount =
        _statusByStudentId.values.where((v) => v == 'absent').length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Attendance'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_rounded),
            onPressed: _pickDate,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadDayAttendance,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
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
                        icon: const Icon(Icons.event_rounded, size: 18),
                        label: Text(
                          NepaliDateHelper.formatDualDate(_selectedDate),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Chip(
                      label: Text('P: $presentCount',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    Chip(
                      label: Text('L: $lateCount',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    Chip(
                      label: Text('A: $absentCount',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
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
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: batchStudents.length,
                            itemBuilder: (_, i) {
                              final s = batchStudents[i];
                              final current = _statusByStudentId[s.id];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  title: Text(s.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700)),
                                  subtitle: Text(s.tgid),
                                  trailing: _savingIds.contains(s.id)
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        )
                                      : SegmentedButton<String>(
                                          segments: const [
                                            ButtonSegment(
                                                value: 'present',
                                                label: Text('P')),
                                            ButtonSegment(
                                                value: 'late',
                                                label: Text('L')),
                                            ButtonSegment(
                                                value: 'absent',
                                                label: Text('A')),
                                          ],
                                          selected: current != null
                                              ? {current}
                                              : <String>{},
                                          emptySelectionAllowed: true,
                                          showSelectedIcon: false,
                                          onSelectionChanged: (sel) {
                                            if (sel.isNotEmpty) {
                                              _mark(s, sel.first);
                                            }
                                          },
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
