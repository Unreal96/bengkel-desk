/// Application-wide constants.
///
/// Centralises magic numbers, string literals, and config values
/// so they can be changed from a single location.
class AppConstants {
  AppConstants._();

  // ── App metadata (shown in Settings screen — Section 5) ──────
  static const String appName = 'Workshop Management System';
  static const String appVersion = '1.0.0';
  static const String appDescription =
      'Aplikasi pencatatan servis kendaraan offline untuk bengkel';

  // ── Database ─────────────────────────────────────────────────
  static const String dbFileName = 'workshop.db';
  static const String dbFolder = 'data';
  static const String backupFolder = 'data/backups';
  static const String exportFolder = 'data/exports';
  static const String logFolder = 'data/logs';

  // ── UI behaviour ─────────────────────────────────────────────
  static const int searchDebounceDurationMs = 300;
  static const int paginationPageSize = 50;

  // ── Window defaults ──────────────────────────────────────────
  static const double windowDefaultWidth = 1366;
  static const double windowDefaultHeight = 768;
  static const double windowMinWidth = 1024;
  static const double windowMinHeight = 600;

  // ── Layout ───────────────────────────────────────────────────
  static const double sidebarWidth = 240;
  static const double sidebarCollapsedWidth = 72;
  static const double topAppBarHeight = 64;
}
