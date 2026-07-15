// lib/app/theme/app_colors.dart
import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  /// Set to true when dark mode is active. Updated by LocaleAndThemeBloc.
  static bool isDarkMode = false;

  // ── Primary ────────────────────────────────────────────────────────────────
  static const Color primary = Color(0xFF1B4B6B);
  static const Color primaryLight = Color(0xFF2D7DD2);
  static const Color primaryLighter = Color(0xFFEEF4FF);

  // ── Status ────────────────────────────────────────────────────────────────
  static const Color success = Color(0xFF22C55E);
  static const Color successLight = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFEF4444);
  static const Color dangerLight = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF3B82F6);
  static const Color infoLight = Color(0xFFDBEAFE);

  // ── Light mode neutral ────────────────────────────────────────────────────
  static const Color _lightBackground = Color(0xFFF8FAFC);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightSurfaceVariant = Color(0xFFF1F5F9);
  static const Color _lightBorder = Color(0xFFE2E8F0);
  static const Color _lightBorderLight = Color(0xFFF1F5F9);

  // ── Dark mode neutral ─────────────────────────────────────────────────────
  static const Color _darkBackground = Color(0xFF0F172A);
  static const Color _darkSurface = Color(0xFF1E293B);
  static const Color _darkSurfaceVariant = Color(0xFF273549);
  static const Color _darkBorder = Color(0xFF334155);
  static const Color _darkBorderLight = Color(0xFF2D3A4E);

  // ── Dynamic neutral getters ───────────────────────────────────────────────
  static Color get background => isDarkMode ? _darkBackground : _lightBackground;
  static Color get surface => isDarkMode ? _darkSurface : _lightSurface;
  static Color get surfaceVariant => isDarkMode ? _darkSurfaceVariant : _lightSurfaceVariant;
  static Color get border => isDarkMode ? _darkBorder : _lightBorder;
  static Color get borderLight => isDarkMode ? _darkBorderLight : _lightBorderLight;

  // ── Light text ────────────────────────────────────────────────────────────
  static const Color _lightTextPrimary = Color(0xFF0F172A);
  static const Color _lightTextSecondary = Color(0xFF64748B);
  static const Color _lightTextTertiary = Color(0xFF94A3B8);

  // ── Dark text ─────────────────────────────────────────────────────────────
  static const Color _darkTextPrimary = Color(0xFFF1F5F9);
  static const Color _darkTextSecondary = Color(0xFF94A3B8);
  static const Color _darkTextTertiary = Color(0xFF64748B);

  // ── Dynamic text getters ──────────────────────────────────────────────────
  static Color get textPrimary => isDarkMode ? _darkTextPrimary : _lightTextPrimary;
  static Color get textSecondary => isDarkMode ? _darkTextSecondary : _lightTextSecondary;
  static Color get textTertiary => isDarkMode ? _darkTextTertiary : _lightTextTertiary;
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // ── Sidebar ───────────────────────────────────────────────────────────────
  static Color get sidebarBg => isDarkMode ? _darkSurface : _lightSurface;
  static Color get sidebarActive => isDarkMode ? const Color(0xFF1E3A5F) : primaryLighter;
  static Color get sidebarBorder => isDarkMode ? _darkBorder : _lightBorder;

  // ── Calendar ──────────────────────────────────────────────────────────────
  static const Color calendarBooked = Color(0xFFFECACA);
  static const Color calendarAvailable = Color(0xFFDCFCE7);
  static const Color calendarPartial = Color(0xFFFEF3C7);
  static const Color calendarToday = Color(0xFF1B4B6B);
}
