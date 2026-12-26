import 'package:flutter/material.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../theme/erp_tokens.dart';
import '../utils/nepali_date_helper.dart';
import '../widgets/erp_entity_card.dart';
import 'ctevt_academic_hub_screen.dart';

/// 1. CTEVT DAILY CLASS & LAB LOG BOOK (Opens Unified 6-Stage Hub at Stage 3)
class CtevtLogBookScreen extends StatelessWidget {
  final AppSettings settings;
  final String? filterTrainerId;
  final bool embeddedInTab;

  const CtevtLogBookScreen({
    super.key,
    required this.settings,
    this.filterTrainerId,
    this.embeddedInTab = false,
  });

  @override
  Widget build(BuildContext context) {
    return CtevtAcademicHubScreen(
      settings: settings,
      initialStage: 3,
      filterTrainerId: filterTrainerId,
      embeddedInTab: embeddedInTab,
    );
  }
}

/// 2. WORK PLAN & CTEVT SYLLABUS (Opens Unified 6-Stage Hub at Stage 1 / Stage 0)
class WorkPlanSyllabusScreen extends StatelessWidget {
  final AppSettings settings;
  final int initialStage;
  final String? filterTrainerId;

  const WorkPlanSyllabusScreen({
    super.key,
    required this.settings,
    this.initialStage = 1,
    this.filterTrainerId,
  });

  @override
  Widget build(BuildContext context) {
    return CtevtAcademicHubScreen(
      settings: settings,
      initialStage: initialStage,
      filterTrainerId: filterTrainerId,
    );
  }
}

/// 3. COMPETENCY EVALUATIONS SCORECARD (Opens Unified 6-Stage Hub at Stage 4)
class CompetencyEvaluationScreen extends StatelessWidget {
  final AppSettings settings;
  final String? filterTrainerId;

  const CompetencyEvaluationScreen({
    super.key,
    required this.settings,
    this.filterTrainerId,
  });

  @override
  Widget build(BuildContext context) {
    return CtevtAcademicHubScreen(
      settings: settings,
      initialStage: 4,
      filterTrainerId: filterTrainerId,
    );
  }
}

/// 4. TRAINING PROGRESS & FINAL ASSESSMENT REPORT (Opens Unified 6-Stage Hub at Stage 5)
class TrainingProgressScreen extends StatelessWidget {
  final AppSettings settings;
  final String? filterTrainerId;

  const TrainingProgressScreen({
    super.key,
    required this.settings,
    this.filterTrainerId,
  });

  @override
  Widget build(BuildContext context) {
    return CtevtAcademicHubScreen(
      settings: settings,
      initialStage: 5,
      filterTrainerId: filterTrainerId,
    );
  }
}

/// 5. LIVE BIOMETRIC ATTENDANCE MONITOR
class LiveBiometricMonitorScreen extends StatefulWidget {
  final AppSettings settings;
  const LiveBiometricMonitorScreen({super.key, required this.settings});

  @override
  State<LiveBiometricMonitorScreen> createState() =>
      _LiveBiometricMonitorScreenState();
}

class _LiveBiometricMonitorScreenState
    extends State<LiveBiometricMonitorScreen> {
  bool _loading = true;
  List<BiometricLogModel> _logs = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await widget.settings.api.fetchBiometricLogs();
    if (!mounted) return;
    setState(() {
      _logs = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Live Biometric Monitor (${_logs.length})'),
        actions: [
          IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _logs.isEmpty
                  ? const ErpEmptyState(
                      icon: Icons.fingerprint_rounded,
                      title: 'No Biometric Punch Logs Yet',
                      subtitle:
                          'Fingerprint & RFID attendance punches from ZKTeco / cloud devices appear here automatically.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _logs.length,
                      itemBuilder: (_, i) {
                        final b = _logs[i];
                        final bs = NepaliDateHelper.toBsShort(b.date);
                        return ErpEntityCard(
                          title: b.userName,
                          code: '#${b.biometricId}',
                          subtitle: b.userType,
                          statusLabel: b.time,
                          tone: ErpTone.success,
                          avatarIcon: Icons.fingerprint_rounded,
                          avatarBadge: '#${b.biometricId}',
                          fields: [
                            ErpCardField(
                              label: 'Punch Date',
                              value: '$bs BS',
                              icon: Icons.calendar_today_rounded,
                            ),
                            ErpCardField(
                              label: 'Verify Mode',
                              value: b.verifyMode,
                              icon: Icons.verified_user_outlined,
                            ),
                          ],
                        );
                      },
                    ),
            ),
    );
  }
}
