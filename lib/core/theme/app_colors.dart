import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand & Semantic (Apple Health / Oura inspired)
  static const Color primary = Color(0xFF0D9488);
  static const Color primaryDark = Color(0xFF14B8A6);
  static const Color primaryContainer = Color(0xFFCCFBF1);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color info = Color(0xFF0EA5E9);
  static const Color purple = Color(0xFF8B5CF6);

  // Light Mode Surfaces
  static const Color backgroundLight = Color(0xFFF3F7F6);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color inputFillLight = Color(0xFFF2F6F5);
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color textPrimaryLight = Color(0xFF0F172A);
  static const Color textSecondaryLight = Color(0xFF64748B);

  // Dark Mode Surfaces
  static const Color backgroundDark = Color(0xFF0B1211);
  static const Color cardDark = Color(0xFF141F1E);
  static const Color inputFillDark = Color(0xFF1C2A28);
  static const Color borderDark = Color(0xFF263836);
  static const Color textPrimaryDark = Color(0xFFF8FAFC);
  static const Color textSecondaryDark = Color(0xFF94A3B8);

  static List<BoxShadow> softCardShadow(bool isDark) {
    if (isDark) {
      return [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.25),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];
    }
    return [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.04),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ];
  }
}
