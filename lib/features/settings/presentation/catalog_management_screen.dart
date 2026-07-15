// lib/features/settings/presentation/catalog_management_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../database/app_database.dart';
import 'package:drift/drift.dart' hide Column;
import '../../../features/auth/auth_service.dart';

class CatalogManagementScreen extends StatefulWidget {
  const CatalogManagementScreen({super.key});

  @override
  State<CatalogManagementScreen> createState() =>
      _CatalogManagementScreenState();
}

class _CatalogManagementScreenState extends State<CatalogManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AppDatabase _db = sl<AppDatabase>();

  List<EventType> _eventTypes = [];
  List<ServiceCatalog> _services = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final eventTypes = await _db.getAllEventTypesIncludeInactive();
    final services = await _db.getAllServicesCatalogIncludeInactive();
    if (mounted) {
      setState(() {
        _eventTypes = eventTypes;
        _services = services;
        _loading = false;
      });
    }
  }

  // ─── Event Type Dialogs ──────────────────────────────────────

  Future<void> _showEventTypeDialog({EventType? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    bool isActive = existing?.isActive ?? true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => Directionality(
          textDirection: context.isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: AlertDialog(
            backgroundColor: AppColors.surface,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(
              existing == null
                  ? context.tr('add_event_type')
                  : context.tr('edit_event_type'),
              style: TextStyle(
                  fontFamily: 'Cairo', fontWeight: FontWeight.w700),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('event_type_name'),
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        color: AppColors.textSecondary)),
                SizedBox(height: 8),
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                  style: TextStyle(fontFamily: 'Cairo'),
                  decoration: InputDecoration(
                    hintText: context.tr('event_type_hint'),
                    hintStyle: TextStyle(
                        fontFamily: 'Cairo', color: AppColors.textTertiary),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                ),
                if (existing != null) ...[
                  SizedBox(height: 16),
                  Row(
                    children: [
                      Text(context.tr('is_active'),
                          style: TextStyle(fontFamily: 'Cairo', fontSize: 14)),
                      const Spacer(),
                      Switch(
                        value: isActive,
                        onChanged: (v) => setDlgState(() => isActive = v),
                        activeThumbColor: AppColors.primary,
                      ),
                    ],
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(context.tr('cancel'),
                    style: TextStyle(fontFamily: 'Cairo', color: AppColors.textSecondary)),
              ),
              ElevatedButton(
                onPressed: () {
                  if (nameCtrl.text.trim().isEmpty) return;
                  Navigator.pop(ctx, true);
                },
                child: Text(context.tr('save_changes'), style: TextStyle(fontFamily: 'Cairo')),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true) {
      nameCtrl.dispose();
      return;
    }

    if (existing == null) {
      await _db.insertEventType(
        EventTypesTableCompanion.insert(name: nameCtrl.text.trim()),
      );
    } else {
      await _db.updateEventType(
        EventTypesTableCompanion(
          id: Value(existing.id),
          name: Value(nameCtrl.text.trim()),
          isActive: Value(isActive),
        ),
      );
    }
    nameCtrl.dispose();
    await _loadData();
  }

  Future<void> _deleteEventType(EventType item) async {
    final confirmed = await _showDeleteConfirm(item.name);
    if (confirmed == true) {
      await _db.deleteEventType(item.id);
      await _loadData();
    }
  }

  // ─── Service Catalog Dialogs ─────────────────────────────────

  Future<void> _showServiceDialog({ServiceCatalog? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final priceCtrl = TextEditingController(
        text: existing != null ? existing.price.toStringAsFixed(0) : '');
    bool isActive = existing?.isActive ?? true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => Directionality(
          textDirection: context.isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: AlertDialog(
            backgroundColor: AppColors.surface,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(
              existing == null
                  ? context.tr('add_service')
                  : context.tr('edit_service'),
              style: TextStyle(
                  fontFamily: 'Cairo', fontWeight: FontWeight.w700),
            ),
            content: SizedBox(
              width: 340,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('service_name'),
                      style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          color: AppColors.textSecondary)),
                  SizedBox(height: 8),
                  TextField(
                    controller: nameCtrl,
                    autofocus: true,
                    textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                    style: TextStyle(fontFamily: 'Cairo'),
                    decoration: InputDecoration(
                      hintText: context.tr('service_hint'),
                      hintStyle: TextStyle(
                          fontFamily: 'Cairo', color: AppColors.textTertiary),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(context.tr('price_egp_label'),
                      style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          color: AppColors.textSecondary)),
                  SizedBox(height: 8),
                  TextField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
                    ],
                    textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                    style: TextStyle(fontFamily: 'Cairo'),
                    decoration: InputDecoration(
                      hintText: '0',
                      hintStyle: TextStyle(
                          fontFamily: 'Cairo', color: AppColors.textTertiary),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      suffixText: context.isArabic ? 'ج.م' : 'EGP',
                      suffixStyle: TextStyle(
                          fontFamily: 'Cairo', color: AppColors.textSecondary),
                    ),
                  ),
                  if (existing != null) ...[
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Text(context.tr('is_active'),
                            style:
                                TextStyle(fontFamily: 'Cairo', fontSize: 14)),
                        const Spacer(),
                        Switch(
                          value: isActive,
                          onChanged: (v) => setDlgState(() => isActive = v),
                          activeThumbColor: AppColors.primary,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(context.tr('cancel'),
                    style: TextStyle(
                        fontFamily: 'Cairo', color: AppColors.textSecondary)),
              ),
              ElevatedButton(
                onPressed: () {
                  if (nameCtrl.text.trim().isEmpty) return;
                  Navigator.pop(ctx, true);
                },
                child: Text(context.tr('save_changes'), style: TextStyle(fontFamily: 'Cairo')),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true) {
      nameCtrl.dispose();
      priceCtrl.dispose();
      return;
    }

    final price = double.tryParse(priceCtrl.text.trim()) ?? 0.0;

    if (existing == null) {
      await _db.insertServiceCatalog(
        ServicesCatalogTableCompanion.insert(
          name: nameCtrl.text.trim(),
          price: Value(price),
        ),
      );
    } else {
      await _db.updateServiceCatalog(
        ServicesCatalogTableCompanion(
          id: Value(existing.id),
          name: Value(nameCtrl.text.trim()),
          price: Value(price),
          isActive: Value(isActive),
        ),
      );
    }
    nameCtrl.dispose();
    priceCtrl.dispose();
    await _loadData();
  }

  Future<void> _deleteService(ServiceCatalog item) async {
    final confirmed = await _showDeleteConfirm(item.name);
    if (confirmed == true) {
      await _db.deleteServiceCatalog(item.id);
      await _loadData();
    }
  }

  Future<bool?> _showDeleteConfirm(String name) => showDialog<bool>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: context.isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: AlertDialog(
            backgroundColor: AppColors.surface,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(context.tr('confirm_delete_title'),
                style: TextStyle(
                    fontFamily: 'Cairo', fontWeight: FontWeight.w700)),
            content: Text(
              context.tr('delete_catalog_item_confirm', [name]),
              style: TextStyle(fontFamily: 'Cairo', fontSize: 14),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(context.tr('cancel'),
                    style: TextStyle(
                        fontFamily: 'Cairo', color: AppColors.textSecondary)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(context.tr('delete'),
                    style: TextStyle(fontFamily: 'Cairo', color: Colors.white)),
              ),
            ],
          ),
        ),
      );

  // ─── Build ───────────────────────────────────────────────────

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
      body: Column(
        children: [
          _buildHeader(),
          _buildTabBar(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildEventTypesTab(),
                      _buildServicesTab(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.arrow_back_ios_rounded,
                size: 18, color: AppColors.textSecondary),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          SizedBox(width: 12),
          Text(
            context.tr('catalog_title'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: AppColors.surface,
      child: TabBar(
        controller: _tabController,
        labelStyle: TextStyle(
            fontFamily: 'Cairo', fontWeight: FontWeight.w600, fontSize: 14),
        unselectedLabelStyle:
            TextStyle(fontFamily: 'Cairo', fontSize: 14),
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textSecondary,
        indicatorColor: AppColors.primary,
        indicatorWeight: 2.5,
        tabs: [
          Tab(text: context.tr('event_types_tab')),
          Tab(text: context.tr('services_tab')),
        ],
      ),
    );
  }

  // ─── Event Types Tab ──────────────────────────────────────────
  Widget _buildEventTypesTab() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                context.tr('event_types_count', ['${_eventTypes.length}']),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => _showEventTypeDialog(),
                icon: Icon(Icons.add_rounded, size: 16),
                label: Text(context.tr('add_event_type'), style: TextStyle(fontFamily: 'Cairo')),
              ),
            ],
          ),
          SizedBox(height: 16),
          if (_eventTypes.isEmpty)
            _buildEmptyState(context.isArabic ? 'لا توجد أنواع مناسبات بعد' : 'No event types yet')
          else
            Expanded(
              child: _buildTable(
                headers: [
                  context.tr('hash_col'),
                  context.tr('event_type_name'),
                  context.tr('status'),
                  context.tr('actions_col'),
                ],
                flexes: const [1, 5, 2, 2],
                rows: _eventTypes.asMap().entries.map((entry) {
                  final i = entry.key;
                  final et = entry.value;
                  return [
                    Text('${i + 1}',
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            color: AppColors.textSecondary)),
                    Text(et.name,
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.w600,
                            fontSize: 14)),
                    _StatusBadge(isActive: et.isActive),
                    _ActionButtons(
                      editTooltip: context.tr('edit'),
                      deleteTooltip: context.tr('delete'),
                      onEdit: () => _showEventTypeDialog(existing: et),
                      onDelete: () => _deleteEventType(et),
                    ),
                  ];
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  // ─── Services Tab ─────────────────────────────────────────────
  Widget _buildServicesTab() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                context.tr('services_count', ['${_services.length}']),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => _showServiceDialog(),
                icon: Icon(Icons.add_rounded, size: 16),
                label: Text(context.tr('add_service'), style: TextStyle(fontFamily: 'Cairo')),
              ),
            ],
          ),
          SizedBox(height: 16),
          if (_services.isEmpty)
            _buildEmptyState(context.isArabic ? 'لا توجد خدمات بعد' : 'No services yet')
          else
            Expanded(
              child: _buildTable(
                headers: [
                  context.tr('hash_col'),
                  context.tr('service_name'),
                  context.tr('price'),
                  context.tr('status'),
                  context.tr('actions_col'),
                ],
                flexes: const [1, 4, 2, 2, 2],
                rows: _services.asMap().entries.map((entry) {
                  final i = entry.key;
                  final svc = entry.value;
                  return [
                    Text('${i + 1}',
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            color: AppColors.textSecondary)),
                    Text(svc.name,
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.w600,
                            fontSize: 14)),
                    Text(
                      '${svc.price.toStringAsFixed(0)} ${context.isArabic ? "ج.م" : "EGP"}',
                      style: TextStyle(
                          fontFamily: 'Cairo',
                          color: AppColors.success,
                          fontWeight: FontWeight.w700),
                    ),
                    _StatusBadge(isActive: svc.isActive),
                    _ActionButtons(
                      editTooltip: context.tr('edit'),
                      deleteTooltip: context.tr('delete'),
                      onEdit: () => _showServiceDialog(existing: svc),
                      onDelete: () => _deleteService(svc),
                    ),
                  ];
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTable({
    required List<String> headers,
    required List<int> flexes,
    required List<List<Widget>> rows,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Header row
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: List.generate(headers.length, (i) {
                return Expanded(
                  flex: flexes[i],
                  child: Text(
                    headers[i],
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                );
              }),
            ),
          ),
          // Data rows
          Expanded(
            child: ListView.separated(
              itemCount: rows.length,
              separatorBuilder: (_, __) =>
                  Divider(height: 1, color: AppColors.border),
              itemBuilder: (_, i) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  child: Row(
                    children: List.generate(rows[i].length, (j) {
                      return Expanded(
                        flex: flexes[j],
                        child: rows[i][j],
                      );
                    }),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Expanded(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox_outlined,
                size: 48, color: AppColors.textTertiary),
            SizedBox(height: 12),
            Text(message,
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 15,
                    color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

// ── Small helper widgets ───────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final bool isActive;
  const _StatusBadge({required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? AppColors.successLight : AppColors.dangerLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isActive ? context.tr('is_active') : context.tr('is_disabled'),
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isActive ? AppColors.success : AppColors.danger,
        ),
      ),
    );
  }
}

class _ActionButtons extends StatelessWidget {
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final String editTooltip;
  final String deleteTooltip;

  const _ActionButtons({
    required this.onEdit,
    required this.onDelete,
    required this.editTooltip,
    required this.deleteTooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: onEdit,
          icon: Icon(Icons.edit_outlined,
              size: 18, color: AppColors.primary),
          tooltip: editTooltip,
          padding: const EdgeInsets.all(4),
          constraints: const BoxConstraints(),
        ),
        SizedBox(width: 4),
        IconButton(
          onPressed: onDelete,
          icon: Icon(Icons.delete_outline_rounded,
              size: 18, color: AppColors.danger),
          tooltip: deleteTooltip,
          padding: const EdgeInsets.all(4),
          constraints: const BoxConstraints(),
        ),
      ],
    );
  }
}
