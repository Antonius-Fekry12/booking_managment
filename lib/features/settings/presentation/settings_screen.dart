// lib/features/settings/presentation/settings_screen.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../bloc/settings_bloc.dart';
import 'catalog_management_screen.dart';
import '../../../core/di/service_locator.dart';
import '../../../features/auth/auth_service.dart';
import '../../../features/auth/presentation/user_management_screen.dart';
import '../../../core/presentation/bloc/app_state_blocs.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../database/app_database.dart';

import 'package:file_picker/file_picker.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _studioNameCtrl = TextEditingController();
  final _ownerNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _logoPathCtrl = TextEditingController();
  final _facebookCtrl = TextEditingController();
  final _instagramCtrl = TextEditingController();

  bool _allowDuplicateBookings = false;
  String _currency = 'ج.م';
  bool _reminder2Days = true;
  bool _reminder1Day = true;
  bool _isLoading = true;

  late final SettingsBloc _settingsBloc;

  @override
  void initState() {
    super.initState();
    _settingsBloc = SettingsBloc()..add(LoadSettings());
  }

  Future<void> _saveSettings() async {
    _settingsBloc.add(SaveSettings(
      studioName: _studioNameCtrl.text,
      allowDuplicateBookings: _allowDuplicateBookings,
      currency: _currency,
      reminder2Days: _reminder2Days,
      reminder1Day: _reminder1Day,
      ownerName: _ownerNameCtrl.text,
      phoneNumber: _phoneCtrl.text,
      email: _emailCtrl.text,
      address: _addressCtrl.text,
      logoPath: _logoPathCtrl.text,
      facebookPage: _facebookCtrl.text,
      instagramAccount: _instagramCtrl.text,
    ));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('settings_saved_success'),
              style: const TextStyle(fontFamily: 'Cairo')),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _exportDatabaseBackup() async {
    final isArabic = context.isArabic;
    String successMsgBuilder(String path) => context.tr('database_backup_success', [path]);
    String errorMsgBuilder(String error) => context.tr('error_occurred_prefix', [error]);
    try {
      final dbFile = AppDatabase.databaseFile;
      if (!await dbFile.exists()) {
        throw Exception(isArabic ? 'ملف قاعدة البيانات غير موجود' : 'Database file not found');
      }

      final dateStr = DateFormat('yyyy_MM_dd').format(DateTime.now());
      final defaultFileName = 'tomas_gallery_backup_$dateStr.db';

      final outputPath = await FilePicker.saveFile(
        dialogTitle: isArabic ? 'تصدير نسخة احتياطية من قاعدة البيانات' : 'Export Database Backup',
        fileName: defaultFileName,
        type: FileType.custom,
        allowedExtensions: ['db'],
      );

      if (outputPath != null) {
        await dbFile.copy(outputPath);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(successMsgBuilder(outputPath),
                  style: const TextStyle(fontFamily: 'Cairo')),
              backgroundColor: AppColors.success,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsgBuilder(e.toString()),
                style: const TextStyle(fontFamily: 'Cairo')),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _importDatabase() async {
    final isArabic = context.isArabic;
    final dialogConfirmTitle = context.tr('database_restore_confirm_title');
    final dialogConfirmDesc = context.tr('database_restore_confirm_desc');
    final cancelLabel = context.tr('cancel');
    final confirmLabel = context.tr('confirm');
    final dialogTitleMsg = isArabic ? 'اختر ملف قاعدة البيانات للاستيراد' : 'Select Database File to Import';
    String invalidDbMsg(int ver) => '${context.tr('database_restore_invalid')} (Schema version: $ver, expected: 7)';
    String errorMsgBuilder(String error) => context.tr('error_occurred_prefix', [error]);

    String? autoBackupPath;
    final dbFile = AppDatabase.databaseFile;

    try {
      final result = await FilePicker.pickFiles(
        dialogTitle: dialogTitleMsg,
        type: FileType.custom,
        allowedExtensions: ['db'],
      );

      if (result == null || result.files.single.path == null) return;
      final selectedPath = result.files.single.path!;

      bool isValid = false;
      int importedVersion = 0;
      try {
        final sqliteDb = sqlite.sqlite3.open(selectedPath);
        importedVersion = sqliteDb.userVersion;
        sqliteDb.dispose();
        if (importedVersion == 7) {
          isValid = true;
        }
      } catch (_) {}

      if (!isValid) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(invalidDbMsg(importedVersion),
                  style: const TextStyle(fontFamily: 'Cairo')),
              backgroundColor: AppColors.danger,
            ),
          );
        }
        return;
      }

      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(dialogConfirmTitle,
              style: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
          content: Text(dialogConfirmDesc,
              style: const TextStyle(fontFamily: 'Cairo')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(cancelLabel, style: const TextStyle(fontFamily: 'Cairo')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
              child: Text(confirmLabel, style: const TextStyle(fontFamily: 'Cairo', color: Colors.white)),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      // ── 4. Auto-backup current DB ────────────────────────────────
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      autoBackupPath =
          p.join(dbFile.parent.path, 'tomas_gallery_backup_auto_$timestamp.db');
      if (await dbFile.exists()) {
        await dbFile.copy(autoBackupPath);
      }

      // ── 5. Close live DB and release Windows file lock ───────────
      await sl<AppDatabase>().close();
      await Future.delayed(const Duration(milliseconds: 300));

      // ── 6. Delete WAL and SHM files to prevent SQLite write-ahead log replay overwrite
      final walFile = File('${dbFile.path}-wal');
      final shmFile = File('${dbFile.path}-shm');
      if (await walFile.exists()) {
        await walFile.delete();
      }
      if (await shmFile.exists()) {
        await shmFile.delete();
      }

      // ── 7. Overwrite DB file with the imported backup ────────────
      final sourceFile = File(selectedPath);
      final sourceSize = await sourceFile.length();
      await sourceFile.copy(dbFile.path);

      // ── 8. Verify the copy succeeded
      final copiedFile = File(dbFile.path);
      if (!await copiedFile.exists() || await copiedFile.length() != sourceSize) {
        throw Exception(isArabic
            ? 'فشل التحقق من حجم ملف قاعدة البيانات المستوردة.'
            : 'Imported database file size verification failed.');
      }

      // ── 9. Show success dialog then exit so user relaunches fresh ─
      if (!mounted) return;
      final isAr = isArabic;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: Theme.of(ctx).colorScheme.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          title: Text(
            isAr ? '✅ تم الاستيراد بنجاح' : '✅ Import Successful',
            style: const TextStyle(
                fontFamily: 'Cairo', fontWeight: FontWeight.bold),
          ),
          content: Text(
            isAr
                ? 'تم استيراد قاعدة البيانات بنجاح.\nسيتم إغلاق التطبيق الآن — يرجى إعادة تشغيله لرؤية البيانات.'
                : 'Database imported successfully.\nThe app will close now — please reopen it to see your data.',
            style: const TextStyle(fontFamily: 'Cairo'),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => exit(0),
              child: Text(
                isAr ? 'إغلاق التطبيق' : 'Close App',
                style: const TextStyle(fontFamily: 'Cairo'),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      // Restore from auto-backup if we failed
      if (autoBackupPath != null) {
        try {
          final backup = File(autoBackupPath);
          if (await backup.exists()) {
            await backup.copy(dbFile.path);
          }
        } catch (_) {}
      }
      // Re-register services to make database functional again
      await resetLocator();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(errorMsgBuilder(e.toString()),
              style: const TextStyle(fontFamily: 'Cairo')),
          backgroundColor: AppColors.danger,
        ));
      }
    }
  }

  @override
  void dispose() {
    _studioNameCtrl.dispose();
    _ownerNameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _logoPathCtrl.dispose();
    _facebookCtrl.dispose();
    _instagramCtrl.dispose();
    _settingsBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = sl<AuthService>();
    final localeBloc = sl<LocaleAndThemeBloc>();
    final theme = Theme.of(context);
    final surface = theme.colorScheme.surface;
    final borderColor = theme.colorScheme.outline;

    return BlocProvider.value(
      value: _settingsBloc,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: BlocConsumer<SettingsBloc, SettingsState>(
          listener: (context, state) {
            if (state.status == SettingsStatus.success && _isLoading) {
              _studioNameCtrl.text = state.studioName;
              _ownerNameCtrl.text = state.ownerName;
              _phoneCtrl.text = state.phoneNumber;
              _emailCtrl.text = state.email;
              _addressCtrl.text = state.address;
              _logoPathCtrl.text = state.logoPath;
              _facebookCtrl.text = state.facebookPage;
              _instagramCtrl.text = state.instagramAccount;
              setState(() {
                _allowDuplicateBookings = state.allowDuplicateBookings;
                _currency = state.currency;
                _reminder2Days = state.reminder2Days;
                _reminder1Day = state.reminder1Day;
                _isLoading = false;
              });
            }
          },
          builder: (context, state) {
            if (state.status == SettingsStatus.initial ||
                (state.status == SettingsStatus.loading && _isLoading)) {
              return Column(
                children: [
                  _buildHeader(context, surface, borderColor),
                  const Expanded(
                      child: Center(child: CircularProgressIndicator())),
                ],
              );
            }
            return Column(
              children: [
                _buildHeader(context, surface, borderColor),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Appearance Section ──────────────────────────────
                        _buildSection(
                          context: context,
                          title: context.isArabic ? 'المظهر واللغة' : 'Appearance & Language',
                          icon: Icons.palette_rounded,
                          surface: surface,
                          borderColor: borderColor,
                          children: [
                            // Language toggle
                            _buildSettingRow(
                              context: context,
                              label: context.isArabic ? 'اللغة' : 'Language',
                              description: context.isArabic
                                  ? 'اختر لغة واجهة التطبيق'
                                  : 'Choose the app interface language',
                              child: BlocBuilder<LocaleAndThemeBloc, LocaleAndThemeState>(
                                bloc: localeBloc,
                                builder: (context, locState) {
                                  return SegmentedButton<String>(
                                    segments: const [
                                      ButtonSegment(value: 'ar', label: Text('العربية')),
                                      ButtonSegment(value: 'en', label: Text('English')),
                                    ],
                                    selected: {locState.locale.languageCode},
                                    onSelectionChanged: (set) {
                                      localeBloc.add(ChangeLocale(Locale(set.first)));
                                    },
                                    style: ButtonStyle(
                                      textStyle: WidgetStateProperty.all(
                                        TextStyle(fontFamily: 'Cairo', fontSize: 13),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            Divider(height: 24, color: borderColor),
                            // Dark mode toggle
                            _buildSettingRow(
                              context: context,
                              label: context.isArabic ? 'وضع الإضاءة' : 'Theme Mode',
                              description: context.isArabic
                                  ? 'اختر مظهر التطبيق (فاتح، داكن، أو تلقائي)'
                                  : 'Choose light, dark, or follow system',
                              child: BlocBuilder<LocaleAndThemeBloc, LocaleAndThemeState>(
                                bloc: localeBloc,
                                builder: (context, locState) {
                                  return SegmentedButton<ThemeMode>(
                                    segments: [
                                      ButtonSegment(
                                        value: ThemeMode.light,
                                        icon: Icon(Icons.light_mode_rounded, size: 16),
                                        label: Text(context.isArabic ? 'فاتح' : 'Light'),
                                      ),
                                      ButtonSegment(
                                        value: ThemeMode.dark,
                                        icon: Icon(Icons.dark_mode_rounded, size: 16),
                                        label: Text(context.isArabic ? 'داكن' : 'Dark'),
                                      ),
                                      ButtonSegment(
                                        value: ThemeMode.system,
                                        icon: Icon(Icons.settings_brightness_rounded, size: 16),
                                        label: Text(context.isArabic ? 'تلقائي' : 'Auto'),
                                      ),
                                    ],
                                    selected: {locState.themeMode},
                                    onSelectionChanged: (set) {
                                      localeBloc.add(ChangeThemeMode(set.first));
                                    },
                                    style: ButtonStyle(
                                      textStyle: WidgetStateProperty.all(
                                        TextStyle(fontFamily: 'Cairo', fontSize: 12),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 20),

                        // ── Studio Settings ─────────────────────────────────
                        _buildSection(
                          context: context,
                          title: context.tr('studio_settings'),
                          icon: Icons.business_rounded,
                          surface: surface,
                          borderColor: borderColor,
                          children: [
                            // Studio Name
                            _buildSettingRow(
                              context: context,
                              label: context.tr('studio_name'),
                              description: context.tr('studio_name_desc'),
                              child: SizedBox(
                                width: 280,
                                child: TextFormField(
                                  controller: _studioNameCtrl,
                                  textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                                  style: const TextStyle(fontFamily: 'Cairo'),
                                  decoration: const InputDecoration(
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                                  ),
                                ),
                              ),
                            ),
                            Divider(height: 24, color: borderColor),
                            // Owner Name
                            _buildSettingRow(
                              context: context,
                              label: context.tr('owner_name'),
                              description: context.tr('owner_name_desc'),
                              child: SizedBox(
                                width: 280,
                                child: TextFormField(
                                  controller: _ownerNameCtrl,
                                  textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                                  style: const TextStyle(fontFamily: 'Cairo'),
                                  decoration: const InputDecoration(
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                                  ),
                                ),
                              ),
                            ),
                            Divider(height: 24, color: borderColor),
                            // Phone Number
                            _buildSettingRow(
                              context: context,
                              label: context.tr('phone_number'),
                              description: context.tr('phone_number_desc'),
                              child: SizedBox(
                                width: 280,
                                child: TextFormField(
                                  controller: _phoneCtrl,
                                  textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                                  style: const TextStyle(fontFamily: 'Cairo'),
                                  decoration: const InputDecoration(
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                                  ),
                                ),
                              ),
                            ),
                            Divider(height: 24, color: borderColor),
                            // Email
                            _buildSettingRow(
                              context: context,
                              label: context.tr('email_address'),
                              description: context.tr('email_address_desc'),
                              child: SizedBox(
                                width: 280,
                                child: TextFormField(
                                  controller: _emailCtrl,
                                  textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                                  style: const TextStyle(fontFamily: 'Cairo'),
                                  decoration: const InputDecoration(
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                                  ),
                                ),
                              ),
                            ),
                            Divider(height: 24, color: borderColor),
                            // Address
                            _buildSettingRow(
                              context: context,
                              label: context.tr('studio_address'),
                              description: context.tr('studio_address_desc'),
                              child: SizedBox(
                                width: 280,
                                child: TextFormField(
                                  controller: _addressCtrl,
                                  textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                                  style: const TextStyle(fontFamily: 'Cairo'),
                                  decoration: const InputDecoration(
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                                  ),
                                ),
                              ),
                            ),
                            Divider(height: 24, color: borderColor),
                            // Facebook Page
                            _buildSettingRow(
                              context: context,
                              label: 'صفحة فيسبوك',
                              description: 'رابط أو اسم صفحة الفيسبوك (يظهر في الفاتورة)',
                              child: SizedBox(
                                width: 280,
                                child: TextFormField(
                                  controller: _facebookCtrl,
                                  textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                                  style: const TextStyle(fontFamily: 'Cairo'),
                                  decoration: const InputDecoration(
                                    hintText: 'facebook.com/YourPage',
                                    prefixIcon: Icon(Icons.facebook_rounded),
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                                  ),
                                ),
                              ),
                            ),
                            Divider(height: 24, color: borderColor),
                            // Instagram Account
                            _buildSettingRow(
                              context: context,
                              label: 'حساب إنستجرام',
                              description: 'اسم حساب الإنستجرام (يظهر في الفاتورة)',
                              child: SizedBox(
                                width: 280,
                                child: TextFormField(
                                  controller: _instagramCtrl,
                                  textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                                  style: const TextStyle(fontFamily: 'Cairo'),
                                  decoration: const InputDecoration(
                                    hintText: '@YourAccount',
                                    prefixIcon: Icon(Icons.camera_alt_rounded),
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                                  ),
                                ),
                              ),
                            ),
                            Divider(height: 24, color: borderColor),
                            // Logo Picker
                            _buildSettingRow(
                              context: context,
                              label: context.tr('studio_logo'),
                              description: context.tr('studio_logo_desc'),
                              child: Row(
                                children: [
                                  if (_logoPathCtrl.text.isNotEmpty) ...[
                                    Container(
                                      width: 40,
                                      height: 40,
                                      margin: const EdgeInsets.symmetric(horizontal: 8),
                                      decoration: BoxDecoration(
                                        border: Border.all(color: borderColor),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: Image.file(
                                        File(_logoPathCtrl.text),
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_rounded, size: 20),
                                      ),
                                    ),
                                  ],
                                  ElevatedButton.icon(
                                    onPressed: () async {
                                      final result = await FilePicker.pickFiles(
                                        dialogTitle: context.isArabic ? 'اختر شعار الاستوديو' : 'Select Studio Logo',
                                        type: FileType.image,
                                      );
                                      if (result != null && result.files.single.path != null) {
                                        final logoFile = File(result.files.single.path!);
                                        final docDir = await getApplicationDocumentsDirectory();
                                        final destPath = p.join(docDir.path, 'logo_${DateTime.now().millisecondsSinceEpoch}${p.extension(logoFile.path)}');
                                        await logoFile.copy(destPath);
                                        setState(() {
                                          _logoPathCtrl.text = destPath;
                                        });
                                      }
                                    },
                                    icon: const Icon(Icons.image_rounded, size: 16),
                                    label: Text(context.tr('select_logo_btn')),
                                  ),
                                ],
                              ),
                            ),
                            Divider(height: 24, color: borderColor),
                            // Currency
                            _buildSettingRow(
                              context: context,
                              label: context.tr('currency_symbol'),
                              description: context.tr('currency_symbol_desc'),
                              child: DropdownButton<String>(
                                value: _currency,
                                items: const [
                                  DropdownMenuItem(
                                      value: 'ج.م',
                                      child: Text('جنيه مصري (ج.م)')),
                                  DropdownMenuItem(
                                      value: 'USD',
                                      child: Text('دولار أمريكي (\$)')),
                                  DropdownMenuItem(
                                      value: 'AED',
                                      child: Text('درهم إماراتي (د.إ)')),
                                ],
                                onChanged: (v) {
                                  if (v != null) setState(() => _currency = v);
                                },
                                style: TextStyle(
                                    fontFamily: 'Cairo',
                                    color: theme.colorScheme.onSurface),
                                dropdownColor: surface,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 20),

                        // ── Booking Settings ────────────────────────────────
                        _buildSection(
                          context: context,
                          title: context.tr('booking_settings'),
                          icon: Icons.event_note_rounded,
                          surface: surface,
                          borderColor: borderColor,
                          children: [
                            _buildSettingRow(
                              context: context,
                              label: context.tr('allow_duplicates'),
                              description: context.tr('allow_duplicates_desc'),
                              child: Switch(
                                value: _allowDuplicateBookings,
                                onChanged: (v) =>
                                    setState(() => _allowDuplicateBookings = v),
                                activeThumbColor: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 20),

                        // ── Notification Settings ───────────────────────────
                        _buildSection(
                          context: context,
                          title: context.tr('notification_settings'),
                          icon: Icons.notifications_rounded,
                          surface: surface,
                          borderColor: borderColor,
                          children: [
                            _buildSettingRow(
                              context: context,
                              label: context.tr('reminder_2days'),
                              description: context.tr('reminder_2days_desc'),
                              child: Switch(
                                value: _reminder2Days,
                                onChanged: (v) => setState(() => _reminder2Days = v),
                                activeThumbColor: AppColors.primary,
                              ),
                            ),
                            Divider(height: 24, color: borderColor),
                            _buildSettingRow(
                              context: context,
                              label: context.tr('reminder_1day'),
                              description: context.tr('reminder_1day_desc'),
                              child: Switch(
                                value: _reminder1Day,
                                onChanged: (v) => setState(() => _reminder1Day = v),
                                activeThumbColor: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 20),

                        // ── Admin-only sections ─────────────────────────────
                        if (auth.isAdmin) ...[
                          _buildSection(
                            context: context,
                            title: context.tr('basic_data_mgmt'),
                            icon: Icons.category_rounded,
                            surface: surface,
                            borderColor: borderColor,
                            children: [
                              _buildSettingRow(
                                context: context,
                                label: context.tr('event_types_services'),
                                description: context.tr('event_types_services_desc'),
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.of(context, rootNavigator: true).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const CatalogManagementScreen(),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                                  label: Text(context.tr('manage')),
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 10),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 20),
                          _buildSection(
                            context: context,
                            title: context.tr('user_mgmt'),
                            icon: Icons.manage_accounts_rounded,
                            surface: surface,
                            borderColor: borderColor,
                            children: [
                              _buildSettingRow(
                                context: context,
                                label: context.tr('user_accounts'),
                                description: context.tr('user_accounts_desc'),
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.of(context, rootNavigator: true).push(
                                      MaterialPageRoute(
                                        builder: (_) => const UserManagementScreen(),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                                  label: Text(context.tr('user_mgmt')),
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 10),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 20),
                          // Backup & Restore Database
                          _buildSection(
                            context: context,
                            title: context.tr('backup_restore_title'),
                            icon: Icons.settings_backup_restore_rounded,
                            surface: surface,
                            borderColor: borderColor,
                            children: [
                              _buildSettingRow(
                                context: context,
                                label: context.tr('backup_db_btn'),
                                description: context.tr('backup_db_desc'),
                                child: ElevatedButton.icon(
                                  onPressed: () => _exportDatabaseBackup(),
                                  icon: const Icon(Icons.upload_rounded, size: 16),
                                  label: Text(context.tr('backup_db_btn')),
                                ),
                              ),
                              Divider(height: 24, color: borderColor),
                              _buildSettingRow(
                                context: context,
                                label: context.tr('restore_db_btn'),
                                description: context.tr('restore_db_desc'),
                                child: ElevatedButton.icon(
                                  onPressed: () => _importDatabase(),
                                  icon: const Icon(Icons.download_rounded, size: 16),
                                  label: Text(context.tr('restore_db_btn')),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.danger.withValues(alpha: 0.1),
                                    foregroundColor: AppColors.danger,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 20),
                        ],

                        SizedBox(height: 24),

                        // ── Developer Branding ────────────────────────────
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [AppColors.primary.withValues(alpha: 0.08), AppColors.primary.withValues(alpha: 0.03)],
                              begin: Alignment.centerRight,
                              end: Alignment.centerLeft,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
                          ),
                          child: Directionality(
                            textDirection: ui.TextDirection.ltr,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.code_rounded, size: 16, color: AppColors.primary),
                                const SizedBox(width: 8),
                                Text(
                                  'System Developed by  ',
                                  style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 13,
                                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65),
                                  ),
                                ),
                                Text(
                                  'Y&A Digital',
                                  style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Icon(Icons.phone_rounded, size: 14, color: AppColors.primary.withValues(alpha: 0.7)),
                                const SizedBox(width: 4),
                                Text(
                                  '01228868123',
                                  style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary.withValues(alpha: 0.85),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: state.status == SettingsStatus.loading
                              ? null
                              : () => _saveSettings(),
                          icon: state.status == SettingsStatus.loading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : const Icon(Icons.save_rounded, size: 18),
                          label: Text(context.tr('save_settings')),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Color surface, Color borderColor) {
    final auth = sl<AuthService>();
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surface,
        border: Border(bottom: BorderSide(color: borderColor)),
      ),
      child: Row(
        children: [
          Text(context.tr('settings'),
              style: theme.textTheme.headlineSmall),
          const Spacer(),
          // Logged-in user badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primaryLighter,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(children: [
              Icon(Icons.person_rounded, size: 16, color: AppColors.primary),
              SizedBox(width: 6),
              Text(
                auth.currentUsername ?? '',
                style: TextStyle(
                    fontFamily: 'Cairo', fontSize: 13,
                    fontWeight: FontWeight.w600, color: AppColors.primary),
              ),
              SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: auth.isAdmin ? AppColors.primary : AppColors.textSecondary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  context.tr(auth.isAdmin ? 'admin' : 'staff'),
                  style: TextStyle(
                      fontFamily: 'Cairo', fontSize: 10,
                      color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
            ]),
          ),
          SizedBox(width: 12),
          OutlinedButton.icon(
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: surface,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  title: Text(context.tr('logout_confirm_title'),
                      style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
                  content: Text(context.tr('logout_confirm_desc'),
                      style: TextStyle(fontFamily: 'Cairo')),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text(context.tr('cancel'),
                            style: TextStyle(fontFamily: 'Cairo'))),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.danger),
                      child: Text(context.tr('exit'),
                          style: TextStyle(
                              fontFamily: 'Cairo', color: Colors.white)),
                    ),
                  ],
                ),
              );
              if (confirmed == true && context.mounted) {
                await sl<AuthService>().logout();
                if (context.mounted) context.go('/login');
              }
            },
            icon: Icon(Icons.logout_rounded, size: 16, color: AppColors.danger),
            label: Text(context.tr('exit'),
                style: TextStyle(fontFamily: 'Cairo', color: AppColors.danger)),
            style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Color surface,
    required Color borderColor,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 18),
              SizedBox(width: 8),
              Text(title,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          SizedBox(height: 16),
          Divider(height: 1, color: borderColor),
          SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildSettingRow({
    required BuildContext context,
    required String label,
    required String description,
    required Widget child,
  }) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 15,
                      fontWeight: FontWeight.w600)),
              SizedBox(height: 4),
              Text(description,
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.55))),
            ],
          ),
        ),
        child,
      ],
    );
  }
}
