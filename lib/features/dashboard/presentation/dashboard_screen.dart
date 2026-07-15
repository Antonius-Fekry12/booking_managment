// lib/features/dashboard/presentation/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../database/app_database.dart';
import '../bloc/dashboard_bloc.dart';
import '../../../core/di/service_locator.dart';
import '../../auth/auth_service.dart';
import '../../../core/localization/app_localizations.dart';
import '../../notifications/bloc/notifications_bloc.dart';
import '../../reports/data/report_pdf_generator.dart';

// ── Screen ────────────────────────────────────────────────────────────────────
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    // Always refresh when the dashboard becomes active
    // (covers: app launch, navigate-back from booking detail, etc.)
    sl<DashboardBloc>().add(LoadDashboardData());
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: sl<DashboardBloc>(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                SizedBox(height: 24),
                _buildStatCards(context),
                SizedBox(height: 24),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isAdmin = sl<AuthService>().isAdmin;
                    if (!isAdmin) {
                      return _buildUpcomingBookings(context);
                    }
                    final isNarrow = constraints.maxWidth < 850;
                    if (isNarrow) {
                      return Column(
                        children: [
                          _buildUpcomingBookings(context),
                          SizedBox(height: 20),
                          _buildPendingPayments(context),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: _buildUpcomingBookings(context)),
                        SizedBox(width: 20),
                        Expanded(flex: 2, child: _buildPendingPayments(context)),
                      ],
                    );
                  },
                ),
                SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final auth = sl<AuthService>();
    final username = auth.currentUsername ?? (context.isArabic ? 'المستخدم' : 'User');
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 800;
        if (isNarrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('welcome_back', [username]),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Cairo',
                    ),
              ),
              SizedBox(height: 4),
              Text(
                context.tr('no_sessions_today'),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontFamily: 'Cairo',
                    ),
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Icon(Icons.search_rounded, color: AppColors.textTertiary, size: 20),
                          ),
                          Expanded(
                            child: TextField(
                              textAlign: TextAlign.right,
                              onChanged: (v) => context.read<DashboardBloc>().add(UpdateSearchQuery(v)),
                              decoration: InputDecoration(
                                hintText: 'البحث عن حجز أو عميل...',
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.zero,
                                hintStyle: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13,
                                  color: AppColors.textTertiary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  _IconButton(icon: Icons.calendar_today_rounded, onTap: () => context.go(AppRoutes.calendar)),
                  SizedBox(width: 8),
                  _NotificationBell(),
                  SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final dashboardBloc = context.read<DashboardBloc>();
                      await context.push(AppRoutes.createBooking);
                      if (mounted) {
                        dashboardBloc.add(LoadDashboardData());
                      }
                    },
                    icon: Icon(Icons.add_rounded, size: 18),
                    label: Text('حجز جديد'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                ],
              ),
            ],
          );
        }
        return Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('welcome_back', [username]),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Cairo',
                        ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    context.tr('no_sessions_today'),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                          fontFamily: 'Cairo',
                        ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 16),
            // Search bar
            Container(
              width: 280,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Icon(Icons.search_rounded, color: AppColors.textTertiary, size: 20),
                  ),
                  Expanded(
                    child: TextField(
                      textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
                      onChanged: (v) => context.read<DashboardBloc>().add(UpdateSearchQuery(v)),
                      decoration: InputDecoration(
                        hintText: context.tr('search_hint'),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                        hintStyle: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 12),
            // Icons
            _IconButton(icon: Icons.calendar_today_rounded, onTap: () => context.go(AppRoutes.calendar)),
            SizedBox(width: 8),
            _NotificationBell(),
            SizedBox(width: 16),
            // New booking button
            ElevatedButton.icon(
              onPressed: () async {
                final dashboardBloc = context.read<DashboardBloc>();
                await context.push(AppRoutes.createBooking);
                if (mounted) {
                  dashboardBloc.add(LoadDashboardData());
                }
              },
              icon: Icon(Icons.add_rounded, size: 18),
              label: Text(context.tr('new_booking')),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCards(BuildContext context) {
    return BlocBuilder<DashboardBloc, DashboardState>(
      builder: (context, state) {
        if (state.status == DashboardStatus.loading || state.status == DashboardStatus.initial) {
          return const _StatCardsLoading();
        }
        if (state.status == DashboardStatus.failure) {
          return Text('خطأ: ${state.errorMessage}');
        }
        
        final stats = state.stats;
        return Row(
          children: [
            Expanded(
              child: _StatCard(
                label: context.isArabic ? 'الحجوزات القادمة' : 'Upcoming Bookings',
                value: stats['upcomingBookings'].toString(),
                badge: '+12%',
                badgeColor: AppColors.success,
                icon: Icons.access_time_rounded,
                iconColor: AppColors.primary,
                iconBg: AppColors.primaryLighter,
                tag: context.isArabic ? 'هذا الشهر' : 'This Month',
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: _StatCard(
                label: context.isArabic ? 'حجوزات اليوم' : 'Today\'s Bookings',
                value: stats['todayBookings'].toString(),
                icon: Icons.event_available_rounded,
                iconColor: AppColors.info,
                iconBg: AppColors.infoLight,
                tag: context.isArabic ? 'اليوم' : 'Today',
              ),
            ),
            if (sl<AuthService>().isAdmin) ...[
              SizedBox(width: 16),
              Expanded(
                child: _StatCard(
                  label: context.isArabic ? 'دفعات معلقة' : 'Pending Payments',
                  value: AppFormatters.formatCurrency(
                      (stats['pendingPayments'] as double)),
                  icon: Icons.account_balance_wallet_rounded,
                  iconColor: AppColors.danger,
                  iconBg: AppColors.dangerLight,
                  tag: context.isArabic ? 'مستحق' : 'Due',
                  isLarge: true,
                  isObscurable: true,
                ),
              ),
            ],
            SizedBox(width: 16),
            Expanded(
              child: _StatCard(
                label: context.isArabic ? 'حجوزات ملغاة' : 'Cancelled',
                value: (stats['cancelledBookings'] ?? 0).toString(),
                icon: Icons.cancel_rounded,
                iconColor: AppColors.danger,
                iconBg: AppColors.dangerLight,
                tag: context.isArabic ? 'إجمالي' : 'Total',
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildUpcomingBookings(BuildContext context) {
    return BlocBuilder<DashboardBloc, DashboardState>(
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.upcomingBookings != current.upcomingBookings ||
          previous.customers != current.customers ||
          previous.searchQuery != current.searchQuery ||
          previous.sortColumn != current.sortColumn ||
          previous.sortAscending != current.sortAscending,
      builder: (context, state) {
        if (state.status == DashboardStatus.loading || state.status == DashboardStatus.initial) {
          return Container(
            height: 300,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: const Center(child: CircularProgressIndicator()),
          );
        }
        if (state.status == DashboardStatus.failure) {
          return Container(
            height: 100,
            padding: const EdgeInsets.all(20),
            child: Center(child: Text('خطأ: ${state.errorMessage}')),
          );
        }

        final bookings = state.filteredUpcomingBookings;

        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        context.tr('upcoming_bookings'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontFamily: 'Cairo',
                            ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.go(AppRoutes.bookings),
                      child: Text(context.tr('view_all')),
                    ),
                  ],
                ),
              ),
              // Table header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: AppColors.border),
                    bottom: BorderSide(color: AppColors.border),
                  ),
                  color: AppColors.surfaceVariant,
                ),
                child: Row(
                  children: [
                    Expanded(flex: 3, child: _SortableHeader(context.tr('customer'), 'customerName', state)),
                    Expanded(flex: 2, child: _SortableHeader(context.tr('date_time'), 'date', state)),
                    Expanded(flex: 2, child: Center(child: _SortableHeader(context.tr('session_type'), 'eventType', state))),
                    Expanded(flex: 2, child: Center(child: _SortableHeader(context.tr('amount'), 'amount', state))),
                    Expanded(flex: 2, child: Center(child: _SortableHeader(context.tr('status'), 'status', state))),
                  ],
                ),
              ),
              if (bookings.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                    child: Text(
                      state.searchQuery.isNotEmpty
                          ? context.tr('no_results')
                          : context.tr('no_upcoming_bookings'),
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontFamily: 'Cairo',
                      ),
                    ),
                  ),
                )
              else
                Column(
                  children: bookings.take(6).map((booking) {
                    final customer = state.customers[booking.customerId];
                    return _BookingRow(
                      booking: booking,
                      customer: customer,
                      onTap: () async {
                        final dashboardBloc = context.read<DashboardBloc>();
                        await context.push('/bookings/${booking.id}');
                        if (mounted) {
                          dashboardBloc.add(LoadDashboardData());
                        }
                      },
                    );
                  }).toList(),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPendingPayments(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    context.tr('pending_payments'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontFamily: 'Cairo',
                        ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                BlocBuilder<DashboardBloc, DashboardState>(
                  buildWhen: (previous, current) =>
                      previous.pendingBookings != current.pendingBookings ||
                      previous.pendingSortCriteria != current.pendingSortCriteria,
                  builder: (context, state) {
                    final list = state.sortedPendingBookings;
                    if (list.isEmpty) return const SizedBox.shrink();
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.dangerLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        context.isArabic ? '${list.length} عملاء' : '${list.length} clients',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12,
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  },
                ),
                const Spacer(),
                BlocBuilder<DashboardBloc, DashboardState>(
                  buildWhen: (previous, current) =>
                      previous.pendingSortCriteria != current.pendingSortCriteria,
                  builder: (context, state) {
                    return PopupMenuButton<String>(
                      icon: Icon(Icons.sort_rounded, color: AppColors.textSecondary, size: 20),
                      tooltip: 'ترتيب حسب',
                      onSelected: (value) {
                        context.read<DashboardBloc>().add(UpdatePendingSort(value));
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'amount',
                          child: Text('المبلغ المتبقي', style: TextStyle(fontFamily: 'Cairo', fontSize: 13)),
                        ),
                        PopupMenuItem(
                          value: 'date',
                          child: Text('تاريخ الحجز', style: TextStyle(fontFamily: 'Cairo', fontSize: 13)),
                        ),
                        PopupMenuItem(
                          value: 'customerName',
                          child: Text('اسم العميل', style: TextStyle(fontFamily: 'Cairo', fontSize: 13)),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          Divider(height: 1),
          BlocBuilder<DashboardBloc, DashboardState>(
            buildWhen: (previous, current) =>
                previous.status != current.status ||
                previous.pendingBookings != current.pendingBookings ||
                previous.customers != current.customers ||
                previous.pendingSortCriteria != current.pendingSortCriteria,
            builder: (context, state) {
              if (state.status == DashboardStatus.loading || state.status == DashboardStatus.initial) {
                return Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (state.status == DashboardStatus.failure) {
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text('خطأ: ${state.errorMessage}'),
                );
              }
              final list = state.sortedPendingBookings;
              if (list.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                    child: Text(
                      context.isArabic ? 'لا توجد دفعات معلقة' : 'No pending payments',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontFamily: 'Cairo',
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              }
              return Column(
                children: list.take(5).map((booking) {
                  final customer = state.customers[booking.customerId];
                  return _PendingPaymentRow(
                    booking: booking,
                    customerName: customer?.name ?? '...',
                    onRemind: () {},
                    onTap: () async {
                      final dashboardBloc = context.read<DashboardBloc>();
                      await context.push('/bookings/${booking.id}');
                      if (mounted) {
                        dashboardBloc.add(LoadDashboardData());
                      }
                    },
                  );
                }).toList(),
              );
            },
          ),
          SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: BlocBuilder<DashboardBloc, DashboardState>(
                builder: (context, state) {
                  final list = state.sortedPendingBookings;
                  return OutlinedButton.icon(
                    onPressed: list.isEmpty
                        ? null
                        : () async {
                            try {
                              final path = await ReportPdfGenerator.generateOutstandingReport(
                                context: context,
                                bookings: list,
                                customers: state.customers,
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
                    icon: Icon(Icons.download_rounded, size: 16),
                    label: Text(context.isArabic ? 'تصدير تقرير المتأخرات' : 'Export Overdue Report'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: BorderSide(color: AppColors.dangerLight),
                      backgroundColor: AppColors.dangerLight,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }


}

// ── Reusable widgets ──────────────────────────────────────────────────────────
class _IconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _IconButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

class _StatCard extends StatefulWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String tag;
  final String? badge;
  final Color? badgeColor;
  final bool isLarge;
  final bool isObscurable;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.tag,
    this.badge,
    this.badgeColor,
    this.isLarge = false,
    this.isObscurable = false,
  });

  @override
  State<_StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<_StatCard> {
  bool _isObscured = true;

  @override
  Widget build(BuildContext context) {
    final displayValue = widget.isObscurable && _isObscured ? '••••••' : widget.value;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (widget.badge != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: (widget.badgeColor ?? AppColors.success).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    widget.badge!,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: widget.badgeColor ?? AppColors.success,
                    ),
                  ),
                ),
                const Spacer(),
              ] else
                const Spacer(),
              if (widget.tag.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    widget.tag,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              SizedBox(width: 8),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: widget.iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(widget.icon, color: widget.iconColor, size: 20),
              ),
            ],
          ),
          SizedBox(height: 16),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                displayValue,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: widget.isLarge ? 22 : 32,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              if (widget.isObscurable) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    setState(() {
                      _isObscured = !_isObscured;
                    });
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: Icon(
                      _isObscured ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: 4),
          Text(
            widget.label,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCardsLoading extends StatelessWidget {
  const _StatCardsLoading();

  @override
  Widget build(BuildContext context) {
    final isAdmin = sl<AuthService>().isAdmin;
    final count = isAdmin ? 4 : 3;
    return Row(
      children: List.generate(
        count,
        (i) => Expanded(
          child: Padding(
            padding: EdgeInsets.only(left: i < count - 1 ? 16 : 0),
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: const Center(child: CircularProgressIndicator()),
            ),
          ),
        ),
      ),
    );
  }
}

class _BookingRow extends StatelessWidget {
  final Booking booking;
  final Customer? customer;
  final VoidCallback onTap;

  const _BookingRow({
    required this.booking,
    required this.customer,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final name = customer?.name ?? '...';
    final initials = name.isNotEmpty ? name[0] : '?';
    final statusColor = _statusColor(booking.status);
    final statusLabel = AppConstants.getStatusLabel(booking.status);

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.borderLight)),
        ),
        child: Row(
          children: [
            // اسم العميل
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.primaryLighter,
                    child: Text(
                      initials,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      name,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            // التاريخ والوقت
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _relativeDate(booking.bookingDate, context),
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    AppFormatters.formatTime(booking.bookingDate),
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            // نوع الجلسة
            Expanded(
              flex: 2,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLighter,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    AppConstants.getEventLabel(booking.eventType),
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
            // المبلغ
            Expanded(
              flex: 2,
              child: Center(
                child: Text(
                  AppFormatters.formatCurrency(booking.totalAmount),
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            // الحالة
            Expanded(
              flex: 2,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        statusLabel,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12,
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'confirmed':
        return AppColors.success;
      case 'pending':
        return AppColors.warning;
      case 'cancelled':
        return AppColors.danger;
      default:
        return AppColors.textSecondary;
    }
  }

  String _relativeDate(DateTime date, BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    final diff = d.difference(today).inDays;
    if (context.isArabic) {
      if (diff == 0) return 'اليوم،';
      if (diff == 1) return 'غداً،';
      if (diff == -1) return 'أمس،';
    } else {
      if (diff == 0) return 'Today,';
      if (diff == 1) return 'Tomorrow,';
      if (diff == -1) return 'Yesterday,';
    }
    return AppFormatters.formatDateShort(date);
  }
}

class _PendingPaymentRow extends StatelessWidget {
  final Booking booking;
  final String customerName;
  final VoidCallback onRemind;
  final VoidCallback onTap;

  const _PendingPaymentRow({
    required this.booking,
    required this.customerName,
    required this.onRemind,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final initials = customerName.isNotEmpty ? customerName[0] : '?';

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.borderLight)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.surfaceVariant,
              child: Text(
                initials,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customerName,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    '${context.isArabic ? 'تاريخ الحجز' : 'Booking Date'}: ${AppFormatters.formatDateShort(booking.bookingDate)}',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${booking.remainingAmount.toStringAsFixed(0)} ج.م',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.danger,
                  ),
                ),
                Text(
                  context.isArabic ? 'متبقي' : 'Remaining',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 10,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
            SizedBox(width: 12),
            TextButton.icon(
              onPressed: onRemind,
              icon: Icon(Icons.mail_outline_rounded, size: 14),
              label: Text(
                context.isArabic ? 'تذكير' : 'Remind',
                style: TextStyle(fontFamily: 'Cairo', fontSize: 12),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SortableHeader extends StatelessWidget {
  final String label;
  final String column;
  final DashboardState state;

  const _SortableHeader(this.label, this.column, this.state);

  @override
  Widget build(BuildContext context) {
    final isSelected = state.sortColumn == column;
    final arrow = isSelected ? (state.sortAscending ? ' ↑' : ' ↓') : '';
    return InkWell(
      onTap: () => context.read<DashboardBloc>().add(UpdateSorting(column)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
          Text(
            arrow,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Notification Bell ───────────────────────────────────────────────────────

class _NotificationBell extends StatefulWidget {
  const _NotificationBell();

  @override
  State<_NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<_NotificationBell>
    with SingleTickerProviderStateMixin {
  OverlayEntry? _overlayEntry;
  final _layerLink = LayerLink();
  late AnimationController _shakeCtrl;
  late Animation<double> _shakeAnim;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _shakeAnim = Tween<double>(begin: -4, end: 4).animate(
      CurvedAnimation(parent: _shakeCtrl, curve: Curves.elasticIn),
    );
  }

  @override
  void dispose() {
    _removeOverlay();
    _shakeCtrl.dispose();
    super.dispose();
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _togglePanel(BuildContext context, int unreadCount) {
    if (_overlayEntry != null) {
      _removeOverlay();
      return;
    }
    if (unreadCount > 0) {
      _shakeCtrl.forward(from: 0);
    }
    final isArabic = context.isArabic;
    _overlayEntry = OverlayEntry(
      builder: (_) => _NotificationPanel(
        layerLink: _layerLink,
        onClose: _removeOverlay,
        isArabic: isArabic,
      ),
    );
    Overlay.of(context).insert(_overlayEntry!);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificationsBloc, NotificationsState>(
      builder: (context, state) {
        final unread = state.unreadCount;
        return CompositedTransformTarget(
          link: _layerLink,
          child: AnimatedBuilder(
            animation: _shakeAnim,
            builder: (_, child) => Transform.translate(
              offset: Offset(_shakeAnim.value, 0),
              child: child,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _togglePanel(context, unread),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        unread > 0
                            ? Icons.notifications_rounded
                            : Icons.notifications_none_rounded,
                        size: 20,
                        color: unread > 0 ? AppColors.primary : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
                if (unread > 0)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.surface, width: 1.5),
                      ),
                      child: Text(
                        unread > 99 ? '99+' : '$unread',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─── Notification Panel Overlay ──────────────────────────────────────────────

class _NotificationPanel extends StatelessWidget {
  final LayerLink layerLink;
  final VoidCallback onClose;
  final bool isArabic;

  const _NotificationPanel({
    required this.layerLink,
    required this.onClose,
    required this.isArabic,
  });

  String _timeAgo(DateTime dt, BuildContext context) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return context.isArabic ? 'الآن' : 'Just now';
    if (diff.inMinutes < 60) {
      return context.isArabic ? 'منذ ${diff.inMinutes} د' : '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      return context.isArabic ? 'منذ ${diff.inHours} س' : '${diff.inHours}h ago';
    }
    return context.isArabic ? 'منذ ${diff.inDays} ي' : '${diff.inDays}d ago';
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'new_booking':
        return Icons.event_available_rounded;
      case 'booking_cancelled':
        return Icons.event_busy_rounded;
      case 'payment_added':
        return Icons.payment_rounded;
      case 'reminder_2days':
      case 'reminder_1day':
        return Icons.alarm_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Color _colorForType(String type) {
    switch (type) {
      case 'new_booking':
        return AppColors.success;
      case 'booking_cancelled':
        return AppColors.danger;
      case 'payment_added':
        return AppColors.primary;
      case 'reminder_2days':
      case 'reminder_1day':
        return AppColors.warning;
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onClose,
      child: Stack(
        children: [
          CompositedTransformFollower(
            link: layerLink,
            showWhenUnlinked: false,
            // In LTR: shift panel left so it aligns under the bell.
            // In RTL (Arabic): bell is near the left edge, shift right to stay on screen.
            offset: isArabic ? const Offset(0, 48) : const Offset(-300, 48),
            child: GestureDetector(
              onTap: () {}, // prevent close when tapping panel itself
              child: Material(
                elevation: 12,
                borderRadius: BorderRadius.circular(16),
                color: AppColors.surface,
                shadowColor: Colors.black26,
                child: Container(
                  width: 340,
                  constraints: const BoxConstraints(maxHeight: 480),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: BlocBuilder<NotificationsBloc, NotificationsState>(
                    builder: (context, state) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Header
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              border: Border(bottom: BorderSide(color: AppColors.border)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.notifications_rounded,
                                    size: 18, color: AppColors.primary),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    context.isArabic ? 'الإشعارات' : 'Notifications',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                if (state.unreadCount > 0)
                                  TextButton(
                                    onPressed: () {
                                      context
                                          .read<NotificationsBloc>()
                                          .add(MarkAllNotificationsRead());
                                    },
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                    ),
                                    child: Text(
                                      context.isArabic
                                          ? 'تحديد الكل مقروء'
                                          : 'Mark all read',
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 12,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          // Notification list
                          if (state.notifications.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                children: [
                                  Icon(Icons.notifications_off_outlined,
                                      size: 40, color: AppColors.textTertiary),
                                  const SizedBox(height: 12),
                                  Text(
                                    context.isArabic
                                        ? 'لا توجد إشعارات'
                                        : 'No notifications',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 14,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            Flexible(
                              child: ListView.builder(
                                padding: EdgeInsets.zero,
                                shrinkWrap: true,
                                itemCount: state.notifications.length,
                                itemBuilder: (ctx, i) {
                                  final n = state.notifications[i];
                                  final isUnread = !n.isRead;
                                  final typeColor = _colorForType(n.type);
                                  return InkWell(
                                    onTap: () {
                                      context
                                          .read<NotificationsBloc>()
                                          .add(MarkNotificationRead(n.id));
                                    },
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      color: isUnread
                                          ? AppColors.primary.withValues(alpha: 0.05)
                                          : Colors.transparent,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 12),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              color: typeColor.withValues(alpha: 0.12),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Icon(
                                              _iconForType(n.type),
                                              size: 18,
                                              color: typeColor,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        n.title,
                                                        style: TextStyle(
                                                          fontFamily: 'Cairo',
                                                          fontSize: 13,
                                                          fontWeight: isUnread
                                                              ? FontWeight.w700
                                                              : FontWeight.w500,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                    if (isUnread)
                                                      Container(
                                                        width: 7,
                                                        height: 7,
                                                        margin: const EdgeInsets.only(right: 4),
                                                        decoration: BoxDecoration(
                                                          color: AppColors.primary,
                                                          shape: BoxShape.circle,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  n.message,
                                                  style: TextStyle(
                                                    fontFamily: 'Cairo',
                                                    fontSize: 12,
                                                    color: AppColors.textSecondary,
                                                  ),
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  _timeAgo(n.createdAt, ctx),
                                                  style: TextStyle(
                                                    fontFamily: 'Cairo',
                                                    fontSize: 11,
                                                    color: AppColors.textTertiary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
