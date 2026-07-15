// lib/features/bookings/presentation/booking_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' hide Column;
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../database/app_database.dart';
import '../../../core/localization/app_localizations.dart';

import '../bloc/booking_detail_bloc.dart';
import '../bloc/bookings_bloc.dart';
import '../../invoice/invoice_generator.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────
class BookingDetailScreen extends StatefulWidget {
  final int bookingId;
  const BookingDetailScreen({super.key, required this.bookingId});

  @override
  State<BookingDetailScreen> createState() =>
      _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  bool _showAddPayment = false;
  final _paymentAmountCtrl = TextEditingController();
  String _paymentMethod = 'cash';
  final _paymentNotesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Use context to get bloc if provided above, or we can just assume it's available
  }

  @override
  void dispose() {
    _paymentAmountCtrl.dispose();
    _paymentNotesCtrl.dispose();
    super.dispose();
  }

  void _addPayment(Booking booking) {
    final amount = double.tryParse(_paymentAmountCtrl.text);
    if (amount == null || amount <= 0) return;
    if (amount > booking.remainingAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('payment_amount_exceeds_remaining'),
              style: const TextStyle(fontFamily: 'Cairo')),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    final payment = PaymentsTableCompanion.insert(
      bookingId: booking.id,
      amount: amount,
      paymentMethod: Value(_paymentMethod),
      notes: Value(_paymentNotesCtrl.text.isEmpty
          ? null
          : _paymentNotesCtrl.text),
    );

    context.read<BookingDetailBloc>().add(AddPaymentEvent(payment));

    setState(() {
      _showAddPayment = false;
      _paymentAmountCtrl.clear();
      _paymentNotesCtrl.clear();
    });
  }

  void _cancelBooking(Booking booking) async {
    final reasonCtrl = TextEditingController();
    String? validationError;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Directionality(
          textDirection: context.isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: AlertDialog(
            title: Text(context.tr('cancel_booking_confirm_title'),
                style: const TextStyle(fontFamily: 'Cairo', color: AppColors.danger)),
            content: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('cancel_booking_confirm_desc'),
                    style: const TextStyle(fontFamily: 'Cairo'),
                  ),
                  const SizedBox(height: 16),
                  Text(context.tr('cancellation_reason_required_label'),
                      style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: reasonCtrl,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: context.tr('cancel_reason_hint'),
                      hintStyle:
                          TextStyle(fontFamily: 'Cairo', color: AppColors.textTertiary),
                      errorText: validationError,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(context.tr('cancel'), style: const TextStyle(fontFamily: 'Cairo')),
              ),
              ElevatedButton(
                onPressed: () {
                  if (reasonCtrl.text.trim().isEmpty) {
                    setDialogState(() =>
                        validationError = context.tr('cancel_reason_required'));
                    return;
                  }
                  Navigator.pop(ctx, true);
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger),
                child: Text(context.tr('confirm_cancel_btn'),
                    style: const TextStyle(fontFamily: 'Cairo')),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true && mounted) {
      context
          .read<BookingDetailBloc>()
          .add(CancelBookingDetailEvent(reasonCtrl.text.trim()));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('cancel_booking_success'),
              style: const TextStyle(fontFamily: 'Cairo')),
          backgroundColor: AppColors.danger,
        ),
      );
    }
    reasonCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<BookingDetailBloc, BookingDetailState>(
      listenWhen: (previous, current) {
        final prevCancelled = previous.booking?.isCancelled ?? false;
        final currCancelled = current.booking?.isCancelled ?? false;
        return (current.paymentAdded && !previous.paymentAdded) ||
            (currCancelled && !prevCancelled);
      },
      listener: (context, state) {
        // Reload the main bookings list when a payment is added or a booking is cancelled
        context.read<BookingsBloc>().add(LoadAllBookings());

        if (state.paymentAdded) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.tr('payment_added_success'),
                  style: const TextStyle(fontFamily: 'Cairo')),
              backgroundColor: AppColors.success,
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: BlocBuilder<BookingDetailBloc, BookingDetailState>(
          builder: (context, state) {
            if (state.status == BookingDetailStatus.loading || state.status == BookingDetailStatus.initial) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.status == BookingDetailStatus.failure) {
              return Center(child: Text('${context.tr('error_occurred_prefix').replaceFirst('{}', '')} ${state.errorMessage}'));
            }
            final booking = state.booking;
            if (booking == null) {
              return Center(child: Text(context.tr('booking_not_found')));
            }
            return _buildContent(context, state);
          },
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, BookingDetailState state) {
    final booking = state.booking!;
    final customer = state.customer;
    final services = state.services;
    final payments = state.payments;
    final isCancelled = booking.isCancelled;

    return Column(
      children: [
        _buildTopBar(booking, customer, services, payments),
        // Cancellation banner
        if (isCancelled) _buildCancelledBanner(booking),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left: Financial summary
              _buildFinancialPanel(context, booking, payments, state.servicesTotal),
              // Center: Main content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: Customer + booking number
                      _buildBookingHeader(booking, customer),
                      SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Customer data
                          Expanded(
                            child: _buildCustomerCard(customer, booking.createdBy),
                          ),
                          SizedBox(width: 16),
                          // Event + services
                          Expanded(
                            child: _buildEventCard(booking, services),
                          ),
                        ],
                      ),
                      SizedBox(height: 16),
                      // Action buttons (disabled if cancelled)
                      if (!isCancelled) _buildActionButtons(booking),
                      SizedBox(height: 16),
                      // Add payment panel
                      if (_showAddPayment && !isCancelled)
                        _buildAddPaymentPanel(booking),
                      SizedBox(height: 16),
                      // Info row at bottom
                      _buildInfoRow(booking),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar(
    Booking booking,
    Customer? customer,
    List<BookingService> services,
    List<Payment> payments,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => context.go('/bookings'),
            child: Row(
              children: [
                Icon(Icons.arrow_back_ios_rounded,
                    size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(
                  context.tr('back_to_bookings'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Icon(Icons.arrow_forward_ios_rounded,
              size: 14, color: AppColors.textTertiary),
          const SizedBox(width: 8),
          Text(
            context.tr('booking_details_title'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Spacer(),
          // PDF button
          ElevatedButton.icon(
            onPressed: () async {
              if (customer == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(context.tr('no_results'),
                        style: const TextStyle(fontFamily: 'Cairo')),
                    backgroundColor: AppColors.danger,
                  ),
                );
                return;
              }
              try {
                await InvoiceGenerator.generate(
                  context: context,
                  booking: booking,
                  customer: customer,
                  services: services,
                  payments: payments,
                );
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          '${context.tr('error_occurred_prefix').replaceFirst('{}', '')} $e',
                          style: const TextStyle(fontFamily: 'Cairo')),
                      backgroundColor: AppColors.danger,
                    ),
                  );
                }
              }
            },
            icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
            label: Text(context.tr('print_pdf_invoice')),
          ),
        ],
      ),
    );
  }

  Widget _buildCancelledBanner(Booking booking) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      color: AppColors.dangerLight,
      child: Row(
        children: [
          Icon(Icons.cancel_rounded, color: AppColors.danger, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('booking_is_cancelled'),
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.danger,
                  ),
                ),
                if (booking.cancellationReason != null)
                  Text(
                    context.tr('cancellation_reason_prefix', [booking.cancellationReason!]),
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: AppColors.danger),
                  ),
                if (booking.cancelledAt != null)
                  Text(
                    context.tr('cancellation_date_prefix', [AppFormatters.formatDateTime(booking.cancelledAt!)]),
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: AppColors.danger),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingHeader(
      Booking booking, Customer? customer) {
    final name = customer?.name ?? '...';
    final statusColor = _statusColor(booking.status);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primaryLighter,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.person_rounded,
                color: AppColors.primary, size: 24),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: Theme.of(context).textTheme.headlineSmall),
                SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      '#${booking.bookingNumber}',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        color: AppColors.primaryLight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      context.tr('booked_on_prefix', [AppFormatters.formatDate(booking.createdAt)]),
                      style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12,
                          color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: 6),
                Text(
                  AppConstants.getStatusLabel(booking.status),
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerCard(Customer? customer, String? bookedBy) {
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
              Icon(Icons.person_outline_rounded,
                  color: AppColors.primary, size: 16),
              const SizedBox(width: 8),
              Text(context.tr('customer_info_section'),
                  style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          if (customer == null)
            Text(context.tr('no_results'),
                style: const TextStyle(fontFamily: 'Cairo'))
          else
            Column(
              children: [
                _InfoRow(
                  icon: Icons.phone_rounded,
                  label: context.tr('phone_number'),
                  value: customer.phone,
                ),
                if (bookedBy != null && bookedBy.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _InfoRow(
                    icon: Icons.person_rounded,
                    label: context.tr('booker_col'),
                    value: bookedBy,
                  ),
                ],
                const SizedBox(height: 12),
                _InfoRow(
                  icon: Icons.alternate_email_rounded,
                  label: context.tr('social'),
                  value: customer.social ?? '',
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildEventCard(
      Booking booking, List<BookingService> services) {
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
              Icon(Icons.celebration_rounded,
                  color: AppColors.primary, size: 16),
              const SizedBox(width: 8),
              Text(context.tr('event_type_services_section'),
                  style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          Text(
            context.tr('event_col'),
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            AppConstants.getEventLabel(booking.eventType),
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          if (services.isEmpty)
            Text(context.tr('no_services_available'),
                style: TextStyle(
                    fontFamily: 'Cairo', color: AppColors.textSecondary))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: services.map((s) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLighter,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    AppConstants.getServiceLabel(s.serviceName),
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildFinancialPanel(BuildContext context,
      Booking booking, List<Payment> payments, double servicesTotal) {
    final totalPaid = payments.fold<double>(0, (s, p) => s + p.amount);
    final overpayment = (totalPaid - booking.totalAmount).clamp(0.0, double.infinity);
    final isOverpaid = overpayment > 0;
    final paidPercent = booking.totalAmount > 0
        ? (totalPaid / booking.totalAmount).clamp(0.0, 1.0)
        : (totalPaid > 0 ? 1.0 : 0.0);

    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.account_balance_wallet_rounded,
                    color: AppColors.primary, size: 18),
                const SizedBox(width: 8),
                Text(context.tr('financial_summary_section'),
                    style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 16),
            // Services Total
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(context.tr('services_total'),
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        color: AppColors.textSecondary)),
                Text(
                  AppFormatters.formatCurrency(servicesTotal),
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 14,
                      color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Administrative Fees
            if (booking.adminFees > 0) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(context.tr('admin_fees'),
                      style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          color: AppColors.textSecondary)),
                  Text(
                    '+${AppFormatters.formatCurrency(booking.adminFees)}',
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        color: AppColors.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],

            // Discount
            if (booking.discountAmount > 0) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    booking.discountType == 'percent'
                        ? '${context.tr('discount')} (${booking.discountValue?.toStringAsFixed(0)}%)'
                        : context.tr('discount'),
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        color: AppColors.danger),
                  ),
                  Text(
                    '-${AppFormatters.formatCurrency(booking.discountAmount)}',
                    style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.danger),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],

            const Divider(height: 16),
            // Net Total
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(context.tr('net_total'),
                    style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
                Text(
                  AppFormatters.formatCurrency(booking.totalAmount),
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),
            // Payment status badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isOverpaid
                    ? AppColors.warningLight
                    : booking.remainingAmount > 0
                        ? AppColors.warningLight
                        : AppColors.successLight,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isOverpaid
                    ? '${context.tr('overpayment_label')} +${AppFormatters.formatCurrency(overpayment)}'
                    : booking.remainingAmount > 0
                        ? '${context.tr('pending')} (${(paidPercent * 100).toStringAsFixed(0)}%)'
                        : context.tr('fully_paid_label'),
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isOverpaid
                      ? AppColors.warning
                      : booking.remainingAmount > 0
                          ? AppColors.warning
                          : AppColors.success,
                ),
              ),
            ),
            SizedBox(height: 12),
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: paidPercent,
                minHeight: 8,
                backgroundColor: AppColors.border,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isOverpaid
                      ? AppColors.warning
                      : booking.remainingAmount > 0
                          ? AppColors.warning
                          : AppColors.success,
                ),
              ),
            ),
            SizedBox(height: 16),
            // Paid / Remaining
            Row(
              children: [
                Expanded(
                  child: _AmountBox(
                    label: context.tr('paid_amount'),
                    amount: totalPaid,
                    color: AppColors.success,
                    bgColor: AppColors.successLight,
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: _AmountBox(
                    label: context.tr('remaining_amount'),
                    amount: booking.remainingAmount,
                    color: AppColors.danger,
                    bgColor: AppColors.dangerLight,
                  ),
                ),
              ],
            ),
            // Overpayment alert box
            if (isOverpaid) ...[
              SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.warningLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded,
                        color: AppColors.warning, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'دفع زيادة ${AppFormatters.formatCurrency(overpayment)} — يرجى مراجعة الحساب مع العميل.',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12,
                          color: AppColors.warning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: 20),
            Divider(height: 1),
            SizedBox(height: 16),
            // Payment History
            Row(
              children: [
                Text(context.tr('payments_history'),
                    style: Theme.of(context).textTheme.titleSmall),
                const Spacer(),
                Text('${payments.length}',
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: AppColors.textTertiary)),
              ],
            ),
            SizedBox(height: 8),
            if (payments.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(context.tr('no_payments'),
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        color: AppColors.textSecondary,
                        fontSize: 13)),
              )
            else
              Column(
                children: payments
                    .map((p) => _PaymentHistoryRow(payment: p))
                    .toList(),
              ),
            SizedBox(height: 20),
            // Camera promo
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(Booking booking) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => setState(() => _showAddPayment = !_showAddPayment),
            icon: const Icon(Icons.add_card_rounded, size: 18),
            label: Text(context.tr('add_new_payment')),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () async {
              final detailBloc = context.read<BookingDetailBloc>();
              await context.push('/bookings/${booking.id}/edit');
              if (mounted) {
                detailBloc.add(LoadBookingDetail(booking.id));
              }
            },
            icon: const Icon(Icons.edit_rounded, size: 18),
            label: Text(context.tr('edit')),
          ),
        ),
        const SizedBox(width: 12),
        OutlinedButton.icon(
          onPressed: () => _cancelBooking(booking),
          icon: const Icon(Icons.cancel_outlined, size: 18),
          label: Text(context.tr('cancel_booking_confirm_title')),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.danger,
            side: BorderSide(color: AppColors.dangerLight),
          ),
        ),
      ],
    );
  }

  Widget _buildAddPaymentPanel(Booking booking) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryLighter),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(context.tr('add_new_payment'),
                  style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              IconButton(
                onPressed: () =>
                    setState(() => _showAddPayment = false),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('payment_amount'),
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 13,
                            color: AppColors.textSecondary)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _paymentAmountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      textAlign: TextAlign.left,
                      style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 16,
                          fontWeight: FontWeight.w700),
                      decoration: InputDecoration(
                        hintText:
                            context.tr('max_amount_label', [booking.remainingAmount.toStringAsFixed(0)]),
                        hintStyle: TextStyle(
                            fontFamily: 'Cairo',
                            color: AppColors.textTertiary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('payment_method'),
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 13,
                            color: AppColors.textSecondary)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _paymentMethod,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide:
                              BorderSide(color: AppColors.border),
                        ),
                      ),
                      items: AppConstants.paymentMethods
                          .map((m) => DropdownMenuItem(
                                value: m['key'],
                                child: Text(AppConstants.getPaymentMethodLabel(m['key']!),
                                    style: const TextStyle(
                                        fontFamily: 'Cairo')),
                              ))
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _paymentMethod = v ?? 'cash'),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('notes_optional'),
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 13,
                            color: AppColors.textSecondary)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _paymentNotesCtrl,
                      style:
                          const TextStyle(fontFamily: 'Cairo', fontSize: 14),
                      decoration: InputDecoration(
                        hintText: context.tr('notes_hint'),
                        hintStyle: TextStyle(
                            fontFamily: 'Cairo',
                            color: AppColors.textTertiary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => _addPayment(booking),
            child: Text(context.tr('save_payment_btn')),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(Booking booking) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _InfoTile(
              icon: Icons.location_on_rounded,
              label: context.tr('venue'),
              value: booking.venue ?? '—',
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: _InfoTile(
              icon: Icons.access_time_rounded,
              label: context.tr('selected_time'),
              value: booking.timeStart != null && booking.timeEnd != null
                  ? '${booking.timeStart} - ${booking.timeEnd}'
                  : booking.timeStart ?? '—',
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: _InfoTile(
              icon: Icons.people_rounded,
              label: context.tr('crew_assigned'),
              value: booking.staff ?? '—',
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: _InfoTile(
              icon: Icons.event_rounded,
              label: context.tr('delivery_date'),
              value: AppFormatters.formatDate(booking.bookingDate),
            ),
          ),
        ],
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
}

// ── Helper widgets ────────────────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppColors.primary, size: 18),
        ),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11,
                      color: AppColors.textTertiary)),
              Text(value,
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}

class _AmountBox extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  final Color bgColor;

  const _AmountBox({
    required this.label,
    required this.amount,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontFamily: 'Cairo', fontSize: 12, color: color)),
          SizedBox(height: 4),
          Text(
            amount.toStringAsFixed(0),
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
           Text(context.isArabic ? 'ج.م' : 'EGP',
              style: TextStyle(
                  fontFamily: 'Cairo', fontSize: 11, color: color)),
        ],
      ),
    );
  }
}



class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11,
                        color: AppColors.textTertiary)),
                Text(value,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentHistoryRow extends StatelessWidget {
  final Payment payment;

  const _PaymentHistoryRow({required this.payment});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          // Method icon
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.successLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.payments_rounded,
                color: AppColors.success, size: 16),
          ),
          SizedBox(width: 10),
          // Method + Date + Notes
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppConstants.getPaymentMethodLabel(payment.paymentMethod),
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  payment.notes != null && payment.notes!.isNotEmpty
                      ? '${AppFormatters.formatDateShort(payment.paymentDate)} • ${payment.notes}'
                      : AppFormatters.formatDateShort(payment.paymentDate),
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11,
                      color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Amount
          Text(
            AppFormatters.formatCurrency(payment.amount),
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.success,
            ),
          ),
        ],
      ),
    );
  }
}
