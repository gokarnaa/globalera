import 'dart:convert';

class LeadModel {
  final String id;
  final String organizationId;
  final String? courseId;
  final String name;
  final String phone;
  final String? email;
  final String? address;
  final String source;
  final String status;
  final String priority;
  final String? counselor;
  final String? followUpDate;
  final String? notes;
  final String? createdAt;

  const LeadModel({
    required this.id,
    this.organizationId = 'ORG-GLOBALERA-01',
    this.courseId,
    required this.name,
    required this.phone,
    this.email,
    this.address,
    this.source = 'Walk-in',
    this.status = 'New',
    this.priority = 'Medium',
    this.counselor,
    this.followUpDate,
    this.notes,
    this.createdAt,
  });

  factory LeadModel.fromJson(Map<String, dynamic> j) => LeadModel(
        id: (j['id'] ?? '').toString(),
        organizationId: (j['organization_id'] ?? 'ORG-GLOBALERA-01').toString(),
        courseId: j['course_id']?.toString(),
        name: (j['name'] ?? '').toString(),
        phone: (j['phone'] ?? '').toString(),
        email: j['email']?.toString(),
        address: j['address']?.toString(),
        source: (j['source'] ?? 'Walk-in').toString(),
        status: (j['status'] ?? 'New').toString(),
        priority: (j['priority'] ?? 'Medium').toString(),
        counselor: j['counselor']?.toString(),
        followUpDate: j['follow_up_date']?.toString(),
        notes: j['notes']?.toString(),
        createdAt: j['created_at']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': organizationId,
        if (courseId != null && courseId!.isNotEmpty) 'course_id': courseId,
        'name': name,
        'phone': phone,
        if (email != null && email!.isNotEmpty) 'email': email,
        if (address != null && address!.isNotEmpty) 'address': address,
        'source': source,
        'status': status,
        'priority': priority,
        if (counselor != null && counselor!.isNotEmpty) 'counselor': counselor,
        if (followUpDate != null && followUpDate!.isNotEmpty)
          'follow_up_date': followUpDate,
        if (notes != null && notes!.isNotEmpty) 'notes': notes,
      };
}

class StudentModel {
  final String id;
  final String organizationId;
  final String? groupId;
  final String tgid;
  final String name;
  final String phone;
  final String? email;
  final String? biometricId;
  final String? gender;
  final String? dateOfBirth;
  final String? currentAddress;
  final String? fatherName;
  final String? guardianContact;
  final double feeAmount;
  final double feePaid;
  final String admissionDate;
  final String? photoUrl;
  final String status;

  const StudentModel({
    required this.id,
    this.organizationId = 'ORG-GLOBALERA-01',
    this.groupId,
    required this.tgid,
    required this.name,
    required this.phone,
    this.email,
    this.biometricId,
    this.gender,
    this.dateOfBirth,
    this.currentAddress,
    this.fatherName,
    this.guardianContact,
    this.feeAmount = 0,
    this.feePaid = 0,
    required this.admissionDate,
    this.photoUrl,
    this.status = 'Active',
  });

  double get feeDue => (feeAmount - feePaid) < 0 ? 0 : (feeAmount - feePaid);

  factory StudentModel.fromJson(Map<String, dynamic> j) => StudentModel(
        id: (j['id'] ?? '').toString(),
        organizationId: (j['organization_id'] ?? 'ORG-GLOBALERA-01').toString(),
        groupId: j['group_id']?.toString(),
        tgid: (j['tgid'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        phone: (j['phone'] ?? '').toString(),
        email: j['email']?.toString(),
        biometricId: j['biometric_id']?.toString(),
        gender: j['gender']?.toString(),
        dateOfBirth: j['date_of_birth']?.toString(),
        currentAddress: j['current_address']?.toString(),
        fatherName: j['father_name']?.toString(),
        guardianContact: j['guardian_contact']?.toString(),
        feeAmount: _toDouble(j['fee_amount']),
        feePaid: _toDouble(j['fee_paid']),
        admissionDate: (j['admission_date'] ??
                DateTime.now().toIso8601String().substring(0, 10))
            .toString(),
        photoUrl: j['photo_url']?.toString(),
        status: (j['status'] ?? 'Active').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': organizationId,
        if (groupId != null && groupId!.isNotEmpty) 'group_id': groupId,
        'tgid': tgid,
        'name': name,
        'phone': phone,
        if (email != null && email!.isNotEmpty) 'email': email,
        if (biometricId != null && biometricId!.isNotEmpty)
          'biometric_id': biometricId,
        if (gender != null && gender!.isNotEmpty) 'gender': gender,
        if (dateOfBirth != null && dateOfBirth!.isNotEmpty)
          'date_of_birth': dateOfBirth,
        if (currentAddress != null && currentAddress!.isNotEmpty)
          'current_address': currentAddress,
        if (fatherName != null && fatherName!.isNotEmpty)
          'father_name': fatherName,
        if (guardianContact != null && guardianContact!.isNotEmpty)
          'guardian_contact': guardianContact,
        'fee_amount': feeAmount,
        'fee_paid': feePaid,
        'admission_date': admissionDate,
        'status': status,
      };
}

class CourseModel {
  final String id;
  final String? occupationId;
  final String title;
  final String? courseCode;
  final String level;
  final int durationValue;
  final String durationUnit;
  final int totalHours;
  final int theoryHours;
  final int practicalHours;
  final double price;
  final String? description;
  final String? entryQualification;
  final String status;

  const CourseModel({
    required this.id,
    this.occupationId,
    required this.title,
    this.courseCode,
    this.level = 'Level 1',
    this.durationValue = 3,
    this.durationUnit = 'Months',
    this.totalHours = 390,
    this.theoryHours = 90,
    this.practicalHours = 300,
    this.price = 0,
    this.description,
    this.entryQualification,
    this.status = 'Active',
  });

  factory CourseModel.fromJson(Map<String, dynamic> j) {
    final total = _toInt(j['total_hours'], 390);
    final th = _toInt(j['theory_hours'], (total * 0.23).round());
    final pr = _toInt(j['practical_hours'], total - th);
    return CourseModel(
      id: (j['id'] ?? '').toString(),
      occupationId: j['occupation_id']?.toString(),
      title: (j['title'] ?? '').toString(),
      courseCode: j['course_code']?.toString(),
      level: (j['level'] ?? 'Level 1').toString(),
      durationValue: _toInt(j['duration_value'], 3),
      durationUnit: (j['duration_unit'] ?? 'Months').toString(),
      totalHours: total,
      theoryHours: th,
      practicalHours: pr,
      price: _toDouble(j['price']),
      description: j['description']?.toString(),
      entryQualification: j['entry_qualification']?.toString(),
      status: (j['status'] ?? 'Active').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        if (occupationId != null && occupationId!.isNotEmpty)
          'occupation_id': occupationId,
        'title': title,
        if (courseCode != null && courseCode!.isNotEmpty)
          'course_code': courseCode,
        'level': level,
        'duration_value': durationValue,
        'duration_unit': durationUnit,
        'total_hours': totalHours,
        'theory_hours': theoryHours,
        'practical_hours': practicalHours,
        'price': price,
        if (description != null && description!.isNotEmpty)
          'description': description,
        if (entryQualification != null && entryQualification!.isNotEmpty)
          'entry_qualification': entryQualification,
        'status': status,
      };
}

class TrainingGroupModel {
  final String id;
  final String groupCode;
  final String? courseId;
  final String? trainerId;
  final String shift;
  final String startTime;
  final String endTime;
  final String startDate;
  final String expectedEndDate;
  final int maxCapacity;
  final String status;

  const TrainingGroupModel({
    required this.id,
    required this.groupCode,
    this.courseId,
    this.trainerId,
    this.shift = 'A',
    this.startTime = '07:00',
    this.endTime = '10:00',
    this.startDate = '',
    this.expectedEndDate = '',
    this.maxCapacity = 25,
    this.status = 'Running',
  });

  factory TrainingGroupModel.fromJson(Map<String, dynamic> j) =>
      TrainingGroupModel(
        id: (j['id'] ?? '').toString(),
        groupCode: (j['group_code'] ?? '').toString(),
        courseId: j['course_id']?.toString(),
        trainerId: j['trainer_id']?.toString(),
        shift: (j['shift'] ?? 'A').toString(),
        startTime: (j['start_time'] ?? '').toString(),
        endTime: (j['end_time'] ?? '').toString(),
        startDate: (j['start_date'] ?? '').toString(),
        expectedEndDate: (j['expected_end_date'] ?? '').toString(),
        maxCapacity: _toInt(j['max_capacity'], 25),
        status: (j['status'] ?? 'Running').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        'group_code': groupCode,
        if (courseId != null && courseId!.isNotEmpty) 'course_id': courseId,
        if (trainerId != null && trainerId!.isNotEmpty) 'trainer_id': trainerId,
        'shift': shift,
        'start_time': startTime,
        'end_time': endTime,
        'start_date': startDate,
        'expected_end_date': expectedEndDate,
        'max_capacity': maxCapacity,
        'status': status,
      };
}

class AttendanceModel {
  final String id;
  final String organizationId;
  final String groupId;
  final String studentId;
  final String date;
  final String status; // 'present' | 'absent' | 'late'
  final String? remarks;

  const AttendanceModel({
    required this.id,
    this.organizationId = 'ORG-GLOBALERA-01',
    required this.groupId,
    required this.studentId,
    required this.date,
    required this.status,
    this.remarks,
  });

  factory AttendanceModel.fromJson(Map<String, dynamic> j) => AttendanceModel(
        id: (j['id'] ?? '').toString(),
        organizationId: (j['organization_id'] ?? 'ORG-GLOBALERA-01').toString(),
        groupId: (j['group_id'] ?? '').toString(),
        studentId: (j['student_id'] ?? '').toString(),
        date: (j['date'] ?? '').toString(),
        status: (j['status'] ?? 'present').toString(),
        remarks: j['remarks']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': organizationId,
        'group_id': groupId,
        'student_id': studentId,
        'date': date,
        'status': status,
        if (remarks != null && remarks!.isNotEmpty) 'remarks': remarks,
      };
}

class PaymentModel {
  final String id;
  final String organizationId;
  final String receiptNo;
  final String? studentId;
  final String? groupId;
  final double amount;
  final double discount;
  final double netAmount;
  final String paymentDate;
  final String paymentMethod;
  final String? remarks;

  const PaymentModel({
    required this.id,
    this.organizationId = 'ORG-GLOBALERA-01',
    required this.receiptNo,
    this.studentId,
    this.groupId,
    required this.amount,
    this.discount = 0,
    required this.netAmount,
    required this.paymentDate,
    this.paymentMethod = 'Cash',
    this.remarks,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> j) => PaymentModel(
        id: (j['id'] ?? '').toString(),
        organizationId: (j['organization_id'] ?? 'ORG-GLOBALERA-01').toString(),
        receiptNo: (j['receipt_no'] ?? '').toString(),
        studentId: j['student_id']?.toString(),
        groupId: j['group_id']?.toString(),
        amount: _toDouble(j['amount']),
        discount: _toDouble(j['discount']),
        netAmount: _toDouble(j['net_amount']),
        paymentDate: (j['payment_date'] ?? '').toString(),
        paymentMethod: (j['payment_method'] ?? 'Cash').toString(),
        remarks: j['remarks']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': organizationId,
        'receipt_no': receiptNo,
        if (studentId != null && studentId!.isNotEmpty) 'student_id': studentId,
        if (groupId != null && groupId!.isNotEmpty) 'group_id': groupId,
        'amount': amount,
        'discount': discount,
        'net_amount': netAmount,
        'payment_date': paymentDate,
        'payment_method': paymentMethod,
        if (remarks != null && remarks!.isNotEmpty) 'remarks': remarks,
      };
}

class CertificateModel {
  final String id;
  final String certificateNo;
  final String? studentId;
  final String? courseId;
  final String? groupId;
  final String issueDate;
  final String gradeDivision;
  final String status;

  const CertificateModel({
    required this.id,
    required this.certificateNo,
    this.studentId,
    this.courseId,
    this.groupId,
    required this.issueDate,
    this.gradeDivision = 'Competent',
    this.status = 'Active',
  });

  factory CertificateModel.fromJson(Map<String, dynamic> j) => CertificateModel(
        id: (j['id'] ?? '').toString(),
        certificateNo: (j['certificate_no'] ?? '').toString(),
        studentId: j['student_id']?.toString(),
        courseId: j['course_id']?.toString(),
        groupId: j['group_id']?.toString(),
        issueDate: (j['issue_date'] ?? '').toString(),
        gradeDivision: (j['grade_division'] ?? 'Competent').toString(),
        status: (j['status'] ?? 'Active').toString(),
      );
}

class TrainerModel {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final String? specialization;
  final String status;

  const TrainerModel({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    this.specialization,
    this.status = 'Active',
  });

  factory TrainerModel.fromJson(Map<String, dynamic> j) => TrainerModel(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        phone: (j['phone'] ?? '').toString(),
        email: j['email']?.toString(),
        specialization: j['specialization']?.toString(),
        status: (j['status'] ?? 'Active').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        'name': name,
        'phone': phone,
        if (email != null && email!.isNotEmpty) 'email': email,
        if (specialization != null && specialization!.isNotEmpty)
          'specialization': specialization,
        'status': status,
      };
}

class CommunicationLogModel {
  final String id;
  final String channel;
  final String recipientName;
  final String recipientPhone;
  final String message;
  final String status;
  final String sentAt;

  const CommunicationLogModel({
    required this.id,
    required this.channel,
    required this.recipientName,
    required this.recipientPhone,
    required this.message,
    this.status = 'sent',
    required this.sentAt,
  });

  bool get isInbound =>
      channel.toLowerCase().contains('inbound') ||
      channel.toLowerCase() == 'fb_comment_inbound';

  bool get isFacebook => channel.toLowerCase().startsWith('fb_');
  bool get isFbComment => channel.toLowerCase().contains('fb_comment');
  bool get isInternalNote => channel.toLowerCase().contains('note');
  bool get isCallLog => channel.toLowerCase().contains('call');
  bool get isBot => channel.toLowerCase().contains('bot');

  factory CommunicationLogModel.fromJson(Map<String, dynamic> j) =>
      CommunicationLogModel(
        id: (j['id'] ?? '').toString(),
        channel: (j['channel'] ?? 'SMS').toString(),
        recipientName: (j['recipient_name'] ?? 'Visitor').toString(),
        recipientPhone: (j['recipient_phone'] ?? '').toString(),
        message: (j['message'] ?? '').toString(),
        status: (j['status'] ?? 'sent').toString(),
        sentAt: (j['sent_at'] ?? DateTime.now().toIso8601String()).toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        'channel': channel,
        'recipient_name': recipientName,
        'recipient_phone': recipientPhone,
        'message': message,
        'status': status,
        'sent_at': sentAt,
      };
}

class ExpenseModel {
  final String id;
  final String expenseDate;
  final String category;
  final double amount;
  final String paymentMethod;
  final String? paidTo;
  final String? description;

  const ExpenseModel({
    required this.id,
    required this.expenseDate,
    required this.category,
    required this.amount,
    this.paymentMethod = 'Cash',
    this.paidTo,
    this.description,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> j) => ExpenseModel(
        id: (j['id'] ?? '').toString(),
        expenseDate: (j['expense_date'] ?? '').toString(),
        category: (j['category'] ?? 'General').toString(),
        amount: _toDouble(j['amount']),
        paymentMethod: (j['payment_method'] ?? 'Cash').toString(),
        paidTo: j['paid_to']?.toString(),
        description: j['description']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        'expense_date': expenseDate,
        'category': category,
        'amount': amount,
        'payment_method': paymentMethod,
        if (paidTo != null && paidTo!.isNotEmpty) 'paid_to': paidTo,
        if (description != null && description!.isNotEmpty)
          'description': description,
      };
}

class NoticeModel {
  final String id;
  final String title;
  final String content;
  final String targetRole;
  final String publishDate;
  final bool isUrgent;
  final String? createdBy;

  const NoticeModel({
    required this.id,
    required this.title,
    required this.content,
    this.targetRole = 'ALL',
    required this.publishDate,
    this.isUrgent = false,
    this.createdBy,
  });

  factory NoticeModel.fromJson(Map<String, dynamic> j) => NoticeModel(
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? '').toString(),
        content: (j['content'] ?? '').toString(),
        targetRole: (j['target_role'] ?? 'ALL').toString(),
        publishDate: (j['publish_date'] ?? '').toString(),
        isUrgent: j['is_urgent'] == true,
        createdBy: j['created_by']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        'title': title,
        'content': content,
        'target_role': targetRole,
        'publish_date': publishDate,
        'is_urgent': isUrgent,
        if (createdBy != null && createdBy!.isNotEmpty) 'created_by': createdBy,
      };
}

class HolidayModel {
  final String id;
  final String name;
  final String startDate;
  final String endDate;
  final String type;
  final String? description;

  const HolidayModel({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
    this.type = 'Public Holiday',
    this.description,
  });

  factory HolidayModel.fromJson(Map<String, dynamic> j) => HolidayModel(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        startDate: (j['start_date'] ?? '').toString(),
        endDate: (j['end_date'] ?? '').toString(),
        type: (j['type'] ?? 'Public Holiday').toString(),
        description: j['description']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        'name': name,
        'start_date': startDate,
        'end_date': endDate,
        'type': type,
        if (description != null && description!.isNotEmpty)
          'description': description,
      };
}

class UserAccountModel {
  final String id;
  final String username;
  final String name;
  final String phone;
  final String role;
  final String status;
  final String? title;

  const UserAccountModel({
    required this.id,
    required this.username,
    required this.name,
    required this.phone,
    required this.role,
    this.status = 'Active',
    this.title,
  });

  factory UserAccountModel.fromJson(Map<String, dynamic> j) => UserAccountModel(
        id: (j['id'] ?? '').toString(),
        username: (j['username'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        phone: (j['phone'] ?? '').toString(),
        role: (j['role'] ?? 'STUDENT').toString().toUpperCase(),
        status: (j['status'] ?? 'Active').toString(),
        title: j['title']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        'username': username,
        'name': name,
        'phone': phone,
        'role': role,
        'status': status,
        if (title != null && title!.isNotEmpty) 'title': title,
      };
}

class SyllabusModel {
  static const String _tasksMarker = '\n[Key Tasks]: ';

  final String id;
  final String? courseId;
  final int unitNo;
  final String title;
  final int theoryHours;
  final int practicalHours;
  final int totalHours;
  final String? learningOutcome;
  final String? toolsAndMaterials;
  final String? assessmentCriteria;
  final List<String> keyTasks;

  const SyllabusModel({
    required this.id,
    this.courseId,
    required this.unitNo,
    required this.title,
    this.theoryHours = 0,
    this.practicalHours = 0,
    this.totalHours = 0,
    this.learningOutcome,
    this.toolsAndMaterials,
    this.assessmentCriteria,
    this.keyTasks = const [],
  });

  int get resolvedTotalHours =>
      totalHours > 0 ? totalHours : (theoryHours + practicalHours);

  List<String> get resolvedCriteriaList {
    final raw = (assessmentCriteria ?? '').trim();
    if (raw.isEmpty) {
      return [
        'PPE & Workshop Safety Compliance',
        'Standard Tool Handling & Calibration',
        'Practical Task Execution Accuracy',
        'Quality Inspection & Hygiene Check',
      ];
    }
    final parts = raw
        .split(RegExp(r'[\n;•|]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return parts.isEmpty ? [raw] : parts;
  }

  factory SyllabusModel.fromJson(Map<String, dynamic> j) {
    String? rawOutcome = j['learning_outcome']?.toString();
    List<String> parsedTasks = const [];
    if (j['key_tasks'] != null && j['key_tasks'].toString().trim().isNotEmpty) {
      parsedTasks = j['key_tasks']
          .toString()
          .split(RegExp(r'[;\n|]+'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    } else if (rawOutcome != null && rawOutcome.contains(_tasksMarker)) {
      final idx = rawOutcome.indexOf(_tasksMarker);
      final taskStr = rawOutcome.substring(idx + _tasksMarker.length).trim();
      rawOutcome = rawOutcome.substring(0, idx).trim();
      parsedTasks = taskStr
          .split(RegExp(r'[;\n|]+'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return SyllabusModel(
      id: (j['id'] ?? '').toString(),
      courseId: j['course_id']?.toString(),
      unitNo: _toInt(j['unit_no'], 1),
      title: (j['title'] ?? '').toString(),
      theoryHours: _toInt(j['theory_hours']),
      practicalHours: _toInt(j['practical_hours']),
      totalHours: _toInt(j['total_hours']),
      learningOutcome: rawOutcome,
      toolsAndMaterials: j['tools_and_materials']?.toString(),
      assessmentCriteria: j['assessment_criteria']?.toString(),
      keyTasks: parsedTasks,
    );
  }

  Map<String, dynamic> toJson() {
    final cleanOutcome = (learningOutcome ?? '').trim();
    final combinedOutcome = keyTasks.isEmpty
        ? cleanOutcome
        : '$cleanOutcome$_tasksMarker${keyTasks.join('; ')}';
    return {
      'id': id,
      'organization_id': 'ORG-GLOBALERA-01',
      if (courseId != null && courseId!.isNotEmpty) 'course_id': courseId,
      'unit_no': unitNo,
      'title': title,
      'theory_hours': theoryHours,
      'practical_hours': practicalHours,
      'total_hours':
          totalHours > 0 ? totalHours : (theoryHours + practicalHours),
      if (combinedOutcome.isNotEmpty) 'learning_outcome': combinedOutcome,
      if (toolsAndMaterials != null && toolsAndMaterials!.isNotEmpty)
        'tools_and_materials': toolsAndMaterials,
      if (assessmentCriteria != null && assessmentCriteria!.isNotEmpty)
        'assessment_criteria': assessmentCriteria,
    };
  }
}

class WorkPlanModel {
  final String id;
  final String? groupId;
  final String? syllabusId;
  final String planDate;
  final String dayName;
  final String? theoryAspect;
  final String? practicalAspect;
  final int plannedHours;
  final String status;

  const WorkPlanModel({
    required this.id,
    this.groupId,
    this.syllabusId,
    required this.planDate,
    this.dayName = '',
    this.theoryAspect,
    this.practicalAspect,
    this.plannedHours = 2,
    this.status = 'Pending',
  });

  String get shortCode {
    if (id.startsWith('WP-') && id.length <= 10) return id;
    final digits = id.replaceAll(RegExp(r'[^0-9]'), '');
    final tail =
        digits.length >= 3 ? digits.substring(digits.length - 3) : '001';
    return 'WP-$tail';
  }

  factory WorkPlanModel.fromJson(Map<String, dynamic> j) => WorkPlanModel(
        id: (j['id'] ?? '').toString(),
        groupId: j['group_id']?.toString(),
        syllabusId: j['syllabus_id']?.toString(),
        planDate: (j['plan_date'] ?? '').toString(),
        dayName: (j['day_name'] ?? '').toString(),
        theoryAspect: j['theory_aspect']?.toString(),
        practicalAspect: j['practical_aspect']?.toString(),
        plannedHours: _toInt(j['planned_hours'], 2),
        status: (j['status'] ?? 'Pending').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        if (groupId != null && groupId!.isNotEmpty) 'group_id': groupId,
        if (syllabusId != null && syllabusId!.isNotEmpty)
          'syllabus_id': syllabusId,
        'plan_date': planDate,
        'day_name': dayName.isEmpty ? 'Day' : dayName,
        if (theoryAspect != null && theoryAspect!.isNotEmpty)
          'theory_aspect': theoryAspect,
        if (practicalAspect != null && practicalAspect!.isNotEmpty)
          'practical_aspect': practicalAspect,
        'planned_hours': plannedHours,
        'status': status,
      };
}

class LogBookModel {
  static const String _metaOpen = '\n⟦CTEVT_LB:';
  static const String _metaClose = '⟧';

  final String id;
  final String? lessonPlanId;
  final String? workPlanId;
  final String? syllabusId;
  final String? groupId;
  final String deliveryDate;
  final String topicsCovered; // Theory Completed notes
  final String? materialsUsed;
  final String? skillsLearned; // Practical Completed notes
  final int actualHours;
  final double durationHours;
  final double theoryHours;
  final double practicalHours;
  final bool theoryCompleted;
  final bool practicalCompleted;
  final int presentCount;
  final int totalStudents;
  final String shift;
  final String sessionLabel;
  final List<String> evidenceUrls;
  final bool isDelivered;
  final String? trainerNotes;

  const LogBookModel({
    required this.id,
    this.lessonPlanId,
    this.workPlanId,
    this.syllabusId,
    this.groupId,
    required this.deliveryDate,
    required this.topicsCovered,
    this.materialsUsed,
    this.skillsLearned,
    this.actualHours = 2,
    double? durationHours,
    this.theoryHours = 0.5,
    this.practicalHours = 2.0,
    this.theoryCompleted = true,
    this.practicalCompleted = true,
    this.presentCount = 0,
    this.totalStudents = 0,
    this.shift = 'A',
    this.sessionLabel = '',
    this.evidenceUrls = const [],
    this.isDelivered = true,
    this.trainerNotes,
  }) : durationHours = durationHours ?? (theoryHours + practicalHours);

  String get shortCode {
    if (id.startsWith('LB-') && id.length <= 10) return id;
    final digits = id.replaceAll(RegExp(r'[^0-9]'), '');
    final tail =
        digits.length >= 3 ? digits.substring(digits.length - 3) : '001';
    return 'LB-$tail';
  }

  int get participationPercent {
    if (totalStudents <= 0) return 100;
    final pct = ((presentCount / totalStudents) * 100).round();
    return pct.clamp(0, 100);
  }

  String get cleanRemarks => (trainerNotes ?? '').trim();

  factory LogBookModel.fromJson(Map<String, dynamic> j) {
    String rawNotes = (j['trainer_notes'] ?? '').toString();
    Map<String, dynamic> meta = const {};
    final idx = rawNotes.indexOf(_metaOpen);
    if (idx >= 0) {
      final endIdx = rawNotes.indexOf(_metaClose, idx + _metaOpen.length);
      final jsonPart = endIdx > idx
          ? rawNotes.substring(idx + _metaOpen.length, endIdx)
          : rawNotes.substring(idx + _metaOpen.length);
      rawNotes = rawNotes.substring(0, idx).trim();
      try {
        final decoded = jsonDecode(jsonPart);
        if (decoded is Map<String, dynamic>) meta = decoded;
      } catch (_) {}
    }

    final dbActual = _toInt(j['actual_hours'], 2);
    final dur = _toDouble(j['duration_hours'] ?? meta['dur']);
    final resolvedDur = dur > 0 ? dur : dbActual.toDouble();
    final th = _toDouble(j['theory_hours'] ?? meta['th']);
    final pr = _toDouble(j['practical_hours'] ?? meta['pr']);
    final resolvedTh = th > 0 ? th : (resolvedDur * 0.25);
    final resolvedPr = pr > 0 ? pr : (resolvedDur - resolvedTh);

    List<String> photos = const [];
    final rawPhotos = j['evidence_urls'] ?? meta['photos'];
    if (rawPhotos is List) {
      photos = rawPhotos
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    return LogBookModel(
      id: (j['id'] ?? '').toString(),
      lessonPlanId: j['lesson_plan_id']?.toString(),
      workPlanId: (j['work_plan_id'] ?? meta['wp'])?.toString(),
      syllabusId: (j['syllabus_id'] ?? meta['syl'])?.toString(),
      groupId: j['group_id']?.toString(),
      deliveryDate: (j['delivery_date'] ?? '').toString(),
      topicsCovered: (j['topics_covered'] ?? '').toString(),
      materialsUsed: j['materials_used']?.toString(),
      skillsLearned: j['skills_learned']?.toString(),
      actualHours: dbActual,
      durationHours: resolvedDur,
      theoryHours: double.parse(resolvedTh.toStringAsFixed(1)),
      practicalHours: double.parse(resolvedPr.toStringAsFixed(1)),
      theoryCompleted: (j['theory_completed'] ?? meta['tc']) != false,
      practicalCompleted: (j['practical_completed'] ?? meta['pc']) != false,
      presentCount: _toInt(j['present_count'] ?? meta['pres']),
      totalStudents: _toInt(j['total_students'] ?? meta['tot']),
      shift: (j['shift'] ?? meta['sh'] ?? 'A').toString(),
      sessionLabel: (j['session_label'] ?? meta['ses'] ?? '').toString(),
      evidenceUrls: photos,
      isDelivered: j['is_delivered'] != false,
      trainerNotes: rawNotes,
    );
  }

  Map<String, dynamic> toJson() {
    final metaMap = <String, dynamic>{
      'dur': durationHours,
      'th': theoryHours,
      'pr': practicalHours,
      'tc': theoryCompleted,
      'pc': practicalCompleted,
      if (presentCount > 0 || totalStudents > 0) 'pres': presentCount,
      if (totalStudents > 0) 'tot': totalStudents,
      if (shift.isNotEmpty) 'sh': shift,
      if (sessionLabel.isNotEmpty) 'ses': sessionLabel,
      if (workPlanId != null && workPlanId!.isNotEmpty) 'wp': workPlanId,
      if (syllabusId != null && syllabusId!.isNotEmpty) 'syl': syllabusId,
      if (evidenceUrls.isNotEmpty) 'photos': evidenceUrls,
    };
    final cleanText = (trainerNotes ?? '').trim();
    final packedNotes = '$cleanText$_metaOpen${jsonEncode(metaMap)}$_metaClose';

    return {
      'id': id,
      'organization_id': 'ORG-GLOBALERA-01',
      if (lessonPlanId != null && lessonPlanId!.isNotEmpty)
        'lesson_plan_id': lessonPlanId,
      if (groupId != null && groupId!.isNotEmpty) 'group_id': groupId,
      'delivery_date': deliveryDate,
      'topics_covered': topicsCovered,
      if (materialsUsed != null && materialsUsed!.isNotEmpty)
        'materials_used': materialsUsed,
      if (skillsLearned != null && skillsLearned!.isNotEmpty)
        'skills_learned': skillsLearned,
      'actual_hours': durationHours.round().clamp(1, 24),
      'is_delivered': isDelivered,
      'trainer_notes': packedNotes,
    };
  }
}

class EvaluationModel {
  static const String _metaOpen = '\n⟦CTEVT_EV:';
  static const String _metaClose = '⟧';

  final String id;
  final String? groupId;
  final String? studentId;
  final String? syllabusId;
  final bool mastered;
  final double theoryMarks; // Out of 20
  final double practicalMarks; // Out of 80
  final List<String> criteriaChecked;
  final String? evaluatorRemarks;
  final String? areasToImprove;
  final String? trainerPlan;
  final String? evaluatorName;
  final String evaluatedAt;

  const EvaluationModel({
    required this.id,
    this.groupId,
    this.studentId,
    this.syllabusId,
    this.mastered = false,
    this.theoryMarks = 16,
    this.practicalMarks = 68,
    this.criteriaChecked = const [],
    this.evaluatorRemarks,
    this.areasToImprove,
    this.trainerPlan,
    this.evaluatorName,
    required this.evaluatedAt,
  });

  String get shortCode {
    if (id.startsWith('EV-') && id.length <= 10) return id;
    final digits = id.replaceAll(RegExp(r'[^0-9]'), '');
    final tail =
        digits.length >= 3 ? digits.substring(digits.length - 3) : '001';
    return 'EV-$tail';
  }

  double get totalMarks => (theoryMarks + practicalMarks).clamp(0, 100);

  String get grade {
    final t = totalMarks;
    if (!mastered && t < 50) return 'NYC';
    if (t >= 80) return 'Distinction';
    if (t >= 65) return 'First Div';
    if (t >= 50) return 'Competent';
    return mastered ? 'Competent' : 'NYC';
  }

  String get competencyStatus =>
      (mastered || totalMarks >= 50) ? 'Competent' : 'NYC';

  String get cleanRemarks =>
      (evaluatorRemarks != null && evaluatorRemarks!.trim().isNotEmpty)
          ? evaluatorRemarks!.trim()
          : ((trainerPlan ?? '').trim());

  factory EvaluationModel.fromJson(Map<String, dynamic> j) {
    String rawPlan = (j['trainer_plan'] ?? '').toString();
    Map<String, dynamic> meta = const {};
    final idx = rawPlan.indexOf(_metaOpen);
    if (idx >= 0) {
      final endIdx = rawPlan.indexOf(_metaClose, idx + _metaOpen.length);
      final jsonPart = endIdx > idx
          ? rawPlan.substring(idx + _metaOpen.length, endIdx)
          : rawPlan.substring(idx + _metaOpen.length);
      rawPlan = rawPlan.substring(0, idx).trim();
      try {
        final decoded = jsonDecode(jsonPart);
        if (decoded is Map<String, dynamic>) meta = decoded;
      } catch (_) {}
    }

    final isMastered = j['mastered'] == true;
    final hasScoreMeta =
        j['theory_marks'] != null || meta.containsKey('tm') || meta.containsKey('pm');
    final tm = hasScoreMeta
        ? _toDouble(j['theory_marks'] ?? meta['tm'])
        : (isMastered ? 17.0 : 9.0);
    final pm = hasScoreMeta
        ? _toDouble(j['practical_marks'] ?? meta['pm'])
        : (isMastered ? 68.0 : 34.0);

    List<String> criteria = const [];
    final rawCrit = j['performance_criteria'] ?? meta['crit'];
    if (rawCrit is List) {
      criteria = rawCrit.map((e) => e.toString()).toList();
    }

    return EvaluationModel(
      id: (j['id'] ?? '').toString(),
      groupId: j['group_id']?.toString(),
      studentId: j['student_id']?.toString(),
      syllabusId: j['syllabus_id']?.toString(),
      mastered: isMastered,
      theoryMarks: tm,
      practicalMarks: pm,
      criteriaChecked: criteria,
      evaluatorRemarks:
          (j['evaluator_remarks'] ?? meta['rem'] ?? rawPlan).toString(),
      areasToImprove: j['areas_to_improve']?.toString(),
      trainerPlan: rawPlan,
      evaluatorName: j['evaluator_name']?.toString(),
      evaluatedAt: (j['evaluated_at'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    final metaMap = <String, dynamic>{
      'tm': theoryMarks,
      'pm': practicalMarks,
      'tot': totalMarks,
      'gr': grade,
      if (criteriaChecked.isNotEmpty) 'crit': criteriaChecked,
      if (evaluatorRemarks != null && evaluatorRemarks!.trim().isNotEmpty)
        'rem': evaluatorRemarks!.trim(),
    };
    final basePlan = (trainerPlan != null && trainerPlan!.trim().isNotEmpty)
        ? trainerPlan!.trim()
        : (evaluatorRemarks ?? 'Evaluated per CTEVT competency rubric.').trim();
    final packedPlan = '$basePlan$_metaOpen${jsonEncode(metaMap)}$_metaClose';

    return {
      'id': id,
      'organization_id': 'ORG-GLOBALERA-01',
      if (groupId != null && groupId!.isNotEmpty) 'group_id': groupId,
      if (studentId != null && studentId!.isNotEmpty) 'student_id': studentId,
      if (syllabusId != null && syllabusId!.isNotEmpty)
        'syllabus_id': syllabusId,
      'mastered': mastered,
      if (areasToImprove != null && areasToImprove!.isNotEmpty)
        'areas_to_improve': areasToImprove,
      'trainer_plan': packedPlan,
      if (evaluatorName != null && evaluatorName!.isNotEmpty)
        'evaluator_name': evaluatorName,
      'evaluated_at': evaluatedAt,
    };
  }
}

class BiometricLogModel {
  final String id;
  final String biometricId;
  final String userType;
  final String userName;
  final String date;
  final String time;
  final String verifyMode;

  const BiometricLogModel({
    required this.id,
    required this.biometricId,
    required this.userType,
    required this.userName,
    required this.date,
    required this.time,
    this.verifyMode = 'Fingerprint / RFID',
  });

  factory BiometricLogModel.fromJson(Map<String, dynamic> j) =>
      BiometricLogModel(
        id: (j['id'] ?? '').toString(),
        biometricId: (j['biometric_id'] ?? '').toString(),
        userType: (j['user_type'] ?? 'STUDENT').toString(),
        userName: (j['user_name'] ?? 'Unknown').toString(),
        date: (j['date'] ?? '').toString(),
        time: (j['time'] ?? '').toString(),
        verifyMode: (j['verify_mode'] ?? 'Fingerprint / RFID').toString(),
      );
}

class EmployerModel {
  final String id;
  final String name;
  final String? industry;
  final String? location;
  final String? contactPerson;
  final String phone;
  final String? email;
  final bool mouSigned;
  final String status;

  const EmployerModel({
    required this.id,
    required this.name,
    this.industry,
    this.location,
    this.contactPerson,
    required this.phone,
    this.email,
    this.mouSigned = false,
    this.status = 'Active',
  });

  factory EmployerModel.fromJson(Map<String, dynamic> j) => EmployerModel(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        industry: j['industry']?.toString(),
        location: j['location']?.toString(),
        contactPerson: j['contact_person']?.toString(),
        phone: (j['phone'] ?? '').toString(),
        email: j['email']?.toString(),
        mouSigned: j['mou_signed'] == true,
        status: (j['status'] ?? 'Active').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        'name': name,
        if (industry != null && industry!.isNotEmpty) 'industry': industry,
        if (location != null && location!.isNotEmpty) 'location': location,
        if (contactPerson != null && contactPerson!.isNotEmpty)
          'contact_person': contactPerson,
        'phone': phone,
        if (email != null && email!.isNotEmpty) 'email': email,
        'mou_signed': mouSigned,
        'status': status,
      };
}

class OjtRecordModel {
  final String id;
  final String? studentId;
  final String? employerId;
  final String startDate;
  final String endDate;
  final String? relatedPerson;
  final String? contactNumber;
  final String status;
  final String? remarks;

  const OjtRecordModel({
    required this.id,
    this.studentId,
    this.employerId,
    required this.startDate,
    required this.endDate,
    this.relatedPerson,
    this.contactNumber,
    this.status = 'Ongoing',
    this.remarks,
  });

  factory OjtRecordModel.fromJson(Map<String, dynamic> j) => OjtRecordModel(
        id: (j['id'] ?? '').toString(),
        studentId: j['student_id']?.toString(),
        employerId: j['employer_id']?.toString(),
        startDate: (j['start_date'] ?? '').toString(),
        endDate: (j['end_date'] ?? '').toString(),
        relatedPerson: j['related_person']?.toString(),
        contactNumber: j['contact_number']?.toString(),
        status: (j['status'] ?? 'Ongoing').toString(),
        remarks: j['remarks']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        if (studentId != null && studentId!.isNotEmpty) 'student_id': studentId,
        if (employerId != null && employerId!.isNotEmpty)
          'employer_id': employerId,
        'start_date': startDate,
        'end_date': endDate,
        if (relatedPerson != null && relatedPerson!.isNotEmpty)
          'related_person': relatedPerson,
        if (contactNumber != null && contactNumber!.isNotEmpty)
          'contact_number': contactNumber,
        'status': status,
        if (remarks != null && remarks!.isNotEmpty) 'remarks': remarks,
      };
}

class PlacementModel {
  final String id;
  final String? studentId;
  final String? employerId;
  final String targetJob;
  final String? preferredLocation;
  final double actualSalary;
  final String employmentType;
  final String status;
  final bool retention3MonthVerified;
  final bool retention6MonthVerified;

  const PlacementModel({
    required this.id,
    this.studentId,
    this.employerId,
    required this.targetJob,
    this.preferredLocation,
    this.actualSalary = 0,
    this.employmentType = 'Full-Time Employee',
    this.status = 'Planned',
    this.retention3MonthVerified = false,
    this.retention6MonthVerified = false,
  });

  factory PlacementModel.fromJson(Map<String, dynamic> j) => PlacementModel(
        id: (j['id'] ?? '').toString(),
        studentId: j['student_id']?.toString(),
        employerId: j['employer_id']?.toString(),
        targetJob: (j['target_job'] ?? '').toString(),
        preferredLocation: j['preferred_location']?.toString(),
        actualSalary: _toDouble(j['actual_salary']),
        employmentType: (j['employment_type'] ?? 'Full-Time Employee').toString(),
        status: (j['status'] ?? 'Planned').toString(),
        retention3MonthVerified: j['retention_3_month_verified'] == true,
        retention6MonthVerified: j['retention_6_month_verified'] == true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        if (studentId != null && studentId!.isNotEmpty) 'student_id': studentId,
        if (employerId != null && employerId!.isNotEmpty)
          'employer_id': employerId,
        'target_job': targetJob,
        if (preferredLocation != null && preferredLocation!.isNotEmpty)
          'preferred_location': preferredLocation,
        'actual_salary': actualSalary,
        'employment_type': employmentType,
        'status': status,
        'retention_3_month_verified': retention3MonthVerified,
        'retention_6_month_verified': retention6MonthVerified,
      };
}

class AuditLogModel {
  final String id;
  final String action;
  final String entity;
  final String? details;
  final String timestamp;

  const AuditLogModel({
    required this.id,
    required this.action,
    required this.entity,
    this.details,
    required this.timestamp,
  });

  factory AuditLogModel.fromJson(Map<String, dynamic> j) => AuditLogModel(
        id: (j['id'] ?? '').toString(),
        action: (j['action'] ?? '').toString(),
        entity: (j['entity'] ?? '').toString(),
        details: j['details']?.toString(),
        timestamp: (j['timestamp'] ?? '').toString(),
      );
}

class OccupationModel {
  final String id;
  final String name;
  final String? code;
  final String category;
  final String? description;
  final String status;

  const OccupationModel({
    required this.id,
    required this.name,
    this.code,
    this.category = 'Vocational',
    this.description,
    this.status = 'Active',
  });

  factory OccupationModel.fromJson(Map<String, dynamic> j) => OccupationModel(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        code: j['code']?.toString(),
        category: (j['category'] ?? 'Vocational').toString(),
        description: j['description']?.toString(),
        status: (j['status'] ?? 'Active').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        'name': name,
        if (code != null && code!.isNotEmpty) 'code': code,
        'category': category,
        if (description != null && description!.isNotEmpty)
          'description': description,
        'status': status,
      };
}

class AdmissionModel {
  final String id;
  final String? studentId;
  final String? courseId;
  final String? groupId;
  final String agreementNo;
  final String agreementDate;
  final double totalFee;
  final double discount;
  final double agreedFee;
  final String paymentPlan;
  final String status;

  const AdmissionModel({
    required this.id,
    this.studentId,
    this.courseId,
    this.groupId,
    required this.agreementNo,
    required this.agreementDate,
    required this.totalFee,
    this.discount = 0,
    required this.agreedFee,
    this.paymentPlan = 'INSTALLMENT_2',
    this.status = 'Enrolled',
  });

  factory AdmissionModel.fromJson(Map<String, dynamic> j) => AdmissionModel(
        id: (j['id'] ?? '').toString(),
        studentId: j['student_id']?.toString(),
        courseId: j['course_id']?.toString(),
        groupId: j['group_id']?.toString(),
        agreementNo: (j['agreement_no'] ?? '').toString(),
        agreementDate: (j['agreement_date'] ?? '').toString(),
        totalFee: _toDouble(j['total_fee']),
        discount: _toDouble(j['discount']),
        agreedFee: _toDouble(j['agreed_fee']),
        paymentPlan: (j['payment_plan'] ?? 'INSTALLMENT_2').toString(),
        status: (j['status'] ?? 'Enrolled').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        if (studentId != null && studentId!.isNotEmpty) 'student_id': studentId,
        if (courseId != null && courseId!.isNotEmpty) 'course_id': courseId,
        if (groupId != null && groupId!.isNotEmpty) 'group_id': groupId,
        'agreement_no': agreementNo,
        'agreement_date': agreementDate,
        'total_fee': totalFee,
        'discount': discount,
        'agreed_fee': agreedFee,
        'payment_plan': paymentPlan,
        'status': status,
      };
}

class LessonPlanModel {
  final String id;
  final String? workPlanId;
  final String? groupId;
  final String objectives;
  final String? materialsNeeded;
  final String? methodology;
  final String? assessmentMethod;
  final String? homework;
  final String? notes;

  const LessonPlanModel({
    required this.id,
    this.workPlanId,
    this.groupId,
    required this.objectives,
    this.materialsNeeded,
    this.methodology,
    this.assessmentMethod,
    this.homework,
    this.notes,
  });

  String get shortCode {
    if (id.startsWith('LP-') && id.length <= 10) return id;
    final digits = id.replaceAll(RegExp(r'[^0-9]'), '');
    final tail =
        digits.length >= 3 ? digits.substring(digits.length - 3) : '001';
    return 'LP-$tail';
  }

  /// 100% compatible with Web `LessonPlanManager.jsx` (`intro | demo | practice | check`)
  List<String> get fourSteps {
    final raw = (methodology ?? '').trim();
    if (raw.contains('|')) {
      final parts = raw.split('|').map((s) => s.trim()).toList();
      return [
        parts.isNotEmpty && parts[0].isNotEmpty
            ? parts[0]
            : '15 mins: Prior knowledge review & safety briefing.',
        parts.length > 1 && parts[1].isNotEmpty
            ? parts[1]
            : '30 mins: Live practical demonstration by trainer.',
        parts.length > 2 && parts[2].isNotEmpty
            ? parts[2]
            : '60 mins: Supervised hands-on skill drill by trainees.',
        parts.length > 3 && parts[3].isNotEmpty
            ? parts[3]
            : '15 mins: Skill assessment, Q&A & homework wrap-up.',
      ];
    }
    return [
      '15 mins: Prior knowledge review & safety briefing.',
      raw.isNotEmpty
          ? '30 mins: $raw'
          : '30 mins: Live practical demonstration by trainer.',
      '60 mins: Supervised hands-on skill drill by trainees.',
      '15 mins: Skill assessment, Q&A & homework wrap-up.',
    ];
  }

  String get introStep => fourSteps[0];
  String get demoStep => fourSteps[1];
  String get practiceStep => fourSteps[2];
  String get checkStep => fourSteps[3];

  static String extractMinutesBadge(String stepText, String fallback) {
    final m = RegExp(r'(\d+)\s*(?:mins?|m\b|minutes?)', caseSensitive: false)
        .firstMatch(stepText);
    return m != null ? '${m.group(1)}m' : fallback;
  }

  factory LessonPlanModel.fromJson(Map<String, dynamic> j) => LessonPlanModel(
        id: (j['id'] ?? '').toString(),
        workPlanId: j['work_plan_id']?.toString(),
        groupId: j['group_id']?.toString(),
        objectives: (j['objectives'] ?? '').toString(),
        materialsNeeded: j['materials_needed']?.toString(),
        methodology: j['methodology']?.toString(),
        assessmentMethod: j['assessment_method']?.toString(),
        homework: j['homework']?.toString(),
        notes: j['notes']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        if (workPlanId != null && workPlanId!.isNotEmpty)
          'work_plan_id': workPlanId,
        if (groupId != null && groupId!.isNotEmpty) 'group_id': groupId,
        'objectives': objectives,
        if (materialsNeeded != null && materialsNeeded!.isNotEmpty)
          'materials_needed': materialsNeeded,
        if (methodology != null && methodology!.isNotEmpty)
          'methodology': methodology,
        if (assessmentMethod != null && assessmentMethod!.isNotEmpty)
          'assessment_method': assessmentMethod,
        if (homework != null && homework!.isNotEmpty) 'homework': homework,
        if (notes != null && notes!.isNotEmpty) 'notes': notes,
      };
}

class TrainerPayoutModel {
  final String id;
  final String voucherNo;
  final String? trainerId;
  final String payoutType;
  final double amount;
  final String payoutDate;
  final String paymentMethod;
  final String? remarks;

  const TrainerPayoutModel({
    required this.id,
    required this.voucherNo,
    this.trainerId,
    this.payoutType = 'COMMISSION',
    required this.amount,
    required this.payoutDate,
    this.paymentMethod = 'Bank Transfer',
    this.remarks,
  });

  factory TrainerPayoutModel.fromJson(Map<String, dynamic> j) =>
      TrainerPayoutModel(
        id: (j['id'] ?? '').toString(),
        voucherNo: (j['voucher_no'] ?? '').toString(),
        trainerId: j['trainer_id']?.toString(),
        payoutType: (j['payout_type'] ?? 'COMMISSION').toString(),
        amount: _toDouble(j['amount']),
        payoutDate: (j['payout_date'] ?? '').toString(),
        paymentMethod: (j['payment_method'] ?? 'Bank Transfer').toString(),
        remarks: j['remarks']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        'voucher_no': voucherNo,
        if (trainerId != null && trainerId!.isNotEmpty) 'trainer_id': trainerId,
        'payout_type': payoutType,
        'amount': amount,
        'payout_date': payoutDate,
        'payment_method': paymentMethod,
        if (remarks != null && remarks!.isNotEmpty) 'remarks': remarks,
      };
}

class CashClosingModel {
  final String id;
  final String closingDate;
  final String closingTime;
  final double openingCash;
  final double cashInflow;
  final double cashOutflow;
  final double expectedCash;
  final double physicalCash;
  final double variance;
  final String? cashierName;
  final String? notes;

  const CashClosingModel({
    required this.id,
    required this.closingDate,
    required this.closingTime,
    required this.openingCash,
    required this.cashInflow,
    required this.cashOutflow,
    required this.expectedCash,
    required this.physicalCash,
    required this.variance,
    this.cashierName,
    this.notes,
  });

  factory CashClosingModel.fromJson(Map<String, dynamic> j) => CashClosingModel(
        id: (j['id'] ?? '').toString(),
        closingDate: (j['closing_date'] ?? '').toString(),
        closingTime: (j['closing_time'] ?? '').toString(),
        openingCash: _toDouble(j['opening_cash']),
        cashInflow: _toDouble(j['cash_inflow']),
        cashOutflow: _toDouble(j['cash_outflow']),
        expectedCash: _toDouble(j['expected_cash']),
        physicalCash: _toDouble(j['physical_cash']),
        variance: _toDouble(j['variance']),
        cashierName: j['cashier_name']?.toString(),
        notes: j['notes']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        'closing_date': closingDate,
        'closing_time': closingTime,
        'opening_cash': openingCash,
        'cash_inflow': cashInflow,
        'cash_outflow': cashOutflow,
        'expected_cash': expectedCash,
        'physical_cash': physicalCash,
        'variance': variance,
        if (cashierName != null && cashierName!.isNotEmpty)
          'cashier_name': cashierName,
        if (notes != null && notes!.isNotEmpty) 'notes': notes,
      };
}

class PartyModel {
  final String id;
  final String category;
  final String name;
  final String? phone;
  final String? address;
  final double currentDue;

  const PartyModel({
    required this.id,
    this.category = 'TECHNICAL_SUPPLIER',
    required this.name,
    this.phone,
    this.address,
    this.currentDue = 0,
  });

  factory PartyModel.fromJson(Map<String, dynamic> j) => PartyModel(
        id: (j['id'] ?? '').toString(),
        category: (j['category'] ?? 'TECHNICAL_SUPPLIER').toString(),
        name: (j['name'] ?? '').toString(),
        phone: j['phone']?.toString(),
        address: j['address']?.toString(),
        currentDue: _toDouble(j['current_due']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        'category': category,
        'name': name,
        if (phone != null && phone!.isNotEmpty) 'phone': phone,
        if (address != null && address!.isNotEmpty) 'address': address,
        'current_due': currentDue,
      };
}

class AgentModel {
  final String id;
  final String code;
  final String name;
  final String phone;
  final double commissionRate;
  final String status;

  const AgentModel({
    required this.id,
    required this.code,
    required this.name,
    required this.phone,
    this.commissionRate = 10,
    this.status = 'Active',
  });

  factory AgentModel.fromJson(Map<String, dynamic> j) => AgentModel(
        id: (j['id'] ?? '').toString(),
        code: (j['code'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        phone: (j['phone'] ?? '').toString(),
        commissionRate: _toDouble(j['commission_rate']),
        status: (j['status'] ?? 'Active').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        'code': code,
        'name': name,
        'phone': phone,
        'commission_rate': commissionRate,
        'status': status,
      };
}

class JobOpeningModel {
  final String id;
  final String? employerId;
  final String title;
  final String? location;
  final String? salaryRange;
  final String employmentType;
  final int vacancies;
  final String? deadline;
  final String status;

  const JobOpeningModel({
    required this.id,
    this.employerId,
    required this.title,
    this.location,
    this.salaryRange,
    this.employmentType = 'Full-Time',
    this.vacancies = 1,
    this.deadline,
    this.status = 'Open',
  });

  factory JobOpeningModel.fromJson(Map<String, dynamic> j) => JobOpeningModel(
        id: (j['id'] ?? '').toString(),
        employerId: j['employer_id']?.toString(),
        title: (j['title'] ?? '').toString(),
        location: j['location']?.toString(),
        salaryRange: j['salary_range']?.toString(),
        employmentType: (j['employment_type'] ?? 'Full-Time').toString(),
        vacancies: _toInt(j['vacancies'], 1),
        deadline: j['deadline']?.toString(),
        status: (j['status'] ?? 'Open').toString(),
      );
}

class UserSession {
  final String id;
  final String name;
  final String phone;
  final String role; // ADMIN | STAFF | TRAINER | STUDENT
  final String title;
  final String? trainerId;
  final String? studentId;
  final String? specialization;

  const UserSession({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    this.title = '',
    this.trainerId,
    this.studentId,
    this.specialization,
  });

  bool get isAdminOrStaff => role == 'ADMIN' || role == 'STAFF';
  bool get isTrainer => role == 'TRAINER';
  bool get isStudent => role == 'STUDENT';

  factory UserSession.fromJson(Map<String, dynamic> j) => UserSession(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? 'User').toString(),
        phone: (j['phone'] ?? '').toString(),
        role: (j['role'] ?? 'STUDENT').toString().toUpperCase(),
        title: (j['title'] ?? '').toString(),
        trainerId: j['trainerId']?.toString() ?? j['trainer_id']?.toString(),
        studentId: j['studentId']?.toString() ?? j['student_id']?.toString(),
        specialization: j['specialization']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'role': role,
        'title': title,
        'trainerId': trainerId,
        'studentId': studentId,
        'specialization': specialization,
      };
}

class AppReleaseInfo {
  final String version;
  final int versionCode;
  final String apkUrl;
  final String releaseNotes;
  final bool mandatory;

  const AppReleaseInfo({
    required this.version,
    required this.versionCode,
    required this.apkUrl,
    required this.releaseNotes,
    this.mandatory = false,
  });

  factory AppReleaseInfo.fromJson(Map<String, dynamic> j) => AppReleaseInfo(
        version: (j['version'] ?? '1.0.0').toString(),
        versionCode: _toInt(j['versionCode'], 1),
        apkUrl: (j['apkUrl'] ?? '').toString(),
        releaseNotes: (j['releaseNotes'] ?? '').toString(),
        mandatory: j['mandatory'] == true,
      );
}

double _toDouble(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0;
}

int _toInt(dynamic v, [int fallback = 0]) {
  if (v == null) return fallback;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? fallback;
}
