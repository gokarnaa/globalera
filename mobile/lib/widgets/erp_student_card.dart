import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../theme/erp_tokens.dart';
import '../utils/nepali_date_helper.dart';
import 'erp_entity_card.dart';

/// Exact Reference-Matched Student Master Card:
/// - Top-left Emerald Green sculpted ribbon cap
/// - Portrait Photo Box (with live photoUrl or crisp avatar + green bottom corner wave)
/// - `[🎓 Student]` pill, Bold Name + `TGID` pill, Course Title, `[◇ CTEVT] [✓ Enrolled] [📅 Batch]` chips
/// - Top-Right interactive `● Active` status pill + `⋮` overflow menu + Phone & Email rows
/// - 4-Metric Course & Batch Bar (`Course Duration`, `Total Hours`, `Batch Start`, `Expected Completion`)
/// - `Training Progress (Days)` card (`X / Y Days`, progress bar, `Completed | Remaining | Total` 3 pastel boxes)
/// - `Fee Summary` card (`Total Fee`, `Paid Amount`, `Due Amount`, `Fee Paid %` bar)
/// - Bottom Interactive Action Bar:
///   `[👁 View Details]` `[📅 Attendance]` `[📖 Lessons]` `[🪙 Fees]` `[🏁 QR ID]` | `[📞] [💬] [✏️] [🗑️]`
class ErpStudentMasterCard extends StatelessWidget {
  final StudentModel student;
  final TrainingGroupModel? group;
  final CourseModel? course;
  final List<String> statusOptions;
  final ValueChanged<String>? onStatusChanged;
  final VoidCallback onViewDetails;
  final VoidCallback onOpenAttendance;
  final VoidCallback onOpenLessons;
  final VoidCallback? onOpenFees;
  final VoidCallback onOpenQrId;
  final VoidCallback onCall;
  final VoidCallback onWhatsApp;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const ErpStudentMasterCard({
    super.key,
    required this.student,
    required this.group,
    required this.course,
    this.statusOptions = const [
      'Active',
      'OJT',
      'Completed',
      'Placed',
      'Dropout'
    ],
    this.onStatusChanged,
    required this.onViewDetails,
    required this.onOpenAttendance,
    required this.onOpenLessons,
    this.onOpenFees,
    required this.onOpenQrId,
    required this.onCall,
    required this.onWhatsApp,
    this.onEdit,
    this.onDelete,
  });

  (int completed, int remaining, int total, int pct, String startIso, String endIso)
      _computeTrainingDays() {
    final startStr = (group != null && group!.startDate.trim().isNotEmpty)
        ? group!.startDate.trim()
        : student.admissionDate.trim();
    final startDt = DateTime.tryParse(startStr) ?? DateTime.now();

    final fallbackDays = course != null
        ? (course!.durationUnit.toLowerCase().contains('day')
            ? course!.durationValue
            : course!.durationUnit.toLowerCase().contains('week')
                ? course!.durationValue * 7
                : course!.durationValue * 30)
        : 90;

    DateTime? parsedEnd = (group != null &&
            group!.expectedEndDate.trim().isNotEmpty)
        ? DateTime.tryParse(group!.expectedEndDate.trim())
        : null;
    if (parsedEnd == null || !parsedEnd.isAfter(startDt)) {
      parsedEnd = startDt.add(Duration(days: fallbackDays > 0 ? fallbackDays : 90));
    }

    final totalDays = parsedEnd.difference(startDt).inDays.clamp(1, 1095);
    final stLower = student.status.toLowerCase();
    final isDone = stLower == 'completed' || stLower == 'placed';

    final rawElapsed = isDone
        ? totalDays
        : DateTime.now().difference(startDt).inDays.clamp(0, totalDays);
    final remaining = (totalDays - rawElapsed).clamp(0, totalDays);
    final pct = ((rawElapsed / totalDays) * 100).round().clamp(0, 100);

    final sIso = startDt.toIso8601String().substring(0, 10);
    final eIso = parsedEnd.toIso8601String().substring(0, 10);
    return (rawElapsed, remaining, totalDays, pct, sIso, eIso);
  }

  String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'S';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final nf = NumberFormat('#,##0');
    final (doneDays, remDays, totDays, dayPct, startIso, endIso) =
        _computeTrainingDays();

    final feeTotal = student.feeAmount;
    final feePaid = student.feePaid;
    final feeDue = student.feeDue;
    final feePct = feeTotal > 0
        ? ((feePaid / feeTotal) * 100).round().clamp(0, 100)
        : (feeDue <= 0 ? 100 : 0);

    final durationText = course != null
        ? '${course!.durationValue} ${course!.durationUnit}'
        : '3 Months';
    final hoursText = course != null ? '${course!.totalHours} hrs' : '390 hrs';
    final courseTitle = course?.title ?? 'CTEVT Vocational Training';
    final batchChipText = group != null
        ? 'Batch: ${group!.groupCode} • ${group!.shift}'
        : 'Batch: Unassigned';
    final emailOrAddr =
        (student.email != null && student.email!.trim().isNotEmpty)
            ? student.email!.trim()
            : ((student.currentAddress != null &&
                    student.currentAddress!.trim().isNotEmpty)
                ? student.currentAddress!.trim()
                : '${student.tgid.toLowerCase()}@globalera.edu.np');

    final sTone = ErpColors.inferTone(student.status);
    final sp = c.tone(sTone);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 560;

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: c.cardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: c.isDark ? c.borderSubtle : const Color(0xFFD8E3EE),
              width: 1.15,
            ),
            boxShadow: c.isDark
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x120F2E5A),
                      blurRadius: 18,
                      offset: Offset(0, 6),
                    ),
                  ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Sculpted Top-Left Emerald Ribbon Cap (Matches Reference)
              SizedBox(
                height: 6,
                child: CustomPaint(
                  painter: _TopEmeraldRibbonPainter(
                    trackColor:
                        c.isDark ? c.subtleSurface : const Color(0xFFF1F5F9),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ZONE 1: Portrait Photo + Identity Badges + Status/Menu + Contact
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _StudentPortraitBox(
                          photoUrl: student.photoUrl,
                          initials: _initials(student.name),
                          isDark: c.isDark,
                          onTap: onViewDetails,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Top Row: `[🎓 Student]` pill + `[● Active]` dropdown + `⋮`
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 9, vertical: 3.5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0E7C47),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.school_rounded,
                                            size: 12, color: Colors.white),
                                        SizedBox(width: 4),
                                        Text(
                                          'Student',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Spacer(),
                                  _buildStatusDropdownPill(c, sp),
                                  const SizedBox(width: 4),
                                  _buildOverflowMenu(c),
                                ],
                              ),
                              const SizedBox(height: 6),

                              // Student Name + TGID Pill
                              Wrap(
                                spacing: 7,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    student.name,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      height: 1.2,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8.5, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: c.codeBg,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: c.borderSubtle),
                                    ),
                                    child: Text(
                                      student.tgid,
                                      style: TextStyle(
                                        fontSize: 11.2,
                                        fontWeight: FontWeight.w900,
                                        color: c.textPrimary,
                                        fontFeatures: ErpTypography.tabular,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),

                              // Course Title
                              Text(
                                courseTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.8,
                                  fontWeight: FontWeight.w600,
                                  color: c.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 7),

                              // 3 Tinted Attribute Pills (`CTEVT`, `Enrolled`, `Batch: ...`)
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  _MiniAttrChip(
                                    icon: Icons.diamond_outlined,
                                    label: course?.level == 'Basic Short'
                                        ? 'Short Course'
                                        : 'CTEVT',
                                    tone: ErpTone.purple,
                                    colors: c,
                                  ),
                                  _MiniAttrChip(
                                    icon: Icons.check_circle_rounded,
                                    label: 'Enrolled',
                                    tone: ErpTone.success,
                                    colors: c,
                                  ),
                                  _MiniAttrChip(
                                    icon: Icons.calendar_month_rounded,
                                    label: batchChipText,
                                    tone: ErpTone.purple,
                                    colors: c,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Wide-screen right contact block (on narrow screens shown cleanly below)
                        if (isWide) ...[
                          Container(
                            width: 1,
                            height: 82,
                            margin: const EdgeInsets.symmetric(horizontal: 12),
                            color: c.borderSubtle,
                          ),
                          SizedBox(
                            width: 185,
                            child: _ContactInfoStack(
                              phone: student.phone,
                              emailOrAddress: emailOrAddr,
                              biometricId: student.biometricId,
                              colors: c,
                              onCall: onCall,
                            ),
                          ),
                        ],
                      ],
                    ),

                    // Mobile-portrait Contact Strip (Phone + Email/Address + Machine ID)
                    if (!isWide) ...[
                      const SizedBox(height: 10),
                      _ContactInfoInlineRow(
                        phone: student.phone,
                        emailOrAddress: emailOrAddr,
                        biometricId: student.biometricId,
                        colors: c,
                        onCall: onCall,
                      ),
                    ],

                    const SizedBox(height: 11),

                    // ZONE 2: 4-Metric Course & Batch Schedule Strip
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 10),
                      decoration: BoxDecoration(
                        color: c.subtleSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: c.borderSubtle),
                      ),
                      child: isWide
                          ? IntrinsicHeight(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _CourseMetricCell(
                                      icon: Icons.school_outlined,
                                      tone: ErpTone.info,
                                      label: 'Course Duration',
                                      value: durationText,
                                      colors: c,
                                    ),
                                  ),
                                  _vDiv(c),
                                  Expanded(
                                    child: _CourseMetricCell(
                                      icon: Icons.access_time_rounded,
                                      tone: ErpTone.info,
                                      label: 'Total Hours',
                                      value: hoursText,
                                      colors: c,
                                    ),
                                  ),
                                  _vDiv(c),
                                  Expanded(
                                    child: _CourseMetricCell(
                                      icon: Icons.groups_outlined,
                                      tone: ErpTone.purple,
                                      label: 'Batch Start',
                                      value: startIso,
                                      colors: c,
                                    ),
                                  ),
                                  _vDiv(c),
                                  Expanded(
                                    child: _CourseMetricCell(
                                      icon: Icons.tour_outlined,
                                      tone: ErpTone.purple,
                                      label: 'Expected Completion',
                                      value: endIso,
                                      colors: c,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: _CourseMetricCell(
                                        icon: Icons.school_outlined,
                                        tone: ErpTone.info,
                                        label: 'Course Duration',
                                        value: durationText,
                                        colors: c,
                                      ),
                                    ),
                                    _vDiv(c),
                                    Expanded(
                                      child: _CourseMetricCell(
                                        icon: Icons.access_time_rounded,
                                        tone: ErpTone.info,
                                        label: 'Total Hours',
                                        value: hoursText,
                                        colors: c,
                                      ),
                                    ),
                                  ],
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  child:
                                      Divider(height: 1, color: c.borderSubtle),
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _CourseMetricCell(
                                        icon: Icons.groups_outlined,
                                        tone: ErpTone.purple,
                                        label: 'Batch Start',
                                        value: startIso,
                                        colors: c,
                                      ),
                                    ),
                                    _vDiv(c),
                                    Expanded(
                                      child: _CourseMetricCell(
                                        icon: Icons.tour_outlined,
                                        tone: ErpTone.purple,
                                        label: 'Expected Completion',
                                        value: endIso,
                                        colors: c,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                    ),

                    const SizedBox(height: 11),

                    // ZONE 3: Training Progress (Days) + Fee Summary
                    if (isWide)
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              flex: 3,
                              child: _TrainingDaysProgressBox(
                                completedDays: doneDays,
                                remainingDays: remDays,
                                totalDays: totDays,
                                percent: dayPct,
                                colors: c,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: _FeeSummaryBox(
                                totalFee: feeTotal,
                                paidAmount: feePaid,
                                dueAmount: feeDue,
                                feePercent: feePct,
                                nf: nf,
                                colors: c,
                                onTap: onOpenFees,
                              ),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      _TrainingDaysProgressBox(
                        completedDays: doneDays,
                        remainingDays: remDays,
                        totalDays: totDays,
                        percent: dayPct,
                        colors: c,
                      ),
                      const SizedBox(height: 10),
                      _FeeSummaryBox(
                        totalFee: feeTotal,
                        paidAmount: feePaid,
                        dueAmount: feeDue,
                        feePercent: feePct,
                        nf: nf,
                        colors: c,
                        onTap: onOpenFees,
                      ),
                    ],

                    const SizedBox(height: 12),
                    Divider(height: 1, color: c.borderSubtle),
                    const SizedBox(height: 10),

                    // ZONE 4: Bottom Interactive Action Bar (Matches All 9 Reference Actions!)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          // 1. Solid Green `View Details` Pill
                          InkWell(
                            onTap: onViewDetails,
                            borderRadius: BorderRadius.circular(11),
                            child: Container(
                              height: 38,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 13),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0A683B),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.remove_red_eye_rounded,
                                      size: 16, color: Colors.white),
                                  SizedBox(width: 6),
                                  Text(
                                    'View Details',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.2,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),

                          // 2. `Attendance` Pill
                          _StudentActionChip(
                            icon: Icons.event_available_rounded,
                            iconColor: const Color(0xFF2563EB),
                            label: 'Attendance',
                            colors: c,
                            onTap: onOpenAttendance,
                          ),
                          const SizedBox(width: 7),

                          // 3. `Lessons` Pill
                          _StudentActionChip(
                            icon: Icons.menu_book_rounded,
                            iconColor: const Color(0xFF2563EB),
                            label: 'Lessons',
                            colors: c,
                            onTap: onOpenLessons,
                          ),

                          // 4. `Fees` Pill
                          if (onOpenFees != null) ...[
                            const SizedBox(width: 7),
                            _StudentActionChip(
                              icon: Icons.paid_outlined,
                              iconColor: const Color(0xFF1D4ED8),
                              label: 'Fees',
                              colors: c,
                              onTap: onOpenFees!,
                            ),
                          ],
                          const SizedBox(width: 7),

                          // 5. `QR ID` Pill
                          _StudentActionChip(
                            icon: Icons.qr_code_2_rounded,
                            iconColor: const Color(0xFF7C3AED),
                            label: 'QR ID',
                            colors: c,
                            onTap: onOpenQrId,
                          ),

                          Container(
                            width: 1,
                            height: 24,
                            margin: const EdgeInsets.symmetric(horizontal: 10),
                            color: c.borderStrong,
                          ),

                          // 6. Call Squircle
                          _QuickSquareBtn(
                            tooltip: 'Call Student',
                            icon: Icons.call_rounded,
                            tone: ErpTone.success,
                            colors: c,
                            onTap: onCall,
                          ),
                          const SizedBox(width: 6),

                          // 7. WhatsApp Squircle
                          _QuickSquareBtn(
                            tooltip: 'WhatsApp Student',
                            icon: Icons.chat_rounded,
                            tone: ErpTone.teal,
                            colors: c,
                            onTap: onWhatsApp,
                          ),

                          // 8. Edit Squircle
                          if (onEdit != null) ...[
                            const SizedBox(width: 6),
                            _QuickSquareBtn(
                              tooltip: 'Edit Student',
                              icon: Icons.edit_rounded,
                              tone: ErpTone.warning,
                              colors: c,
                              onTap: onEdit!,
                            ),
                          ],

                          // 9. Delete Squircle
                          if (onDelete != null) ...[
                            const SizedBox(width: 6),
                            _QuickSquareBtn(
                              tooltip: 'Delete Student',
                              icon: Icons.delete_outline_rounded,
                              tone: ErpTone.danger,
                              colors: c,
                              onTap: onDelete!,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _vDiv(ErpColors c) => Container(
        width: 1,
        height: 30,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        color: c.borderStrong.withValues(alpha: 0.6),
      );

  Widget _buildStatusDropdownPill(ErpColors c, ErpTonePalette sp) {
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: sp.softBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: sp.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7.5,
            height: 7.5,
            decoration: BoxDecoration(
              color: sp.accent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            student.status,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              color: sp.fg,
            ),
          ),
        ],
      ),
    );

    if (onStatusChanged == null || statusOptions.isEmpty) return pill;

    return PopupMenuButton<String>(
      tooltip: 'Change Student Status',
      onSelected: onStatusChanged,
      itemBuilder: (_) => statusOptions
          .map(
            (st) => PopupMenuItem<String>(
              value: st,
              child: Text(st,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          )
          .toList(),
      child: pill,
    );
  }

  Widget _buildOverflowMenu(ErpColors c) {
    return PopupMenuButton<String>(
      tooltip: 'More Options',
      padding: EdgeInsets.zero,
      onSelected: (val) {
        if (val == 'view') onViewDetails();
        if (val == 'att') onOpenAttendance();
        if (val == 'les') onOpenLessons();
        if (val == 'fee') onOpenFees?.call();
        if (val == 'qr') onOpenQrId();
        if (val == 'edit') onEdit?.call();
        if (val == 'del') onDelete?.call();
      },
      itemBuilder: (_) => [
        const PopupMenuItem(value: 'view', child: Text('View 360° Profile')),
        const PopupMenuItem(value: 'att', child: Text('Attendance History')),
        const PopupMenuItem(value: 'les', child: Text('Syllabus & Mastery')),
        if (onOpenFees != null)
          const PopupMenuItem(
              value: 'fee', child: Text('Fee Ledger & Collect')),
        const PopupMenuItem(value: 'qr', child: Text('Digital QR ID Card')),
        if (onEdit != null)
          const PopupMenuItem(value: 'edit', child: Text('Edit Student')),
        if (onDelete != null)
          const PopupMenuItem(
            value: 'del',
            child:
                Text('Delete Student', style: TextStyle(color: Color(0xFFE11D48))),
          ),
      ],
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: c.subtleSurface,
          shape: BoxShape.circle,
          border: Border.all(color: c.borderSubtle),
        ),
        alignment: Alignment.center,
        child: Icon(Icons.more_vert_rounded, size: 17, color: c.textSecondary),
      ),
    );
  }
}

class _TopEmeraldRibbonPainter extends CustomPainter {
  final Color trackColor;
  const _TopEmeraldRibbonPainter({required this.trackColor});

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = trackColor;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final greenPaint = Paint()
      ..color = const Color(0xFF0E8F52)
      ..style = PaintingStyle.fill;
    final capEnd = size.width * 0.56;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(capEnd, 0)
      ..quadraticBezierTo(capEnd - 6, size.height, capEnd - 18, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, greenPaint);
  }

  @override
  bool shouldRepaint(covariant _TopEmeraldRibbonPainter oldDelegate) =>
      oldDelegate.trackColor != trackColor;
}

class _StudentPortraitBox extends StatelessWidget {
  final String? photoUrl;
  final String initials;
  final bool isDark;
  final VoidCallback onTap;

  const _StudentPortraitBox({
    required this.photoUrl,
    required this.initials,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoUrl != null &&
        photoUrl!.trim().isNotEmpty &&
        photoUrl!.trim().startsWith('http');

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 78,
        height: 94,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFEAF0F6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFD5E1EE),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasPhoto)
              Image.network(
                photoUrl!.trim(),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _AvatarFallback(
                  initials: initials,
                  isDark: isDark,
                ),
              )
            else
              _AvatarFallback(initials: initials, isDark: isDark),

            // Signature Emerald Corner Ribbon Sweep at Bottom of Portrait
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 18,
              child: CustomPaint(painter: _PortraitCornerSweepPainter()),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  final String initials;
  final bool isDark;
  const _AvatarFallback({required this.initials, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF1E3A8A), Color(0xFF0F2E5A)]
              : const [Color(0xFFDBEAFE), Color(0xFFE2E8F0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 21,
            backgroundColor: const Color(0xFF0F2E5A),
            child: Text(
              initials,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 15.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PortraitCornerSweepPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p1 = Paint()..color = const Color(0xFF10B981).withValues(alpha: 0.55);
    final path1 = Path()
      ..moveTo(0, size.height * 0.35)
      ..quadraticBezierTo(
          size.width * 0.5, size.height * 1.1, size.width, size.height * 0.2)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path1, p1);

    final p2 = Paint()..color = const Color(0xFF0D8A4E);
    final path2 = Path()
      ..moveTo(0, size.height * 0.55)
      ..quadraticBezierTo(
          size.width * 0.45, size.height * 1.15, size.width, size.height * 0.45)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path2, p2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MiniAttrChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final ErpTone tone;
  final ErpColors colors;

  const _MiniAttrChip({
    required this.icon,
    required this.label,
    required this.tone,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final p = colors.tone(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: p.softBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: p.fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: p.fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactInfoStack extends StatelessWidget {
  final String phone;
  final String emailOrAddress;
  final String? biometricId;
  final ErpColors colors;
  final VoidCallback onCall;

  const _ContactInfoStack({
    required this.phone,
    required this.emailOrAddress,
    required this.biometricId,
    required this.colors,
    required this.onCall,
  });

  @override
  Widget build(BuildContext context) {
    final sp = colors.tone(ErpTone.success);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        InkWell(
          onTap: onCall,
          borderRadius: BorderRadius.circular(8),
          child: Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: sp.softBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.call_rounded, size: 14, color: sp.fg),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  phone,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: colors.textPrimary,
                    fontFeatures: ErpTypography.tabular,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: sp.softBg,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.mail_outline_rounded, size: 14, color: sp.fg),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                emailOrAddress,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ContactInfoInlineRow extends StatelessWidget {
  final String phone;
  final String emailOrAddress;
  final String? biometricId;
  final ErpColors colors;
  final VoidCallback onCall;

  const _ContactInfoInlineRow({
    required this.phone,
    required this.emailOrAddress,
    required this.biometricId,
    required this.colors,
    required this.onCall,
  });

  @override
  Widget build(BuildContext context) {
    final sp = colors.tone(ErpTone.success);
    final bp = colors.tone(ErpTone.info);
    return Row(
      children: [
        InkWell(
          onTap: onCall,
          borderRadius: BorderRadius.circular(999),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: sp.softBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.call_rounded, size: 13, color: sp.fg),
              ),
              const SizedBox(width: 6),
              Text(
                phone,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: colors.textPrimary,
                  fontFeatures: ErpTypography.tabular,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: sp.softBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.mail_outline_rounded, size: 13, color: sp.fg),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  emailOrAddress,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (biometricId != null && biometricId!.trim().isNotEmpty) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
            decoration: BoxDecoration(
              color: bp.softBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '#${biometricId!.trim()}',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                color: bp.fg,
                fontFeatures: ErpTypography.tabular,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _CourseMetricCell extends StatelessWidget {
  final IconData icon;
  final ErpTone tone;
  final String label;
  final String value;
  final ErpColors colors;

  const _CourseMetricCell({
    required this.icon,
    required this.tone,
    required this.label,
    required this.value,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final p = colors.tone(tone);
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: p.softBg,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 16, color: p.fg),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.6,
                  fontWeight: FontWeight.w600,
                  color: colors.textMuted,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.8,
                  fontWeight: FontWeight.w900,
                  color: colors.textPrimary,
                  fontFeatures: ErpTypography.tabular,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TrainingDaysProgressBox extends StatelessWidget {
  final int completedDays;
  final int remainingDays;
  final int totalDays;
  final int percent;
  final ErpColors colors;

  const _TrainingDaysProgressBox({
    required this.completedDays,
    required this.remainingDays,
    required this.totalDays,
    required this.percent,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final sp = colors.tone(ErpTone.success);
    final wp = colors.tone(ErpTone.warning);
    final ip = colors.tone(ErpTone.info);

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBg,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: colors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Soft Mint Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8.5),
            decoration: BoxDecoration(
              color: sp.softBg.withValues(alpha: colors.isDark ? 0.6 : 0.75),
              border: Border(bottom: BorderSide(color: sp.border)),
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_month_rounded, size: 17, color: sp.fg),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Training Progress (Days)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: colors.cardBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: sp.border),
                  ),
                  child: Text(
                    '$percent% Completed',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: sp.fg,
                      fontFeatures: ErpTypography.tabular,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Big `36 / 90 Days` Display
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$completedDays',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          color: sp.accent,
                          fontFeatures: ErpTypography.tabular,
                        ),
                      ),
                      TextSpan(
                        text: ' / $totalDays Days',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: colors.textPrimary,
                          fontFeatures: ErpTypography.tabular,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Thick Emerald Progress Bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (percent / 100).clamp(0.0, 1.0),
                    minHeight: 10,
                    backgroundColor: colors.isDark
                        ? colors.borderSubtle
                        : const Color(0xFFDCE4EE),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF0E9453),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // 3 Pastel Stat Mini-Boxes (`Completed`, `Remaining`, `Total`)
                Row(
                  children: [
                    Expanded(
                      child: _DayStatMiniBox(
                        icon: Icons.event_available_rounded,
                        count: '$completedDays',
                        label: 'Days Completed',
                        palette: sp,
                        colors: colors,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: _DayStatMiniBox(
                        icon: Icons.hourglass_bottom_rounded,
                        count: '$remainingDays',
                        label: 'Days Remaining',
                        palette: wp,
                        colors: colors,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: _DayStatMiniBox(
                        icon: Icons.date_range_rounded,
                        count: '$totalDays',
                        label: 'Total Days',
                        palette: ip,
                        colors: colors,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DayStatMiniBox extends StatelessWidget {
  final IconData icon;
  final String count;
  final String label;
  final ErpTonePalette palette;
  final ErpColors colors;

  const _DayStatMiniBox({
    required this.icon,
    required this.count,
    required this.label,
    required this.palette,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: palette.softBg,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: palette.accent),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  count,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: colors.textPrimary,
                    fontFeatures: ErpTypography.tabular,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.2,
              fontWeight: FontWeight.w700,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeeSummaryBox extends StatelessWidget {
  final double totalFee;
  final double paidAmount;
  final double dueAmount;
  final int feePercent;
  final NumberFormat nf;
  final ErpColors colors;
  final VoidCallback? onTap;

  const _FeeSummaryBox({
    required this.totalFee,
    required this.paidAmount,
    required this.dueAmount,
    required this.feePercent,
    required this.nf,
    required this.colors,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final vp = colors.tone(ErpTone.purple);
    final sp = colors.tone(ErpTone.success);
    final dp = colors.tone(ErpTone.danger);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        decoration: BoxDecoration(
          color: colors.cardBg,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: colors.borderSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8.5),
              decoration: BoxDecoration(
                color: vp.softBg,
                border: Border(bottom: BorderSide(color: vp.border)),
              ),
              child: Row(
                children: [
                  Icon(Icons.paid_outlined, size: 17, color: vp.fg),
                  const SizedBox(width: 7),
                  Text(
                    'Fee Summary',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: vp.fg,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  _feeRow('Total Fee', 'Rs. ${nf.format(totalFee)}',
                      colors.textPrimary, colors),
                  Divider(height: 13, color: colors.borderSubtle),
                  _feeRow('Paid Amount', 'Rs. ${nf.format(paidAmount)}',
                      sp.accent, colors),
                  Divider(height: 13, color: colors.borderSubtle),
                  _feeRow(
                    'Due Amount',
                    'Rs. ${nf.format(dueAmount)}',
                    dueAmount > 0 ? dp.accent : sp.accent,
                    colors,
                  ),
                  Divider(height: 13, color: colors.borderSubtle),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Fee Paid',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colors.textSecondary,
                        ),
                      ),
                      Text(
                        '$feePercent%',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: colors.textPrimary,
                          fontFeatures: ErpTypography.tabular,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: (feePercent / 100).clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: colors.isDark
                          ? colors.borderSubtle
                          : const Color(0xFFE2E8F0),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        dueAmount > 0 ? vp.accent : sp.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _feeRow(
      String label, String val, Color valColor, ErpColors c) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: c.textSecondary,
          ),
        ),
        Text(
          val,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: valColor,
            fontFeatures: ErpTypography.tabular,
          ),
        ),
      ],
    );
  }
}

class _StudentActionChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final ErpColors colors;
  final VoidCallback onTap;

  const _StudentActionChip({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: colors.subtleSurface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: colors.borderStrong),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15.5, color: iconColor),
            const SizedBox(width: 5.5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickSquareBtn extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final ErpTone tone;
  final ErpColors colors;
  final VoidCallback onTap;

  const _QuickSquareBtn({
    required this.tooltip,
    required this.icon,
    required this.tone,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = colors.tone(tone);
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: p.softBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.border),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 17.5, color: p.fg),
          ),
        ),
      ),
    );
  }
}

/// ============================================================================
/// LIVE INTERACTIVE SUB-SHEETS FOR THE STUDENT CARD BUTTONS:
/// 1) Student Attendance History Sheet (`[📅 Attendance]`)
/// 2) Student Course Lessons & Competency Mastery Sheet (`[📖 Lessons]`)
/// 3) Student Fee Ledger & Quick Installment Collect Sheet (`[🪙 Fees]`)
/// 4) Student Digital QR / Verification ID Card Dialog (`[🏁 QR ID]`)
/// ============================================================================
class StudentQuickSheets {
  static Future<void> showAttendanceHistory(
    BuildContext context, {
    required AppSettings settings,
    required StudentModel student,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final c = ErpColors.of(ctx);
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          builder: (_, scrollCtrl) => FutureBuilder<List<AttendanceModel>>(
            future: settings.api.fetchStudentAttendance(student.id),
            builder: (_, snap) {
              final list = snap.data ?? const <AttendanceModel>[];
              final p = list.where((a) => a.status == 'present').length;
              final l = list.where((a) => a.status == 'late').length;
              final a = list.where((x) => x.status == 'absent').length;
              final pct =
                  list.isEmpty ? 100.0 : ((p + l * 0.5) / list.length) * 100;

              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${student.name} • Attendance',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: c.textPrimary,
                                ),
                              ),
                              Text(
                                '${student.tgid} • CTEVT 80% Eligibility Tracker',
                                style: TextStyle(
                                    fontSize: 12, color: c.textMuted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ErpKpiStrip(
                      padding: EdgeInsets.zero,
                      items: [
                        ErpKpiItem(
                          label: 'Rate',
                          value: '${pct.toStringAsFixed(0)}%',
                          icon: Icons.fact_check_rounded,
                          tone: pct >= 80 ? ErpTone.success : ErpTone.warning,
                        ),
                        ErpKpiItem(
                          label: 'Present',
                          value: '$p (L:$l)',
                          icon: Icons.check_circle_outline_rounded,
                          tone: ErpTone.success,
                        ),
                        ErpKpiItem(
                          label: 'Absent',
                          value: '$a',
                          icon: Icons.cancel_outlined,
                          tone: ErpTone.danger,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: !snap.hasData
                          ? const Center(child: CircularProgressIndicator())
                          : list.isEmpty
                              ? const ErpEmptyState(
                                  icon: Icons.event_busy_outlined,
                                  title: 'No Attendance Logged Yet',
                                  subtitle:
                                      'Daily batch attendance and biometric punches for this student appear here.',
                                )
                              : ListView.builder(
                                  controller: scrollCtrl,
                                  itemCount: list.length,
                                  itemBuilder: (_, idx) {
                                    final row = list[idx];
                                    final bs =
                                        NepaliDateHelper.toBsShort(row.date);
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 13, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: c.subtleSurface,
                                        borderRadius:
                                            BorderRadius.circular(12),
                                        border:
                                            Border.all(color: c.borderSubtle),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '$bs BS (${row.date})',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    color: c.textPrimary,
                                                  ),
                                                ),
                                                if (row.remarks != null &&
                                                    row.remarks!.isNotEmpty)
                                                  Text(
                                                    row.remarks!,
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      color: c.textMuted,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          ErpStatusBadge(
                                              label: row.status.toUpperCase()),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  static Future<void> showLessonsAndSyllabus(
    BuildContext context, {
    required AppSettings settings,
    required StudentModel student,
    required CourseModel? course,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final c = ErpColors.of(ctx);
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          builder: (_, scrollCtrl) => FutureBuilder(
            future: Future.wait([
              settings.api.fetchSyllabi(),
              settings.api.fetchEvaluations(),
            ]),
            builder: (_, snap) {
              final allSyl =
                  snap.hasData ? snap.data![0] as List<SyllabusModel> : <SyllabusModel>[];
              final allEv = snap.hasData
                  ? snap.data![1] as List<EvaluationModel>
                  : <EvaluationModel>[];
              final units = (course == null
                      ? allSyl
                      : allSyl.where((s) => s.courseId == course.id).toList())
                ..sort((a, b) => a.unitNo.compareTo(b.unitNo));
              final myEvals =
                  allEv.where((e) => e.studentId == student.id).toList();

              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${student.name} • Lessons & Units',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: c.textPrimary,
                                ),
                              ),
                              Text(
                                course?.title ?? 'CTEVT Course Curriculum',
                                style: TextStyle(
                                    fontSize: 12, color: c.textMuted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: !snap.hasData
                          ? const Center(child: CircularProgressIndicator())
                          : units.isEmpty
                              ? const ErpEmptyState(
                                  icon: Icons.menu_book_outlined,
                                  title: 'No Syllabus Units Assigned',
                                  subtitle:
                                      'Add units in Work Plan & CTEVT Syllabus for this course.',
                                )
                              : ListView.builder(
                                  controller: scrollCtrl,
                                  itemCount: units.length,
                                  itemBuilder: (_, idx) {
                                    final u = units[idx];
                                    final ev = myEvals
                                        .where((e) => e.syllabusId == u.id)
                                        .firstOrNull;
                                    final mastered = ev?.mastered == true;
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 9),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: c.subtleSurface,
                                        borderRadius:
                                            BorderRadius.circular(13),
                                        border:
                                            Border.all(color: c.borderSubtle),
                                      ),
                                      child: Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 18,
                                            backgroundColor:
                                                const Color(0xFF6D28D9),
                                            child: Text(
                                              'U${u.unitNo}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  u.title,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    color: c.textPrimary,
                                                  ),
                                                ),
                                                Text(
                                                  ev != null
                                                      ? 'Theory ${ev.theoryMarks.toStringAsFixed(0)}/20 • Practical ${ev.practicalMarks.toStringAsFixed(0)}/80 • Total ${ev.totalMarks.toStringAsFixed(0)}%'
                                                      : 'Theory ${u.theoryHours}h • Practical ${u.practicalHours}h (${u.totalHours}h)',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    color: c.textMuted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          ErpStatusBadge(
                                            label: ev != null
                                                ? '${ev.grade} (${ev.totalMarks.toStringAsFixed(0)}%)'
                                                : (mastered
                                                    ? 'Competent ✓'
                                                    : 'In Progress'),
                                            tone: mastered
                                                ? ErpTone.success
                                                : ErpTone.info,
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  static Future<void> showStudentFeeLedger(
    BuildContext context, {
    required AppSettings settings,
    required StudentModel student,
    required VoidCallback onChanged,
  }) async {
    final nf = NumberFormat('#,##0');
    final amtCtrl = TextEditingController(
      text: student.feeDue > 0 ? student.feeDue.toStringAsFixed(0) : '',
    );
    String method = 'Cash';
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final c = ErpColors.of(ctx);
          return Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 14,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 18,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${student.name} • Fee Ledger',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: c.textPrimary,
                              ),
                            ),
                            Text(
                              'Total: Rs. ${nf.format(student.feeAmount)} • Paid: Rs. ${nf.format(student.feePaid)} • Due: Rs. ${nf.format(student.feeDue)}',
                              style:
                                  TextStyle(fontSize: 12, color: c.textMuted),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: amtCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Collect Installment (Rs.) *',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: method,
                          decoration:
                              const InputDecoration(labelText: 'Method'),
                          items: [
                            'Cash',
                            'eSewa / Fonepay',
                            'Bank Transfer',
                            'Cheque'
                          ]
                              .map((m) =>
                                  DropdownMenuItem(value: m, child: Text(m)))
                              .toList(),
                          onChanged: (v) =>
                              setSheet(() => method = v ?? 'Cash'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0A683B),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: saving
                        ? null
                        : () async {
                            final amt =
                                double.tryParse(amtCtrl.text.trim()) ?? 0;
                            if (amt <= 0) return;
                            setSheet(() => saving = true);
                            final now = DateTime.now();
                            final receipt = PaymentModel(
                              id: 'PAY-${now.millisecondsSinceEpoch}',
                              receiptNo:
                                  'RCP-${now.millisecondsSinceEpoch % 100000}',
                              studentId: student.id,
                              groupId: student.groupId,
                              amount: amt,
                              netAmount: amt,
                              paymentDate:
                                  now.toIso8601String().substring(0, 10),
                              paymentMethod: method,
                            );
                            await settings.api.addPayment(receipt);
                            await settings.api.upsertStudent(StudentModel(
                              id: student.id,
                              organizationId: student.organizationId,
                              groupId: student.groupId,
                              tgid: student.tgid,
                              name: student.name,
                              phone: student.phone,
                              email: student.email,
                              biometricId: student.biometricId,
                              gender: student.gender,
                              dateOfBirth: student.dateOfBirth,
                              currentAddress: student.currentAddress,
                              fatherName: student.fatherName,
                              guardianContact: student.guardianContact,
                              feeAmount: student.feeAmount,
                              feePaid: student.feePaid + amt,
                              admissionDate: student.admissionDate,
                              photoUrl: student.photoUrl,
                              status: student.status,
                            ));
                            if (ctx.mounted) Navigator.pop(ctx);
                            onChanged();
                          },
                    icon: const Icon(Icons.receipt_long_rounded),
                    label:
                        Text(saving ? 'Saving Receipt...' : 'Save Fee Receipt'),
                  ),
                  const SizedBox(height: 14),
                  FutureBuilder<List<PaymentModel>>(
                    future: settings.api.fetchPayments(),
                    builder: (_, snap) {
                      if (!snap.hasData) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final mine = snap.data!
                          .where((p) => p.studentId == student.id)
                          .toList();
                      if (mine.isEmpty) {
                        return Text(
                          'No previous fee receipts recorded for ${student.name}.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12.5, color: c.textMuted),
                        );
                      }
                      return ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 220),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: mine.length,
                          itemBuilder: (_, idx) {
                            final p = mine[idx];
                            final bs =
                                NepaliDateHelper.toBsShort(p.paymentDate);
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.receipt_long_rounded,
                                  color: Color(0xFF0A683B)),
                              title: Text(
                                  '${p.receiptNo} • Rs. ${nf.format(p.netAmount)}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800)),
                              subtitle: Text('$bs BS • ${p.paymentMethod}'),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static Future<void> showDigitalQrIdDialog(
    BuildContext context, {
    required StudentModel student,
    required CourseModel? course,
    required TrainingGroupModel? group,
  }) async {
    final verifyUrl = 'https://globalera.com.np/?verify=${student.tgid}';
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: EdgeInsets.zero,
        content: Container(
          width: 330,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF0F2E5A), Color(0xFF0E7C47)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      'PRABIDHIK SCHOOL • GLOBAL ERA',
                      style: TextStyle(
                        color: Color(0xFFFCD34D),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.qr_code_2_rounded,
                        size: 96,
                        color: Color(0xFF0F2E5A),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      student.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      student.tgid,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Course: ${course?.title ?? 'CTEVT Program'}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Batch: ${group != null ? '${group.groupCode} (Shift ${group.shift})' : 'Unassigned'}',
                    ),
                    if (student.biometricId != null &&
                        student.biometricId!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text('Biometric ID: #${student.biometricId}'),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await Clipboard.setData(
                                  ClipboardData(text: verifyUrl));
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(
                                      content: Text('Verification ID link copied!')),
                                );
                              }
                            },
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text('Copy ID Link'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
