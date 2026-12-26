import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/erp_tokens.dart';
import 'erp_entity_card.dart';

/// ============================================================================
/// 1. WORK PLAN / DAILY LOG / SYLLABUS RIBBON SESSION CARD (Matches Reference #3)
///    - Top sculpted accent cap
///    - Date + Day | `🕒 X hrs` pill | Interactive 1-tap Status pill (`Pending ▾`)
///    - Signature `[📚 Unit X]` left ribbon attached to `Unit / Topic Title`
///    - Two distinct color-coded split rows:
///        * Soft Violet `[📖 Theory | ...]`
///        * Soft Emerald `[🛠 Practical | ...]`
///    - Footer: `[Session / Meta Pill]` | `Unit Hours` | `[👁] [✎] [🗑]` squircles
/// ============================================================================
class ErpWorkPlanCard extends StatelessWidget {
  final String dateTitle;
  final String daySubtitle;
  final String hoursLabel;
  final String statusLabel;
  final ErpTone? statusTone;
  final List<String> statusOptions;
  final ValueChanged<String>? onStatusChanged;
  final String ribbonBadge;
  final IconData ribbonIcon;
  final String unitTitle;
  final String primaryStripLabel;
  final IconData primaryStripIcon;
  final String primaryStripText;
  final ErpTone primaryStripTone;
  final String secondaryStripLabel;
  final IconData secondaryStripIcon;
  final String secondaryStripText;
  final ErpTone secondaryStripTone;
  final String footerPillText;
  final String? footerMetricLabel;
  final String? footerMetricValue;
  final VoidCallback? onView;
  final VoidCallback? onEdit;
  final VoidCallback? onDuplicate;
  final VoidCallback? onDelete;

  const ErpWorkPlanCard({
    super.key,
    required this.dateTitle,
    required this.daySubtitle,
    required this.hoursLabel,
    required this.statusLabel,
    this.statusTone,
    this.statusOptions = const [],
    this.onStatusChanged,
    required this.ribbonBadge,
    this.ribbonIcon = Icons.layers_rounded,
    required this.unitTitle,
    this.primaryStripLabel = 'Theory',
    this.primaryStripIcon = Icons.menu_book_rounded,
    required this.primaryStripText,
    this.primaryStripTone = ErpTone.purple,
    this.secondaryStripLabel = 'Practical',
    this.secondaryStripIcon = Icons.handyman_rounded,
    required this.secondaryStripText,
    this.secondaryStripTone = ErpTone.success,
    required this.footerPillText,
    this.footerMetricLabel,
    this.footerMetricValue,
    this.onView,
    this.onEdit,
    this.onDuplicate,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final sTone = statusTone ?? ErpColors.inferTone(statusLabel);
    final sp = c.tone(sTone);
    final vp = c.tone(ErpTone.purple);
    final p1 = c.tone(primaryStripTone);
    final p2 = c.tone(secondaryStripTone);

    final statusChip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: sp.softBg,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: sp.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ErpColors.inferStatusIcon(statusLabel), size: 14, color: sp.fg),
          const SizedBox(width: 5),
          Text(
            statusLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: sp.fg,
            ),
          ),
          if (statusOptions.isNotEmpty && onStatusChanged != null) ...[
            const SizedBox(width: 2),
            Icon(Icons.arrow_drop_down_rounded, size: 18, color: sp.fg),
          ],
        ],
      ),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.borderSubtle),
        boxShadow: c.isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x123B1D8F),
                  blurRadius: 16,
                  offset: Offset(0, 5),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Sculpted Accent Cap
          Container(
            height: 5,
            decoration: BoxDecoration(
              color: c.isDark ? vp.accent : const Color(0xFF6D28D9),
            ),
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onView,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Header Row: Calendar Squircle + Date/Day | Hours Pill | Interactive Status
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: vp.softBg,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: vp.border),
                          ),
                          child: Icon(Icons.calendar_month_rounded,
                              size: 20, color: vp.accent),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dateTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w900,
                                  color: c.textPrimary,
                                  fontFeatures: ErpTypography.tabular,
                                ),
                              ),
                              Text(
                                daySubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: c.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 5),
                          decoration: BoxDecoration(
                            color: vp.softBg,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: vp.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.access_time_rounded,
                                  size: 13.5, color: vp.fg),
                              const SizedBox(width: 4),
                              Text(
                                hoursLabel,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                  color: vp.fg,
                                  fontFeatures: ErpTypography.tabular,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (statusOptions.isNotEmpty && onStatusChanged != null)
                          PopupMenuButton<String>(
                            tooltip: 'Change Status',
                            onSelected: onStatusChanged,
                            itemBuilder: (_) => statusOptions
                                .map((st) => PopupMenuItem<String>(
                                      value: st,
                                      child: Text(st,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                    ))
                                .toList(),
                            child: statusChip,
                          )
                        else
                          statusChip,
                      ],
                    ),

                    const SizedBox(height: 12),

                    // 2. Signature Unit Ribbon Bar (`[📚 Unit 1]  Unit Title`)
                    Container(
                      decoration: BoxDecoration(
                        color: c.subtleSurface,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: c.borderStrong),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 9),
                              decoration: BoxDecoration(
                                color: c.isDark
                                    ? vp.softBg
                                    : const Color(0xFF6D28D9),
                                borderRadius: const BorderRadius.horizontal(
                                  right: Radius.circular(12),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    ribbonIcon,
                                    size: 15,
                                    color:
                                        c.isDark ? vp.fg : Colors.white,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    ribbonBadge,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w900,
                                      color: c.isDark ? vp.fg : Colors.white,
                                      fontFeatures: ErpTypography.tabular,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 9),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    unitTitle,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.8,
                                      fontWeight: FontWeight.w900,
                                      height: 1.28,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // 3. Color-Coded Theory / Primary Strip
                    if (primaryStripText.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _ColoredSplitStrip(
                        label: primaryStripLabel,
                        icon: primaryStripIcon,
                        text: primaryStripText.trim(),
                        palette: p1,
                        colors: c,
                      ),
                    ],

                    // 4. Color-Coded Practical / Secondary Strip
                    if (secondaryStripText.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _ColoredSplitStrip(
                        label: secondaryStripLabel,
                        icon: secondaryStripIcon,
                        text: secondaryStripText.trim(),
                        palette: p2,
                        colors: c,
                      ),
                    ],

                    const SizedBox(height: 11),
                    Divider(height: 1, color: c.borderSubtle),
                    const SizedBox(height: 10),

                    // 5. Footer: Session Pill | Unit Hours | Soft-Tinted Action Squircles
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: vp.softBg,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: vp.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.layers_outlined,
                                  size: 14, color: vp.fg),
                              const SizedBox(width: 5),
                              Text(
                                footerPillText,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: vp.fg,
                                  fontFeatures: ErpTypography.tabular,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (footerMetricLabel != null &&
                            footerMetricValue != null) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '$footerMetricLabel: ',
                                    style: TextStyle(
                                      fontSize: 11.8,
                                      fontWeight: FontWeight.w600,
                                      color: c.textMuted,
                                    ),
                                  ),
                                  TextSpan(
                                    text: footerMetricValue,
                                    style: TextStyle(
                                      fontSize: 12.4,
                                      fontWeight: FontWeight.w900,
                                      color: vp.fg,
                                      fontFeatures: ErpTypography.tabular,
                                    ),
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ] else
                          const Spacer(),
                        if (onView != null)
                          _TintedActionSquircle(
                            tooltip: 'View Full 360° Details',
                            icon: Icons.remove_red_eye_outlined,
                            tone: ErpTone.info,
                            colors: c,
                            onTap: onView!,
                          ),
                        if (onDuplicate != null) ...[
                          const SizedBox(width: 6),
                          _TintedActionSquircle(
                            tooltip: 'Duplicate',
                            icon: Icons.copy_all_rounded,
                            tone: ErpTone.teal,
                            colors: c,
                            onTap: onDuplicate!,
                          ),
                        ],
                        if (onEdit != null) ...[
                          const SizedBox(width: 6),
                          _TintedActionSquircle(
                            tooltip: 'Edit',
                            icon: Icons.edit_outlined,
                            tone: ErpTone.purple,
                            colors: c,
                            onTap: onEdit!,
                          ),
                        ],
                        if (onDelete != null) ...[
                          const SizedBox(width: 6),
                          _TintedActionSquircle(
                            tooltip: 'Delete',
                            icon: Icons.delete_outline_rounded,
                            tone: ErpTone.danger,
                            colors: c,
                            onTap: onDelete!,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ColoredSplitStrip extends StatelessWidget {
  final String label;
  final IconData icon;
  final String text;
  final ErpTonePalette palette;
  final ErpColors colors;

  const _ColoredSplitStrip({
    required this.label,
    required this.icon,
    required this.text,
    required this.palette,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: palette.softBg.withValues(alpha: colors.isDark ? 0.7 : 0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.border),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 92,
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: palette.softBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: palette.border),
                    ),
                    child: Icon(icon, size: 15, color: palette.fg),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: palette.fg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 1.2,
              margin: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              color: palette.border,
            ),
            Expanded(
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.6,
                  height: 1.38,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TintedActionSquircle extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final ErpTone tone;
  final ErpColors colors;
  final VoidCallback onTap;

  const _TintedActionSquircle({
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
            width: 38,
            height: 36,
            decoration: BoxDecoration(
              color: p.softBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.border),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: p.fg),
          ),
        ),
      ),
    );
  }
}

/// ============================================================================
/// 2. CTEVT 4-STEP LESSON PLAN & EVALUATION CARD (Matches Reference #2)
///    - Top Curved Banner Header (`📋 CTEVT Lesson Plan` + `🔗 Linked ✓` + `⋮`)
///    - Prominent Objective Statement with `4px` Vertical Accent Bar
///    - Course & Plan Type Tinted Capsule Pills
///    - Metadata Row: `📅 Session BS` | `🕒 Duration` | `Shift Pill`
///    - Side-by-Side Tinted Split Boxes (`Methodology` Blue | `Assessment` Green)
///    - Stacked Chevron Detail Rows (`🛠 Materials & Aids ›` | `📖 Homework ›`)
///    - Bottom Action Bar: `[👁 View] [✎ Edit] [❐ Duplicate] | [🗑 Delete]`
/// ============================================================================
class ErpLessonPlanCard extends StatelessWidget {
  final String headerTitle;
  final String headerSubtitle;
  final IconData headerIcon;
  final String badgeLabel;
  final ErpTone badgeTone;
  final String objectiveText;
  final String primaryTag;
  final IconData primaryTagIcon;
  final String secondaryTag;
  final String metaLeft;
  final String metaMiddle;
  final String? metaRightPill;
  final String box1Label;
  final String box1Value;
  final IconData box1Icon;
  final ErpTone box1Tone;
  final String box2Label;
  final String box2Value;
  final IconData box2Icon;
  final ErpTone box2Tone;
  final String? row1Title;
  final String? row1Subtitle;
  final IconData row1Icon;
  final String? row2Title;
  final String? row2Subtitle;
  final IconData row2Icon;
  final VoidCallback? onView;
  final VoidCallback? onEdit;
  final VoidCallback? onDuplicate;
  final VoidCallback? onDelete;

  const ErpLessonPlanCard({
    super.key,
    this.headerTitle = 'CTEVT Lesson Plan',
    this.headerSubtitle = '4-Step Instructional Plan',
    this.headerIcon = Icons.assignment_rounded,
    required this.badgeLabel,
    this.badgeTone = ErpTone.success,
    required this.objectiveText,
    required this.primaryTag,
    this.primaryTagIcon = Icons.school_rounded,
    this.secondaryTag = '4-Step Plan',
    required this.metaLeft,
    required this.metaMiddle,
    this.metaRightPill,
    this.box1Label = 'Methodology',
    required this.box1Value,
    this.box1Icon = Icons.co_present_rounded,
    this.box1Tone = ErpTone.info,
    this.box2Label = 'Assessment',
    required this.box2Value,
    this.box2Icon = Icons.fact_check_outlined,
    this.box2Tone = ErpTone.success,
    this.row1Title,
    this.row1Subtitle,
    this.row1Icon = Icons.handyman_outlined,
    this.row2Title,
    this.row2Subtitle,
    this.row2Icon = Icons.menu_book_outlined,
    this.onView,
    this.onEdit,
    this.onDuplicate,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final vp = c.tone(ErpTone.purple);
    final wp = c.tone(ErpTone.warning);
    final bp = c.tone(badgeTone);
    final b1 = c.tone(box1Tone);
    final b2 = c.tone(box2Tone);

    final hasRow1 = row1Subtitle != null && row1Subtitle!.trim().isNotEmpty;
    final hasRow2 = row2Subtitle != null && row2Subtitle!.trim().isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.borderSubtle),
        boxShadow: c.isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x143B1D8F),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Top Curved Banner Header
          Container(
            padding: const EdgeInsets.fromLTRB(14, 11, 8, 11),
            decoration: BoxDecoration(
              color: c.isDark
                  ? vp.softBg
                  : const Color(0xFFF5F3FF),
              border: Border(bottom: BorderSide(color: c.borderSubtle)),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFF6D28D9),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(headerIcon, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        headerTitle,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: c.textPrimary,
                        ),
                      ),
                      Text(
                        headerSubtitle,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: c.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: bp.softBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: bp.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.link_rounded, size: 14, color: bp.fg),
                      const SizedBox(width: 4),
                      Text(
                        badgeLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: bp.fg,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert_rounded,
                      size: 20, color: c.textMuted),
                  onSelected: (v) {
                    if (v == 'view') onView?.call();
                    if (v == 'edit') onEdit?.call();
                    if (v == 'dup') onDuplicate?.call();
                    if (v == 'del') onDelete?.call();
                  },
                  itemBuilder: (_) => [
                    if (onView != null)
                      const PopupMenuItem(
                          value: 'view', child: Text('View Step 1–4 Detail')),
                    if (onEdit != null)
                      const PopupMenuItem(
                          value: 'edit', child: Text('Edit Plan')),
                    if (onDuplicate != null)
                      const PopupMenuItem(
                          value: 'dup', child: Text('Duplicate Plan')),
                    if (onDelete != null)
                      const PopupMenuItem(
                        value: 'del',
                        child: Text('Delete',
                            style: TextStyle(color: Color(0xFFE11D48))),
                      ),
                  ],
                ),
              ],
            ),
          ),

          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onView,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(15, 13, 15, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 2. Bold Objective Statement with 4px Vertical Accent Bar
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            width: 4,
                            decoration: BoxDecoration(
                              color: const Color(0xFF7C3AED),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Text(
                              objectiveText,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                height: 1.34,
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 11),

                    // 3. Soft Tinted Pill Chips Row
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 5.5),
                          decoration: BoxDecoration(
                            color: wp.softBg,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: wp.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(primaryTagIcon, size: 14, color: wp.fg),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  primaryTag,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.8,
                                    fontWeight: FontWeight.w800,
                                    color: wp.fg,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 5.5),
                          decoration: BoxDecoration(
                            color: vp.softBg,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: vp.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.layers_rounded,
                                  size: 14, color: vp.fg),
                              const SizedBox(width: 5),
                              Text(
                                secondaryTag,
                                style: TextStyle(
                                  fontSize: 11.8,
                                  fontWeight: FontWeight.w800,
                                  color: vp.fg,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 11),

                    // 4. Metadata Strip: Session BS | Duration | Shift Pill
                    Row(
                      children: [
                        Icon(Icons.calendar_today_outlined,
                            size: 13.5, color: c.textMuted),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            metaLeft,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: c.textSecondary,
                              fontFeatures: ErpTypography.tabular,
                            ),
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 13,
                          margin: const EdgeInsets.symmetric(horizontal: 9),
                          color: c.borderStrong,
                        ),
                        Icon(Icons.access_time_rounded,
                            size: 14, color: vp.fg),
                        const SizedBox(width: 4),
                        Text(
                          metaMiddle,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: c.textSecondary,
                            fontFeatures: ErpTypography.tabular,
                          ),
                        ),
                        const Spacer(),
                        if (metaRightPill != null &&
                            metaRightPill!.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: vp.softBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              metaRightPill!,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: vp.fg,
                              ),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 11),

                    // 5. Side-by-Side Tinted Split Boxes (Methodology | Assessment)
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: b1.softBg,
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(color: b1.border),
                            ),
                            child: Row(
                              children: [
                                Icon(box1Icon, size: 20, color: b1.fg),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        box1Label,
                                        style: TextStyle(
                                          fontSize: 10.8,
                                          fontWeight: FontWeight.w800,
                                          color: b1.fg,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        box1Value.trim().isEmpty
                                            ? 'Standard'
                                            : box1Value.trim(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.4,
                                          fontWeight: FontWeight.w900,
                                          color: c.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: b2.softBg,
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(color: b2.border),
                            ),
                            child: Row(
                              children: [
                                Icon(box2Icon, size: 20, color: b2.fg),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        box2Label,
                                        style: TextStyle(
                                          fontSize: 10.8,
                                          fontWeight: FontWeight.w800,
                                          color: b2.fg,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        box2Value.trim().isEmpty
                                            ? 'Observation'
                                            : box2Value.trim(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.4,
                                          fontWeight: FontWeight.w900,
                                          color: c.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    // 6. Stacked Chevron Preview Rows (Materials & Aids / Homework)
                    if (hasRow1 || hasRow2) ...[
                      const SizedBox(height: 10),
                      Container(
                        decoration: BoxDecoration(
                          color: c.subtleSurface,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: c.borderSubtle),
                        ),
                        child: Column(
                          children: [
                            if (hasRow1)
                              _ChevronPreviewRow(
                                icon: row1Icon,
                                title: row1Title ?? 'Materials & Aids',
                                subtitle: row1Subtitle!.trim(),
                                colors: c,
                                accent: vp.fg,
                              ),
                            if (hasRow1 && hasRow2)
                              Divider(height: 1, color: c.borderSubtle),
                            if (hasRow2)
                              _ChevronPreviewRow(
                                icon: row2Icon,
                                title: row2Title ?? 'Homework / Practice',
                                subtitle: row2Subtitle!.trim(),
                                colors: c,
                                accent: vp.fg,
                              ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 12),

                    // 7. Bottom Action Dock (`[👁 View] [✎ Edit] [❐ Duplicate] | [🗑 Delete]`)
                    Row(
                      children: [
                        if (onView != null)
                          Expanded(
                            child: _LessonFooterTile(
                              icon: Icons.remove_red_eye_outlined,
                              label: 'View',
                              tone: ErpTone.purple,
                              colors: c,
                              onTap: onView!,
                            ),
                          ),
                        if (onEdit != null) ...[
                          const SizedBox(width: 7),
                          Expanded(
                            child: _LessonFooterTile(
                              icon: Icons.edit_outlined,
                              label: 'Edit',
                              tone: ErpTone.purple,
                              colors: c,
                              onTap: onEdit!,
                            ),
                          ),
                        ],
                        if (onDuplicate != null) ...[
                          const SizedBox(width: 7),
                          Expanded(
                            child: _LessonFooterTile(
                              icon: Icons.copy_all_rounded,
                              label: 'Duplicate',
                              tone: ErpTone.purple,
                              colors: c,
                              onTap: onDuplicate!,
                            ),
                          ),
                        ],
                        if (onDelete != null) ...[
                          const SizedBox(width: 8),
                          _LessonDeletePill(
                            colors: c,
                            onTap: onDelete!,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChevronPreviewRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final ErpColors colors;
  final Color accent;

  const _ChevronPreviewRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.colors,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8.5),
      child: Row(
        children: [
          Icon(icon, size: 19, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded,
              size: 18, color: colors.textMuted),
        ],
      ),
    );
  }
}

class _LessonFooterTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final ErpTone tone;
  final ErpColors colors;
  final VoidCallback onTap;

  const _LessonFooterTile({
    required this.icon,
    required this.label,
    required this.tone,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = colors.tone(tone);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7.5),
        decoration: BoxDecoration(
          color: p.softBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: p.fg),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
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

class _LessonDeletePill extends StatelessWidget {
  final ErpColors colors;
  final VoidCallback onTap;

  const _LessonDeletePill({
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dp = colors.tone(ErpTone.danger);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: dp.softBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: dp.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delete_outline_rounded, size: 17, color: dp.fg),
            const SizedBox(width: 4),
            Text(
              'Delete',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: dp.fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ============================================================================
/// 3. ACADEMIC STEP 1–4 FULL 360° DETAIL SHEET (Matches Reference #4)
///    - Deep Indigo Header Banner (`Lesson Plan – Detail` + Copy + Edit + Close)
///    - Hero Objective Card with category pill & status badges
///    - Interactive Horizontal Filter Tabs (`All Steps` | individual sections)
///    - Left-Badge Step Cards (`Step 1`, `Step 2`, `Step 3`, `Step 4`) with
///      smart bullet-point rendering & SelectableText
///    - Sticky Footer (`[🗑 Delete] [❐ Duplicate] [✎ Edit]`)
/// ============================================================================
class ErpAcademicStep {
  final String stepBadge;
  final String stepSubtitle;
  final String nepaliAndEnglishTitle;
  final String content;
  final String? secondaryTitle;
  final String? secondaryContent;
  final IconData icon;
  final ErpTone tone;
  final String filterCategory;

  const ErpAcademicStep({
    required this.stepBadge,
    required this.stepSubtitle,
    required this.nepaliAndEnglishTitle,
    required this.content,
    this.secondaryTitle,
    this.secondaryContent,
    required this.icon,
    this.tone = ErpTone.purple,
    this.filterCategory = 'Lesson Content',
  });
}

Future<void> showErpAcademicDetailSheet(
  BuildContext context, {
  required String screenTitle,
  required String screenSubtitle,
  required String categoryPill,
  required String heroTitle,
  List<ErpStatusBadge> heroBadges = const [],
  List<ErpCardField> summaryFields = const [],
  required List<ErpAcademicStep> steps,
  VoidCallback? onEdit,
  VoidCallback? onDuplicate,
  VoidCallback? onDelete,
  String editButtonLabel = 'Edit Plan',
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      String activeFilter = 'All Content';
      final nonEmptySteps = steps
          .where((s) =>
              s.content.trim().isNotEmpty ||
              (s.secondaryContent != null &&
                  s.secondaryContent!.trim().isNotEmpty))
          .toList();
      final categories = <String>{
        'All Content',
        ...nonEmptySteps.map((s) => s.filterCategory),
      }.toList();

      String buildClipboardText() {
        final b = StringBuffer();
        b.writeln('$screenTitle — $heroTitle');
        for (final f in summaryFields) {
          if (f.value.trim().isNotEmpty) {
            b.writeln('${f.label}: ${f.value}');
          }
        }
        for (final st in nonEmptySteps) {
          b.writeln('\n[${st.stepBadge}: ${st.nepaliAndEnglishTitle}]');
          b.writeln(st.content.trim());
          if (st.secondaryContent != null &&
              st.secondaryContent!.trim().isNotEmpty) {
            b.writeln('${st.secondaryTitle ?? 'Additional'}:');
            b.writeln(st.secondaryContent!.trim());
          }
        }
        return b.toString().trim();
      }

      return StatefulBuilder(
        builder: (sheetCtx, setSheet) {
          final c = ErpColors.of(sheetCtx);
          final vp = c.tone(ErpTone.purple);
          final dp = c.tone(ErpTone.danger);
          final visibleSteps = activeFilter == 'All Content'
              ? nonEmptySteps
              : nonEmptySteps
                  .where((s) => s.filterCategory == activeFilter)
                  .toList();

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.90,
            minChildSize: 0.58,
            maxChildSize: 0.96,
            builder: (_, scrollCtrl) => Container(
              decoration: BoxDecoration(
                color: c.cardBg,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border.all(color: c.borderSubtle),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Royal Indigo Top Header Bar (Matches Reference #4)
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF3B1D8F), Color(0xFF6D28D9)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(Icons.assignment_rounded,
                              color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                screenTitle,
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                screenSubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.8,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy Full Plan',
                          icon: const Icon(Icons.copy_rounded,
                              color: Colors.white, size: 19),
                          onPressed: () async {
                            await Clipboard.setData(
                                ClipboardData(text: buildClipboardText()));
                            if (sheetCtx.mounted) {
                              ScaffoldMessenger.of(sheetCtx).showSnackBar(
                                const SnackBar(
                                  content: Text('Copied full details!'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                        ),
                        IconButton(
                          tooltip: 'Close',
                          icon: const Icon(Icons.close_rounded,
                              color: Colors.white),
                          onPressed: () => Navigator.pop(sheetCtx),
                        ),
                      ],
                    ),
                  ),

                  // 2. Scrollable Body
                  Expanded(
                    child: ListView(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                      children: [
                        // Hero Objective Card
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: c.subtleSurface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: c.borderStrong),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF6D28D9),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  categoryPill,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 9),
                              SelectableText(
                                heroTitle,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  height: 1.35,
                                  color: c.textPrimary,
                                ),
                              ),
                              if (heroBadges.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: heroBadges,
                                ),
                              ],
                            ],
                          ),
                        ),

                        // Quick Summary Grid if provided
                        if (summaryFields.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: c.cardBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: c.borderSubtle),
                            ),
                            child: Wrap(
                              spacing: 16,
                              runSpacing: 8,
                              children: summaryFields
                                  .map(
                                    (f) => Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (f.icon != null) ...[
                                          Icon(f.icon,
                                              size: 14, color: vp.fg),
                                          const SizedBox(width: 5),
                                        ],
                                        Text(
                                          '${f.label}: ',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: c.textMuted,
                                          ),
                                        ),
                                        Text(
                                          f.value,
                                          style: TextStyle(
                                            fontSize: 12.2,
                                            fontWeight: FontWeight.w900,
                                            color: c.textPrimary,
                                            fontFeatures:
                                                ErpTypography.tabular,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                        ],

                        // Interactive Horizontal Filter Tabs
                        if (categories.length > 2) ...[
                          const SizedBox(height: 13),
                          SizedBox(
                            height: 36,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: categories.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (_, idx) {
                                final cat = categories[idx];
                                final selected = cat == activeFilter;
                                return InkWell(
                                  onTap: () =>
                                      setSheet(() => activeFilter = cat),
                                  borderRadius: BorderRadius.circular(999),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? const Color(0xFF6D28D9)
                                          : c.subtleSurface,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: selected
                                            ? const Color(0xFF6D28D9)
                                            : c.borderStrong,
                                      ),
                                    ),
                                    child: Text(
                                      cat,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: selected
                                            ? Colors.white
                                            : c.textPrimary,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],

                        const SizedBox(height: 14),

                        // Step 1..N Structured Left-Badge Cards
                        for (final step in visibleSteps)
                          _AcademicStepCard(step: step, colors: c),
                      ],
                    ),
                  ),

                  // 3. Sticky Footer (`[🗑 Delete] [❐ Duplicate] ... [✎ Edit]`)
                  if (onDelete != null || onDuplicate != null || onEdit != null)
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                      decoration: BoxDecoration(
                        color: c.dockSurface,
                        border: Border(top: BorderSide(color: c.borderSubtle)),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Row(
                          children: [
                            if (onDelete != null) ...[
                              InkWell(
                                onTap: () {
                                  Navigator.pop(sheetCtx);
                                  onDelete();
                                },
                                borderRadius: BorderRadius.circular(11),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 9),
                                  decoration: BoxDecoration(
                                    color: dp.softBg,
                                    borderRadius: BorderRadius.circular(11),
                                    border: Border.all(color: dp.border),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.delete_outline_rounded,
                                          size: 17, color: dp.fg),
                                      const SizedBox(width: 5),
                                      Text(
                                        'Delete',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: dp.fg,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (onDuplicate != null)
                              OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.pop(sheetCtx);
                                  onDuplicate();
                                },
                                icon: const Icon(Icons.copy_all_rounded,
                                    size: 17),
                                label: const Text('Duplicate'),
                              ),
                            const Spacer(),
                            if (onEdit != null)
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF6D28D9),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () {
                                  Navigator.pop(sheetCtx);
                                  onEdit();
                                },
                                icon: const Icon(Icons.edit_rounded, size: 17),
                                label: Text(
                                  editButtonLabel,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class _AcademicStepCard extends StatelessWidget {
  final ErpAcademicStep step;
  final ErpColors colors;

  const _AcademicStepCard({
    required this.step,
    required this.colors,
  });

  List<String> _splitLines(String raw) {
    return raw
        .split(RegExp(r'[\r\n]+|(?:\s*[•;]\s*)'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final p = colors.tone(step.tone);
    final lines = _splitLines(step.content);
    final hasSecondary = step.secondaryContent != null &&
        step.secondaryContent!.trim().isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: colors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left Colored Step Badge Tile (Matches Reference #4)
            Container(
              width: 96,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.softBg,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: p.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: p.accent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(step.icon, size: 16, color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    step.stepBadge,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: p.fg,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    step.stepSubtitle,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 11),

            // Right Content Box
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    step.nepaliAndEnglishTitle,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: p.softBg.withValues(
                          alpha: colors.isDark ? 0.45 : 0.5),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: p.border),
                    ),
                    child: lines.length > 1
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (int i = 0; i < lines.length; i++) ...[
                                if (i > 0) const SizedBox(height: 6),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Icon(
                                        Icons.check_circle_rounded,
                                        size: 14.5,
                                        color: p.accent,
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: SelectableText(
                                        lines[i],
                                        style: TextStyle(
                                          fontSize: 13,
                                          height: 1.48,
                                          fontWeight: FontWeight.w600,
                                          color: colors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          )
                        : SelectableText(
                            step.content.trim(),
                            style: ErpTypography.readingBody(colors),
                          ),
                  ),
                  if (hasSecondary) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.subtleSurface,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: colors.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (step.secondaryTitle != null) ...[
                            Text(
                              step.secondaryTitle!,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                color: p.fg,
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                          SelectableText(
                            step.secondaryContent!.trim(),
                            style: TextStyle(
                              fontSize: 12.8,
                              height: 1.48,
                              fontWeight: FontWeight.w600,
                              color: colors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ============================================================================
/// 4. PREMIUM SECTIONED FORM MODAL SHELL (Matches Reference #1 `Edit Work Plan`)
///    - Deep Indigo Header Banner with Icon, Title, Course/Batch Subtitle & `✕`
///    - Soft Lavender-Headed Section Cards (`ErpFormSectionCard`)
///    - Nepali Tip Callout Box (`ErpTipBanner`)
///    - Sticky Footer (`[🗑 Delete] ... [Cancel] [✓ Save / Update]`)
/// ============================================================================
class ErpFormSheetShell extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Widget> children;
  final String primaryLabel;
  final VoidCallback? onSave;
  final VoidCallback? onDelete;

  const ErpFormSheetShell({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon = Icons.edit_calendar_rounded,
    required this.children,
    required this.primaryLabel,
    required this.onSave,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final dp = c.tone(ErpTone.danger);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.90,
      minChildSize: 0.60,
      maxChildSize: 0.96,
      builder: (_, scrollCtrl) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: c.cardBg,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Rich Indigo Header Banner
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF3B1D8F), Color(0xFF6D28D9)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(icon, color: Colors.white, size: 21),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close_rounded,
                          color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),

              // Scrollable Sectioned Form Fields
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                  children: children,
                ),
              ),

              // Sticky Action Footer (`[🗑 Delete] ... [Cancel] [✓ Save]`)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: BoxDecoration(
                  color: c.dockSurface,
                  border: Border(top: BorderSide(color: c.borderSubtle)),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      if (onDelete != null)
                        InkWell(
                          onTap: () {
                            Navigator.pop(context);
                            onDelete!();
                          },
                          borderRadius: BorderRadius.circular(11),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 9),
                            decoration: BoxDecoration(
                              color: dp.softBg,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: dp.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.delete_outline_rounded,
                                    size: 17, color: dp.fg),
                                const SizedBox(width: 4),
                                Text(
                                  'Delete',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: dp.fg,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const Spacer(),
                      OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF6D28D9),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: onSave,
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: Text(
                          primaryLabel,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ErpFormSectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final ErpTone tone;
  final List<Widget> children;

  const ErpFormSectionCard({
    super.key,
    required this.title,
    required this.icon,
    this.tone = ErpTone.purple,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final p = c.tone(tone);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: c.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: p.softBg,
              border: Border(bottom: BorderSide(color: p.border)),
            ),
            child: Row(
              children: [
                Icon(icon, size: 17, color: p.fg),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: p.fg,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

class ErpTipBanner extends StatelessWidget {
  final String text;
  const ErpTipBanner({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final p = c.tone(ErpTone.purple);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.softBg,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: p.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: p.fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.4,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: c.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
