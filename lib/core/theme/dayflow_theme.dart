import 'package:flutter/material.dart';

/// ============================================================
/// DAYFLOW DESIGN SYSTEM
/// Satu sumber kebenaran untuk warna, gradient, shadow, dan radius.
/// ============================================================

class DayFlowColors {
  DayFlowColors._();

  // Brand
  static const Color primary = Color(0xFF2563EB); // Royal Blue
  static const Color secondary = Color(0xFF6366F1); // Indigo
  static const Color accent = Color(0xFF8B5CF6); // Violet
  static const Color lavender = Color(0xFFC084FC);

  // Surfaces
  static const Color background = Color(0xFFF8FAFC); // Soft white
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F5F9);

  // Text
  static const Color ink = Color(0xFF0F172A);
  static const Color muted = Color(0xFF64748B);
  static const Color border = Color(0xFFE2E8F0);

  // Semantic
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color info = Color(0xFF0EA5E9);
  static const Color teal = Color(0xFF0D9488);
}

class DayFlowGradients {
  DayFlowGradients._();

  /// Identitas utama DayFlow: biru → indigo → violet.
  static const LinearGradient primary = LinearGradient(
    colors: [
      Color(0xFF3B82F6),
      Color(0xFF2563EB),
      Color(0xFF6366F1),
      Color(0xFF8B5CF6),
    ],
    stops: [0.0, 0.38, 0.72, 1.0],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient button = LinearGradient(
    colors: [Color(0xFF2563EB), Color(0xFF6366F1)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient violet = LinearGradient(
    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient soft = LinearGradient(
    colors: [Color(0xFFEFF6FF), Color(0xFFF5F3FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient progress = LinearGradient(
    colors: [
      Color(0xFF60A5FA),
      Color(0xFFA78BFA),
      Color(0xFFF0ABFC),
    ],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient success = LinearGradient(
    colors: [Color(0xFF22C55E), Color(0xFF10B981)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient warning = LinearGradient(
    colors: [Color(0xFFFBBF24), Color(0xFFF97316)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient danger = LinearGradient(
    colors: [Color(0xFFFB7185), Color(0xFFEF4444)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class DayFlowShadows {
  DayFlowShadows._();

  static final List<BoxShadow> soft = [
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.04),
      blurRadius: 18,
      offset: const Offset(0, 8),
    ),
  ];

  static final List<BoxShadow> card = [
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.06),
      blurRadius: 24,
      offset: const Offset(0, 12),
    ),
  ];

  static final List<BoxShadow> primary = [
    BoxShadow(
      color: DayFlowColors.primary.withValues(alpha: 0.28),
      blurRadius: 24,
      offset: const Offset(0, 12),
    ),
  ];

  static final List<BoxShadow> floating = [
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.10),
      blurRadius: 30,
      offset: const Offset(0, 14),
    ),
  ];
}

/// Spacing seragam untuk semua halaman, sejajar dengan Home.
class DayFlowLayout {
  DayFlowLayout._();

  static const double pageHorizontal = 20;
  static const double pageTop = 22;
  static const double pageBottom = 130;
  static const double headerGap = 24;
  static const double cardGap = 12;
  static const double sectionGap = 28;
  static const double headerHorizontal = 20;
  static const double headerBottom = 16;
}

class DayFlowRadii {
  DayFlowRadii._();

  static const double card = 22;
  static const double small = 16;
  static const double pill = 999;
}

class DayFlowText {
  DayFlowText._();

  static const TextStyle pageTitle = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.9,
    color: DayFlowColors.ink,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.4,
    color: DayFlowColors.ink,
  );

  static const TextStyle body = TextStyle(
    fontSize: 13,
    height: 1.5,
    color: DayFlowColors.muted,
  );

  static const TextStyle label = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: DayFlowColors.muted,
  );
}
