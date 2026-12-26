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

class ErpCardTag {
  final String label;
  final IconData icon;
  final ErpTone tone;
  final bool dashedStyle;
  final VoidCallback? onTap;

  const ErpCardTag({
    required this.label,
    required this.icon,
    this.tone = ErpTone.success,
    this.dashedStyle = false,
    this.onTap,
  });
}

class ErpCommAction {
  final String label;
  final IconData icon;
  final Color lightBg;
  final Color iconColor;
  final VoidCallback onTap;

  const ErpCommAction({
    required this.label,
    required this.icon,
    required this.lightBg,
    required this.iconColor,
    required this.onTap,
  });

  factory ErpCommAction.call(VoidCallback onTap, {String label = 'Call'}) =>
      ErpCommAction(
        label: label,
        icon: Icons.call_rounded,
        lightBg: const Color(0xFFA7DAC2),
        iconColor: Colors.white,
        onTap: onTap,
      );

  factory ErpCommAction.sms(VoidCallback onTap, {String label = 'SMS'}) =>
      ErpCommAction(
        label: label,
        icon: Icons.sms_rounded,
        lightBg: const Color(0xFF9ED8F5),
        iconColor: Colors.white,
        onTap: onTap,
      );

  factory ErpCommAction.whatsApp(VoidCallback onTap,
          {String label = 'WhatsApp'}) =>
      ErpCommAction(
        label: label,
        icon: Icons.chat_rounded,
        lightBg: const Color(0xFFA3E4B7),
        iconColor: Colors.white,
        onTap: onTap,
      );

  factory ErpCommAction.emailOrChat(VoidCallback onTap,
          {String label = 'Message', IconData icon = Icons.forum_rounded}) =>
      ErpCommAction(
        label: label,
        icon: icon,
        lightBg: const Color(0xFFA6C8FA),
        iconColor: Colors.white,
        onTap: onTap,
      );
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.isDark ? p.softBg : Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.isDark ? p.border : c.borderSubtle),
        boxShadow: c.isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x0D0F172A),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(resolvedIcon, size: 13.5, color: p.accent),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: c.isDark ? p.fg : c.textPrimary,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

/// 6-Layer Premium Interactive Action Card (inspired by reference card UI + Master 10-Gate compliance):
/// 1. 22px Smooth Shell + Curved 4.5px Left Accent Ribbon + Subtle Ambient Top-Right Wash
/// 2. 52px Vibrant Circular Avatar + Floating Bottom Mini-Pill Badge + Top-Right Elevated Pill CTA
/// 3. Soft Capsule Tags Row + Clean `•••` Overflow Menu (keeps destructive actions safe & tidy)
/// 4. Pastel Squircle Communication Bar (Call, SMS, WhatsApp, Chat) + Circular Quick-View Ring
/// 5. Grouped Inner Inset Container:
///    - Split 2-Column Icon-Squircle Context Header (with vertical divider)
///    - Full-Width Vibrant 1-Tap Status Dropdown Bar (`▾`)
///    - Clean Aligned 2-Column Fact-Sheet Box + Rich Text Preview + Progress Bar
/// 6. Bottom Pill Footer Row (`[Quick/Edit]` + `[👁 Details (360°)]` + Solid Royal-Blue `[➔ Primary CTA]`)
class ErpEntityCard extends StatelessWidget {
  final String title;
  final String? code;
  final String? subtitle;
  final String? statusLabel;
  final ErpTone? tone;
  final String? avatarText;
  final IconData? avatarIcon;
  final String? avatarBadge;
  final String? topPillLabel;
  final IconData? topPillIcon;
  final VoidCallback? onTopPillTap;
  final List<ErpCardTag> tags;
  final List<ErpCommAction> commActions;
  final List<String> statusOptions;
  final ValueChanged<String>? onStatusChanged;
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
    this.avatarBadge,
    this.topPillLabel,
    this.topPillIcon,
    this.onTopPillTap,
    this.tags = const [],
    this.commActions = const [],
    this.statusOptions = const [],
    this.onStatusChanged,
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
    this.margin = const EdgeInsets.only(bottom: 14),
  });

  String _computeInitials(String raw) {
    final parts =
        raw.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'G';
    if (parts.length == 1) {
      final s = parts.first;
      return s.isNotEmpty ? s.characters.first.toUpperCase() : 'G';
    }
    return '${parts.first.characters.first}${parts.last.characters.first}'
        .toUpperCase();
  }

  String? _deriveShortBadge() {
    if (avatarBadge != null && avatarBadge!.trim().isNotEmpty) {
      return avatarBadge!.trim();
    }
    if (code != null && code!.trim().isNotEmpty) {
      final raw = code!.trim();
      if (raw.length <= 7) return raw;
      final parts = raw.split('-');
      if (parts.length > 1 && parts.last.length <= 6) {
        return parts.last;
      }
    }
    return null;
  }

  ErpCardAction? _findEditAction() {
    for (final a in actions) {
      final l = a.label.toLowerCase();
      if (l.contains('edit') || a.icon == Icons.edit_outlined || a.icon == Icons.edit_rounded) {
        return a;
      }
    }
    return null;
  }

  ErpCardAction? _findFirstQuickToggleAction(ErpCardAction? editAct) {
    for (final a in actions) {
      if (identical(a, editAct)) continue;
      final l = a.label.toLowerCase();
      if (l.contains('delete')) continue;
      return a;
    }
    return null;
  }

  (Color bg, Color fg, Color border) _statusBannerColors(
      ErpColors c, ErpTone resolvedTone) {
    if (c.isDark) {
      final p = c.tone(resolvedTone);
      return (p.softBg, p.fg, p.border);
    }
    switch (resolvedTone) {
      case ErpTone.warning:
        return (
          const Color(0xFFF5C822),
          const Color(0xFF3B2104),
          const Color(0xFFEAB308),
        );
      case ErpTone.success:
        return (
          const Color(0xFFDCFCE7),
          const Color(0xFF065F46),
          const Color(0xFF86EFAC),
        );
      case ErpTone.danger:
        return (
          const Color(0xFFFFE4E6),
          const Color(0xFF9F1239),
          const Color(0xFFFDA4AF),
        );
      case ErpTone.purple:
        return (
          const Color(0xFFEDE9FE),
          const Color(0xFF4C1D95),
          const Color(0xFFC4B5FD),
        );
      case ErpTone.info:
      case ErpTone.teal:
      case ErpTone.brand:
        return (
          const Color(0xFFDBEAFE),
          const Color(0xFF1E3A8A),
          const Color(0xFF93C5FD),
        );
      case ErpTone.neutral:
        return (
          const Color(0xFFF1F5F9),
          const Color(0xFF334155),
          const Color(0xFFCBD5E1),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final resolvedTone = tone ?? ErpColors.inferTone(statusLabel);
    final palette = c.tone(resolvedTone);
    final miniBadge = _deriveShortBadge();
    final hasPreview = previewText != null && previewText!.trim().isNotEmpty;

    // Auto-build up to 2 soft capsule tags if caller didn't explicitly supply tags
    final effectiveTags = <ErpCardTag>[
      ...tags,
      if (tags.isEmpty && code != null && code!.trim().isNotEmpty)
        ErpCardTag(
          label: code!.trim(),
          icon: Icons.qr_code_2_rounded,
          tone: ErpTone.brand,
        ),
      if (tags.isEmpty && subtitle != null && subtitle!.trim().isNotEmpty)
        ErpCardTag(
          label: subtitle!.trim(),
          icon: Icons.layers_outlined,
          tone: ErpTone.purple,
          dashedStyle: true,
        ),
    ];

    // Split fields into top 2-column icon tiles vs bottom fact-sheet rows
    final hasSplitTopPair = fields.length >= 2 &&
        !fields[0].fullWidth &&
        !fields[1].fullWidth;
    final topPair =
        hasSplitTopPair ? [fields[0], fields[1]] : const <ErpCardField>[];
    final remainingFields =
        hasSplitTopPair ? fields.sublist(2) : fields;

    final hasInsetContent = topPair.isNotEmpty ||
        (statusLabel != null && statusLabel!.isNotEmpty) ||
        remainingFields.isNotEmpty ||
        hasPreview ||
        progress != null ||
        highlight != null;

    final editAct = _findEditAction();
    final firstQuickAct = commActions.isEmpty
        ? _findFirstQuickToggleAction(editAct)
        : null;
    final hasFooter = onTap != null ||
        editAct != null ||
        firstQuickAct != null ||
        (primaryActionLabel != null && onPrimaryAction != null);

    // Vibrant avatar color (screenshot violet/brand style)
    final avatarFill = c.isDark
        ? palette.softBg
        : (resolvedTone == ErpTone.brand
            ? const Color(0xFF6D28D9)
            : palette.accent);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.borderSubtle),
        boxShadow: c.isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x120F172A),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Subtle Top-Right Warm Ambient Wash (matches screenshot glow)
          if (!c.isDark)
            Positioned(
              right: -24,
              top: -24,
              width: 150,
              height: 120,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        palette.softBg.withValues(alpha: 0.85),
                        c.cardBg.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Curved 4.5px Left Accent Ribbon
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 4.5,
            child: ColoredBox(color: palette.accent),
          ),

          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // LAYER 1: Identity Header (52px Circle Avatar + Floating Mini-Pill + Title + Top-Right Pill)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 54,
                          height: miniBadge != null ? 60 : 52,
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.topCenter,
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: avatarFill,
                                  shape: BoxShape.circle,
                                  border: c.isDark
                                      ? Border.all(
                                          color: palette.border, width: 1.5)
                                      : null,
                                  boxShadow: c.isDark
                                      ? null
                                      : [
                                          BoxShadow(
                                            color: avatarFill.withValues(
                                                alpha: 0.28),
                                            blurRadius: 10,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                ),
                                alignment: Alignment.center,
                                child: avatarIcon != null
                                    ? Icon(
                                        avatarIcon,
                                        size: 24,
                                        color: c.isDark
                                            ? palette.fg
                                            : Colors.white,
                                      )
                                    : Text(
                                        (avatarText != null &&
                                                avatarText!.trim().isNotEmpty)
                                            ? avatarText!.trim()
                                            : _computeInitials(title),
                                        maxLines: 1,
                                        style: TextStyle(
                                          fontSize: (avatarText != null &&
                                                  avatarText!.length > 2)
                                              ? 13.5
                                              : 18,
                                          fontWeight: FontWeight.w900,
                                          color: c.isDark
                                              ? palette.fg
                                              : Colors.white,
                                          fontFeatures: ErpTypography.tabular,
                                        ),
                                      ),
                              ),
                              if (miniBadge != null)
                                Positioned(
                                  bottom: 0,
                                  child: Container(
                                    constraints:
                                        const BoxConstraints(maxWidth: 58),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6.5, vertical: 1.5),
                                    decoration: BoxDecoration(
                                      color: c.cardBg,
                                      borderRadius: BorderRadius.circular(999),
                                      border:
                                          Border.all(color: c.borderStrong),
                                      boxShadow: c.isDark
                                          ? null
                                          : const [
                                              BoxShadow(
                                                color: Color(0x180F172A),
                                                blurRadius: 4,
                                                offset: Offset(0, 1.5),
                                              ),
                                            ],
                                    ),
                                    child: Text(
                                      miniBadge,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w900,
                                        color: c.textPrimary,
                                        fontFeatures: ErpTypography.tabular,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w900,
                                  height: 1.28,
                                  color: c.textPrimary,
                                ),
                              ),
                              if ((subtitle != null &&
                                      subtitle!.trim().isNotEmpty) ||
                                  (code != null &&
                                      code!.trim().isNotEmpty)) ...[
                                const SizedBox(height: 3),
                                Text(
                                  (subtitle != null &&
                                          subtitle!.trim().isNotEmpty)
                                      ? subtitle!.trim()
                                      : code!.trim(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: c.textMuted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (topPillLabel != null && topPillLabel!.isNotEmpty)
                          InkWell(
                            onTap: onTopPillTap,
                            borderRadius: BorderRadius.circular(999),
                            child: ErpStatusBadge(
                              label: topPillLabel!,
                              tone: primaryActionTone ?? ErpTone.info,
                              icon: topPillIcon ?? Icons.shield_outlined,
                            ),
                          )
                        else if (statusLabel != null &&
                            statusLabel!.isNotEmpty &&
                            statusOptions.isEmpty)
                          ErpStatusBadge(
                            label: statusLabel!,
                            tone: resolvedTone,
                          ),
                      ],
                    ),

                    // LAYER 2: Soft Capsule Tags Row + `•••` Overflow Menu
                    if (effectiveTags.isNotEmpty || actions.isNotEmpty) ...[
                      const SizedBox(height: 11),
                      Row(
                        children: [
                          for (int idx = 0;
                              idx < effectiveTags.take(2).length;
                              idx++) ...[
                            if (idx > 0) const SizedBox(width: 8),
                            Expanded(
                              child: _SoftCapsuleTag(
                                tag: effectiveTags[idx],
                                colors: c,
                              ),
                            ),
                          ],
                          if (effectiveTags.isEmpty) const Spacer(),
                          if (actions.isNotEmpty || onTap != null) ...[
                            const SizedBox(width: 6),
                            _OverflowMenuDots(
                              actions: actions,
                              onViewDetails: onTap,
                              colors: c,
                            ),
                          ],
                        ],
                      ),
                    ],

                    // LAYER 3: Pastel Squircle Communication Bar + Circular Right Bell/Detail Ring
                    if (commActions.isNotEmpty) ...[
                      const SizedBox(height: 11),
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: commActions
                                  .map((ca) => _PastelSquircleButton(
                                        action: ca,
                                        isDark: c.isDark,
                                      ))
                                  .toList(),
                            ),
                          ),
                          if (onTap != null)
                            Tooltip(
                              message: 'Open 360° Details',
                              child: InkWell(
                                onTap: onTap,
                                customBorder: const CircleBorder(),
                                child: Container(
                                  width: 42,
                                  height: 42,
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: c.tone(ErpTone.info).border,
                                      width: 1.4,
                                    ),
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: c.tone(ErpTone.info).softBg,
                                      border: Border.all(
                                        color: c.tone(ErpTone.info).border,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.notifications_active_outlined,
                                      size: 18,
                                      color: c.tone(ErpTone.info).accent,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],

                    // LAYER 4: Grouped Inner Inset Container
                    if (hasInsetContent) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: c.subtleSurface.withValues(
                              alpha: c.isDark ? 0.65 : 0.55),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: c.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 4A. Split 2-Column Icon-Squircle Context Row
                            if (topPair.length == 2) ...[
                              IntrinsicHeight(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _SplitContextTile(
                                        field: topPair[0],
                                        squircleColor:
                                            const Color(0xFF2563EB),
                                        colors: c,
                                      ),
                                    ),
                                    Container(
                                      width: 1,
                                      margin: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 2),
                                      color: c.borderSubtle,
                                    ),
                                    Expanded(
                                      child: _SplitContextTile(
                                        field: topPair[1],
                                        squircleColor:
                                            const Color(0xFF0F766E),
                                        colors: c,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            // 4B. Full-Width Vibrant 1-Tap Interactive Status Bar (`▾`)
                            if (statusLabel != null &&
                                statusLabel!.isNotEmpty &&
                                (statusOptions.isNotEmpty ||
                                    topPillLabel != null)) ...[
                              if (topPair.isNotEmpty)
                                const SizedBox(height: 10),
                              _buildStatusBar(context, c, resolvedTone),
                            ],

                            // 4C. Clean Inner Fact-Sheet Box (Remaining Fields + Rich Text Preview + Progress)
                            if (remainingFields.isNotEmpty ||
                                hasPreview ||
                                progress != null ||
                                highlight != null) ...[
                              if (topPair.isNotEmpty ||
                                  (statusLabel != null &&
                                      statusLabel!.isNotEmpty &&
                                      (statusOptions.isNotEmpty ||
                                          topPillLabel != null)))
                                const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 11, vertical: 10),
                                decoration: BoxDecoration(
                                  color: c.cardBg,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: c.borderSubtle),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (remainingFields.isNotEmpty)
                                      ..._buildFactSheetRows(
                                          c, remainingFields),
                                    if (remainingFields.isNotEmpty &&
                                        hasPreview)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 7),
                                        child: Divider(
                                            height: 1, color: c.borderSubtle),
                                      ),
                                    if (hasPreview)
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (previewLabel != null &&
                                              previewLabel!.isNotEmpty) ...[
                                            Text(
                                              previewLabel!.toUpperCase(),
                                              style:
                                                  ErpTypography.fieldLabel(c),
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
                                              fontWeight: FontWeight.w600,
                                              color: c.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    if (progress != null) ...[
                                      if (remainingFields.isNotEmpty ||
                                          hasPreview)
                                        const SizedBox(height: 9),
                                      _buildProgress(c, progress!),
                                    ],
                                    if (highlight != null) ...[
                                      if (remainingFields.isNotEmpty ||
                                          hasPreview ||
                                          progress != null)
                                        const SizedBox(height: 8),
                                      _buildHighlight(c, highlight!),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],

                    // LAYER 5: Bottom Capsule Pill Footer Row (Matches Screenshot Footer)
                    if (hasFooter) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          if (firstQuickAct != null) ...[
                            Expanded(
                              child: _FooterOutlinePill(
                                icon: firstQuickAct.icon,
                                label: _shortActionLabel(firstQuickAct.label),
                                tone: firstQuickAct.tone,
                                colors: c,
                                onTap: firstQuickAct.onTap,
                              ),
                            ),
                            const SizedBox(width: 7),
                          ],
                          if (editAct != null) ...[
                            Expanded(
                              child: _FooterOutlinePill(
                                icon: Icons.edit_outlined,
                                label: 'Edit',
                                tone: ErpTone.neutral,
                                colors: c,
                                onTap: editAct.onTap,
                              ),
                            ),
                            const SizedBox(width: 7),
                          ],
                          if (onTap != null) ...[
                            Expanded(
                              child: _FooterOutlinePill(
                                icon: Icons.remove_red_eye_outlined,
                                label: 'Details',
                                tone: ErpTone.neutral,
                                colors: c,
                                onTap: onTap,
                              ),
                            ),
                          ],
                          if (primaryActionLabel != null &&
                              onPrimaryAction != null) ...[
                            if (onTap != null ||
                                editAct != null ||
                                firstQuickAct != null)
                              const SizedBox(width: 7),
                            Expanded(
                              flex: 1,
                              child: _FooterPrimaryRoyalPill(
                                icon: primaryActionIcon ??
                                    Icons.arrow_forward_rounded,
                                label: primaryActionLabel!,
                                onTap: onPrimaryAction!,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _shortActionLabel(String raw) {
    final first = raw.trim().split(' ').first;
    return first.isEmpty ? 'Action' : first;
  }

  Widget _buildStatusBar(
      BuildContext context, ErpColors c, ErpTone resolvedTone) {
    final (bg, fg, border) = _statusBannerColors(c, resolvedTone);
    final statusIcon = ErpColors.inferStatusIcon(statusLabel);
    final canPick = statusOptions.isNotEmpty && onStatusChanged != null;

    final bar = Container(
      height: 39,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(statusIcon, size: 17, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              statusLabel ?? 'Active',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: fg,
              ),
            ),
          ),
          if (canPick)
            Icon(Icons.arrow_drop_down_rounded, size: 22, color: fg),
        ],
      ),
    );

    if (!canPick) return bar;

    return PopupMenuButton<String>(
      tooltip: 'Change Status',
      onSelected: onStatusChanged,
      itemBuilder: (_) => statusOptions
          .map(
            (opt) => PopupMenuItem<String>(
              value: opt,
              child: Row(
                children: [
                  Icon(
                    opt == statusLabel
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    size: 18,
                    color: opt == statusLabel
                        ? const Color(0xFF1D4ED8)
                        : c.textMuted,
                  ),
                  const SizedBox(width: 9),
                  Text(
                    opt,
                    style: TextStyle(
                      fontWeight: opt == statusLabel
                          ? FontWeight.w800
                          : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
      child: bar,
    );
  }

  List<Widget> _buildFactSheetRows(
      ErpColors c, List<ErpCardField> list) {
    final rows = <Widget>[];
    int i = 0;
    while (i < list.length) {
      final cur = list[i];
      if (cur.fullWidth || i + 1 >= list.length || list[i + 1].fullWidth) {
        rows.add(_factPair(c, cur, alignEnd: false));
        i += 1;
      } else {
        final nxt = list[i + 1];
        rows.add(
          Row(
            children: [
              Expanded(child: _factPair(c, cur, alignEnd: false)),
              const SizedBox(width: 8),
              Expanded(child: _factPair(c, nxt, alignEnd: true)),
            ],
          ),
        );
        i += 2;
      }
      if (i < list.length) {
        rows.add(const SizedBox(height: 6));
      }
    }
    return rows;
  }

  Widget _factPair(ErpColors c, ErpCardField f, {required bool alignEnd}) {
    final val = f.value.trim().isEmpty ? '—' : f.value.trim();
    return Row(
      mainAxisAlignment:
          alignEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        if (f.icon != null) ...[
          Icon(f.icon, size: 13.5, color: f.iconColor ?? c.textMuted),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${f.label}: ',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: c.textMuted,
                  ),
                ),
                TextSpan(
                  text: val,
                  style: TextStyle(
                    fontSize: 12.4,
                    fontWeight: FontWeight.w800,
                    color: f.valueColor ?? c.textPrimary,
                    fontFeatures: ErpTypography.tabular,
                  ),
                ),
              ],
            ),
            maxLines: f.wrap ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          ),
        ),
      ],
    );
  }

  Widget _buildProgress(ErpColors c, ErpCardProgress pr) {
    final pp = c.tone(pr.tone);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              pr.label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: c.textSecondary,
              ),
            ),
            Text(
              pr.trailingText,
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
            value: pr.fraction.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: c.borderSubtle,
            valueColor: AlwaysStoppedAnimation<Color>(pp.accent),
          ),
        ),
      ],
    );
  }

  Widget _buildHighlight(ErpColors c, ErpCardHighlight hl) {
    final hp = c.tone(hl.tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6.5),
      decoration: BoxDecoration(
        color: hp.softBg,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: hp.border),
      ),
      child: Row(
        children: [
          Icon(hl.icon, size: 15, color: hp.fg),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              hl.text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: hp.fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SoftCapsuleTag extends StatelessWidget {
  final ErpCardTag tag;
  final ErpColors colors;

  const _SoftCapsuleTag({
    required this.tag,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final p = colors.tone(tag.tone);
    return InkWell(
      onTap: tag.onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
        decoration: BoxDecoration(
          color: p.softBg.withValues(alpha: colors.isDark ? 0.85 : 0.7),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: p.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(tag.icon, size: 14, color: p.accent),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                tag.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: p.fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PastelSquircleButton extends StatelessWidget {
  final ErpCommAction action;
  final bool isDark;

  const _PastelSquircleButton({
    required this.action,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: action.label,
      child: Semantics(
        button: true,
        label: action.label,
        child: InkWell(
          onTap: action.onTap,
          borderRadius: BorderRadius.circular(13),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isDark
                  ? action.lightBg.withValues(alpha: 0.24)
                  : action.lightBg,
              borderRadius: BorderRadius.circular(13),
            ),
            alignment: Alignment.center,
            child: Icon(
              action.icon,
              size: 20,
              color: isDark ? action.lightBg : action.iconColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _SplitContextTile extends StatelessWidget {
  final ErpCardField field;
  final Color squircleColor;
  final ErpColors colors;

  const _SplitContextTile({
    required this.field,
    required this.squircleColor,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final val = field.value.trim().isEmpty ? '—' : field.value.trim();
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: colors.isDark
                ? squircleColor.withValues(alpha: 0.26)
                : squircleColor,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Icon(
            field.icon ?? Icons.hub_outlined,
            size: 17,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                field.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.8,
                  fontWeight: FontWeight.w600,
                  color: colors.textMuted,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                val,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.6,
                  fontWeight: FontWeight.w800,
                  color: field.valueColor ?? colors.textPrimary,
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

class _OverflowMenuDots extends StatelessWidget {
  final List<ErpCardAction> actions;
  final VoidCallback? onViewDetails;
  final ErpColors colors;

  const _OverflowMenuDots({
    required this.actions,
    required this.onViewDetails,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      tooltip: 'More Actions',
      icon: Icon(Icons.more_horiz_rounded, color: colors.textMuted, size: 22),
      onSelected: (idx) {
        if (idx == -1) {
          onViewDetails?.call();
        } else if (idx >= 0 && idx < actions.length) {
          actions[idx].onTap?.call();
        }
      },
      itemBuilder: (_) => [
        if (onViewDetails != null)
          const PopupMenuItem<int>(
            value: -1,
            child: Row(
              children: [
                Icon(Icons.remove_red_eye_outlined, size: 18),
                SizedBox(width: 10),
                Text('View 360° Full Details'),
              ],
            ),
          ),
        for (int i = 0; i < actions.length; i++)
          PopupMenuItem<int>(
            value: i,
            child: Row(
              children: [
                Icon(
                  actions[i].icon,
                  size: 18,
                  color: actions[i].tone == ErpTone.danger
                      ? const Color(0xFFE11D48)
                      : null,
                ),
                const SizedBox(width: 10),
                Text(
                  actions[i].label,
                  style: TextStyle(
                    color: actions[i].tone == ErpTone.danger
                        ? const Color(0xFFE11D48)
                        : null,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _FooterOutlinePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final ErpTone tone;
  final ErpColors colors;
  final VoidCallback? onTap;

  const _FooterOutlinePill({
    required this.icon,
    required this.label,
    required this.tone,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isNeutral = tone == ErpTone.neutral;
    final p = colors.tone(tone);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: isNeutral
              ? (colors.isDark ? colors.subtleSurface : Colors.white)
              : p.softBg,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: isNeutral ? colors.borderStrong : p.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: isNeutral ? colors.textSecondary : p.fg,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: isNeutral ? colors.textPrimary : p.fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FooterPrimaryRoyalPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _FooterPrimaryRoyalPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF1D4ED8),
          borderRadius: BorderRadius.circular(11),
          boxShadow: const [
            BoxShadow(
              color: Color(0x381D4ED8),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: Colors.white),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ],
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
                      borderRadius: BorderRadius.circular(14),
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
