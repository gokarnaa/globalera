import 'dart:convert';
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

  Future<bool> ping() async {
    final res = await http
        .get(_uri('system_settings', {'select': 'id', 'limit': '1'}),
            headers: _headers)
        .timeout(const Duration(seconds: 8));
    return res.statusCode >= 200 && res.statusCode < 300;
  }
}
