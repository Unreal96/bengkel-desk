import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'database/app_database.dart';
import 'features/main_shell.dart';
import 'providers/backup_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/history_provider.dart';
import 'providers/service_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/vehicle_provider.dart';
import 'repositories/backup_repository.dart';
import 'repositories/export_repository.dart';
import 'repositories/service_repository.dart';
import 'repositories/vehicle_repository.dart';
import 'services/database_initializer.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize window manager for desktop
  await windowManager.ensureInitialized();

  final windowOptions = WindowOptions(
    size: const Size(
      AppConstants.windowDefaultWidth,
      AppConstants.windowDefaultHeight,
    ),
    minimumSize: const Size(
      AppConstants.windowMinWidth,
      AppConstants.windowMinHeight,
    ),
    center: true,
    backgroundColor: Colors.transparent,
    skipTaskbar: false,
    titleBarStyle: TitleBarStyle.normal,
    title: AppConstants.appName,
  );

  windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
  });

  // Initialize database (Section 4: directory setup + integrity check)
  final database = await DatabaseInitializer.initialize();

  runApp(WorkshopManagementApp(database: database));
}

/// Root widget of the Workshop Management System.
///
/// Provides the database and all repositories to the widget tree
/// via [Provider], following the architecture diagram in Section 0.
class WorkshopManagementApp extends StatelessWidget {
  const WorkshopManagementApp({super.key, required this.database});

  final AppDatabase database;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // ── Database ─────────────────────────────────────────────
        Provider<AppDatabase>.value(value: database),

        // ── Repositories ─────────────────────────────────────────
        Provider<VehicleRepository>(
          create: (_) => VehicleRepository(database),
        ),
        Provider<ServiceRepository>(
          create: (_) => ServiceRepository(database),
        ),
        Provider<BackupRepository>(
          create: (_) => BackupRepository(database),
        ),
        Provider<ExportRepository>(
          create: (_) => ExportRepository(database),
        ),

        // ── Feature Providers ────────────────────────────────────
        ChangeNotifierProvider<DashboardProvider>(
          create: (ctx) => DashboardProvider(
            vehicleRepository: ctx.read<VehicleRepository>(),
            serviceRepository: ctx.read<ServiceRepository>(),
          ),
        ),
        ChangeNotifierProvider<VehicleProvider>(
          create: (ctx) => VehicleProvider(
            vehicleRepository: ctx.read<VehicleRepository>(),
          ),
        ),
        ChangeNotifierProvider<ServiceProvider>(
          create: (ctx) => ServiceProvider(
            serviceRepository: ctx.read<ServiceRepository>(),
            vehicleRepository: ctx.read<VehicleRepository>(),
          ),
        ),
        ChangeNotifierProvider<HistoryProvider>(
          create: (ctx) => HistoryProvider(
            serviceRepository: ctx.read<ServiceRepository>(),
            vehicleRepository: ctx.read<VehicleRepository>(),
          ),
        ),
        ChangeNotifierProvider<BackupProvider>(
          create: (ctx) => BackupProvider(
            backupRepository: ctx.read<BackupRepository>(),
          ),
        ),
        ChangeNotifierProvider<SettingsProvider>(
          create: (ctx) => SettingsProvider(
            vehicleRepository: ctx.read<VehicleRepository>(),
            serviceRepository: ctx.read<ServiceRepository>(),
            exportRepository: ctx.read<ExportRepository>(),
          ),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const MainShell(),
      ),
    );
  }
}
