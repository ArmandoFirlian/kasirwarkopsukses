import 'package:flutter/material.dart';

/// Palet warna berdasarkan Design System Figma "Kasir Warkop Sukses — Mobile UI".
class AppColors {
  AppColors._();

  // Brand & Primary Actions
  static const Color primary = Color(0xFF4F46E5);
  static const Color primaryDark = Color(0xFF4338CA);
  static const Color primaryLight = Color(0xFFEAE8FE);
  static const Color onPrimaryMuted = Color(0xFFE0E7FF);

  // Structural Rails & Bars (Dark Slate)
  static const Color slateRail = Color(0xFF0F172A);
  static const Color slateSurface = Color(0xFF1E293B);

  // Neutral Surfaces & Borders
  static const Color background = Color(0xFFF8F9FB);
  static const Color navBackground = Color(0xFFF3F2F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE5E7EB);

  // Typography
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);

  // Semantic Statuses
  static const Color success = Color(0xFF059669);
  static const Color successSurface = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFD97706);
  static const Color warningBorder = Color(0xFFF5D061);
  static const Color warningSurface = Color(0xFFFEFCE8);
  static const Color danger = Color(0xFFEF4444);
  static const Color dangerSurface = Color(0xFFFEF2F2);
}
