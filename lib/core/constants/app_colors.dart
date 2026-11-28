import 'package:flutter/material.dart';

/// Application color palette.
///
/// These are the only colors to be used throughout the app.
/// Do not use raw Color values elsewhere — always reference [AppColors].
class AppColors {
  AppColors._();

  // ── Primary palette ──────────────────────────────────────────
  static const Color primary = Color(0xFF1976D2);
  static const Color primaryLight = Color(0xFF63A4FF);
  static const Color primaryDark = Color(0xFF004BA0);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // ── Semantic colors ──────────────────────────────────────────
  static const Color success = Color(0xFF43A047);
  static const Color successLight = Color(0xFFE8F5E9);
  static const Color onSuccess = Color(0xFFFFFFFF);

  static const Color warning = Color(0xFFFB8C00);
  static const Color warningLight = Color(0xFFFFF3E0);
  static const Color onWarning = Color(0xFFFFFFFF);

  static const Color danger = Color(0xFFD32F2F);
  static const Color dangerLight = Color(0xFFFFEBEE);
  static const Color onDanger = Color(0xFFFFFFFF);

  // ── Surface / Background ─────────────────────────────────────
  static const Color background = Color(0xFFF5F7FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFEEF1F6);

  // ── Text colors ──────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF1A1C1E);
  static const Color textSecondary = Color(0xFF5F6368);
  static const Color textHint = Color(0xFF9AA0A6);
  static const Color textOnDark = Color(0xFFFFFFFF);

  // ── Border / Divider ─────────────────────────────────────────
  static const Color border = Color(0xFFDADCE0);
  static const Color divider = Color(0xFFE8EAED);

  // ── Sidebar ──────────────────────────────────────────────────
  static const Color sidebarBackground = Color(0xFF1A2332);
  static const Color sidebarItemActive = Color(0xFF1976D2);
  static const Color sidebarItemHover = Color(0xFF253347);
  static const Color sidebarText = Color(0xFFB0BEC5);
  static const Color sidebarTextActive = Color(0xFFFFFFFF);
}
