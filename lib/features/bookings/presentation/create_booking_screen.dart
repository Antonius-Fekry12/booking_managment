// lib/features/bookings/presentation/create_booking_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:uuid/uuid.dart';
import 'package:drift/drift.dart' hide Column;
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../database/app_database.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/presentation/bloc/app_state_blocs.dart';
import '../../../features/auth/auth_service.dart';
import '../bloc/bookings_bloc.dart';
import '../../dashboard/bloc/dashboard_bloc.dart';

class CreateBookingScreen extends StatefulWidget {
  final int? editBookingId;
  final String? prefillName;
  final String? prefillPhone;
  final String? prefillSocial;
  /// Route to navigate back to when cancelling (e.g. '/customers')
  final String? from;

  const CreateBookingScreen({
    super.key,
    this.editBookingId,
    this.prefillName,
    this.prefillPhone,
    this.prefillSocial,
    this.from,
  });

  @override
  State<CreateBookingScreen> createState() =>
      _CreateBookingScreenState();
}

class _CreateBookingScreenState extends State<CreateBookingScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _socialCtrl = TextEditingController();
  final _venueCtrl = TextEditingController();
  final _staffCtrl = TextEditingController();
  final _totalCtrl = TextEditingController(text: '0');
  final _paidCtrl = TextEditingController(text: '0');
  final _notesCtrl = TextEditingController();
  final _timeCtrl = TextEditingController();
  final _discountCtrl = TextEditingController(text: '0');
  final _adminFeesCtrl = TextEditingController(text: '0');

  // State
  DateTime _selectedDate = DateTime.now();
  String? _eventType;
  // ignore: prefer_final_fields
  Set<String> _selectedServices = {};
  String _status = 'confirmed';
  bool _isLoading = false;
  String _errorMessage = '';
  bool _isEditMode = false;
  Booking? _existingBooking;
  Customer? _existingCustomer;
  bool _prefilled = false; // guard against double-init
  // In edit mode: the real paid amount is always the sum of payments from DB
  // (not the editable field) so that manual payments are never overwritten.
  double _realPaidAmount = 0;

  // Catalog data (loaded from DB)
  List<EventType> _eventTypesList = [];
  List<ServiceCatalog> _servicesList = [];

  // Discount & Admin Fees
  String _discountType = 'amount'; // 'amount' or 'percent'
  double get _discountAmount {
    final raw = double.tryParse(_discountCtrl.text) ?? 0;
    final servicesTotal = double.tryParse(_totalCtrl.text) ?? 0;
    if (_discountType == 'percent') {
      return (servicesTotal * raw / 100).clamp(0, servicesTotal);
    }
    return raw.clamp(0, double.infinity);
  }

  double get _adminFees {
    return double.tryParse(_adminFeesCtrl.text) ?? 0.0;
  }

  double get _netTotal {
    final servicesTotal = double.tryParse(_totalCtrl.text) ?? 0;
    final finalTotal = servicesTotal + _adminFees - _discountAmount;
    return finalTotal.clamp(0.0, double.infinity);
  }

  double get _remaining {
    if (_isEditMode) {
      return (_netTotal - _realPaidAmount).clamp(0.0, double.infinity);
    }
    final paid = double.tryParse(_paidCtrl.text) ?? 0;
    return (_netTotal - paid).clamp(0.0, double.infinity);
  }

  String? _foundCustomerName;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
    if (widget.editBookingId != null) {
      _isEditMode = true;
      _loadExistingBooking();
    } else {
      if (widget.prefillName != null) _nameCtrl.text = widget.prefillName!;
      if (widget.prefillPhone != null) _phoneCtrl.text = widget.prefillPhone!;
      if (widget.prefillSocial != null) _socialCtrl.text = widget.prefillSocial!;
    }
    _phoneCtrl.addListener(_onPhoneChanged);
  }

  void _onPhoneChanged() {
    if (_isEditMode) return;
    final phone = _phoneCtrl.text.trim();
    if (phone.length >= 10 && phone.length <= 15) {
      final db = sl<AppDatabase>();
      db.getAllCustomers().then((customers) {
        final existing = customers.firstWhere(
          (c) => c.phone == phone,
          orElse: () => Customer(
            id: -1,
            name: '',
            phone: '',
            social: null,
            createdAt: DateTime.now(),
          ),
        );
        if (existing.id != -1) {
          if (mounted) {
            setState(() {
              _foundCustomerName = existing.name;
              if (_nameCtrl.text.isEmpty) {
                _nameCtrl.text = existing.name;
              }
              if (_socialCtrl.text.isEmpty && existing.social != null) {
                _socialCtrl.text = existing.social!;
              }
            });
          }
        } else {
          if (mounted && _foundCustomerName != null) {
            setState(() {
              _foundCustomerName = null;
            });
          }
        }
      });
    } else {
      if (mounted && _foundCustomerName != null) {
        setState(() {
          _foundCustomerName = null;
        });
      }
    }
  }

  /// Load event types and services from DB
  Future<void> _loadCatalog() async {
    final db = sl<AppDatabase>();
    final eventTypes = await db.getAllEventTypes();
    final services = await db.getAllServicesCatalog();
    if (mounted) {
      setState(() {
        _eventTypesList = eventTypes;
        _servicesList = services;
      });
    }
  }

  /// Load the existing booking from DB and prefill all controllers.
  Future<void> _loadExistingBooking() async {
    if (_prefilled) return;
    _prefilled = true;
    try {
      final db = sl<AppDatabase>();
      final booking = await db.getBookingById(widget.editBookingId!);
      if (booking == null) return;
      final customer = await db.getCustomerById(booking.customerId);
      final services = await db.getServicesForBooking(widget.editBookingId!);

      // Always recalculate paidAmount from the actual payments table
      // so that payments added via the detail screen are never lost.
      final payments = await db.getPaymentsForBooking(widget.editBookingId!);
      final realPaid = payments.fold<double>(0, (sum, p) => sum + p.amount);

      if (!mounted) return;
      setState(() {
        _existingBooking = booking;
        _existingCustomer = customer;
        _realPaidAmount = realPaid;

        // Prefill controllers
        _nameCtrl.text = customer?.name ?? '';
        _phoneCtrl.text = customer?.phone ?? '';
        _socialCtrl.text = customer?.social ?? '';
        _venueCtrl.text = booking.venue ?? '';
        _staffCtrl.text = booking.staff ?? '';
        // Calculate Services Total (price before discount and admin fees)
        final servicesTotal = booking.totalAmount - booking.adminFees + booking.discountAmount;
        _totalCtrl.text = servicesTotal.toStringAsFixed(0);
        _adminFeesCtrl.text = booking.adminFees.toStringAsFixed(0);
        // Show the real paid amount (read-only in edit mode)
        _paidCtrl.text = realPaid.toStringAsFixed(0);
        _notesCtrl.text = booking.notes ?? '';
        _timeCtrl.text = booking.timeStart ?? '';
        _selectedDate = booking.bookingDate;
        _eventType = AppConstants.getEventLabel(booking.eventType);
        _selectedServices = services.map((s) => AppConstants.getServiceLabel(s.serviceName)).toSet();
        _status = booking.status;
        // Prefill discount
        if (booking.discountAmount > 0) {
          _discountType = booking.discountType ?? 'amount';
          _discountCtrl.text =
              (booking.discountValue ?? booking.discountAmount)
                  .toStringAsFixed(0);
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _phoneCtrl.removeListener(_onPhoneChanged);
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _socialCtrl.dispose();
    _venueCtrl.dispose();
    _staffCtrl.dispose();
    _totalCtrl.dispose();
    _paidCtrl.dispose();
    _notesCtrl.dispose();
    _timeCtrl.dispose();
    _discountCtrl.dispose();
    _adminFeesCtrl.dispose();
    super.dispose();
  }

  Future<void> _selectTime(BuildContext context) async {
    final isArabic = context.isArabic;
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;

        // Build a complete colour scheme so every part of the Material 3
        // time-picker (dial face, AM/PM toggle, header, buttons) is themed
        // correctly in both light and dark modes.
        final ColorScheme colorScheme = isDark
            ? ColorScheme.dark(
                primary: AppColors.primary,
                onPrimary: Colors.white,
                primaryContainer: AppColors.primary.withValues(alpha: 0.3),
                onPrimaryContainer: Colors.white,
                surface: const Color(0xFF1E293B),       // dark card surface
                onSurface: const Color(0xFFF1F5F9),     // readable text
                surfaceContainerHigh: const Color(0xFF273549),
                secondaryContainer: AppColors.primary.withValues(alpha: 0.25),
                onSecondaryContainer: Colors.white,
                outline: const Color(0xFF334155),
              )
            : ColorScheme.light(
                primary: AppColors.primary,
                onPrimary: Colors.white,
                primaryContainer: AppColors.primaryLighter,
                onPrimaryContainer: AppColors.primary,
                surface: Colors.white,
                onSurface: const Color(0xFF0F172A),
                secondaryContainer: AppColors.primaryLighter,
                onSecondaryContainer: AppColors.primary,
                outline: const Color(0xFFE2E8F0),
              );

        return Theme(
          data: theme.copyWith(
            colorScheme: colorScheme,
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                textStyle: const TextStyle(fontFamily: 'Cairo'),
              ),
            ),
          ),
          // Force 12-hour clock so the AM/PM toggle is always shown.
          // We force LTR here to override the app-level RTL Directionality
          // (active when the UI language is Arabic). Without this override the
          // Flutter time-picker renders ص/م as two separate rectangles instead
          // of the unified pill shape. The AM/PM labels (ص/م vs AM/PM) come
          // from MaterialLocalizations (i.e. the app locale), not from the
          // Directionality, so Arabic text still appears correctly.
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: child!,
            ),
          ),
        );
      },
    );

    if (picked != null) {
      final hour = picked.hourOfPeriod == 0 ? 12 : picked.hourOfPeriod;
      final minute = picked.minute.toString().padLeft(2, '0');
      // Use locale-appropriate AM/PM label for the stored text value.
      final period = picked.period == DayPeriod.am
          ? (isArabic ? 'ص' : 'AM')
          : (isArabic ? 'م' : 'PM');
      setState(() {
        _timeCtrl.text = '$hour:$minute $period';
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_eventType == null) {
      setState(() => _errorMessage = context.tr('select_event_type_error'));
      return;
    }
    if (_timeCtrl.text.trim().isEmpty) {
      setState(() => _errorMessage = context.tr('select_booking_time_error'));
      return;
    }

    if (!_isEditMode) {
      final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
      final selectedDateOnly = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
      if (selectedDateOnly.isBefore(today)) {
        setState(() {
          _errorMessage = context.tr('booking_date_past_error');
        });
        return;
      }
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    final db = sl<AppDatabase>();
    final paid = double.tryParse(_paidCtrl.text) ?? 0;

    try {
      // ─── EDIT MODE ────────────────────────────────────────────
      if (_isEditMode && _existingBooking != null) {
        // Update customer info
        if (_existingCustomer != null) {
          await db.updateCustomer(
            CustomersTableCompanion(
              id: Value(_existingCustomer!.id),
              name: Value(_nameCtrl.text.trim()),
              phone: Value(_phoneCtrl.text.trim()),
              social: Value(_socialCtrl.text.trim().isEmpty
                  ? null
                  : _socialCtrl.text.trim()),
            ),
          );
        }

        // In edit mode, always use _realPaidAmount (summed from DB payments)
        // so we never overwrite payments that were added via the detail screen.
        final updatedBooking = BookingsTableCompanion(
          id: Value(_existingBooking!.id),
          bookingNumber: Value(_existingBooking!.bookingNumber),
          customerId: Value(_existingBooking!.customerId),
          eventType: Value(_eventType!),
          bookingDate: Value(_selectedDate),
          venue: Value(_venueCtrl.text.trim().isEmpty
              ? null
              : _venueCtrl.text.trim()),
          staff: Value(_staffCtrl.text.trim().isEmpty
              ? null
              : _staffCtrl.text.trim()),
          timeStart: Value(_timeCtrl.text.trim().isEmpty
              ? null
              : _timeCtrl.text.trim()),
          totalAmount: Value(_netTotal),
          paidAmount: Value(_realPaidAmount),
          remainingAmount: Value(_remaining),
          status: Value(_status),
          notes: Value(_notesCtrl.text.trim().isEmpty
              ? null
              : _notesCtrl.text.trim()),
          updatedAt: Value(DateTime.now()),
          discountAmount: Value(_discountAmount),
          discountType: Value(_discountType),
          discountValue: Value(double.tryParse(_discountCtrl.text) ?? 0.0),
          adminFees: Value(_adminFees),
        );

        if (mounted) {
          // Await the DB update directly so navigation only happens
          // after the write is fully committed (fixes discount not reflecting
          // on first edit).
          await db.updateBookingTransaction(
            updatedBooking,
            _selectedServices.toList(),
          );

          // Notify BLoCs to refresh their states in the background
          if (sl.isRegistered<BookingsBloc>()) {
            sl<BookingsBloc>().add(LoadAllBookings());
          }
          if (sl.isRegistered<DashboardBloc>()) {
            sl<DashboardBloc>().add(LoadDashboardData());
          }

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.tr('update_booking_success'),
                  style: const TextStyle(fontFamily: 'Cairo')),
              backgroundColor: AppColors.success,
            ),
          );
          // Pop back to detail screen — the awaited push in booking_detail_screen
          // will trigger LoadBookingDetail which reads the freshly committed data.
          context.pop();
        }
        return;
      }

      // ─── CREATE MODE ──────────────────────────────────────────
      // Check for duplicate booking
      final isDuplicate = await db.isDateBooked(_selectedDate);
      final allowDuplicates =
          await db.getSetting('allow_duplicate_bookings') == 'true';

      if (isDuplicate && !allowDuplicates) {
        setState(() {
          _errorMessage = context.tr('duplicate_date_warning');
          _isLoading = false;
        });
        return;
      }

      // Create/find customer
      final customers = await db.getAllCustomers();
      int customerId;
      final existingCustomer = customers.firstWhere(
        (c) => c.phone == _phoneCtrl.text.trim(),
        orElse: () => Customer(
          id: -1,
          name: '',
          phone: '',
          social: null,
          createdAt: DateTime.now(),
        ),
      );

      if (existingCustomer.id == -1) {
        customerId = await db.insertCustomer(
          CustomersTableCompanion.insert(
            name: _nameCtrl.text.trim(),
            phone: _phoneCtrl.text.trim(),
            social: Value(_socialCtrl.text.trim().isEmpty
                ? null
                : _socialCtrl.text.trim()),
          ),
        );
      } else {
        customerId = existingCustomer.id;
      }

      // Generate booking number
      const uuid = Uuid();
      final bookingNumber =
          'BK-${uuid.v4().substring(0, 4).toUpperCase()}';

      // Insert booking
      final bookingId = await db.insertBooking(
        BookingsTableCompanion.insert(
          bookingNumber: bookingNumber,
          customerId: customerId,
          eventType: _eventType!,
          bookingDate: _selectedDate,
          venue: Value(_venueCtrl.text.trim().isEmpty
              ? null
              : _venueCtrl.text.trim()),
          staff: Value(_staffCtrl.text.trim().isEmpty
              ? null
              : _staffCtrl.text.trim()),
          timeStart: Value(_timeCtrl.text.trim().isEmpty
              ? null
              : _timeCtrl.text.trim()),
          totalAmount: Value(_netTotal),
          paidAmount: Value(paid),
          remainingAmount: Value(_remaining),
          status: Value(_status),
          notes: Value(_notesCtrl.text.trim().isEmpty
              ? null
              : _notesCtrl.text.trim()),
          discountAmount: Value(_discountAmount),
          discountType: Value(_discountType),
          discountValue: Value(double.tryParse(_discountCtrl.text) ?? 0.0),
          createdBy: Value(sl<AuthService>().currentUsername),
          adminFees: Value(_adminFees),
        ),
      );

      // Insert services
      await db.replaceServicesForBooking(
          bookingId, _selectedServices.toList());

      // Insert initial payment if paid > 0
      if (paid > 0) {
        await db.addPayment(
          PaymentsTableCompanion.insert(
            bookingId: bookingId,
            amount: paid,
            paymentMethod: const Value('cash'),
          ),
        );
      }

      if (mounted) {
        context.read<BookingsBloc>().add(LoadAllBookings());
        context.go('/bookings/$bookingId');
      }
    } catch (e) {
      setState(() {
        _errorMessage = context.tr('error_occurred_prefix', [e.toString()]);
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _buildTopBar(context),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left: Calendar + actions
                _buildLeftPanel(),
                // Right: Form
                Expanded(
                  child: _buildForm(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _navigateBack(BuildContext context) {
    final from = widget.from;
    if (from != null && from.isNotEmpty) {
      context.go(from);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/bookings');
    }
  }

  Widget _buildTopBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          // Back button
          InkWell(
            onTap: () => _navigateBack(context),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  Icon(Icons.arrow_back_ios_new_rounded,
                      size: 14, color: AppColors.primary),
                  SizedBox(width: 4),
                  Text(
                    _isEditMode ? context.tr('edit_booking') : context.tr('create_new_booking'),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildLeftPanel() {
    return Container(
      width: 260,
      margin: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Calendar card
          Container(
            padding: const EdgeInsets.all(16),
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
                    Icon(Icons.calendar_month_rounded,
                        color: AppColors.primary, size: 18),
                    SizedBox(width: 8),
                    Text(
                      context.tr('event_date_col'),
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                _buildInlineCalendar(),
              ],
            ),
          ),
          SizedBox(height: 16),
          // Confirm button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _save,
              icon: _isLoading
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : Icon(Icons.check_circle_outline_rounded, size: 18),
              label: Text(context.tr('confirm_booking')),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          SizedBox(height: 8),
          // Cancel
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () => _navigateBack(context),
              child: Text(
                context.tr('cancel_process'),
                style: TextStyle(
                    fontFamily: 'Cairo',
                    color: AppColors.textSecondary),
              ),
            ),
          ),
          SizedBox(height: 16),
          if (_errorMessage.isNotEmpty) ...[
            SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.dangerLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      color: AppColors.danger, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInlineCalendar() {
    final now = DateTime.now();
    final daysInMonth =
        DateUtils.getDaysInMonth(_selectedDate.year, _selectedDate.month);
    final firstWeekday =
        DateTime(_selectedDate.year, _selectedDate.month, 1).weekday % 7;

    return Column(
      children: [
        // Month header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: Icon(Icons.chevron_left_rounded, size: 20),
              onPressed: () => setState(() {
                _selectedDate = DateTime(
                    _selectedDate.year, _selectedDate.month - 1, 1);
              }),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            Text(
              _monthYearString(context, _selectedDate),
              style: TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            IconButton(
              icon: Icon(Icons.chevron_right_rounded, size: 20),
              onPressed: () => setState(() {
                _selectedDate = DateTime(
                    _selectedDate.year, _selectedDate.month + 1, 1);
              }),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
        SizedBox(height: 8),
        // Weekday headers
        Row(
          children: (context.isArabic
                  ? ['ح', 'ن', 'ث', 'ر', 'خ', 'ج', 'س']
                  : ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
              .map((d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12,
                          color: AppColors.textTertiary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ))
              .toList(),
        ),
        SizedBox(height: 4),
        // Days grid
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
          ),
          itemCount: firstWeekday + daysInMonth,
          itemBuilder: (context, index) {
            if (index < firstWeekday) return const SizedBox.shrink();
            final day = index - firstWeekday + 1;
            final date = DateTime(_selectedDate.year, _selectedDate.month, day);
            final isSelected = date.year == _selectedDate.year &&
                date.month == _selectedDate.month &&
                date.day == _selectedDate.day;
            final isToday = date.year == now.year &&
                date.month == now.month &&
                date.day == now.day;
            final isPast = date.isBefore(DateTime(now.year, now.month, now.day));

            return GestureDetector(
              onTap: isPast ? null : () => setState(() {
                    _selectedDate = date;
                  }),
              child: Container(
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary
                      : isToday
                          ? AppColors.primaryLighter
                          : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Center(
                  child: Text(
                    '$day',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      color: isSelected
                          ? Colors.white
                          : isPast
                              ? AppColors.textTertiary
                              : AppColors.textPrimary,
                      fontWeight:
                          isSelected || isToday ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(0, 16, 16, 16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Customer info
            _SectionCard(
              icon: Icons.person_outline_rounded,
              title: context.tr('customer_info_section'),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _FormField(
                          label: context.tr('full_name'),
                          hint: context.tr('full_name_hint'),
                          controller: _nameCtrl,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return context.tr('full_name_required');
                            if (v.trim().length < 3) return context.tr('full_name_min');
                            return null;
                          },
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: _FormField(
                          label: context.tr('phone_number'),
                          hint: context.tr('phone_number_hint'),
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return context.tr('phone_required');
                            final trimmed = v.trim();
                            if (!RegExp(r'^[0-9]+$').hasMatch(trimmed)) return context.tr('phone_digits_only');
                            if (trimmed.length < 10 || trimmed.length > 15) {
                              return context.tr('phone_length');
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  _FormField(
                    label: context.tr('social_media'),
                    hint: context.tr('social_hint'),
                    controller: _socialCtrl,
                  ),
                  if (_foundCustomerName != null) ...[
                    SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.infoLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline_rounded, color: AppColors.info, size: 16),
                          SizedBox(width: 8),
                          Text(
                            context.tr('customer_registered_already', [_foundCustomerName ?? '']),
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 12,
                              color: AppColors.info,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: 16),

            // Event details
            _SectionCard(
              icon: Icons.celebration_rounded,
              title: context.tr('event_details_section'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('event_type_col'),
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              initialValue: _eventType,
                              hint: Text(
                                context.tr('select_event_type'),
                                style: TextStyle(fontFamily: 'Cairo', fontSize: 14),
                              ),
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide:
                                        BorderSide(color: AppColors.border)),
                                enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide:
                                        BorderSide(color: AppColors.border)),
                              ),
                              items: () {
                                final items = _eventTypesList
                                    .where((e) => e.isActive || e.name == _eventType)
                                    .map((e) => DropdownMenuItem<String>(
                                          value: e.name,
                                          child: Text(e.name,
                                              style: TextStyle(fontFamily: 'Cairo')),
                                        ))
                                    .toList();
                                if (_eventType != null &&
                                    !_eventTypesList.any((e) => e.name == _eventType)) {
                                  items.add(DropdownMenuItem<String>(
                                    value: _eventType,
                                    child: Text(_eventType!,
                                        style: TextStyle(fontFamily: 'Cairo')),
                                  ));
                                }
                                return items;
                              }(),
                              onChanged: (v) => setState(() => _eventType = v),
                              validator: (v) => v == null ? context.tr('select_event_type_error') : null,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _selectTime(context),
                          child: AbsorbPointer(
                            child: _FormField(
                              label: context.tr('booking_time'),
                              hint: context.tr('select_time_hint'),
                              controller: _timeCtrl,
                              validator: (v) =>
                                  v == null || v.isEmpty ? context.tr('booking_time_required') : null,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  Text(
                    context.tr('required_services'),
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: () {
                      final chips = _servicesList
                          .where((s) => s.isActive || _selectedServices.contains(s.name))
                          .map((s) {
                        final isSelected = _selectedServices.contains(s.name);
                        return FilterChip(
                          label: Text('${s.name} (${AppFormatters.formatCurrency(s.price)})'),
                          selected: isSelected,
                          onSelected: (v) => setState(() {
                            if (v) {
                              _selectedServices.add(s.name);
                            } else {
                              _selectedServices.remove(s.name);
                            }
                            final total = _servicesList
                                .where((item) => _selectedServices.contains(item.name))
                                .fold<double>(0, (sum, item) => sum + item.price);
                            _totalCtrl.text = total.toStringAsFixed(0);
                          }),
                          selectedColor: AppColors.primaryLighter,
                          checkmarkColor: AppColors.primary,
                          labelStyle: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 13,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textSecondary,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                          side: BorderSide(
                            color:
                                isSelected ? AppColors.primary : AppColors.border,
                          ),
                          backgroundColor: AppColors.surface,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        );
                      }).toList();

                      for (final sName in _selectedServices) {
                        if (!_servicesList.any((s) => s.name == sName)) {
                          chips.add(FilterChip(
                            label: Text(sName),
                            selected: true,
                            onSelected: (v) => setState(() {
                              if (!v) {
                                _selectedServices.remove(sName);
                              }
                            }),
                            selectedColor: AppColors.primaryLighter,
                            checkmarkColor: AppColors.primary,
                            labelStyle: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 13,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                            side: BorderSide(color: AppColors.primary),
                            backgroundColor: AppColors.surface,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ));
                        }
                      }
                      return chips;
                    }(),
                  ),
                  SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _FormField(
                          label: context.tr('venue'),
                          hint: context.tr('venue_hint'),
                          controller: _venueCtrl,
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: _FormField(
                          label: context.tr('crew_assigned'),
                          hint: context.tr('crew_hint'),
                          controller: _staffCtrl,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),

            // Financial
            _SectionCard(
              icon: Icons.account_balance_wallet_outlined,
              title: context.tr('financial_summary_section'),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _FinancialField(
                          label: context.tr('price_before_discount'),
                          controller: _totalCtrl,
                          onChanged: (_) => setState(() {}),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return context.tr('price_required');
                            final val = double.tryParse(v.trim());
                            if (val == null) return context.tr('phone_digits_only');
                            if (val < 0) return context.tr('amount_min_error');
                            return null;
                          },
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: _FinancialField(
                          label: context.tr('admin_fees'),
                          controller: _adminFeesCtrl,
                          onChanged: (_) => setState(() {}),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return null;
                            final val = double.tryParse(v.trim());
                            if (val == null) return context.tr('phone_digits_only');
                            if (val < 0) return context.tr('amount_min_error');
                            return null;
                          },
                        ),
                      ),
                      SizedBox(width: 16),
                      // Discount type toggle + value field
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('discount'),
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            SizedBox(height: 8),
                            Row(
                              children: [
                                Container(
                                  height: 40,
                                  decoration: BoxDecoration(
                                    border: Border.all(color: AppColors.border),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: ToggleButtons(
                                    isSelected: [
                                      _discountType == 'amount',
                                      _discountType == 'percent'
                                    ],
                                    onPressed: (index) {
                                      setState(() {
                                        _discountType = index == 0 ? 'amount' : 'percent';
                                      });
                                    },
                                    borderRadius: BorderRadius.circular(10),
                                    selectedColor: Colors.white,
                                    fillColor: AppColors.primary,
                                    color: AppColors.textSecondary,
                                    constraints: const BoxConstraints(
                                      minWidth: 40,
                                      minHeight: 38,
                                    ),
                                    children: [
                                      Text(context.isArabic ? 'ج.م' : 'EGP', style: TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.bold)),
                                      Text('%', style: TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: SizedBox(
                                    height: 40,
                                    child: TextFormField(
                                      controller: _discountCtrl,
                                      onChanged: (_) => setState(() {}),
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                                      ],
                                      textAlign: TextAlign.left,
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: '0',
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(10),
                                          borderSide: BorderSide(color: AppColors.border),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(10),
                                          borderSide: BorderSide(color: AppColors.border),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 16),
                      // Net Total display
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('net_total'),
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                AppFormatters.formatCurrency(_netTotal),
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _isEditMode
                            ? Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.tr('paid_amount'),
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      AppFormatters.formatCurrency(_realPaidAmount),
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      context.tr('calculated_from_payments'),
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 10,
                                        color: AppColors.textTertiary,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : _FinancialField(
                                label: context.tr('paid_amount'),
                                controller: _paidCtrl,
                                onChanged: (_) => setState(() {}),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) return null;
                                  final val = double.tryParse(v.trim());
                                  if (val == null) return context.tr('phone_digits_only');
                                  if (val < 0) return context.tr('amount_min_error');
                                  if (val > _netTotal) {
                                    return context.tr('paid_amount_max_error');
                                  }
                                  return null;
                                },
                              ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _remaining > 0
                                ? AppColors.dangerLight
                                : AppColors.successLight,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _remaining > 0
                                  ? AppColors.danger.withValues(alpha: 0.3)
                                  : AppColors.success.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('remaining_amount'),
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                AppFormatters.formatCurrency(_remaining),
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: _remaining > 0
                                      ? AppColors.danger
                                      : AppColors.success,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  // Status
                  Row(
                    children: [
                      Text(
                        context.tr('booking_status_label'),
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      SizedBox(width: 16),
                      ...AppConstants.statusTypes.map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: ChoiceChip(
                            label: Text(AppConstants.getStatusLabel(s['key']!)),
                            selected: _status == s['key'],
                            onSelected: (v) {
                              if (v) setState(() => _status = s['key']!);
                            },
                            selectedColor: AppColors.primaryLighter,
                            labelStyle: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 13,
                              color: _status == s['key']
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  _FormField(
                    label: context.tr('notes_optional'),
                    hint: context.tr('notes_hint'),
                    controller: _notesCtrl,
                    maxLines: 3,
                    validator: (v) {
                      if (v != null && v.length > 500) {
                        return context.tr('notes_length_error');
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _monthYearString(BuildContext context, DateTime date) {
    final locale = sl<LocaleAndThemeBloc>().state.locale.languageCode;
    return DateFormat('MMMM yyyy', locale).format(date);
  }
}

// ── Helper widgets ────────────────────────────────────────────────────────────
class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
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
              Icon(icon, color: AppColors.primary, size: 18),
              SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          SizedBox(height: 16),
          Divider(height: 1),
          SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final int maxLines;
  final List<TextInputFormatter>? inputFormatters;

  const _FormField({
    required this.label,
    required this.hint,
    required this.controller,
    this.validator,
    this.keyboardType,
    this.maxLines = 1,
    this.inputFormatters,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          maxLines: maxLines,
          inputFormatters: inputFormatters,
          textAlign: TextAlign.right,
          style: TextStyle(fontFamily: 'Cairo', fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              color: AppColors.textTertiary,
            ),
          ),
        ),
      ],
    );
  }
}

class _FinancialField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final String? Function(String?)? validator;

  const _FinancialField({
    required this.label,
    required this.controller,
    this.onChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        SizedBox(height: 8),
        TextFormField(
          controller: controller,
          onChanged: onChanged,
          validator: validator,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.left,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            prefixText: 'ج.م  ',
            prefixStyle: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
