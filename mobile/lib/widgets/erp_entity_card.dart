import 'package:flutter/material.dart';
import '../theme/erp_tokens.dart';

class ErpCardField {
  final String label;
  final String value;
  final IconData? icon;
  final Color? valueColor;
  final Color? iconColor;
  final bool fullWidth;
  final bool wrap;

  const ErpCardField({
    required this.label,
    required this.value,
    this.icon,
    this.valueColor,
    this.iconColor,
    this.fullWidth = false,
    this.wrap = false,
  });
}

class ErpCardProgress {
  final String label;
  final String trailingText;
  final double fraction; // 0.0 to 1.0
  final ErpTone tone;

  const ErpCardProgress({
    required this.label,
    required this.trailingText,
    required this.fraction,
    this.tone = ErpTone.brand,
  });
}

class ErpCardHighlight {
  final String text;
  final IconData icon;
  final ErpTone tone;

  const ErpCardHighlight({
    required this.text,
    this.icon = Icons.info_outline_rounded,
    this.tone = ErpTone.warning,
  });
}

class ErpCardAction {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final ErpTone tone;

  const ErpCardAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.tone = ErpTone.brand,
  });
}

class ErpStatusBadge extends StatelessWidget {
  final String label;
  final ErpTone? tone;
  final IconData? icon;

  const ErpStatusBadge({
    super.key,
    required this.label,
    this.tone,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final resolvedTone = tone ?? ErpColors.inferTone(label);
    final p = c.tone(resolvedTone);
    final resolvedIcon = icon ?? ErpColors.inferStatusIcon(label);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.5, vertical: 3.5),
      decoration: BoxDecoration(
        color: p.softBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(resolvedIcon, size: 12, color: p.fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: p.fg,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

/// Web-matched 2-Tier Summary Card (`src/components/common/EntityCard.jsx` parity)
/// Enforces Master 10-Gate UI rules: 4px semantic left stripe, 40px soft avatar,
/// code pill, status badge, 2-column tabular grid, smart 2-line preview, and 44px touch dock.
class ErpEntityCard extends StatelessWidget {
  final String title;
  final String? code;
  final String? subtitle;
  final String? statusLabel;
  final ErpTone? tone;
  final String? avatarText;
  final IconData? avatarIcon;
  final List<ErpCardField> fields;
  final String? previewLabel;
  final String? previewText;
  final ErpCardProgress? progress;
  final ErpCardHighlight? highlight;
  final List<ErpCardAction> actions;
  final String? primaryActionLabel;
  final IconData? primaryActionIcon;
  final ErpTone? primaryActionTone;
  final VoidCallback? onPrimaryAction;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry margin;

  const ErpEntityCard({
    super.key,
    required this.title,
    this.code,
    this.subtitle,
    this.statusLabel,
    this.tone,
    this.avatarText,
    this.avatarIcon,
    this.fields = const [],
    this.previewLabel,
    this.previewText,
    this.progress,
    this.highlight,
    this.actions = const [],
    this.primaryActionLabel,
    this.primaryActionIcon,
    this.primaryActionTone,
    this.onPrimaryAction,
    this.onTap,
    this.margin = const EdgeInsets.only(bottom: 12),
  });

  String _computeInitials(String raw) {
    final parts =
        raw.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'GE';
    if (parts.length == 1) {
      final s = parts.first;
      return s.length >= 2 ? s.substring(0, 2).toUpperCase() : s.toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  List<Widget> _buildGridRows(BuildContext context, ErpColors c) {
    final rows = <Widget>[];
    int i = 0;
    while (i < fields.length) {
      final current = fields[i];
      if (current.fullWidth || i + 1 >= fields.length || fields[i + 1].fullWidth) {
        rows.add(_buildFieldCell(c, current));
        i += 1;
      } else {
        final next = fields[i + 1];
        rows.add(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildFieldCell(c, current)),
              const SizedBox(width: 10),
              Expanded(child: _buildFieldCell(c, next)),
            ],
          ),
        );
        i += 2;
      }
      if (i < fields.length) {
        rows.add(const SizedBox(height: 8));
      }
    }
    return rows;
  }

  Widget _buildFieldCell(ErpColors c, ErpCardField f) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (f.icon != null) ...[
          Padding(
            padding: const EdgeInsets.only(top: 1.5),
            child: Icon(
              f.icon,
              size: 14,
              color: f.iconColor ?? c.textMuted,
            ),
          ),
          const SizedBox(width: 5),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                f.label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ErpTypography.fieldLabel(c),
              ),
              const SizedBox(height: 1.5),
              Text(
                f.value.trim().isEmpty ? '—' : f.value,
                maxLines: f.wrap ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: ErpTypography.fieldValue(c, color: f.valueColor),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final resolvedTone = tone ?? ErpColors.inferTone(statusLabel);
    final palette = c.tone(resolvedTone);
    final hasPreview = previewText != null && previewText!.trim().isNotEmpty;
    final hasDock = actions.isNotEmpty ||
        (primaryActionLabel != null && onPrimaryAction != null);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.borderSubtle),
        boxShadow: c.isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x0A0F172A),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // 4px Semantic Left Accent Stripe (Web EntityCard signature)
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 4,
            child: ColoredBox(color: palette.accent),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 13, 13, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Header Zone
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: palette.softBg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: palette.border),
                              ),
                              alignment: Alignment.center,
                              child: avatarIcon != null
                                  ? Icon(avatarIcon,
                                      size: 20, color: palette.accent)
                                  : Text(
                                      (avatarText != null &&
                                              avatarText!.trim().isNotEmpty)
                                          ? avatarText!.trim()
                                          : _computeInitials(title),
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        color: palette.fg,
                                        fontFeatures: ErpTypography.tabular,
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: ErpTypography.cardTitle(c),
                                  ),
                                  if ((code != null && code!.isNotEmpty) ||
                                      (subtitle != null &&
                                          subtitle!.isNotEmpty)) ...[
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        if (code != null && code!.isNotEmpty)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6.5, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: c.codeBg,
                                              borderRadius:
                                                  BorderRadius.circular(5),
                                            ),
                                            child: Text(
                                              code!,
                                              style: ErpTypography.codePill(c),
                                            ),
                                          ),
                                        if (subtitle != null &&
                                            subtitle!.isNotEmpty)
                                          Text(
                                            subtitle!,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: c.textSecondary,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (statusLabel != null &&
                                statusLabel!.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              ErpStatusBadge(
                                label: statusLabel!,
                                tone: resolvedTone,
                              ),
                            ],
                          ],
                        ),

                        // 2. Structured 2-Column Metadata Grid
                        if (fields.isNotEmpty) ...[
                          const SizedBox(height: 11),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 11, vertical: 9),
                            decoration: BoxDecoration(
                              color: c.subtleSurface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: c.borderSubtle),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: _buildGridRows(context, c),
                            ),
                          ),
                        ],

                        // 3. Smart 2-Line Rich Text Preview (for Syllabus, Work Plan, Lesson Plan, Log Book, Evaluations)
                        if (hasPreview) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: c.subtleSurface.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(color: c.borderSubtle),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (previewLabel != null &&
                                    previewLabel!.isNotEmpty) ...[
                                  Text(
                                    previewLabel!.toUpperCase(),
                                    style: ErpTypography.fieldLabel(c),
                                  ),
                                  const SizedBox(height: 3),
                                ],
                                Text(
                                  previewText!.trim(),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.8,
                                    height: 1.45,
                                    fontWeight: FontWeight.w500,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        // 4. Optional Progress Bar
                        if (progress != null) ...[
                          const SizedBox(height: 10),
                          Builder(
                            builder: (_) {
                              final pp = c.tone(progress!.tone);
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        progress!.label,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: c.textSecondary,
                                        ),
                                      ),
                                      Text(
                                        progress!.trailingText,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: pp.fg,
                                          fontFeatures: ErpTypography.tabular,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: LinearProgressIndicator(
                                      value: progress!.fraction.clamp(0.0, 1.0),
                                      minHeight: 6,
                                      backgroundColor: c.borderSubtle,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                          pp.accent),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],

                        // 5. Optional Highlight Strip
                        if (highlight != null) ...[
                          const SizedBox(height: 10),
                          Builder(
                            builder: (_) {
                              final hp = c.tone(highlight!.tone);
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 7),
                                decoration: BoxDecoration(
                                  color: hp.softBg,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: hp.border),
                                ),
                                child: Row(
                                  children: [
                                    Icon(highlight!.icon,
                                        size: 15, color: hp.fg),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: Text(
                                        highlight!.text,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: hp.fg,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],

                        // Subtle tap hint when card opens 360° Detail Sheet & has no dock
                        if (onTap != null && !hasDock) ...[
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                'Tap for full 360° details',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: palette.fg,
                                ),
                              ),
                              const SizedBox(width: 3),
                              Icon(Icons.open_in_full_rounded,
                                  size: 12, color: palette.fg),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              // 6. Bottom Quick-Action Dock (44x44 accessible touch targets — Gate 06 & Gate 08)
              if (hasDock)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: c.dockSurface,
                    border: Border(top: BorderSide(color: c.borderSubtle)),
                  ),
                  child: Row(
                    children: [
                      if (onTap != null)
                        _DockIconButton(
                          action: ErpCardAction(
                            label: 'View Full 360° Details',
                            icon: Icons.visibility_outlined,
                            tone: ErpTone.brand,
                            onTap: onTap,
                          ),
                          colors: c,
                        ),
                      for (final act in actions)
                        _DockIconButton(action: act, colors: c),
                      const Spacer(),
                      if (primaryActionLabel != null && onPrimaryAction != null)
                        Builder(
                          builder: (_) {
                            final pt = c.tone(
                                primaryActionTone ?? ErpTone.brand);
                            return FilledButton.tonalIcon(
                              onPressed: onPrimaryAction,
                              style: FilledButton.styleFrom(
                                backgroundColor: pt.softBg,
                                foregroundColor: pt.fg,
                                side: BorderSide(color: pt.border),
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 11, vertical: 6),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                              icon: Icon(
                                primaryActionIcon ??
                                    Icons.arrow_forward_rounded,
                                size: 15,
                              ),
                              label: Text(
                                primaryActionLabel!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DockIconButton extends StatelessWidget {
  final ErpCardAction action;
  final ErpColors colors;

  const _DockIconButton({
    required this.action,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final p = colors.tone(action.tone);
    return Tooltip(
      message: action.label,
      child: Semantics(
        button: true,
        label: action.label,
        child: InkWell(
          onTap: action.onTap,
          borderRadius: BorderRadius.circular(9),
          child: SizedBox(
            width: 44,
            height: 40,
            child: Center(
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: p.softBg,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: p.border),
                ),
                alignment: Alignment.center,
                child: Icon(action.icon, size: 17, color: p.fg),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gate 09 Compliant Empty / No-Search-Result State Widget
class ErpEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const ErpEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final p = c.tone(ErpTone.brand);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: p.softBg,
                shape: BoxShape.circle,
                border: Border.all(color: p.border),
              ),
              child: Icon(icon, size: 28, color: p.fg),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: c.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: c.textMuted,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Top compact KPI Summary Strip for ERP module screens
class ErpKpiItem {
  final String label;
  final String value;
  final IconData icon;
  final ErpTone tone;

  const ErpKpiItem({
    required this.label,
    required this.value,
    required this.icon,
    this.tone = ErpTone.brand,
  });
}

class ErpKpiStrip extends StatelessWidget {
  final List<ErpKpiItem> items;
  final EdgeInsetsGeometry padding;

  const ErpKpiStrip({
    super.key,
    required this.items,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 4),
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    return Padding(
      padding: padding,
      child: Row(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Builder(
                builder: (_) {
                  final item = items[i];
                  final p = c.tone(item.tone);
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 9),
                    decoration: BoxDecoration(
                      color: c.cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: c.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: p.softBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(item.icon, size: 16, color: p.fg),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ErpTypography.fieldLabel(c),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                item.value,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900,
                                  color: c.textPrimary,
                                  fontFeatures: ErpTypography.tabular,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
