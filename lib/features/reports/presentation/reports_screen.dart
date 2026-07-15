import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/router/app_router.dart';
import '../../../core/localization/app_localizations.dart';
import '../../auth/auth_service.dart';
import '../bloc/reports_bloc.dart';
import '../widgets/revenue_chart.dart';
import '../data/report_pdf_generator.dart';
import '../data/report_excel_generator.dart';
import '../../../database/app_database.dart';
import '../../../core/di/service_locator.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isAdmin = sl<AuthService>().isAdmin;
    if (!isAdmin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          context.go(AppRoutes.dashboard);
        }
      });
      return const SizedBox.shrink();
    }
    return BlocProvider(
      create: (_) => ReportsBloc()..add(LoadReports()),
      child: const ReportsScreenContent(),
    );
  }
}

class ReportsScreenContent extends StatefulWidget {
  const ReportsScreenContent({super.key});

  @override
  State<ReportsScreenContent> createState() => _ReportsScreenContentState();
}

class _ReportsScreenContentState extends State<ReportsScreenContent> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _searchCtrl.addListener(() {
      context.read<ReportsBloc>().add(UpdateOutstandingSearch(_searchCtrl.text));
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surface = theme.colorScheme.surface;
    final borderColor = theme.colorScheme.outline;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Column(
        children: [
          // ── Header Section ──────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: surface,
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('reports'),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.isArabic
                          ? 'التحليلات والتقارير المالية الخاصة بالاستوديو'
                          : 'Studio financial reports and analytics',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                // Refresh Button
                IconButton(
                  onPressed: () {
                    context.read<ReportsBloc>().add(LoadReports());
                  },
                  icon: const Icon(Icons.refresh_rounded),
                  tooltip: context.isArabic ? 'تحديث البيانات' : 'Refresh Data',
                ),
              ],
            ),
          ),

          // ── Tab Navigation ─────────────────────────────────────────────────
          Container(
            color: surface,
            child: TabBar(
              controller: _tabController,
              labelStyle: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold, fontSize: 14),
              unselectedLabelStyle: const TextStyle(fontFamily: 'Cairo', fontSize: 13),
              labelColor: AppColors.primary,
              unselectedLabelColor: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              indicatorColor: AppColors.primary,
              indicatorSize: TabBarIndicatorSize.tab,
              tabs: [
                Tab(text: context.tr('daily_report')),
                Tab(text: context.tr('monthly_report')),
                Tab(text: context.tr('outstanding_report')),
              ],
            ),
          ),

          // ── Tab Contents ───────────────────────────────────────────────────
          Expanded(
            child: BlocBuilder<ReportsBloc, ReportsState>(
              builder: (context, state) {
                if (state.status == ReportsStatus.initial || state.status == ReportsStatus.loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state.status == ReportsStatus.failure) {
                  return Center(
                    child: Text(
                      context.tr('error_occurred_prefix', [state.errorMessage ?? '']),

                      style: const TextStyle(fontFamily: 'Cairo', color: Colors.red),
                    ),
                  );
                }

                return TabBarView(
                  controller: _tabController,
                  children: [
                    _buildDailyTab(context, state),
                    _buildMonthlyTab(context, state),
                    _buildOutstandingTab(context, state),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── 1. Daily Tab ───────────────────────────────────────────────────────────
  Widget _buildDailyTab(BuildContext context, ReportsState state) {
    final today = DateTime.now();
    final todayBookings = state.bookings.where((b) {
      return !b.isCancelled &&
          b.bookingDate.year == today.year &&
          b.bookingDate.month == today.month &&
          b.bookingDate.day == today.day;
    }).toList();

    final todayPayments = state.payments.where((p) {
      return p.paymentDate.year == today.year &&
          p.paymentDate.month == today.month &&
          p.paymentDate.day == today.day;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Export Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _buildExportButton(
                context: context,
                label: context.tr('export_pdf'),
                icon: Icons.picture_as_pdf_rounded,
                color: AppColors.danger,
                onPressed: () async {
                  try {
                    final path = await ReportPdfGenerator.generateDailyReport(
                      context: context,
                      bookings: todayBookings,
                      payments: todayPayments,
                      customers: state.customers,
                      revenue: state.todayRevenue,
                      collected: state.todayPayments,
                      count: state.todayBookingsCount,
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('تم حفظ PDF في:\n$path',
                            style: const TextStyle(fontFamily: 'Cairo')),
                        backgroundColor: AppColors.success,
                        duration: const Duration(seconds: 6),
                      ),
                    );
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('خطأ: $e',
                            style: const TextStyle(fontFamily: 'Cairo')),
                        backgroundColor: AppColors.danger,
                        duration: const Duration(seconds: 8),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(width: 12),
              _buildExportButton(
                context: context,
                label: context.tr('export_excel'),
                icon: Icons.table_view_rounded,
                color: AppColors.success,
                onPressed: () => ReportExcelGenerator.exportDaily(
                  bookings: todayBookings,
                  payments: todayPayments,
                  customers: state.customers,
                  revenue: state.todayRevenue,
                  collected: state.todayPayments,
                  count: state.todayBookingsCount,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Stat Cards
          Row(
            children: [
              _buildMetricCard(
                context: context,
                title: context.tr('total_revenue_today'),
                value: '${state.todayRevenue.toStringAsFixed(0)} ج.م',
                icon: Icons.monetization_on_rounded,
                color: AppColors.success,
              ),
              const SizedBox(width: 16),
              _buildMetricCard(
                context: context,
                title: context.tr('total_payments_today'),
                value: '${state.todayPayments.toStringAsFixed(0)} ج.م',
                icon: Icons.account_balance_wallet_rounded,
                color: AppColors.primary,
              ),
              const SizedBox(width: 16),
              _buildMetricCard(
                context: context,
                title: context.tr('bookings_today'),
                value: '${state.todayBookingsCount}',
                icon: Icons.today_rounded,
                color: AppColors.warning,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Trend summary
          _buildTrendCard(context, state.todayPayments, state.yesterdayPayments),
        ],
      ),
    );
  }

  // ── 2. Monthly Tab ─────────────────────────────────────────────────────────
  Widget _buildMonthlyTab(BuildContext context, ReportsState state) {
    final now = DateTime.now();
    final monthPayments = state.payments.where((p) {
      return p.paymentDate.year == now.year && p.paymentDate.month == now.month;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Export Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _buildExportButton(
                context: context,
                label: context.tr('export_pdf'),
                icon: Icons.picture_as_pdf_rounded,
                color: AppColors.danger,
                onPressed: () async {
                  try {
                    final path = await ReportPdfGenerator.generateMonthlyReport(
                      context: context,
                      payments: monthPayments,
                      currentMonthRevenue: state.currentMonthRevenue,
                      previousMonthRevenue: state.previousMonthRevenue,
                      diffPct: state.revenueDifferencePct,
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('تم حفظ PDF في:\n$path',
                            style: const TextStyle(fontFamily: 'Cairo')),
                        backgroundColor: AppColors.success,
                        duration: const Duration(seconds: 6),
                      ),
                    );
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('خطأ: $e',
                            style: const TextStyle(fontFamily: 'Cairo')),
                        backgroundColor: AppColors.danger,
                        duration: const Duration(seconds: 8),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(width: 12),
              _buildExportButton(
                context: context,
                label: context.tr('export_excel'),
                icon: Icons.table_view_rounded,
                color: AppColors.success,
                onPressed: () => ReportExcelGenerator.exportMonthly(
                  payments: monthPayments,
                  currentMonthRevenue: state.currentMonthRevenue,
                  previousMonthRevenue: state.previousMonthRevenue,
                  diffPct: state.revenueDifferencePct,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Monthly summary stats
          Row(
            children: [
              _buildMetricCard(
                context: context,
                title: context.tr('current_month_revenue'),
                value: '${state.currentMonthRevenue.toStringAsFixed(0)} ج.م',
                icon: Icons.calendar_month_rounded,
                color: AppColors.success,
              ),
              const SizedBox(width: 16),
              _buildMetricCard(
                context: context,
                title: context.tr('previous_month_revenue'),
                value: '${state.previousMonthRevenue.toStringAsFixed(0)} ج.م',
                icon: Icons.history_toggle_off_rounded,
                color: AppColors.primary,
              ),
              const SizedBox(width: 16),
              _buildGrowthCard(context, state.revenueDifferencePct),
            ],
          ),
          const SizedBox(height: 24),

          // Chart Section
          RevenueChart(payments: state.payments),
        ],
      ),
    );
  }

  // ── 3. Outstanding Payments Tab ───────────────────────────────────────────
  Widget _buildOutstandingTab(BuildContext context, ReportsState state) {
    final theme = Theme.of(context);
    final bookings = state.filteredOutstandingBookings;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter, Search, and Exports
          Row(
            children: [
              // Search Input
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: TextField(
                    controller: _searchCtrl,
                    textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                    style: const TextStyle(fontFamily: 'Cairo', fontSize: 13),
                    decoration: InputDecoration(
                      hintText: context.tr('search_outstanding_hint'),
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Exports
              _buildExportButton(
                context: context,
                label: context.tr('export_pdf'),
                icon: Icons.picture_as_pdf_rounded,
                color: AppColors.danger,
                onPressed: () async {
                  try {
                    final db = sl<AppDatabase>();
                    final facebook = await db.getSetting('facebook_page') ?? '';
                    final instagram = await db.getSetting('instagram_account') ?? '';
                    if (!context.mounted) return;
                    final path = await ReportPdfGenerator.generateOutstandingReport(
                      context: context,
                      bookings: bookings,
                      customers: state.customers,
                      facebookPage: facebook,
                      instagramAccount: instagram,
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('تم حفظ PDF في:\n$path',
                            style: const TextStyle(fontFamily: 'Cairo')),
                        backgroundColor: AppColors.success,
                        duration: const Duration(seconds: 6),
                      ),
                    );
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('خطأ: $e',
                            style: const TextStyle(fontFamily: 'Cairo')),
                        backgroundColor: AppColors.danger,
                        duration: const Duration(seconds: 8),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(width: 12),
              _buildExportButton(
                context: context,
                label: context.tr('export_excel'),
                icon: Icons.table_view_rounded,
                color: AppColors.success,
                onPressed: () => ReportExcelGenerator.exportOutstanding(
                  bookings: bookings,
                  customers: state.customers,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Outstanding Payments List Table
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.colorScheme.outline),
              ),
              clipBehavior: Clip.antiAlias,
              child: bookings.isEmpty
                  ? Center(
                      child: Text(
                        context.isArabic ? 'لا توجد دفعات معلقة مطابقة للبحت' : 'No matching outstanding payments found',
                        style: const TextStyle(fontFamily: 'Cairo', color: Colors.grey),
                      ),
                    )
                  : Column(
                      children: [
                        // Table Headers
                        Container(
                          color: theme.brightness == Brightness.dark
                              ? theme.colorScheme.surfaceContainerHighest
                              : AppColors.primaryLighter,
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                          child: Row(
                            children: [
                              _buildHeaderCell(context, 'bookingNumber', context.tr('booking_num_col'), state),
                              _buildHeaderCell(context, 'customer', context.tr('customer_col'), state),
                              _buildHeaderCell(context, 'total', context.tr('total_col'), state),
                              _buildHeaderCell(context, 'paid', context.tr('deposit_col'), state),
                              _buildHeaderCell(context, 'remaining', context.tr('remaining_col'), state),
                            ],
                          ),
                        ),
                        // Scrollable List
                        Expanded(
                          child: ListView.separated(
                            itemCount: bookings.length,
                            separatorBuilder: (_, __) => Divider(height: 1, color: theme.colorScheme.outline),
                            itemBuilder: (context, index) {
                              final b = bookings[index];
                              final c = state.customers[b.customerId];
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        b.bookingNumber,
                                        style: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            c?.name ?? '',
                                            style: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600),
                                          ),
                                          Text(
                                            c?.phone ?? '',
                                            style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        '${b.totalAmount.toStringAsFixed(0)} ${context.tr('currency')}',
                                        style: const TextStyle(fontFamily: 'Cairo'),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        '${b.paidAmount.toStringAsFixed(0)} ${context.tr('currency')}',
                                        style: const TextStyle(fontFamily: 'Cairo', color: AppColors.primary),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        '${b.remainingAmount.toStringAsFixed(0)} ${context.tr('currency')}',
                                        style: const TextStyle(
                                          fontFamily: 'Cairo',
                                          fontWeight: FontWeight.bold,
                                          color: Colors.red,
                                        ),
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
            ),
          ),
        ],
      ),
    );
  }

  // ── Sub-widgets & Helpers ──────────────────────────────────────────────────

  Widget _buildHeaderCell(BuildContext context, String colKey, String label, ReportsState state) {
    final theme = Theme.of(context);
    final isSelected = state.outstandingSortColumn == colKey;
    final bloc = context.read<ReportsBloc>();

    return Expanded(
      flex: colKey == 'customer' ? 3 : 2,
      child: InkWell(
        onTap: () => bloc.add(UpdateOutstandingSort(colKey)),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: isSelected ? AppColors.primary : theme.colorScheme.onSurface,
              ),
            ),
            if (isSelected)
              Icon(
                state.outstandingSortAscending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                size: 14,
                color: AppColors.primary,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required BuildContext context,
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outline),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExportButton({
    required BuildContext context,
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.1),
        foregroundColor: color,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: color.withValues(alpha: 0.3)),
        ),
      ),
    );
  }

  Widget _buildTrendCard(BuildContext context, double today, double yesterday) {
    final theme = Theme.of(context);
    final hasGrown = today >= yesterday;
    final diff = (today - yesterday).abs();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Row(
        children: [
          Icon(
            hasGrown ? Icons.trending_up_rounded : Icons.trending_down_rounded,
            color: hasGrown ? Colors.green : Colors.red,
            size: 24,
          ),
          const SizedBox(width: 12),
          Text(
            context.isArabic
                ? 'المقبوضات اليوم مقارنة بالامس: '
                : 'Collections today compared to yesterday: ',
            style: const TextStyle(fontFamily: 'Cairo', fontSize: 13, fontWeight: FontWeight.bold),
          ),
          Text(
            hasGrown
                ? (context.isArabic ? 'زيادة بمقدار ' : 'Increase of ')
                : (context.isArabic ? 'نقص بمقدار ' : 'Decrease of '),
            style: const TextStyle(fontFamily: 'Cairo', fontSize: 13),
          ),
          Text(
            '${diff.toStringAsFixed(0)} ج.م',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontWeight: FontWeight.bold,
              color: hasGrown ? Colors.green : Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrowthCard(BuildContext context, double pct) {
    final theme = Theme.of(context);
    final isPositive = pct >= 0;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outline),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (isPositive ? Colors.green : Colors.red).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                color: isPositive ? Colors.green : Colors.red,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('revenue_difference_pct'),
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${isPositive ? '+' : ''}${pct.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isPositive ? Colors.green : Colors.red,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
