// lib/features/customers/presentation/customers_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/formatters.dart';
import '../../../database/app_database.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:go_router/go_router.dart';
import '../bloc/customers_bloc.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  bool _showAddForm = false;
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _socialCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _socialCtrl.dispose();
    super.dispose();
  }

  Future<void> _addCustomer() async {
    if (!_formKey.currentState!.validate()) return;

    final db = sl<AppDatabase>();
    final customers = await db.getAllCustomers();
    final phoneExists = customers.any((c) => c.phone == _phoneCtrl.text.trim());
    if (phoneExists) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => Directionality(
            textDirection: context.isArabic ? TextDirection.rtl : TextDirection.ltr,
            child: AlertDialog(
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text(context.tr('customer_registered_alert_title'), style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold, color: AppColors.danger)),
              content: Text(
                context.tr('customer_registered_alert_desc'),
                style: TextStyle(fontFamily: 'Cairo'),
              ),
              actions: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(context.tr('ok'), style: TextStyle(fontFamily: 'Cairo')),
                ),
              ],
            ),
          ),
        );
      }
      return;
    }

    final customer = CustomersTableCompanion.insert(
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      social: Value(_socialCtrl.text.isEmpty ? null : _socialCtrl.text.trim()),
    );
    if (!mounted) return;
    context.read<CustomersBloc>().add(AddCustomerEvent(customer));
    setState(() {
      _showAddForm = false;
      _nameCtrl.clear();
      _phoneCtrl.clear();
      _socialCtrl.clear();
    });
  }

  // ── Edit customer dialog ────────────────────────────────────
  void _showEditDialog(Customer customer) {
    final nameCtrl = TextEditingController(text: customer.name);
    final phoneCtrl = TextEditingController(text: customer.phone);
    final socialCtrl = TextEditingController(text: customer.social ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: context.isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryLighter,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.edit_rounded, color: AppColors.primary, size: 20),
              ),
              SizedBox(width: 12),
              Text(context.tr('edit_customer_details'),
                  style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: 8),
                  TextFormField(
                    controller: nameCtrl,
                    textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                    style: TextStyle(fontFamily: 'Cairo'),
                    decoration: InputDecoration(
                      labelText: context.tr('full_name'),
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return context.tr('full_name_required');
                      if (v.trim().length < 3) return context.tr('full_name_min');
                      return null;
                    },
                  ),
                  SizedBox(height: 16),
                  TextFormField(
                    controller: phoneCtrl,
                    textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                    style: TextStyle(fontFamily: 'Cairo'),
                    decoration: InputDecoration(
                      labelText: context.tr('phone_number'),
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return context.tr('phone_required');
                      final trimmed = v.trim();
                      if (!RegExp(r'^[0-9+]+$').hasMatch(trimmed)) return context.tr('phone_digits_only');
                      if (trimmed.length < 10 || trimmed.length > 15) {
                        return context.tr('phone_length');
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: 16),
                  TextFormField(
                    controller: socialCtrl,
                    textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                    style: TextStyle(fontFamily: 'Cairo'),
                    decoration: InputDecoration(
                      labelText: context.tr('social_media'),
                      prefixIcon: Icon(Icons.alternate_email_rounded),
                      hintText: '@username',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.tr('cancel'), style: TextStyle(fontFamily: 'Cairo', color: AppColors.textSecondary)),
            ),
            ElevatedButton.icon(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                context.read<CustomersBloc>().add(
                      UpdateCustomerEvent(
                        CustomersTableCompanion(
                          id: Value(customer.id),
                          name: Value(nameCtrl.text.trim()),
                          phone: Value(phoneCtrl.text.trim()),
                          social: Value(socialCtrl.text.trim().isEmpty
                              ? null
                              : socialCtrl.text.trim()),
                        ),
                      ),
                    );
                Navigator.pop(ctx);
              },
              icon: Icon(Icons.save_rounded, size: 16),
              label: Text(context.tr('save_changes'), style: TextStyle(fontFamily: 'Cairo')),
            ),
          ],
        ),
      ),
    );
  }

  // ── Delete confirmation ─────────────────────────────────────
  void _confirmDelete(Customer customer) {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: context.isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.dangerLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 20),
              ),
              SizedBox(width: 12),
              Text(context.tr('delete_customer'),
                  style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          content: Text(
            context.tr('delete_customer_confirm', [customer.name]),
            style: TextStyle(fontFamily: 'Cairo', height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.tr('cancel'), style: TextStyle(fontFamily: 'Cairo', color: AppColors.textSecondary)),
            ),
            ElevatedButton.icon(
              onPressed: () {
                context.read<CustomersBloc>().add(DeleteCustomerEvent(customer.id));
                Navigator.pop(ctx);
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

  // ── Booking history dialog ──────────────────────────────────
  void _showBookingHistory(Customer customer) async {
    final db = sl<AppDatabase>();
    final bookings = await db.getBookingsByCustomerId(customer.id);

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: context.isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: Dialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 60, vertical: 40),
          child: SizedBox(
            width: 600,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLighter,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.history_rounded, color: AppColors.primary, size: 20),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('customer_history'),
                              style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16),
                            ),
                            Text(
                              '${customer.name} — ${customer.phone}',
                              style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13,
                                  color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLighter,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          context.tr('number_of_bookings', [bookings.length.toString()]),
                          style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
                // Body
                if (bookings.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      children: [
                        Icon(Icons.event_busy_rounded, size: 48, color: AppColors.textTertiary),
                        const SizedBox(height: 12),
                        Text(
                          context.tr('customer_history_empty'),
                          style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 15,
                              color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 400),
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(16),
                      itemCount: bookings.length,
                      separatorBuilder: (_, __) => SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final b = bookings[i];
                        final statusColor = b.status == 'confirmed'
                            ? AppColors.success
                            : b.status == 'pending'
                                ? AppColors.warning
                                : AppColors.danger;
                        final statusLabel = AppConstants.getStatusLabel(b.status);
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(Icons.event_rounded,
                                    color: statusColor, size: 20),
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          b.bookingNumber,
                                          style: const TextStyle(
                                              fontFamily: 'Cairo',
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13),
                                        ),
                                        SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: statusColor.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            statusLabel,
                                            style: TextStyle(
                                                fontFamily: 'Cairo',
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: statusColor),
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      '${AppFormatters.formatDateShort(b.bookingDate)} — ${AppConstants.getEventLabel(b.eventType)}',
                                      style: TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 12,
                                          color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    AppFormatters.formatCurrency(b.totalAmount),
                                    style: const TextStyle(
                                        fontFamily: 'Cairo',
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13),
                                  ),
                                  Text(
                                    (context.isArabic ? 'متبقي: ' : 'Remaining: ') + AppFormatters.formatCurrency(b.remainingAmount),
                                    style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 11,
                                        color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                              SizedBox(width: 8),
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  context.go('/bookings/${b.id}');
                                },
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(context.tr('view'),
                                    style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 12,
                                        color: AppColors.primary)),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                // Footer
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(context.isArabic ? 'إغلاق' : 'Close',
                          style: TextStyle(fontFamily: 'Cairo', color: AppColors.textSecondary)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocBuilder<CustomersBloc, CustomersState>(
        builder: (context, state) {
          return Column(
            children: [
              _buildHeader(context),
              if (_showAddForm) _buildAddForm(),
              Expanded(
                child: state.status == CustomersStatus.loading || state.status == CustomersStatus.initial
                    ? const Center(child: CircularProgressIndicator())
                    : state.status == CustomersStatus.failure
                        ? Center(child: Text('${state.errorMessage}'))
                        : Builder(
                            builder: (context) {
                              final filtered = state.customers
                                  .where((c) =>
                                      state.searchQuery.isEmpty ||
                                      c.name.contains(state.searchQuery) ||
                                      c.phone.contains(state.searchQuery))
                                  .toList();
                              return _buildList(context, filtered);
                            },
                          ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Text(context.tr('customers_title'), style: Theme.of(context).textTheme.headlineSmall),
          const Spacer(),
          Container(
            width: 240,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(Icons.search_rounded,
                      size: 18, color: AppColors.textTertiary),
                ),
                Expanded(
                  child: TextField(
                    onChanged: (v) => context.read<CustomersBloc>().add(SearchCustomersEvent(v)),
                    decoration: InputDecoration(
                      hintText: context.tr('search_customers_hint'),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      hintStyle: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          color: AppColors.textTertiary),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: () =>
                setState(() => _showAddForm = !_showAddForm),
            icon: const Icon(Icons.person_add_rounded, size: 18),
            label: Text(context.tr('add_customer')),
          ),
        ],
      ),
    );
  }

  Widget _buildAddForm() {
    return Form(
      key: _formKey,
      child: Container(
        margin: const EdgeInsets.fromLTRB(24, 16, 24, 0),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primaryLighter),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr('add_new_customer'),
                style: Theme.of(context).textTheme.titleMedium),
            SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _nameCtrl,
                    textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                    style: TextStyle(fontFamily: 'Cairo'),
                    decoration: InputDecoration(
                      labelText: context.tr('full_name'),
                      hintText: context.isArabic ? 'محمد أحمد' : 'John Doe',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return context.tr('full_name_required');
                      if (v.trim().length < 3) return context.tr('full_name_min');
                      return null;
                    },
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _phoneCtrl,
                    textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                    style: TextStyle(fontFamily: 'Cairo'),
                    decoration: InputDecoration(
                      labelText: context.tr('phone_number'),
                      hintText: 'e.g. 01229969456',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return context.tr('phone_required');
                      final trimmed = v.trim();
                      if (!RegExp(r'^[0-9+]+$').hasMatch(trimmed)) return context.tr('phone_digits_only');
                      if (trimmed.length < 10 || trimmed.length > 15) {
                        return context.tr('phone_length');
                      }
                      return null;
                    },
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _socialCtrl,
                    textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                    style: TextStyle(fontFamily: 'Cairo'),
                    decoration: InputDecoration(
                      labelText: context.tr('social_media'),
                      hintText: '@username',
                    ),
                  ),
                ),
                SizedBox(width: 16),
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: ElevatedButton(
                    onPressed: _addCustomer,
                    child: Text(context.isArabic ? 'حفظ' : 'Save'),
                  ),
                ),
                SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: OutlinedButton(
                    onPressed: () =>
                        setState(() => _showAddForm = false),
                    child: Text(context.tr('cancel')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(BuildContext context, List<Customer> customers) {
    if (customers.isEmpty) {
      return Center(
        child: Text(context.tr('no_customers'),
            style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 18,
                color: AppColors.textSecondary)),
      );
    }

    return Container(
      margin: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Header row
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              border: Border(
                  bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(flex: 3, child: _TH(context.tr('customer_name'))),
                Expanded(flex: 2, child: _TH(context.tr('phone'))),
                Expanded(flex: 2, child: _TH(context.tr('social'))),
                Expanded(flex: 2, child: _TH(context.tr('registration_date'))),
                const SizedBox(width: 48),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: customers.length,
              separatorBuilder: (_, __) =>
                  Divider(height: 1),
              itemBuilder: (context, index) {
                final c = customers[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: AppColors.primaryLighter,
                              child: Text(
                                c.name.isNotEmpty ? c.name[0] : '?',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            SizedBox(width: 10),
                            Text(c.name,
                                style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(c.phone,
                            style: TextStyle(
                                fontFamily: 'Cairo', fontSize: 13)),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          c.social ?? '—',
                          style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 13,
                              color: AppColors.textSecondary),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          AppFormatters.formatDateShort(
                              c.createdAt),
                          style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 13,
                              color: AppColors.textSecondary),
                        ),
                      ),
                      // Three-dot popup menu
                      SizedBox(
                        width: 48,
                        child: PopupMenuButton<String>(
                          icon: Icon(
                              Icons.more_vert_rounded,
                              size: 18,
                              color: AppColors.textSecondary),
                          tooltip: context.tr('options'),
                          color: AppColors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: AppColors.border),
                          ),
                          itemBuilder: (_) => [
                            _menuItem(
                              value: 'history',
                              icon: Icons.history_rounded,
                              label: context.tr('history'),
                              color: AppColors.primary,
                            ),
                            _menuItem(
                              value: 'add_booking',
                              icon: Icons.add_circle_outline_rounded,
                              label: context.tr('add_booking'),
                              color: AppColors.success,
                            ),
                            _menuItem(
                              value: 'edit',
                              icon: Icons.edit_outlined,
                              label: context.tr('edit'),
                              color: AppColors.info,
                            ),
                            _menuItem(
                              value: 'delete',
                              icon: Icons.delete_outline_rounded,
                              label: context.tr('delete_customer'),
                              color: AppColors.danger,
                            ),
                          ],
                          onSelected: (value) {
                            switch (value) {
                              case 'history':
                                _showBookingHistory(c);
                                break;
                              case 'add_booking':
                                _navigateToCreateBooking(c);
                                break;
                              case 'edit':
                                _showEditDialog(c);
                                break;
                              case 'delete':
                                _confirmDelete(c);
                                break;
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _menuItem({
    required String value,
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          SizedBox(width: 10),
          Text(label,
              style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 14,
                  color: color)),
        ],
      ),
    );
  }

  void _navigateToCreateBooking(Customer c) {
    final name = Uri.encodeComponent(c.name);
    final phone = Uri.encodeComponent(c.phone);
    final social = Uri.encodeComponent(c.social ?? '');
    context.go('/bookings/create?name=$name&phone=$phone&social=$social&from=/customers');
  }
}

class _TH extends StatelessWidget {
  final String text;
  const _TH(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary));
  }
}
