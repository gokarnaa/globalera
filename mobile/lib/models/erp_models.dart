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
  final String title;
  final String? courseCode;
  final String level;
  final int durationValue;
  final String durationUnit;
  final int totalHours;
  final double price;
  final String status;

  const CourseModel({
    required this.id,
    required this.title,
    this.courseCode,
    this.level = 'Level 1',
    this.durationValue = 3,
    this.durationUnit = 'Months',
    this.totalHours = 390,
    this.price = 0,
    this.status = 'Active',
  });

  factory CourseModel.fromJson(Map<String, dynamic> j) => CourseModel(
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? '').toString(),
        courseCode: j['course_code']?.toString(),
        level: (j['level'] ?? 'Level 1').toString(),
        durationValue: _toInt(j['duration_value'], 3),
        durationUnit: (j['duration_unit'] ?? 'Months').toString(),
        totalHours: _toInt(j['total_hours'], 390),
        price: _toDouble(j['price']),
        status: (j['status'] ?? 'Active').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'organization_id': 'ORG-GLOBALERA-01',
        'title': title,
        if (courseCode != null && courseCode!.isNotEmpty)
          'course_code': courseCode,
        'level': level,
        'duration_value': durationValue,
        'duration_unit': durationUnit,
        'total_hours': totalHours,
        'price': price,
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
