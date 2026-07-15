// lib/features/auth/presentation/user_management_screen.dart
import 'package:flutter/material.dart';
import 'package:drift/drift.dart' hide Column;
import '../../../app/theme/app_colors.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../database/app_database.dart';
import '../auth_service.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});
  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  List<AppUser> _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = sl<AppDatabase>();
    final users = await db.getAllUsers();
    if (mounted) setState(() { _users = users; _loading = false; });
  }

  void _showAddEditDialog({AppUser? user}) {
    final isEdit = user != null;
    final usernameCtrl = TextEditingController(text: user?.username ?? '');
    final passwordCtrl = TextEditingController(text: user?.password ?? '');
    String role = user?.role ?? 'user';
    bool isActive = user?.isActive ?? true;
    bool obscure = true;
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Directionality(
          textDirection: context.isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: AppColors.primaryLighter, borderRadius: BorderRadius.circular(10)),
                child: Icon(isEdit ? Icons.edit_rounded : Icons.person_add_rounded, color: AppColors.primary, size: 20),
              ),
              SizedBox(width: 12),
              Text(isEdit ? context.tr('edit_user') : context.tr('new_user'),
                  style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold, fontSize: 16)),
            ]),
            content: SizedBox(
              width: 420,
              child: Form(
                key: formKey,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(height: 8),
                  TextFormField(
                    controller: usernameCtrl,
                    enabled: !isEdit,
                    textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                    style: TextStyle(fontFamily: 'Cairo'),
                    decoration: InputDecoration(
                      labelText: context.tr('username'),
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? context.tr('username_required') : null,
                  ),
                  SizedBox(height: 14),
                  TextFormField(
                    controller: passwordCtrl,
                    obscureText: obscure,
                    textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                    style: TextStyle(fontFamily: 'Cairo'),
                    decoration: InputDecoration(
                      labelText: context.tr('password'),
                      prefixIcon: Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                            size: 20, color: AppColors.textTertiary),
                        onPressed: () => setDialogState(() => obscure = !obscure),
                      ),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? context.tr('password_required') : null,
                  ),
                  SizedBox(height: 14),
                  // Role selector
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(children: [
                      Icon(Icons.admin_panel_settings_outlined, color: AppColors.primary, size: 20),
                      SizedBox(width: 10),
                      Text('${context.tr('role')}:', style: TextStyle(fontFamily: 'Cairo', fontSize: 14)),
                      const Spacer(),
                      DropdownButton<String>(
                        value: role,
                        underline: SizedBox(),
                        style: TextStyle(fontFamily: 'Cairo', fontSize: 14, color: AppColors.textPrimary),
                        items: [
                          DropdownMenuItem(value: 'admin', child: Text(context.tr('admin'), style: TextStyle(fontFamily: 'Cairo'))),
                          DropdownMenuItem(value: 'user', child: Text(context.tr('staff'), style: TextStyle(fontFamily: 'Cairo'))),
                        ],
                        onChanged: (v) => setDialogState(() => role = v!),
                      ),
                    ]),
                  ),
                  if (isEdit) ...[
                    SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(children: [
                        Icon(isActive ? Icons.check_circle_rounded : Icons.cancel_rounded,
                            color: isActive ? AppColors.success : AppColors.danger, size: 20),
                        SizedBox(width: 10),
                        Text(context.tr('account_active'), style: TextStyle(fontFamily: 'Cairo', fontSize: 14)),
                        const Spacer(),
                        Switch(
                          value: isActive,
                          activeThumbColor: AppColors.primary,
                          onChanged: (v) => setDialogState(() => isActive = v),
                        ),
                      ]),
                    ),
                  ],
                ]),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(context.tr('cancel'), style: TextStyle(fontFamily: 'Cairo', color: AppColors.textSecondary)),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  final db = sl<AppDatabase>();
                  if (isEdit) {
                    await db.updateUser(UsersTableCompanion(
                      id: Value(user.id),
                      username: Value(user.username),
                      password: Value(passwordCtrl.text.trim()),
                      role: Value(role),
                      isActive: Value(isActive),
                    ));
                  } else {
                    // Check username uniqueness
                    final existing = await db.getUserByUsername(usernameCtrl.text.trim());
                    if (existing != null) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                          content: Text(ctx.tr('username_exists'), style: TextStyle(fontFamily: 'Cairo')),
                          backgroundColor: AppColors.danger,
                        ));
                      }
                      return;
                    }
                    await db.insertUser(UsersTableCompanion.insert(
                      username: usernameCtrl.text.trim(),
                      password: passwordCtrl.text.trim(),
                      role: Value(role),
                      isActive: const Value(true),
                    ));
                  }
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                  }
                  _load();
                },
                icon: Icon(isEdit ? Icons.save_rounded : Icons.add_rounded, size: 16),
                label: Text(isEdit ? context.tr('save_changes') : context.tr('add'),
                    style: TextStyle(fontFamily: 'Cairo')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(AppUser user) {
    final auth = sl<AuthService>();
    if (user.username == auth.currentUsername) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context.tr('cannot_delete_self'), style: TextStyle(fontFamily: 'Cairo')),
        backgroundColor: AppColors.danger,
      ));
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: context.isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(context.tr('delete_user'), style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
          content: Text(context.tr('delete_user_confirm', [user.username]),
              style: TextStyle(fontFamily: 'Cairo')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx),
                child: Text(context.tr('cancel'), style: TextStyle(fontFamily: 'Cairo'))),
            ElevatedButton.icon(
              onPressed: () async {
                await sl<AppDatabase>().deleteUser(user.id);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                }
                _load();
              },
              icon: Icon(Icons.delete_rounded, size: 16),
              label: Text(context.tr('delete'), style: TextStyle(fontFamily: 'Cairo')),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = sl<AuthService>();
    if (!auth.isAdmin) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            context.tr('unauthorized_access'),
            style: TextStyle(fontFamily: 'Cairo', color: AppColors.textPrimary, fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_rounded, size: 64, color: AppColors.danger),
              SizedBox(height: 16),
              Text(
                context.tr('unauthorized_access_desc'),
                style: TextStyle(fontFamily: 'Cairo', fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        // Header
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(children: [
            InkWell(
              onTap: () => Navigator.of(context).pop(),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(children: [
                  Icon(Icons.arrow_back_ios_new_rounded, size: 14, color: AppColors.primary),
                  SizedBox(width: 4),
                  Text(context.tr('user_mgmt'),
                      style: TextStyle(fontFamily: 'Cairo', fontSize: 20, fontWeight: FontWeight.bold)),
                ]),
              ),
            ),
            const Spacer(),
            ElevatedButton.icon(
              onPressed: () => _showAddEditDialog(),
              icon: Icon(Icons.person_add_rounded, size: 18),
              label: Text(context.tr('add_user')),
            ),
          ]),
        ),
        // List
        Expanded(
          child: _loading
              ? Center(child: CircularProgressIndicator())
              : _users.isEmpty
                  ? Center(child: Text(context.tr('no_users'),
                      style: TextStyle(fontFamily: 'Cairo', color: AppColors.textSecondary)))
                  : Container(
                      margin: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(children: [
                        // Table header
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(16), topRight: Radius.circular(16)),
                            border: Border(bottom: BorderSide(color: AppColors.border)),
                          ),
                          child: Row(children: [
                            Expanded(flex: 3, child: _TH(context.tr('username'))),
                            Expanded(flex: 2, child: _TH(context.tr('role'))),
                            Expanded(flex: 2, child: _TH(context.tr('status'))),
                            Expanded(flex: 2, child: _TH(context.tr('created_date'))),
                            const SizedBox(width: 80),
                          ]),
                        ),
                        Expanded(
                          child: ListView.separated(
                            itemCount: _users.length,
                            separatorBuilder: (_, __) => Divider(height: 1),
                            itemBuilder: (_, i) {
                              final u = _users[i];
                              final isCurrentUser = u.username == auth.currentUsername;
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                                child: Row(children: [
                                  Expanded(
                                    flex: 3,
                                    child: Row(children: [
                                      CircleAvatar(
                                        radius: 18,
                                        backgroundColor: u.role == 'admin'
                                            ? AppColors.primaryLighter
                                            : AppColors.surfaceVariant,
                                        child: Icon(
                                          u.role == 'admin'
                                              ? Icons.admin_panel_settings_rounded
                                              : Icons.person_rounded,
                                          size: 18,
                                          color: u.role == 'admin'
                                              ? AppColors.primary
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                      SizedBox(width: 12),
                                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                        Row(children: [
                                          Text(u.username,
                                              style: TextStyle(
                                                  fontFamily: 'Cairo', fontWeight: FontWeight.w600)),
                                          if (isCurrentUser) ...[
                                            SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppColors.successLight,
                                                borderRadius: BorderRadius.circular(20),
                                              ),
                                              child: Text(context.tr('you'),
                                                  style: TextStyle(
                                                      fontFamily: 'Cairo',
                                                      fontSize: 11,
                                                      color: AppColors.success,
                                                      fontWeight: FontWeight.w600)),
                                            ),
                                          ],
                                        ]),
                                      ]),
                                    ]),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: u.role == 'admin'
                                            ? AppColors.primaryLighter
                                            : AppColors.surfaceVariant,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        u.role == 'admin' ? context.tr('admin') : context.tr('staff'),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: u.role == 'admin'
                                              ? AppColors.primary
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Row(children: [
                                      Icon(
                                        u.isActive ? Icons.check_circle_rounded : Icons.cancel_rounded,
                                        size: 16,
                                        color: u.isActive ? AppColors.success : AppColors.danger,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        u.isActive ? context.tr('is_active') : context.tr('is_disabled'),
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 13,
                                          color: u.isActive ? AppColors.success : AppColors.danger,
                                        ),
                                      ),
                                    ]),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      '${u.createdAt.day}/${u.createdAt.month}/${u.createdAt.year}',
                                      style: TextStyle(
                                          fontFamily: 'Cairo', fontSize: 13, color: AppColors.textSecondary),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 80,
                                    child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                                      IconButton(
                                        icon: Icon(Icons.edit_outlined,
                                            size: 18, color: AppColors.info),
                                        onPressed: () => _showAddEditDialog(user: u),
                                        tooltip: 'تعديل',
                                      ),
                                      if (!isCurrentUser)
                                        IconButton(
                                          icon: Icon(Icons.delete_outline_rounded,
                                              size: 18, color: AppColors.danger),
                                          onPressed: () => _confirmDelete(u),
                                          tooltip: 'حذف',
                                        ),
                                    ]),
                                  ),
                                ]),
                              );
                            },
                          ),
                        ),
                      ]),
                    ),
        ),
      ]),
    );
  }
}

class _TH extends StatelessWidget {
  final String text;
  const _TH(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: TextStyle(
          fontFamily: 'Cairo', fontSize: 13,
          fontWeight: FontWeight.w600, color: AppColors.textSecondary));
}
