import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/erp_tokens.dart';
import 'erp_entity_card.dart';

class ErpDetailChip {
  final String label;
  final IconData icon;
  final ErpTone tone;

  const ErpDetailChip({
    required this.label,
    required this.icon,
    this.tone = ErpTone.brand,
  });
}

class ErpDetailSection {
  final String title;
  final String content;
  final IconData icon;
  final ErpTone tone;

  const ErpDetailSection({
    required this.title,
    required this.content,
    this.icon = Icons.article_outlined,
    this.tone = ErpTone.brand,
  });
}

/// 2nd Tier of the 2-Tier Presentation System:
/// Full 360° Draggable Bottom Sheet showing untruncated multi-field CTEVT / ERP records
/// (Syllabus, Work Plan, Lesson Plan, Daily Log Book, Evaluations, Admissions, OJT, Placements, CRM, Finance).
Future<void> showErpDetailSheet(
  BuildContext context, {
  required String title,
  String? code,
  String? subtitle,
  String? statusLabel,
  ErpTone? tone,
  String? avatarText,
  IconData? avatarIcon,
  List<ErpDetailChip> chips = const [],
  List<ErpCardField> fields = const [],
  List<ErpDetailSection> sections = const [],
  VoidCallback? onEdit,
  VoidCallback? onDelete,
  VoidCallback? onCall,
  VoidCallback? onWhatsApp,
  String? primaryActionLabel,
  IconData? primaryActionIcon,
  VoidCallback? onPrimaryAction,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      final c = ErpColors.of(sheetCtx);
      final resolvedTone = tone ?? ErpColors.inferTone(statusLabel);
      final palette = c.tone(resolvedTone);

      String buildCopySummary() {
        final buf = StringBuffer();
        buf.writeln(title);
        if (code != null && code.isNotEmpty) buf.writeln('ID/Code: $code');
        if (subtitle != null && subtitle.isNotEmpty) buf.writeln(subtitle);
        if (statusLabel != null && statusLabel.isNotEmpty) {
          buf.writeln('Status: $statusLabel');
        }
        for (final ch in chips) {
          buf.writeln('• ${ch.label}');
        }
        if (fields.isNotEmpty) {
          buf.writeln('');
          for (final f in fields) {
            if (f.value.trim().isNotEmpty) {
              buf.writeln('${f.label}: ${f.value}');
            }
          }
        }
        for (final sec in sections) {
          if (sec.content.trim().isNotEmpty) {
            buf.writeln('\n[${sec.title}]');
            buf.writeln(sec.content.trim());
          }
        }
        return buf.toString().trim();
      }

      final nonEmptySections =
          sections.where((s) => s.content.trim().isNotEmpty).toList();

      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.84,
        minChildSize: 0.52,
        maxChildSize: 0.96,
        builder: (_, scrollCtrl) => Container(
          decoration: BoxDecoration(
            color: c.cardBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            border: Border.all(color: c.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.borderStrong,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),

              // Sticky Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 12, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: palette.softBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: palette.border),
                      ),
                      alignment: Alignment.center,
                      child: avatarIcon != null
                          ? Icon(avatarIcon, size: 22, color: palette.accent)
                          : Text(
                              (avatarText != null && avatarText.isNotEmpty)
                                  ? avatarText
                                  : (title.isNotEmpty
                                      ? title[0].toUpperCase()
                                      : 'G'),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: palette.fg,
                              ),
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w900,
                              height: 1.3,
                              color: c.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 6,
                            runSpacing: 5,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (code != null && code.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2.5),
                                  decoration: BoxDecoration(
                                    color: c.codeBg,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    code,
                                    style: ErpTypography.codePill(c),
                                  ),
                                ),
                              if (statusLabel != null &&
                                  statusLabel.isNotEmpty)
                                ErpStatusBadge(
                                  label: statusLabel,
                                  tone: resolvedTone,
                                ),
                              if (subtitle != null && subtitle.isNotEmpty)
                                Text(
                                  subtitle,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: c.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copy Full Details',
                      icon: Icon(Icons.copy_rounded,
                          size: 19, color: c.textSecondary),
                      onPressed: () async {
                        await Clipboard.setData(
                            ClipboardData(text: buildCopySummary()));
                        if (sheetCtx.mounted) {
                          ScaffoldMessenger.of(sheetCtx).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Full record details copied to clipboard!'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: Icon(Icons.close_rounded, color: c.textSecondary),
                      onPressed: () => Navigator.pop(sheetCtx),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: c.borderSubtle),

              // Scrollable 360° Full Body
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                  children: [
                    // 1. Relational / Date Context Chips
                    if (chips.isNotEmpty) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: chips.map((ch) {
                          final cp = c.tone(ch.tone);
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: cp.softBg,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(color: cp.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(ch.icon, size: 14, color: cp.fg),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    ch.label,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: cp.fg,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // 2. Structured Key Metadata Grid (Full Untruncated Values)
                    if (fields.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: c.subtleSurface,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: c.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: _buildFullFields(c, fields),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // 3. Long Multi-Line Structured Reading Sections
                    for (final sec in nonEmptySections) ...[
                      Builder(
                        builder: (_) {
                          final sp = c.tone(sec.tone);
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: c.subtleSurface,
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(color: c.borderSubtle),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8.5),
                                  decoration: BoxDecoration(
                                    color: sp.softBg,
                                    border: Border(
                                      bottom: BorderSide(color: sp.border),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(sec.icon, size: 16, color: sp.fg),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          sec.title,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.2,
                                            color: sp.fg,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(13),
                                  child: SelectableText(
                                    sec.content.trim(),
                                    style: ErpTypography.readingBody(c),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),

              // Sticky Safe-Area Bottom Action Bar
              if (onCall != null ||
                  onWhatsApp != null ||
                  onEdit != null ||
                  onDelete != null ||
                  onPrimaryAction != null)
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  decoration: BoxDecoration(
                    color: c.dockSurface,
                    border: Border(top: BorderSide(color: c.borderSubtle)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (onCall != null) ...[
                              OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.pop(sheetCtx);
                                  onCall();
                                },
                                icon: const Icon(Icons.call_rounded,
                                    size: 17, color: Color(0xFF059669)),
                                label: const Text('Call'),
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (onWhatsApp != null) ...[
                              OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.pop(sheetCtx);
                                  onWhatsApp();
                                },
                                icon: const Icon(Icons.chat_rounded,
                                    size: 17, color: Color(0xFF16A34A)),
                                label: const Text('WhatsApp'),
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (onDelete != null)
                              IconButton.outlined(
                                tooltip: 'Delete Record',
                                onPressed: () {
                                  Navigator.pop(sheetCtx);
                                  onDelete();
                                },
                                icon: const Icon(Icons.delete_outline_rounded,
                                    color: Color(0xFFE11D48), size: 20),
                              ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (onEdit != null)
                              FilledButton.tonalIcon(
                                onPressed: () {
                                  Navigator.pop(sheetCtx);
                                  onEdit();
                                },
                                icon: const Icon(Icons.edit_rounded, size: 17),
                                label: const Text('Edit'),
                              ),
                            if (onEdit != null && onPrimaryAction != null)
                              const SizedBox(width: 8),
                            if (onPrimaryAction != null &&
                                primaryActionLabel != null)
                              FilledButton.icon(
                                onPressed: () {
                                  Navigator.pop(sheetCtx);
                                  onPrimaryAction();
                                },
                                icon: Icon(
                                    primaryActionIcon ?? Icons.check_rounded,
                                    size: 17),
                                label: Text(primaryActionLabel),
                              ),
                          ],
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
}

List<Widget> _buildFullFields(ErpColors c, List<ErpCardField> fields) {
  final rows = <Widget>[];
  int i = 0;
  while (i < fields.length) {
    final cur = fields[i];
    if (cur.fullWidth || i + 1 >= fields.length || fields[i + 1].fullWidth) {
      rows.add(_detailFieldCell(c, cur));
      i += 1;
    } else {
      final nxt = fields[i + 1];
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _detailFieldCell(c, cur)),
            const SizedBox(width: 12),
            Expanded(child: _detailFieldCell(c, nxt)),
          ],
        ),
      );
      i += 2;
    }
    if (i < fields.length) {
      rows.add(const SizedBox(height: 10));
    }
  }
  return rows;
}

Widget _detailFieldCell(ErpColors c, ErpCardField f) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (f.icon != null) ...[
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(f.icon, size: 15, color: f.iconColor ?? c.textMuted),
        ),
        const SizedBox(width: 6),
      ],
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              f.label.toUpperCase(),
              style: ErpTypography.fieldLabel(c),
            ),
            const SizedBox(height: 2),
            SelectableText(
              f.value.trim().isEmpty ? '—' : f.value,
              style: ErpTypography.fieldValue(c, color: f.valueColor),
            ),
          ],
        ),
      ),
    ],
  );
}
