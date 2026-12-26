import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/erp_tokens.dart';

/// ============================================================================
/// 1:1 REFERENCE CTEVT ACADEMIC CARD & INTERACTIVE SQUIRCLE TILE LIBRARY
/// Matches the 5 approved CTEVT visual designs across all 6 stages:
///   1. Syllabus Module Card (`MOD-01`)
///   2. Work Plan Card (`WP-045`)
///   3. 4-Step Lesson Plan Card (`LP-001`)
///   4. Daily Class & Lab Log Book Card (`LB-001`)
///   5. Competency Evaluation Scorecard (`EV-014`)
///   6. Training Progress & Final Report Card (`TP-1043`)
/// ============================================================================

class CtevtTileSpec {
  final String label;
  final String? subValue;
  final IconData icon;
  final Color lightBg;
  final Color lightBorder;
  final Color accentColor;
  final String popupTitle;
  final String popupBody;
  final List<String> bulletItems;
  final List<String> photoUrls;
  final bool showCornerChevron;
  final VoidCallback? onCustomTap;

  const CtevtTileSpec({
    required this.label,
    this.subValue,
    required this.icon,
    required this.lightBg,
    required this.lightBorder,
    required this.accentColor,
    required this.popupTitle,
    required this.popupBody,
    this.bulletItems = const [],
    this.photoUrls = const [],
    this.showCornerChevron = true,
    this.onCustomTap,
  });
}

/// Instant clean bottom popover when tapping any of the 5 Pastel Squircle Tiles
/// (`Theory`, `Practical`, `Objective`, `Materials`, `Method`, `Participation`, `Evidence`, etc.)
Future<void> showCtevtTileQuickSheet(
  BuildContext context, {
  required CtevtTileSpec tile,
  String? unitSubtitle,
  VoidCallback? onEdit,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final c = ErpColors.of(ctx);
      return Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.78,
        ),
        decoration: BoxDecoration(
          color: c.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: c.borderSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 13, 10, 13),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    tile.accentColor,
                    Color.lerp(tile.accentColor, const Color(0xFF1E1B4B), 0.35)!,
                  ],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(tile.icon, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tile.popupTitle,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        if (unitSubtitle != null && unitSubtitle.isNotEmpty)
                          Text(
                            unitSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.8,
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy',
                    icon: const Icon(Icons.copy_rounded,
                        color: Colors.white, size: 19),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(
                          text: '${tile.popupTitle}\n${tile.popupBody}'));
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text('Copied to clipboard'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      }
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: c.isDark
                            ? c.subtleSurface
                            : tile.lightBg.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: c.isDark ? c.borderStrong : tile.lightBorder,
                        ),
                      ),
                      child: SelectableText(
                        tile.popupBody.trim().isEmpty
                            ? 'No details recorded yet.'
                            : tile.popupBody.trim(),
                        style: TextStyle(
                          fontSize: 13.8,
                          height: 1.5,
                          fontWeight: FontWeight.w600,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    if (tile.bulletItems.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      for (final b in tile.bulletItems)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.check_circle_rounded,
                                  size: 17, color: tile.accentColor),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  b,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    if (tile.photoUrls.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Uploaded Lab & Classroom Evidence (${tile.photoUrls.length})',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: c.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final url in tile.photoUrls)
                            GestureDetector(
                              onTap: () => showCtevtPhotoZoomDialog(ctx, url),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(13),
                                child: Container(
                                  width: 104,
                                  height: 84,
                                  color: c.subtleSurface,
                                  child: Image.network(
                                    url,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Icon(
                                      Icons.broken_image_outlined,
                                      color: c.textMuted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (onEdit != null)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: BoxDecoration(
                  color: c.dockSurface,
                  border: Border(top: BorderSide(color: c.borderSubtle)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Close'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: tile.accentColor,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        onEdit();
                      },
                      icon: const Icon(Icons.edit_rounded, size: 16),
                      label: const Text('Edit Details',
                          style: TextStyle(fontWeight: FontWeight.w800)),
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

void showCtevtPhotoZoomDialog(BuildContext context, String imageUrl) {
  showDialog<void>(
    context: context,
    builder: (dCtx) => Dialog.fullscreen(
      backgroundColor: Colors.black.withValues(alpha: 0.94),
      child: Stack(
        children: [
          Center(
            child: InteractiveViewer(
              minScale: 0.7,
              maxScale: 4.5,
              child: Image.network(
                imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.broken_image_rounded,
                  color: Colors.white54,
                  size: 56,
                ),
              ),
            ),
          ),
          Positioned(
            top: 16,
            right: 16,
            child: SafeArea(
              child: IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: Colors.white24),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.pop(dCtx),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Circular Percentage Donut Ring (`90%` in Participation & Evaluation Modals)
class CtevtPercentDonut extends StatelessWidget {
  final int percent;
  final double size;
  final Color activeColor;

  const CtevtPercentDonut({
    super.key,
    required this.percent,
    this.size = 54,
    this.activeColor = const Color(0xFF059669),
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final clamped = percent.clamp(0, 100);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DonutRingPainter(
          fraction: clamped / 100.0,
          activeColor: activeColor,
          trackColor: c.isDark ? Colors.white12 : const Color(0xFFD1FAE5),
        ),
        child: Center(
          child: Text(
            '$clamped%',
            style: TextStyle(
              fontSize: size * 0.25,
              fontWeight: FontWeight.w900,
              color: c.textPrimary,
              fontFeatures: ErpTypography.tabular,
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutRingPainter extends CustomPainter {
  final double fraction;
  final Color activeColor;
  final Color trackColor;

  const _DonutRingPainter({
    required this.fraction,
    required this.activeColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 5.2;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - stroke) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * fraction.clamp(0.0, 1.0),
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _DonutRingPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.activeColor != activeColor;
}

/// Top Curved Gradient Banner shared across all 6 CTEVT Reference Cards
class CtevtCurvedBannerHeader extends StatelessWidget {
  final List<Color> gradientColors;
  final IconData icon;
  final String title;
  final String subtitle;
  final String codePill;
  final String statusPill;
  final IconData? statusIcon;
  final Color statusTextColor;
  final VoidCallback? onView;
  final VoidCallback? onEdit;
  final VoidCallback? onDuplicate;
  final VoidCallback? onDelete;

  const CtevtCurvedBannerHeader({
    super.key,
    required this.gradientColors,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.codePill,
    required this.statusPill,
    this.statusIcon,
    this.statusTextColor = const Color(0xFF047857),
    this.onView,
    this.onEdit,
    this.onDuplicate,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            bottom: -14,
            child: Container(
              width: 110,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 11, 6, 12),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.17),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 1.5),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.4,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8.5, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.28)),
                  ),
                  child: Text(
                    codePill,
                    style: const TextStyle(
                      fontSize: 10.8,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      fontFeatures: ErpTypography.tabular,
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (statusIcon != null) ...[
                        Icon(statusIcon, size: 12.5, color: statusTextColor),
                        const SizedBox(width: 3),
                      ],
                      Text(
                        statusPill,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: statusTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onView != null ||
                    onEdit != null ||
                    onDuplicate != null ||
                    onDelete != null)
                  SizedBox(
                    width: 30,
                    height: 32,
                    child: PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.more_vert_rounded,
                          color: Colors.white, size: 19),
                      onSelected: (v) {
                        if (v == 'view') onView?.call();
                        if (v == 'edit') onEdit?.call();
                        if (v == 'dup') onDuplicate?.call();
                        if (v == 'del') onDelete?.call();
                      },
                      itemBuilder: (_) => [
                        if (onView != null)
                          const PopupMenuItem(
                              value: 'view', child: Text('View Full Details')),
                        if (onEdit != null)
                          const PopupMenuItem(
                              value: 'edit', child: Text('Edit Record')),
                        if (onDuplicate != null)
                          const PopupMenuItem(
                              value: 'dup', child: Text('Duplicate')),
                        if (onDelete != null)
                          const PopupMenuItem(
                            value: 'del',
                            child: Text('Delete',
                                style: TextStyle(color: Color(0xFFE11D48))),
                          ),
                      ],
                    ),
                  )
                else
                  const SizedBox(width: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 5 Pastel Squircle Tiles Row (Responsive, zero-overflow even on 340px screens!)
class CtevtFiveTileRow extends StatelessWidget {
  final List<CtevtTileSpec> tiles;
  final String? unitSubtitle;
  final VoidCallback? onEdit;

  const CtevtFiveTileRow({
    super.key,
    required this.tiles,
    this.unitSubtitle,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    return Row(
      children: [
        for (int i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: 5.5),
          Expanded(
            child: _SingleSquircleTile(
              spec: tiles[i],
              colors: c,
              onTap: tiles[i].onCustomTap ??
                  () => showCtevtTileQuickSheet(
                        context,
                        tile: tiles[i],
                        unitSubtitle: unitSubtitle,
                        onEdit: onEdit,
                      ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SingleSquircleTile extends StatelessWidget {
  final CtevtTileSpec spec;
  final ErpColors colors;
  final VoidCallback onTap;

  const _SingleSquircleTile({
    required this.spec,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = colors.isDark
        ? spec.accentColor.withValues(alpha: 0.14)
        : spec.lightBg;
    final border = colors.isDark
        ? spec.accentColor.withValues(alpha: 0.34)
        : spec.lightBorder;
    final iconColor = colors.isDark
        ? Color.lerp(spec.accentColor, Colors.white, 0.25)!
        : spec.accentColor;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 8.5, 4, 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: border),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (spec.showCornerChevron)
                Positioned(
                  top: -3,
                  right: 0,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: colors.isDark
                          ? Colors.white12
                          : Colors.white.withValues(alpha: 0.85),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 11,
                      color: colors.textMuted,
                    ),
                  ),
                ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(spec.icon, size: 22, color: iconColor),
                    const SizedBox(height: 5),
                    Text(
                      spec.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.8,
                        fontWeight: FontWeight.w900,
                        color: colors.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    if (spec.subValue != null &&
                        spec.subValue!.trim().isNotEmpty) ...[
                      const SizedBox(height: 1.5),
                      Text(
                        spec.subValue!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 9.8,
                          fontWeight: FontWeight.w800,
                          color: iconColor,
                          fontFeatures: ErpTypography.tabular,
                        ),
                      ),
                    ],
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

/// 4-Item Divided Metadata Strip (Matches Images 2 & 3)
class CtevtFourMetaStrip extends StatelessWidget {
  final List<(IconData icon, Color color, String text)> items;

  const CtevtFourMetaStrip({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8.5),
      decoration: BoxDecoration(
        color: c.subtleSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.borderSubtle),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (int i = 0; i < items.length; i++) ...[
              if (i > 0)
                Container(
                  width: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  color: c.borderStrong,
                ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(items[i].$1, size: 14.5, color: items[i].$2),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        items[i].$3,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.2,
                          fontWeight: FontWeight.w800,
                          color: c.textPrimary,
                          fontFeatures: ErpTypography.tabular,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Progress Bar Box (`Progress (Session)  [====---]  10 / 15  [67%]`)
class CtevtProgressStrip extends StatelessWidget {
  final String label;
  final String countText;
  final int percent;
  final Color barColor;

  const CtevtProgressStrip({
    super.key,
    required this.label,
    required this.countText,
    required this.percent,
    this.barColor = const Color(0xFF5B2EFF),
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final pct = percent.clamp(0, 100);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: c.subtleSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.bar_chart_rounded, size: 15, color: barColor),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.8,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
              ),
              Text(
                countText,
                style: TextStyle(
                  fontSize: 11.8,
                  fontWeight: FontWeight.w900,
                  color: barColor,
                  fontFeatures: ErpTypography.tabular,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7.5, vertical: 2),
                decoration: BoxDecoration(
                  color: barColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$pct%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: c.isDark ? Colors.white : barColor,
                    fontFeatures: ErpTypography.tabular,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: pct / 100.0,
              minHeight: 7,
              backgroundColor:
                  c.isDark ? Colors.white12 : const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom 4-Pill Action Bar (`[👁 View] [✎ Edit] [📖 Secondary] [📖 Primary Green →]`)
class CtevtCardFooterBar extends StatelessWidget {
  final VoidCallback onView;
  final VoidCallback? onEdit;
  final String editLabel;
  final String? thirdLabel;
  final IconData thirdIcon;
  final VoidCallback? onThird;
  final String primaryLabel;
  final IconData primaryIcon;
  final VoidCallback onPrimary;

  const CtevtCardFooterBar({
    super.key,
    required this.onView,
    this.onEdit,
    this.editLabel = 'Edit',
    this.thirdLabel,
    this.thirdIcon = Icons.menu_book_rounded,
    this.onThird,
    required this.primaryLabel,
    this.primaryIcon = Icons.menu_book_rounded,
    required this.onPrimary,
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);

    Widget softPill({
      required IconData icon,
      required String label,
      required Color iconColor,
      required VoidCallback onTap,
    }) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7.5),
            decoration: BoxDecoration(
              color: c.subtleSurface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: c.borderStrong),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14.5, color: iconColor),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        softPill(
          icon: Icons.visibility_outlined,
          label: 'View',
          iconColor: const Color(0xFF5B2EFF),
          onTap: onView,
        ),
        if (onEdit != null) ...[
          const SizedBox(width: 6),
          softPill(
            icon: Icons.edit_outlined,
            label: editLabel,
            iconColor: const Color(0xFF6D28D9),
            onTap: onEdit!,
          ),
        ],
        if (thirdLabel != null && onThird != null) ...[
          const SizedBox(width: 6),
          Flexible(
            child: softPill(
              icon: thirdIcon,
              label: thirdLabel!,
              iconColor: const Color(0xFF4F46E5),
              onTap: onThird!,
            ),
          ),
        ],
        const Spacer(),
        Material(
          color: const Color(0xFF0B8A45),
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            onTap: onPrimary,
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12.5, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(primaryIcon, size: 14.5, color: Colors.white),
                  const SizedBox(width: 5),
                  Text(
                    primaryLabel,
                    style: const TextStyle(
                      fontSize: 11.8,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 3),
                  const Icon(Icons.arrow_forward_rounded,
                      size: 14, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Helper to pick a crisp trade icon based on course title
IconData inferCtevtTradeIcon(String courseOrUnitTitle) {
  final lower = courseOrUnitTitle.toLowerCase();
  if (lower.contains('bake') ||
      lower.contains('cook') ||
      lower.contains('culinary') ||
      lower.contains('kitchen') ||
      lower.contains('food') ||
      lower.contains('barista')) {
    return Icons.bakery_dining_rounded;
  }
  if (lower.contains('beaut') ||
      lower.contains('salon') ||
      lower.contains('hair') ||
      lower.contains('nail') ||
      lower.contains('parlour')) {
    return Icons.spa_rounded;
  }
  if (lower.contains('tailor') ||
      lower.contains('fashion') ||
      lower.contains('garment') ||
      lower.contains('dress')) {
    return Icons.content_cut_rounded;
  }
  if (lower.contains('electr') ||
      lower.contains('plumb') ||
      lower.contains('weld') ||
      lower.contains('auto') ||
      lower.contains('mobile')) {
    return Icons.build_circle_outlined;
  }
  if (lower.contains('comput') ||
      lower.contains('it') ||
      lower.contains('graphic')) {
    return Icons.devices_rounded;
  }
  return Icons.school_rounded;
}

/// ============================================================================
/// CARD 1: SYLLABUS MODULE CARD (`MOD-01`)
/// ============================================================================
class CtevtModuleRefCard extends StatelessWidget {
  final String codePill;
  final String courseTitle;
  final int unitNo;
  final String unitTitle;
  final int totalHours;
  final int theoryHours;
  final int practicalHours;
  final int loggedHours;
  final int plannedSessions;
  final List<CtevtTileSpec> tiles;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;
  final VoidCallback onOpenWorkPlan;

  const CtevtModuleRefCard({
    super.key,
    required this.codePill,
    required this.courseTitle,
    required this.unitNo,
    required this.unitTitle,
    required this.totalHours,
    required this.theoryHours,
    required this.practicalHours,
    required this.loggedHours,
    required this.plannedSessions,
    required this.tiles,
    required this.onView,
    required this.onEdit,
    this.onDelete,
    required this.onOpenWorkPlan,
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final pct = totalHours > 0
        ? ((loggedHours / totalHours) * 100).round().clamp(0, 100)
        : 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.borderSubtle),
        boxShadow: c.isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x143B1D8F),
                  blurRadius: 16,
                  offset: Offset(0, 5),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CtevtCurvedBannerHeader(
            gradientColors: const [
              Color(0xFF432CF3),
              Color(0xFF5A35F8),
              Color(0xFF3B5BF6),
            ],
            icon: Icons.layers_rounded,
            title: 'Syllabus Module',
            subtitle: '$courseTitle • CTEVT Curriculum',
            codePill: codePill,
            statusPill: 'Active ✓',
            onView: onView,
            onEdit: onEdit,
            onDelete: onDelete,
          ),
          Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: c.isDark
                            ? const Color(0xFF312E81)
                            : const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(
                        inferCtevtTradeIcon('$courseTitle $unitTitle'),
                        size: 27,
                        color: const Color(0xFF4F46E5),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF6D28D9),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'Unit $unitNo',
                                  style: const TextStyle(
                                    fontSize: 10.8,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '$plannedSessions Sessions Planned',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: c.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            unitTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.2,
                              fontWeight: FontWeight.w900,
                              color: c.textPrimary,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                CtevtFourMetaStrip(
                  items: [
                    (
                      Icons.timer_outlined,
                      const Color(0xFF6D28D9),
                      '$totalHours hrs',
                    ),
                    (
                      Icons.menu_book_rounded,
                      const Color(0xFF4F46E5),
                      'T: ${theoryHours}h',
                    ),
                    (
                      Icons.science_outlined,
                      const Color(0xFF059669),
                      'P: ${practicalHours}h',
                    ),
                    (
                      Icons.military_tech_outlined,
                      const Color(0xFFD97706),
                      '100 Marks',
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                CtevtFiveTileRow(
                  tiles: tiles,
                  unitSubtitle: 'Unit $unitNo • $unitTitle',
                  onEdit: onEdit,
                ),
                const SizedBox(height: 11),
                CtevtProgressStrip(
                  label: 'Logged Hours (Log Book)',
                  countText: '$loggedHours / ${totalHours}h',
                  percent: pct,
                ),
                const SizedBox(height: 11),
                CtevtCardFooterBar(
                  onView: onView,
                  onEdit: onEdit,
                  thirdLabel: 'Sessions',
                  thirdIcon: Icons.event_note_rounded,
                  onThird: onOpenWorkPlan,
                  primaryLabel: 'Work Plan',
                  primaryIcon: Icons.calendar_month_rounded,
                  onPrimary: onOpenWorkPlan,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ============================================================================
/// CARD 2: EXACT IMAGE 1 — WORK PLAN CARD (`WP-045`)
/// ============================================================================
class CtevtWorkPlanRefCard extends StatelessWidget {
  final String codePill;
  final bool isLinked;
  final String bsDate;
  final String adDate;
  final String dayPillText;
  final String durationText;
  final String status;
  final ValueChanged<String>? onStatusChanged;
  final String unitBadge;
  final String unitTitle;
  final int sessionIndex;
  final int totalSessions;
  final List<CtevtTileSpec> fiveTiles;
  final CtevtTileSpec assessmentTile;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback? onDuplicate;
  final VoidCallback? onDelete;
  final VoidCallback onOpenLessonPlan;
  final VoidCallback onOpenLogBook;

  const CtevtWorkPlanRefCard({
    super.key,
    required this.codePill,
    required this.isLinked,
    required this.bsDate,
    required this.adDate,
    required this.dayPillText,
    required this.durationText,
    required this.status,
    this.onStatusChanged,
    required this.unitBadge,
    required this.unitTitle,
    required this.sessionIndex,
    required this.totalSessions,
    required this.fiveTiles,
    required this.assessmentTile,
    required this.onView,
    required this.onEdit,
    this.onDuplicate,
    this.onDelete,
    required this.onOpenLessonPlan,
    required this.onOpenLogBook,
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final safeTot = totalSessions < 1 ? 1 : totalSessions;
    final pct = ((sessionIndex / safeTot) * 100).round().clamp(0, 100);
    final isDone = status == 'Completed';
    final statusBg = isDone
        ? const Color(0xFFD1FAE5)
        : (status == 'Rescheduled'
            ? const Color(0xFFE0F2FE)
            : const Color(0xFFFEF3C7));
    final statusFg = isDone
        ? const Color(0xFF065F46)
        : (status == 'Rescheduled'
            ? const Color(0xFF075985)
            : const Color(0xFF92400E));

    final statusPillWidget = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: statusBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isDone
                ? Icons.check_circle_rounded
                : Icons.hourglass_bottom_rounded,
            size: 13.5,
            color: statusFg,
          ),
          const SizedBox(width: 4),
          Text(
            status,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              color: statusFg,
            ),
          ),
          if (onStatusChanged != null)
            Icon(Icons.arrow_drop_down_rounded, size: 17, color: statusFg),
        ],
      ),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.borderSubtle),
        boxShadow: c.isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x144C1D95),
                  blurRadius: 16,
                  offset: Offset(0, 5),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CtevtCurvedBannerHeader(
            gradientColors: const [
              Color(0xFF5D2BF6),
              Color(0xFF4F35F6),
              Color(0xFF3B3BF4),
            ],
            icon: Icons.assignment_turned_in_outlined,
            title: 'Work Plan',
            subtitle: 'Daily Training Activity Plan',
            codePill: codePill,
            statusPill: isLinked ? 'Linked ✓' : 'Unit Plan',
            statusIcon: Icons.link_rounded,
            onView: onView,
            onEdit: onEdit,
            onDuplicate: onDuplicate,
            onDelete: onDelete,
          ),
          Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Row 1: Date (BS + AD) | Day Pill | Duration | Pending Dropdown
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8.5),
                  decoration: BoxDecoration(
                    color: c.subtleSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.borderSubtle),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.calendar_month_rounded,
                              size: 20, color: Color(0xFF6D28D9)),
                          const SizedBox(width: 6),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'मिति (Date)',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: c.textMuted,
                                ),
                              ),
                              Text(
                                '$bsDate BS',
                                style: TextStyle(
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w900,
                                  color: c.textPrimary,
                                  fontFeatures: ErpTypography.tabular,
                                ),
                              ),
                              Text(
                                '($adDate)',
                                style: TextStyle(
                                  fontSize: 10.2,
                                  fontWeight: FontWeight.w600,
                                  color: c.textMuted,
                                  fontFeatures: ErpTypography.tabular,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDE9FE),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          dayPillText,
                          style: const TextStyle(
                            fontSize: 11.2,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF5B21B6),
                          ),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.access_time_rounded,
                              size: 18, color: Color(0xFF6D28D9)),
                          const SizedBox(width: 4),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Duration',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: c.textMuted,
                                ),
                              ),
                              Text(
                                durationText,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: c.textPrimary,
                                  fontFeatures: ErpTypography.tabular,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (onStatusChanged != null)
                        PopupMenuButton<String>(
                          onSelected: onStatusChanged,
                          itemBuilder: (_) =>
                              const ['Pending', 'Completed', 'Rescheduled']
                                  .map((s) => PopupMenuItem<String>(
                                        value: s,
                                        child: Text(s,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w800)),
                                      ))
                                  .toList(),
                          child: statusPillWidget,
                        )
                      else
                        statusPillWidget,
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Row 2: [Unit X] | Unit Title | [Session X / Y]
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: c.subtleSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF5B2EFF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.layers_rounded,
                                size: 13.5, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              unitBadge,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          unitTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.8,
                            fontWeight: FontWeight.w900,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8.5, vertical: 4.5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDE9FE),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Session $sessionIndex / $safeTot',
                          style: const TextStyle(
                            fontSize: 10.8,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF5B21B6),
                            fontFeatures: ErpTypography.tabular,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Row 3: 5 Pastel Squircle Tiles
                CtevtFiveTileRow(
                  tiles: fiveTiles,
                  unitSubtitle: '$unitBadge • $unitTitle',
                  onEdit: onEdit,
                ),
                const SizedBox(height: 10),

                // Row 4: Split Assessment Tile + Session Progress Bar
                Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => showCtevtTileQuickSheet(
                            context,
                            tile: assessmentTile,
                            unitSubtitle: '$unitBadge • $unitTitle',
                            onEdit: onEdit,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 14),
                            decoration: BoxDecoration(
                              color: c.isDark
                                  ? const Color(0xFF059669)
                                      .withValues(alpha: 0.16)
                                  : const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: c.isDark
                                    ? const Color(0xFF059669)
                                        .withValues(alpha: 0.35)
                                    : const Color(0xFFD1FAE5),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.fact_check_outlined,
                                    size: 20, color: Color(0xFF059669)),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Text(
                                    'Assessment',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                ),
                                Icon(Icons.chevron_right_rounded,
                                    size: 16, color: c.textMuted),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 7,
                      child: CtevtProgressStrip(
                        label: 'Progress',
                        countText: '$sessionIndex / $safeTot',
                        percent: pct,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),

                // Row 5: Footer Bar
                CtevtCardFooterBar(
                  onView: onView,
                  onEdit: onEdit,
                  thirdLabel: 'Lesson Plan',
                  thirdIcon: Icons.menu_book_outlined,
                  onThird: onOpenLessonPlan,
                  primaryLabel: 'Log Book',
                  primaryIcon: Icons.auto_stories_rounded,
                  onPrimary: onOpenLogBook,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ============================================================================
/// CARD 3: EXACT IMAGE 2 — 4-STEP LESSON PLAN CARD (`LP-001`)
/// ============================================================================
class CtevtLessonPlanRefCard extends StatelessWidget {
  final String codePill;
  final bool isLinked;
  final String unitBadge;
  final String unitTitle;
  final String bsDate;
  final String durationText;
  final String shiftLabel;
  final List<(String title, String mins, String fullText)> fourSteps;
  final List<CtevtTileSpec> fiveTiles;
  final int sessionIndex;
  final int totalSessions;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback? onDuplicate;
  final VoidCallback? onDelete;
  final VoidCallback onOpenLogBook;

  const CtevtLessonPlanRefCard({
    super.key,
    required this.codePill,
    required this.isLinked,
    required this.unitBadge,
    required this.unitTitle,
    required this.bsDate,
    required this.durationText,
    required this.shiftLabel,
    required this.fourSteps,
    required this.fiveTiles,
    required this.sessionIndex,
    required this.totalSessions,
    required this.onView,
    required this.onEdit,
    this.onDuplicate,
    this.onDelete,
    required this.onOpenLogBook,
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final safeTot = totalSessions < 1 ? 1 : totalSessions;
    final pct = ((sessionIndex / safeTot) * 100).round().clamp(0, 100);

    final stepStyles = [
      (
        const Color(0xFFF3E8FF),
        const Color(0xFFDDD6FE),
        const Color(0xFF7C3AED),
        Icons.chat_bubble_outline_rounded,
      ),
      (
        const Color(0xFFFFFBEB),
        const Color(0xFFFDE68A),
        const Color(0xFFD97706),
        Icons.ondemand_video_rounded,
      ),
      (
        const Color(0xFFECFDF5),
        const Color(0xFFA7F3D0),
        const Color(0xFF059669),
        Icons.science_outlined,
      ),
      (
        const Color(0xFFEFF6FF),
        const Color(0xFFBFDBFE),
        const Color(0xFF2563EB),
        Icons.check_box_outlined,
      ),
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.borderSubtle),
        boxShadow: c.isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x14312E81),
                  blurRadius: 16,
                  offset: Offset(0, 5),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CtevtCurvedBannerHeader(
            gradientColors: const [
              Color(0xFF7B2CBF),
              Color(0xFF4C35E8),
              Color(0xFF1D39F0),
            ],
            icon: Icons.assignment_rounded,
            title: 'Lesson Plan',
            subtitle: 'CTEVT • $unitBadge',
            codePill: codePill,
            statusPill: isLinked ? 'Linked ✓' : 'Draft',
            statusIcon: Icons.link_rounded,
            onView: onView,
            onEdit: onEdit,
            onDuplicate: onDuplicate,
            onDelete: onDelete,
          ),
          Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Trade Squircle Icon + Title
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: c.isDark
                            ? const Color(0xFF4C1D95)
                            : const Color(0xFFEDE9FE),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(
                        inferCtevtTradeIcon(unitTitle),
                        size: 27,
                        color: const Color(0xFF6D28D9),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            unitTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w900,
                              color: c.textPrimary,
                              height: 1.24,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '4-Step Instructional Plan',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: c.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),

                // 4-Item Info Strip
                CtevtFourMetaStrip(
                  items: [
                    (
                      Icons.calendar_month_rounded,
                      const Color(0xFF6D28D9),
                      bsDate,
                    ),
                    (
                      Icons.layers_rounded,
                      const Color(0xFF5B2EFF),
                      unitBadge,
                    ),
                    (
                      Icons.access_time_rounded,
                      const Color(0xFF6D28D9),
                      durationText,
                    ),
                    (
                      Icons.groups_rounded,
                      const Color(0xFFD97706),
                      shiftLabel,
                    ),
                  ],
                ),
                const SizedBox(height: 11),

                // Connected 4-Step Teaching Activities Row (1 Intro > 2 Demo > 3 Practice > 4 Check)
                Row(
                  children: [
                    for (int i = 0; i < 4 && i < fourSteps.length; i++) ...[
                      if (i > 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 1),
                          child: Icon(Icons.chevron_right_rounded,
                              size: 14, color: c.textMuted),
                        ),
                      Expanded(
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => showCtevtTileQuickSheet(
                              context,
                              tile: CtevtTileSpec(
                                label: fourSteps[i].$1,
                                icon: stepStyles[i].$4,
                                lightBg: stepStyles[i].$1,
                                lightBorder: stepStyles[i].$2,
                                accentColor: stepStyles[i].$3,
                                popupTitle:
                                    'Step ${i + 1}: ${fourSteps[i].$1} (${fourSteps[i].$2})',
                                popupBody: fourSteps[i].$3,
                              ),
                              unitSubtitle: '$unitBadge • $unitTitle',
                              onEdit: onEdit,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 8),
                              decoration: BoxDecoration(
                                color: c.isDark
                                    ? stepStyles[i]
                                        .$3
                                        .withValues(alpha: 0.14)
                                    : stepStyles[i].$1,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: c.isDark
                                      ? stepStyles[i]
                                          .$3
                                          .withValues(alpha: 0.34)
                                      : stepStyles[i].$2,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        width: 17,
                                        height: 17,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: stepStyles[i]
                                              .$3
                                              .withValues(alpha: 0.2),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text(
                                          '${i + 1}',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                            color: c.isDark
                                                ? Colors.white
                                                : stepStyles[i].$3,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(stepStyles[i].$4,
                                          size: 16, color: stepStyles[i].$3),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    fourSteps[i].$1,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    fourSteps[i].$2,
                                    style: TextStyle(
                                      fontSize: 10.2,
                                      fontWeight: FontWeight.w700,
                                      color: c.textSecondary,
                                      fontFeatures: ErpTypography.tabular,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),

                // 5 Pastel Squircle Tiles
                CtevtFiveTileRow(
                  tiles: fiveTiles,
                  unitSubtitle: '$unitBadge • $unitTitle',
                  onEdit: onEdit,
                ),
                const SizedBox(height: 10),

                // Session Progress Bar
                CtevtProgressStrip(
                  label: 'Progress (Session)',
                  countText: '$sessionIndex / $safeTot',
                  percent: pct,
                ),
                const SizedBox(height: 11),

                // Footer Bar
                CtevtCardFooterBar(
                  onView: onView,
                  onEdit: onEdit,
                  thirdLabel: 'Details',
                  thirdIcon: Icons.article_outlined,
                  onThird: onView,
                  primaryLabel: 'Log Book',
                  primaryIcon: Icons.auto_stories_rounded,
                  onPrimary: onOpenLogBook,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ============================================================================
/// CARD 4: EXACT IMAGE 3 — DAILY CLASS & LAB LOG BOOK CARD (`LB-001`)
/// ============================================================================
class CtevtLogBookRefCard extends StatelessWidget {
  final String codePill;
  final bool isDelivered;
  final String unitBadge;
  final String unitTitle;
  final String bsDate;
  final String durationText;
  final String shiftLabel;
  final String sessionText;
  final List<CtevtTileSpec> fiveTiles;
  final VoidCallback onShowRemarks;
  final VoidCallback onOpenEvaluation;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  const CtevtLogBookRefCard({
    super.key,
    required this.codePill,
    required this.isDelivered,
    required this.unitBadge,
    required this.unitTitle,
    required this.bsDate,
    required this.durationText,
    required this.shiftLabel,
    required this.sessionText,
    required this.fiveTiles,
    required this.onShowRemarks,
    required this.onOpenEvaluation,
    required this.onView,
    required this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.borderSubtle),
        boxShadow: c.isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x14065F46),
                  blurRadius: 16,
                  offset: Offset(0, 5),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CtevtCurvedBannerHeader(
            gradientColors: const [
              Color(0xFF059669),
              Color(0xFF077A68),
              Color(0xFF064E5C),
            ],
            icon: Icons.menu_book_rounded,
            title: 'Daily Class & Lab Log Book',
            subtitle: 'CTEVT • Class Record',
            codePill: codePill,
            statusPill: isDelivered ? '✓ Delivered' : 'Draft',
            statusTextColor: isDelivered
                ? const Color(0xFF047857)
                : const Color(0xFFB45309),
            onView: onView,
            onEdit: onEdit,
            onDelete: onDelete,
          ),
          Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: c.isDark
                            ? const Color(0xFF064E3B)
                            : const Color(0xFFD1FAE5),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(
                        inferCtevtTradeIcon(unitTitle),
                        size: 27,
                        color: const Color(0xFF059669),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: const Color(0xFF6D28D9),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              unitBadge,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  unitTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.2,
                                    fontWeight: FontWeight.w900,
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                              Icon(Icons.chevron_right_rounded,
                                  size: 18, color: c.textMuted),
                            ],
                          ),
                          Text(
                            'Log Book (Daily Class & Lab)',
                            style: TextStyle(
                              fontSize: 11.8,
                              fontWeight: FontWeight.w600,
                              color: c.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),

                CtevtFourMetaStrip(
                  items: [
                    (
                      Icons.calendar_month_rounded,
                      const Color(0xFF6D28D9),
                      bsDate,
                    ),
                    (
                      Icons.access_time_rounded,
                      const Color(0xFF6D28D9),
                      durationText,
                    ),
                    (
                      Icons.groups_rounded,
                      const Color(0xFFD97706),
                      shiftLabel,
                    ),
                    (
                      Icons.layers_rounded,
                      const Color(0xFF6D28D9),
                      sessionText,
                    ),
                  ],
                ),
                const SizedBox(height: 11),

                // 5 Pastel Squircle Tiles (Theory, Practical, Participation, Materials, Evidence)
                CtevtFiveTileRow(
                  tiles: fiveTiles,
                  unitSubtitle: '$unitBadge • $unitTitle',
                  onEdit: onEdit,
                ),
                const SizedBox(height: 10),

                // 2 Wide Chevron Buttons: Trainer Remarks > | Evaluation >
                Row(
                  children: [
                    Expanded(
                      child: _WideChevronBox(
                        icon: Icons.chat_outlined,
                        iconColor: const Color(0xFF6D28D9),
                        label: 'Trainer Remarks',
                        onTap: onShowRemarks,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _WideChevronBox(
                        icon: Icons.fact_check_outlined,
                        iconColor: const Color(0xFF4F46E5),
                        label: 'Evaluation',
                        onTap: onOpenEvaluation,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),

                CtevtCardFooterBar(
                  onView: onView,
                  onEdit: onEdit,
                  thirdLabel: 'Details',
                  thirdIcon: Icons.article_outlined,
                  onThird: onView,
                  primaryLabel: 'Full Log',
                  primaryIcon: Icons.menu_book_rounded,
                  onPrimary: onView,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WideChevronBox extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  const _WideChevronBox({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
          decoration: BoxDecoration(
            color: c.isDark ? c.subtleSurface : const Color(0xFFF5F3FF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: c.isDark ? c.borderStrong : const Color(0xFFE9D5FF),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: c.textPrimary,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 17, color: c.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// ============================================================================
/// CARD 5: COMPETENCY EVALUATION SCORECARD (`EV-014`)
/// ============================================================================
class CtevtEvaluationRefCard extends StatelessWidget {
  final String codePill;
  final bool isCompetent;
  final String studentName;
  final String studentTgid;
  final String unitBadge;
  final String unitTitle;
  final double theoryMarks;
  final double practicalMarks;
  final double totalMarks;
  final String grade;
  final List<CtevtTileSpec> fiveTiles;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;
  final VoidCallback onOpenProgress;

  const CtevtEvaluationRefCard({
    super.key,
    required this.codePill,
    required this.isCompetent,
    required this.studentName,
    required this.studentTgid,
    required this.unitBadge,
    required this.unitTitle,
    required this.theoryMarks,
    required this.practicalMarks,
    required this.totalMarks,
    required this.grade,
    required this.fiveTiles,
    required this.onView,
    required this.onEdit,
    this.onDelete,
    required this.onOpenProgress,
  });

  String _initials(String raw) {
    final p =
        raw.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (p.isEmpty) return 'T';
    if (p.length == 1) return p.first[0].toUpperCase();
    return '${p.first[0]}${p.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.borderSubtle),
        boxShadow: c.isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x140F766E),
                  blurRadius: 16,
                  offset: Offset(0, 5),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CtevtCurvedBannerHeader(
            gradientColors: const [
              Color(0xFF0F766E),
              Color(0xFF0E7490),
              Color(0xFF1D4ED8),
            ],
            icon: Icons.fact_check_rounded,
            title: 'Competency Evaluation',
            subtitle: 'CTEVT • $unitBadge Assessment',
            codePill: codePill,
            statusPill: isCompetent ? '✓ Competent' : '⏳ NYC',
            statusTextColor: isCompetent
                ? const Color(0xFF047857)
                : const Color(0xFFB45309),
            onView: onView,
            onEdit: onEdit,
            onDelete: onDelete,
          ),
          Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isCompetent
                            ? const Color(0xFFD1FAE5)
                            : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Text(
                        _initials(studentName),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: isCompetent
                              ? const Color(0xFF065F46)
                              : const Color(0xFF92400E),
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8.5, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF6D28D9),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  unitBadge,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: c.subtleSurface,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: c.borderStrong),
                                ),
                                child: Text(
                                  studentTgid,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: c.textSecondary,
                                    fontFeatures: ErpTypography.tabular,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            studentName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w900,
                              color: c.textPrimary,
                            ),
                          ),
                          Text(
                            unitTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.8,
                              fontWeight: FontWeight.w600,
                              color: c.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),

                CtevtFourMetaStrip(
                  items: [
                    (
                      Icons.menu_book_rounded,
                      const Color(0xFF6D28D9),
                      'T: ${theoryMarks.toStringAsFixed(0)}/20',
                    ),
                    (
                      Icons.science_outlined,
                      const Color(0xFF059669),
                      'P: ${practicalMarks.toStringAsFixed(0)}/80',
                    ),
                    (
                      Icons.insights_rounded,
                      const Color(0xFF2563EB),
                      '${totalMarks.toStringAsFixed(0)}/100',
                    ),
                    (
                      Icons.workspace_premium_rounded,
                      const Color(0xFFD97706),
                      grade,
                    ),
                  ],
                ),
                const SizedBox(height: 11),

                CtevtFiveTileRow(
                  tiles: fiveTiles,
                  unitSubtitle: '$studentName • $unitBadge',
                  onEdit: onEdit,
                ),
                const SizedBox(height: 10),

                CtevtProgressStrip(
                  label: 'Competency Score',
                  countText: '${totalMarks.toStringAsFixed(0)} / 100',
                  percent: totalMarks.round(),
                  barColor: isCompetent
                      ? const Color(0xFF059669)
                      : const Color(0xFFD97706),
                ),
                const SizedBox(height: 11),

                CtevtCardFooterBar(
                  onView: onView,
                  onEdit: onEdit,
                  editLabel: 'Score',
                  thirdLabel: 'Rubric',
                  thirdIcon: Icons.checklist_rounded,
                  onThird: onView,
                  primaryLabel: 'Progress',
                  primaryIcon: Icons.leaderboard_rounded,
                  onPrimary: onOpenProgress,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ============================================================================
/// CARD 6: TRAINING PROGRESS & FINAL ASSESSMENT REPORT CARD (`TP-1043`)
/// ============================================================================
class CtevtTrainingProgressRefCard extends StatelessWidget {
  final String codePill;
  final bool isCertificateReady;
  final String studentName;
  final String studentTgid;
  final String courseTitle;
  final String batchLabel;
  final String gradeBadge;
  final int completedUnits;
  final int totalUnits;
  final double avgTheoryPct;
  final double avgPracticalPct;
  final double attendancePct;
  final int loggedHours;
  final int totalCourseHours;
  final List<CtevtTileSpec> fiveTiles;
  final VoidCallback onViewFinalReport;
  final VoidCallback onOpenUnits;
  final VoidCallback onOpenMarks;

  const CtevtTrainingProgressRefCard({
    super.key,
    required this.codePill,
    required this.isCertificateReady,
    required this.studentName,
    required this.studentTgid,
    required this.courseTitle,
    required this.batchLabel,
    required this.gradeBadge,
    required this.completedUnits,
    required this.totalUnits,
    required this.avgTheoryPct,
    required this.avgPracticalPct,
    required this.attendancePct,
    required this.loggedHours,
    required this.totalCourseHours,
    required this.fiveTiles,
    required this.onViewFinalReport,
    required this.onOpenUnits,
    required this.onOpenMarks,
  });

  @override
  Widget build(BuildContext context) {
    final c = ErpColors.of(context);
    final pct = totalCourseHours > 0
        ? ((loggedHours / totalCourseHours) * 100).round().clamp(0, 100)
        : 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.borderSubtle),
        boxShadow: c.isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x140B2347),
                  blurRadius: 16,
                  offset: Offset(0, 5),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CtevtCurvedBannerHeader(
            gradientColors: const [
              Color(0xFF0B2347),
              Color(0xFF1E3A8A),
              Color(0xFF059669),
            ],
            icon: Icons.workspace_premium_rounded,
            title: 'Training Progress',
            subtitle: 'CTEVT • Final Assessment Summary',
            codePill: codePill,
            statusPill: isCertificateReady ? '🎓 Eligible ✓' : 'In Training',
            statusTextColor: isCertificateReady
                ? const Color(0xFF047857)
                : const Color(0xFF1D4ED8),
            onView: onViewFinalReport,
          ),
          Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: c.isDark
                            ? const Color(0xFF1E3A8A)
                            : const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(
                        inferCtevtTradeIcon(courseTitle),
                        size: 27,
                        color: const Color(0xFF1D4ED8),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8.5, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF059669),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  gradeBadge,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: c.subtleSurface,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: c.borderStrong),
                                ),
                                child: Text(
                                  batchLabel,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$studentName ($studentTgid)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.2,
                              fontWeight: FontWeight.w900,
                              color: c.textPrimary,
                            ),
                          ),
                          Text(
                            '$courseTitle • ${totalCourseHours}h Curriculum',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.8,
                              fontWeight: FontWeight.w600,
                              color: c.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),

                CtevtFourMetaStrip(
                  items: [
                    (
                      Icons.layers_rounded,
                      const Color(0xFF4F46E5),
                      '$completedUnits/${totalUnits < 1 ? 1 : totalUnits} Units',
                    ),
                    (
                      Icons.psychology_outlined,
                      const Color(0xFF6D28D9),
                      'T: ${avgTheoryPct.toStringAsFixed(0)}%',
                    ),
                    (
                      Icons.science_outlined,
                      const Color(0xFF059669),
                      'P: ${avgPracticalPct.toStringAsFixed(0)}%',
                    ),
                    (
                      Icons.fact_check_outlined,
                      const Color(0xFFD97706),
                      'Att: ${attendancePct.toStringAsFixed(0)}%',
                    ),
                  ],
                ),
                const SizedBox(height: 11),

                CtevtFiveTileRow(
                  tiles: fiveTiles,
                  unitSubtitle: '$studentName • $courseTitle',
                ),
                const SizedBox(height: 10),

                CtevtProgressStrip(
                  label: 'Overall Course Hours',
                  countText: '$loggedHours / ${totalCourseHours}h',
                  percent: pct,
                  barColor: const Color(0xFF059669),
                ),
                const SizedBox(height: 11),

                CtevtCardFooterBar(
                  onView: onViewFinalReport,
                  onEdit: onOpenMarks,
                  editLabel: 'Marks',
                  thirdLabel: 'Units',
                  thirdIcon: Icons.layers_outlined,
                  onThird: onOpenUnits,
                  primaryLabel: 'Final Report',
                  primaryIcon: Icons.workspace_premium_rounded,
                  onPrimary: onViewFinalReport,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
