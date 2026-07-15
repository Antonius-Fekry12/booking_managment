// lib/core/di/service_locator.dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:local_notifier/local_notifier.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../database/app_database.dart';
import '../../features/auth/auth_service.dart';
import '../presentation/bloc/app_state_blocs.dart';
import '../../features/notifications/bloc/notifications_bloc.dart';
import '../../features/dashboard/bloc/dashboard_bloc.dart';
import '../services/windows_notification_service.dart';

final sl = GetIt.instance;

Future<void> setupLocator() async {
  // ── 1. Resolve SQLite Database Path & Run Relocation Migration ────
  final String oldDbDir = p.dirname(Platform.resolvedExecutable);
  final String oldDbPath = p.join(oldDbDir, 'studio_management.db');
  final File oldDbFile = File(oldDbPath);

  final bool isTesting = Platform.environment.containsKey('FLUTTER_TEST');

  if (isTesting) {
    AppDatabase.databaseFile = File(p.join(Directory.systemTemp.path, 'tomas_gallery_test.db'));
  } else {
    // ── Resolve %LOCALAPPDATA%\TomasGallery\ ─────────────────────────────
    // Primary: read the env var directly (most reliable on Windows).
    // Fallback: derive from getApplicationSupportDirectory which returns
    //   %APPDATA%\<appName> → navigate up twice to get %USERPROFILE%\AppData
    //   then append Local\.
    final supportDir = await getApplicationSupportDirectory();

    final String? localAppDataEnv = Platform.environment['LOCALAPPDATA'];
    final String localAppData = (localAppDataEnv != null && localAppDataEnv.isNotEmpty)
        ? localAppDataEnv
        : p.join(p.dirname(p.dirname(supportDir.path)), 'Local');

    final String newDir = p.join(localAppData, 'TomasGallery');
    await Directory(newDir).create(recursive: true);

    AppDatabase.databaseFile = File(p.join(newDir, 'tomas_gallery.db'));
    final File newDbFile = AppDatabase.databaseFile;

    debugPrint('[DB] Target path: ${newDbFile.path}');

    // ── Migrate from TomasStudio → TomasGallery (branding rename) ────────
    final String oldTomasStudioDir = p.join(localAppData, 'TomasStudio');
    final File oldTomasStudioDb = File(p.join(oldTomasStudioDir, 'studio_management.db'));
    if (await oldTomasStudioDb.exists() && !(await newDbFile.exists())) {
      debugPrint('[DB Migration] Found TomasStudio db — migrating to TomasGallery...');
      try {
        await oldTomasStudioDb.copy(newDbFile.path);
        final File oldWal = File('${oldTomasStudioDb.path}-wal');
        final File oldShm = File('${oldTomasStudioDb.path}-shm');
        if (await oldWal.exists()) { await oldWal.copy('${newDbFile.path}-wal'); await oldWal.delete(); }
        if (await oldShm.exists()) { await oldShm.copy('${newDbFile.path}-shm'); await oldShm.delete(); }
        await oldTomasStudioDb.delete();
        debugPrint('[DB Migration] TomasStudio → TomasGallery migration done.');
      } catch (e) {
        debugPrint('[DB Migration] TomasStudio migration ERROR: $e');
        if (await newDbFile.exists()) { try { await newDbFile.delete(); } catch (_) {} }
      }
    }

    // ── Migrate legacy studio_management.db from beside the executable ───
    if (await oldDbFile.exists() && !(await newDbFile.exists())) {
      debugPrint('[DB Migration] Legacy database found beside executable — migrating to AppData...');
      try {
        // Backup the old file first
        final String backupPath = '$oldDbPath.bak';
        final File backupFile = File(backupPath);
        if (await backupFile.exists()) await backupFile.delete();
        await oldDbFile.copy(backupPath);
        debugPrint('[DB Migration] Backup created: $backupPath');

        // Copy main db + WAL / SHM auxiliary files
        await oldDbFile.copy(newDbFile.path);

        final File oldWal = File('$oldDbPath-wal');
        final File oldShm = File('$oldDbPath-shm');
        if (await oldWal.exists()) {
          await oldWal.copy('${newDbFile.path}-wal');
          await oldWal.delete();
        }
        if (await oldShm.exists()) {
          await oldShm.copy('${newDbFile.path}-shm');
          await oldShm.delete();
        }

        await oldDbFile.delete();
        debugPrint('[DB Migration] Done — database is now at: ${newDbFile.path}');
      } catch (e) {
        debugPrint('[DB Migration] ERROR: $e');
        if (await newDbFile.exists()) {
          try { await newDbFile.delete(); } catch (_) {}
        }
      }
    } else {
      debugPrint('[DB] Using existing database at: ${newDbFile.path}');
    }
  }

  // ── Core singletons ──────────────────────────────────────────
  sl.registerLazySingleton<AppDatabase>(() => AppDatabase());
  sl.registerLazySingleton<AuthService>(() => AuthService());
  sl.registerLazySingleton<LocaleAndThemeBloc>(() => LocaleAndThemeBloc());
  sl.registerLazySingleton<NotificationsBloc>(() => NotificationsBloc());
  sl.registerLazySingleton<DashboardBloc>(() => DashboardBloc());
  sl.registerLazySingleton<WindowsNotificationService>(
      () => WindowsNotificationService());

  // ── Auth & locale/theme ──────────────────────────────────────
  await sl<AuthService>().loadSession();

  final localeBloc = sl<LocaleAndThemeBloc>();
  localeBloc.add(LoadLocaleAndTheme());
  await Future.delayed(Duration.zero);

  // ── Initialize local_notifier (Windows toast engine) ─────────
  await localNotifier.setup(
    appName: 'Tomas Gallery',
    shortcutPolicy: ShortcutPolicy.requireCreate,
  );

  // ── Load notifications and trigger reminders ──
  final notificationsBloc = sl<NotificationsBloc>();
  notificationsBloc.add(LoadNotifications());
  notificationsBloc.add(CheckAndSendReminders());
}

/// Tears down every singleton and re-runs [setupLocator].
/// Called after a database import so all services get a fresh [AppDatabase].
Future<void> resetLocator() async {
  await sl.reset();
  await setupLocator();
}
