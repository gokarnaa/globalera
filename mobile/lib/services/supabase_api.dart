import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/erp_models.dart';

class SupabaseApi {
  final String baseUrl;
  final String anonKey;

  const SupabaseApi({
    required this.baseUrl,
    required this.anonKey,
  });

  Map<String, String> get _headers => {
        'apikey': anonKey,
        'Authorization': 'Bearer $anonKey',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  Uri _uri(String table, [Map<String, String>? query]) {
    final clean = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Uri.parse('$clean/rest/v1/$table').replace(queryParameters: query);
  }

  Future<List<Map<String, dynamic>>> _getList(
    String table, {
    String? order,
    Map<String, String>? filters,
    int limit = 250,
  }) async {
    final q = <String, String>{
      'select': '*',
      'limit': '$limit',
      if (order != null) 'order': order,
      ...?filters,
    };
    final res = await http
        .get(_uri(table, q), headers: _headers)
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('API Error (${res.statusCode}) on $table: ${res.body}');
    }
    final decoded = jsonDecode(res.body);
    if (decoded is List) {
      return decoded.cast<Map<String, dynamic>>();
    }
    return const [];
  }

  // ---- LEADS ----
  Future<List<LeadModel>> fetchLeads() async {
    final rows = await _getList('leads', order: 'created_at.desc', limit: 300);
    return rows.map(LeadModel.fromJson).toList();
  }

  Future<void> upsertLead(LeadModel lead) async {
    final res = await http
        .post(
          _uri('leads'),
          headers: {
            ..._headers,
            'Prefer': 'resolution=merge-duplicates,return=minimal',
          },
          body: jsonEncode(lead.toJson()),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Failed to save lead (${res.statusCode}): ${res.body}');
    }
  }

  Future<void> deleteLead(String id) async {
    final res = await http
        .delete(_uri('leads', {'id': 'eq.$id'}), headers: _headers)
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Failed to delete lead (${res.statusCode}): ${res.body}');
    }
  }

  // ---- STUDENTS ----
  Future<List<StudentModel>> fetchStudents() async {
    final rows =
        await _getList('students', order: 'created_at.desc', limit: 300);
    return rows.map(StudentModel.fromJson).toList();
  }

  Future<void> upsertStudent(StudentModel student) async {
    final res = await http
        .post(
          _uri('students'),
          headers: {
            ..._headers,
            'Prefer': 'resolution=merge-duplicates,return=minimal',
          },
          body: jsonEncode(student.toJson()),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(
          'Failed to save student (${res.statusCode}): ${res.body}');
    }
  }

  Future<void> deleteStudent(String id) async {
    final res = await http
        .delete(_uri('students', {'id': 'eq.$id'}), headers: _headers)
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(
          'Failed to delete student (${res.statusCode}): ${res.body}');
    }
  }

  // ---- COURSES & GROUPS ----
  Future<List<CourseModel>> fetchCourses() async {
    final rows = await _getList('courses', order: 'title.asc');
    return rows.map(CourseModel.fromJson).toList();
  }

  Future<List<TrainingGroupModel>> fetchGroups() async {
    final rows = await _getList('training_groups', order: 'created_at.desc');
    return rows.map(TrainingGroupModel.fromJson).toList();
  }

  // ---- ATTENDANCE ----
  Future<List<AttendanceModel>> fetchAllAttendances({String? groupId}) async {
    final rows = await _getList(
      'attendances',
      filters: groupId != null ? {'group_id': 'eq.$groupId'} : null,
      order: 'date.desc',
      limit: 1000,
    );
    return rows.map(AttendanceModel.fromJson).toList();
  }

  Future<List<AttendanceModel>> fetchAttendance({
    required String groupId,
    required String date,
  }) async {
    final rows = await _getList(
      'attendances',
      filters: {'group_id': 'eq.$groupId', 'date': 'eq.$date'},
    );
    return rows.map(AttendanceModel.fromJson).toList();
  }

  Future<void> upsertAttendance(AttendanceModel att) async {
    final res = await http
        .post(
          _uri('attendances', {'on_conflict': 'group_id,student_id,date'}),
          headers: {
            ..._headers,
            'Prefer': 'resolution=merge-duplicates,return=minimal',
          },
          body: jsonEncode(att.toJson()),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(
          'Failed to save attendance (${res.statusCode}): ${res.body}');
    }
  }

  // ---- PAYMENTS ----
  Future<List<PaymentModel>> fetchPayments() async {
    final rows =
        await _getList('payments', order: 'payment_date.desc', limit: 200);
    return rows.map(PaymentModel.fromJson).toList();
  }

  Future<void> addPayment(PaymentModel payment) async {
    final res = await http
        .post(
          _uri('payments'),
          headers: {
            ..._headers,
            'Prefer': 'resolution=merge-duplicates,return=minimal',
          },
          body: jsonEncode(payment.toJson()),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(
          'Failed to record payment (${res.statusCode}): ${res.body}');
    }
  }

  // ---- CERTIFICATES & TRAINERS ----
  Future<List<CertificateModel>> fetchCertificates() async {
    final rows =
        await _getList('certificates', order: 'issue_date.desc', limit: 200);
    return rows.map(CertificateModel.fromJson).toList();
  }

  Future<List<TrainerModel>> fetchTrainers() async {
    final rows = await _getList('trainers', order: 'name.asc');
    return rows.map(TrainerModel.fromJson).toList();
  }

  Future<void> _upsertRow(String table, Map<String, dynamic> body) async {
    final res = await http
        .post(
          _uri(table),
          headers: {
            ..._headers,
            'Prefer': 'resolution=merge-duplicates,return=minimal',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Failed to save $table (${res.statusCode}): ${res.body}');
    }
  }

  Future<void> _deleteRow(String table, String id) async {
    final res = await http
        .delete(_uri(table, {'id': 'eq.$id'}), headers: _headers)
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(
          'Failed to delete $table (${res.statusCode}): ${res.body}');
    }
  }

  Future<void> upsertCourse(CourseModel c) => _upsertRow('courses', c.toJson());
  Future<void> deleteCourse(String id) => _deleteRow('courses', id);

  Future<void> upsertGroup(TrainingGroupModel g) =>
      _upsertRow('training_groups', g.toJson());
  Future<void> deleteGroup(String id) => _deleteRow('training_groups', id);

  Future<void> upsertTrainer(TrainerModel t) =>
      _upsertRow('trainers', t.toJson());
  Future<void> deleteTrainer(String id) => _deleteRow('trainers', id);

  // ---- STUDENT ATTENDANCE HISTORY ----
  Future<List<AttendanceModel>> fetchStudentAttendance(String studentId) async {
    final rows = await _getList(
      'attendances',
      filters: {'student_id': 'eq.$studentId'},
      order: 'date.desc',
      limit: 180,
    );
    return rows.map(AttendanceModel.fromJson).toList();
  }

  // ---- COMMUNICATION LOGS (WHATSAPP + FB + NOTES + CALLS) ----
  Future<List<CommunicationLogModel>> fetchCommunicationLogs(
      {int limit = 400}) async {
    final rows = await _getList(
      'communication_logs',
      order: 'sent_at.desc',
      limit: limit,
    );
    return rows.map(CommunicationLogModel.fromJson).toList();
  }

  Future<void> insertCommunicationLog(CommunicationLogModel log) =>
      _upsertRow('communication_logs', log.toJson());

  // ---- EXPENSES ----
  Future<List<ExpenseModel>> fetchExpenses() async {
    final rows =
        await _getList('expenses', order: 'expense_date.desc', limit: 250);
    return rows.map(ExpenseModel.fromJson).toList();
  }

  Future<void> upsertExpense(ExpenseModel e) =>
      _upsertRow('expenses', e.toJson());
  Future<void> deleteExpense(String id) => _deleteRow('expenses', id);

  // ---- NOTICES ----
  Future<List<NoticeModel>> fetchNotices() async {
    final rows =
        await _getList('notices', order: 'publish_date.desc', limit: 100);
    return rows.map(NoticeModel.fromJson).toList();
  }

  Future<void> upsertNotice(NoticeModel n) => _upsertRow('notices', n.toJson());
  Future<void> deleteNotice(String id) => _deleteRow('notices', id);

  // ---- HOLIDAYS ----
  Future<List<HolidayModel>> fetchHolidays() async {
    final rows =
        await _getList('holidays', order: 'start_date.asc', limit: 100);
    return rows.map(HolidayModel.fromJson).toList();
  }

  Future<void> upsertHoliday(HolidayModel h) =>
      _upsertRow('holidays', h.toJson());
  Future<void> deleteHoliday(String id) => _deleteRow('holidays', id);

  // ---- USER ACCESS ----
  Future<List<UserAccountModel>> fetchUsers() async {
    final rows = await _getList('users', order: 'created_at.desc', limit: 300);
    return rows.map(UserAccountModel.fromJson).toList();
  }

  Future<void> upsertUser(UserAccountModel u) => _upsertRow('users', u.toJson());
  Future<void> deleteUser(String id) => _deleteRow('users', id);

  // ---- CTEVT ACADEMICS: SYLLABI, WORK PLANS, LOG BOOKS, EVALUATIONS, BIOMETRICS ----
  Future<List<SyllabusModel>> fetchSyllabi() async {
    final rows = await _getList('syllabi', order: 'unit_no.asc', limit: 300);
    return rows.map(SyllabusModel.fromJson).toList();
  }

  Future<void> upsertSyllabus(SyllabusModel s) =>
      _upsertRow('syllabi', s.toJson());
  Future<void> deleteSyllabus(String id) => _deleteRow('syllabi', id);

  Future<List<WorkPlanModel>> fetchWorkPlans() async {
    final rows = await _getList('work_plans', order: 'plan_date.desc', limit: 250);
    return rows.map(WorkPlanModel.fromJson).toList();
  }

  Future<void> upsertWorkPlan(WorkPlanModel w) =>
      _upsertRow('work_plans', w.toJson());
  Future<void> deleteWorkPlan(String id) => _deleteRow('work_plans', id);

  Future<List<LogBookModel>> fetchLogBooks() async {
    final rows =
        await _getList('log_books', order: 'delivery_date.desc', limit: 250);
    return rows.map(LogBookModel.fromJson).toList();
  }

  Future<void> upsertLogBook(LogBookModel lb) =>
      _upsertRow('log_books', lb.toJson());
  Future<void> deleteLogBook(String id) => _deleteRow('log_books', id);

  Future<List<EvaluationModel>> fetchEvaluations() async {
    final rows =
        await _getList('evaluations', order: 'evaluated_at.desc', limit: 300);
    return rows.map(EvaluationModel.fromJson).toList();
  }

  Future<void> upsertEvaluation(EvaluationModel e) =>
      _upsertRow('evaluations', e.toJson());
  Future<void> deleteEvaluation(String id) => _deleteRow('evaluations', id);

  Future<List<BiometricLogModel>> fetchBiometricLogs() async {
    final rows =
        await _getList('biometric_logs', order: 'timestamp.desc', limit: 150);
    return rows.map(BiometricLogModel.fromJson).toList();
  }

  Future<List<BiometricLogModel>> fetchBiometricLogsForDate(
      String isoDate) async {
    final rows = await _getList(
      'biometric_logs',
      filters: {'date': 'eq.$isoDate'},
      order: 'timestamp.asc',
      limit: 300,
    );
    return rows.map(BiometricLogModel.fromJson).toList();
  }

  // ---- EMPLOYERS, OJT, PLACEMENTS & AUDIT LOGS ----
  Future<List<EmployerModel>> fetchEmployers() async {
    final rows = await _getList('employers', order: 'name.asc', limit: 200);
    return rows.map(EmployerModel.fromJson).toList();
  }

  Future<void> upsertEmployer(EmployerModel e) =>
      _upsertRow('employers', e.toJson());
  Future<void> deleteEmployer(String id) => _deleteRow('employers', id);

  Future<List<OjtRecordModel>> fetchOjts() async {
    final rows = await _getList('ojts', order: 'start_date.desc', limit: 200);
    return rows.map(OjtRecordModel.fromJson).toList();
  }

  Future<void> upsertOjt(OjtRecordModel o) => _upsertRow('ojts', o.toJson());
  Future<void> deleteOjt(String id) => _deleteRow('ojts', id);

  Future<List<PlacementModel>> fetchPlacements() async {
    final rows =
        await _getList('placements', order: 'created_at.desc', limit: 200);
    return rows.map(PlacementModel.fromJson).toList();
  }

  Future<void> upsertPlacement(PlacementModel p) =>
      _upsertRow('placements', p.toJson());
  Future<void> deletePlacement(String id) => _deleteRow('placements', id);

  Future<List<AuditLogModel>> fetchAuditLogs() async {
    final rows =
        await _getList('audit_logs', order: 'timestamp.desc', limit: 120);
    return rows.map(AuditLogModel.fromJson).toList();
  }

  // ---- PHASE 3: OCCUPATIONS, ADMISSIONS, LESSON PLANS, PAYOUTS, CASH CLOSING, PARTIES, AGENTS ----
  Future<List<OccupationModel>> fetchOccupations() async {
    final rows = await _getList('occupations', order: 'name.asc', limit: 150);
    return rows.map(OccupationModel.fromJson).toList();
  }

  Future<void> upsertOccupation(OccupationModel o) =>
      _upsertRow('occupations', o.toJson());
  Future<void> deleteOccupation(String id) => _deleteRow('occupations', id);

  Future<List<AdmissionModel>> fetchAdmissions() async {
    final rows =
        await _getList('admissions', order: 'agreement_date.desc', limit: 200);
    return rows.map(AdmissionModel.fromJson).toList();
  }

  Future<void> upsertAdmission(AdmissionModel a) =>
      _upsertRow('admissions', a.toJson());

  Future<List<LessonPlanModel>> fetchLessonPlans() async {
    final rows =
        await _getList('lesson_plans', order: 'created_at.desc', limit: 200);
    return rows.map(LessonPlanModel.fromJson).toList();
  }

  Future<void> upsertLessonPlan(LessonPlanModel lp) =>
      _upsertRow('lesson_plans', lp.toJson());
  Future<void> deleteLessonPlan(String id) => _deleteRow('lesson_plans', id);

  Future<List<TrainerPayoutModel>> fetchTrainerPayouts() async {
    final rows =
        await _getList('trainer_payouts', order: 'payout_date.desc', limit: 150);
    return rows.map(TrainerPayoutModel.fromJson).toList();
  }

  Future<void> upsertTrainerPayout(TrainerPayoutModel tp) =>
      _upsertRow('trainer_payouts', tp.toJson());

  Future<List<CashClosingModel>> fetchCashClosings() async {
    final rows =
        await _getList('cash_closings', order: 'closing_date.desc', limit: 100);
    return rows.map(CashClosingModel.fromJson).toList();
  }

  Future<void> upsertCashClosing(CashClosingModel cc) =>
      _upsertRow('cash_closings', cc.toJson());

  Future<List<PartyModel>> fetchParties() async {
    final rows = await _getList('parties', order: 'name.asc', limit: 150);
    return rows.map(PartyModel.fromJson).toList();
  }

  Future<void> upsertParty(PartyModel p) => _upsertRow('parties', p.toJson());
  Future<void> deleteParty(String id) => _deleteRow('parties', id);

  Future<List<AgentModel>> fetchAgents() async {
    final rows = await _getList('agents', order: 'name.asc', limit: 150);
    return rows.map(AgentModel.fromJson).toList();
  }

  Future<void> upsertAgent(AgentModel a) => _upsertRow('agents', a.toJson());
  Future<void> deleteAgent(String id) => _deleteRow('agents', id);

  Future<List<JobOpeningModel>> fetchJobOpenings() async {
    final rows =
        await _getList('job_openings', order: 'created_at.desc', limit: 100);
    return rows.map(JobOpeningModel.fromJson).toList();
  }

  /// Uploads an evidence/lab photo directly to Supabase Storage (`media-uploads/logbook/...`)
  /// and returns its permanent public URL.
  Future<String> uploadEvidenceImage({
    required Uint8List bytes,
    required String fileName,
    String contentType = 'image/jpeg',
  }) async {
    final cleanBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final safeName = fileName
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')
        .toLowerCase();
    final objectPath =
        'logbook/${DateTime.now().millisecondsSinceEpoch}_$safeName';
    final uploadUri =
        Uri.parse('$cleanBase/storage/v1/object/media-uploads/$objectPath');
    final res = await http
        .post(
          uploadUri,
          headers: {
            'apikey': anonKey,
            'Authorization': 'Bearer $anonKey',
            'Content-Type': contentType,
            'x-upsert': 'true',
          },
          body: bytes,
        )
        .timeout(const Duration(seconds: 25));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(
          'Photo upload failed (${res.statusCode}): ${res.body}');
    }
    return '$cleanBase/storage/v1/object/public/media-uploads/$objectPath';
  }

  Future<bool> ping() async {
    final res = await http
        .get(_uri('system_settings', {'select': 'id', 'limit': '1'}),
            headers: _headers)
        .timeout(const Duration(seconds: 8));
    return res.statusCode >= 200 && res.statusCode < 300;
  }
}
