import 'package:flutter/material.dart';

/// Semantic color tones mapped across all 4 Material 3 themes
/// (Executive Light, Deep Navy, Dark Graphite, Warm Sand) for Gate 03 WCAG AA contrast.
enum ErpTone {
  brand,
  success,
  warning,
  danger,
  info,
  purple,
  teal,
  neutral,
}

class ErpTonePalette {
  final Color accent;
  final Color fg;
  final Color softBg;
  final Color border;

  const ErpTonePalette({
    required this.accent,
    required this.fg,
    required this.softBg,
    required this.border,
  });
}

class ErpColors {
  final bool isDark;
  final Color cardBg;
  final Color subtleSurface;
  final Color dockSurface;
  final Color borderSubtle;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color codeBg;
  final Color codeFg;

  const ErpColors({
    required this.isDark,
    required this.cardBg,
    required this.subtleSurface,
    required this.dockSurface,
    required this.borderSubtle,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.codeBg,
    required this.codeFg,
  });

  factory ErpColors.of(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final scBg = theme.scaffoldBackgroundColor;

    if (isDark) {
      // Distinguish Deep Navy (#0B162C) vs Dark Graphite (#121417)
      final isNavy = scBg.toARGB32() == const Color(0xFF0B162C).toARGB32();
      return ErpColors(
        isDark: true,
        cardBg: isNavy ? const Color(0xFF12213D) : const Color(0xFF1B1F26),
        subtleSurface:
            isNavy ? const Color(0xFF0D1930) : const Color(0xFF14171D),
        dockSurface:
            isNavy ? const Color(0xFF0F1C36) : const Color(0xFF161A20),
        borderSubtle:
            isNavy ? const Color(0xFF24385E) : const Color(0xFF2C323D),
        borderStrong:
            isNavy ? const Color(0xFF334E80) : const Color(0xFF3D4554),
        textPrimary: const Color(0xFFF8FAFC),
        textSecondary: const Color(0xFFCBD5E1),
        textMuted: const Color(0xFF94A3B8),
        codeBg: isNavy ? const Color(0xFF1B3058) : const Color(0xFF262B35),
        codeFg: const Color(0xFFE2E8F0),
      );
    }

    // Light presets: Executive Light (#F4F7FB) vs Warm Sand (#FBF7F0)
    final isSand = scBg.toARGB32() == const Color(0xFFFBF7F0).toARGB32();
    return ErpColors(
      isDark: false,
      cardBg: isSand ? const Color(0xFFFFFDF9) : Colors.white,
      subtleSurface:
          isSand ? const Color(0xFFF6EFE4) : const Color(0xFFF8FAFC),
      dockSurface: isSand ? const Color(0xFFF7F1E7) : const Color(0xFFF8FAFC),
      borderSubtle:
          isSand ? const Color(0xFFE7DEC8) : const Color(0xFFE2E8F0),
      borderStrong:
          isSand ? const Color(0xFFD6C7A9) : const Color(0xFFCBD5E1),
      textPrimary: const Color(0xFF0F172A),
      textSecondary: const Color(0xFF334155),
      textMuted: const Color(0xFF64748B),
      codeBg: isSand ? const Color(0xFFEFE6D5) : const Color(0xFFF1F5F9),
      codeFg: cs.primary,
    );
  }

  ErpTonePalette tone(ErpTone t) {
    if (isDark) {
      switch (t) {
        case ErpTone.success:
          return const ErpTonePalette(
            accent: Color(0xFF10B981),
            fg: Color(0xFF6EE7B7),
            softBg: Color(0x2910B981),
            border: Color(0x5210B981),
          );
        case ErpTone.warning:
          return const ErpTonePalette(
            accent: Color(0xFFF59E0B),
            fg: Color(0xFFFCD34D),
            softBg: Color(0x29F59E0B),
            border: Color(0x52F59E0B),
          );
        case ErpTone.danger:
          return const ErpTonePalette(
            accent: Color(0xFFF43F5E),
            fg: Color(0xFFFDA4AF),
            softBg: Color(0x29F43F5E),
            border: Color(0x52F43F5E),
          );
        case ErpTone.info:
          return const ErpTonePalette(
            accent: Color(0xFF38BDF8),
            fg: Color(0xFF7DD3FC),
            softBg: Color(0x2938BDF8),
            border: Color(0x5238BDF8),
          );
        case ErpTone.purple:
          return const ErpTonePalette(
            accent: Color(0xFFA78BFA),
            fg: Color(0xFFC4B5FD),
            softBg: Color(0x29A78BFA),
            border: Color(0x52A78BFA),
          );
        case ErpTone.teal:
          return const ErpTonePalette(
            accent: Color(0xFF2DD4BF),
            fg: Color(0xFF5EEAD4),
            softBg: Color(0x292DD4BF),
            border: Color(0x522DD4BF),
          );
        case ErpTone.neutral:
          return const ErpTonePalette(
            accent: Color(0xFF94A3B8),
            fg: Color(0xFFCBD5E1),
            softBg: Color(0x2694A3B8),
            border: Color(0x4594A3B8),
          );
        case ErpTone.brand:
          return const ErpTonePalette(
            accent: Color(0xFF60A5FA),
            fg: Color(0xFF93C5FD),
            softBg: Color(0x293B82F6),
            border: Color(0x523B82F6),
          );
      }
    }

    switch (t) {
      case ErpTone.success:
        return const ErpTonePalette(
          accent: Color(0xFF059669),
          fg: Color(0xFF065F46),
          softBg: Color(0xFFECFDF5),
          border: Color(0xFFA7F3D0),
        );
      case ErpTone.warning:
        return const ErpTonePalette(
          accent: Color(0xFFD97706),
          fg: Color(0xFF92400E),
          softBg: Color(0xFFFFFBEB),
          border: Color(0xFFFDE68A),
        );
      case ErpTone.danger:
        return const ErpTonePalette(
          accent: Color(0xFFE11D48),
          fg: Color(0xFF9F1239),
          softBg: Color(0xFFFFF1F2),
          border: Color(0xFFFECDD3),
        );
      case ErpTone.info:
        return const ErpTonePalette(
          accent: Color(0xFF0284C7),
          fg: Color(0xFF075985),
          softBg: Color(0xFFF0F9FF),
          border: Color(0xFFBAE6FD),
        );
      case ErpTone.purple:
        return const ErpTonePalette(
          accent: Color(0xFF7C3AED),
          fg: Color(0xFF5B21B6),
          softBg: Color(0xFFF5F3FF),
          border: Color(0xFFDDD6FE),
        );
      case ErpTone.teal:
        return const ErpTonePalette(
          accent: Color(0xFF0D9488),
          fg: Color(0xFF115E59),
          softBg: Color(0xFFF0FDFA),
          border: Color(0xFF99F6E4),
        );
      case ErpTone.neutral:
        return const ErpTonePalette(
          accent: Color(0xFF64748B),
          fg: Color(0xFF334155),
          softBg: Color(0xFFF1F5F9),
          border: Color(0xFFCBD5E1),
        );
      case ErpTone.brand:
        return const ErpTonePalette(
          accent: Color(0xFF0F2E5A),
          fg: Color(0xFF0F2E5A),
          softBg: Color(0xFFEFF6FF),
          border: Color(0xFFBFDBFE),
        );
    }
  }

  /// Auto-maps common domain status strings to verified semantic tones (Gate 03).
  static ErpTone inferTone(String? status) {
    final s = (status ?? '').trim().toLowerCase();
    if (s.isEmpty) return ErpTone.brand;
    if (s.contains('active') ||
        s.contains('competent') ||
        s.contains('mastered') ||
        s.contains('completed') ||
        s.contains('delivered') ||
        s.contains('admitted') ||
        s.contains('enrolled') ||
        s.contains('placed') ||
        s.contains('paid') ||
        s.contains('mou') ||
        s.contains('present') ||
        s.contains('open')) {
      return ErpTone.success;
    }
    if (s.contains('pending') ||
        s.contains('visiting') ||
        s.contains('contacted') ||
        s.contains('interview') ||
        s.contains('upcoming') ||
        s.contains('planned') ||
        s.contains('rescheduled') ||
        s.contains('late') ||
        s.contains('needs') ||
        s.contains('learning')) {
      return ErpTone.warning;
    }
    if (s.contains('drop') ||
        s.contains('due') ||
        s.contains('urgent') ||
        s.contains('absent') ||
        s.contains('suspend') ||
        s.contains('inactive') ||
        s.contains('nyc') ||
        s.contains('block')) {
      return ErpTone.danger;
    }
    if (s.contains('ojt') || s.contains('ongoing') || s.contains('self')) {
      return ErpTone.purple;
    }
    if (s.contains('running') || s.contains('new')) {
      return ErpTone.info;
    }
    return ErpTone.brand;
  }

  static IconData inferStatusIcon(String? status) {
    final s = (status ?? '').trim().toLowerCase();
    if (s.contains('competent') ||
        s.contains('mastered') ||
        s.contains('completed') ||
        s.contains('delivered') ||
        s.contains('placed') ||
        s.contains('admitted') ||
        s.contains('active')) {
      return Icons.verified_rounded;
    }
    if (s.contains('pending') ||
        s.contains('upcoming') ||
        s.contains('planned') ||
        s.contains('learning')) {
      return Icons.schedule_rounded;
    }
    if (s.contains('drop') ||
        s.contains('urgent') ||
        s.contains('due') ||
        s.contains('nyc') ||
        s.contains('needs')) {
      return Icons.error_outline_rounded;
    }
    if (s.contains('ojt') || s.contains('ongoing')) {
      return Icons.work_history_rounded;
    }
    if (s.contains('running')) {
      return Icons.play_circle_outline_rounded;
    }
    return Icons.circle_rounded;
  }
}

/// Gate 02 Typography Helpers: Tabular figures + Devanagari-safe line heights.
class ErpTypography {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextStyle cardTitle(ErpColors c) => TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        height: 1.32,
        color: c.textPrimary,
      );

  static TextStyle codePill(ErpColors c) => TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        fontFamily: 'monospace',
        height: 1.2,
        color: c.codeFg,
        fontFeatures: tabular,
      );

  static TextStyle fieldLabel(ErpColors c) => TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
        height: 1.2,
        color: c.textMuted,
      );

  static TextStyle fieldValue(ErpColors c, {Color? color}) => TextStyle(
        fontSize: 12.8,
        fontWeight: FontWeight.w700,
        height: 1.35,
        color: color ?? c.textPrimary,
        fontFeatures: tabular,
      );

  static TextStyle readingBody(ErpColors c) => TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.58,
        color: c.textPrimary,
      );
}

/// Gate 05 & Gate 09: Mandatory destructive action confirmation dialog.
class ErpConfirmDialog {
  static Future<bool> confirmDelete(
    BuildContext context, {
    required String title,
    required String itemName,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded,
            color: Color(0xFFE11D48), size: 32),
        title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        content: Text(
          'Are you sure you want to permanently delete "$itemName"? This action cannot be undone.',
          style: const TextStyle(height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return res == true;
  }
}
