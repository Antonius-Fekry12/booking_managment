import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../database/app_database.dart';
import '../../../core/di/service_locator.dart';
import '../../auth/auth_service.dart';

// ── Events ───────────────────────────────────────────────────────────────────
abstract class ReportsEvent extends Equatable {
  const ReportsEvent();
  @override
  List<Object?> get props => [];
}

class LoadReports extends ReportsEvent {}

class UpdateOutstandingSearch extends ReportsEvent {
  final String query;
  const UpdateOutstandingSearch(this.query);
  @override
  List<Object> get props => [query];
}

class UpdateOutstandingSort extends ReportsEvent {
  final String column;
  const UpdateOutstandingSort(this.column);
  @override
  List<Object> get props => [column];
}

// ── State ────────────────────────────────────────────────────────────────────
enum ReportsStatus { initial, loading, success, failure }

class ReportsState extends Equatable {
  final ReportsStatus status;
  final List<Booking> bookings;
  final List<Payment> payments;
  final Map<int, Customer> customers;
  final String outstandingSearchQuery;
  final String outstandingSortColumn;
  final bool outstandingSortAscending;
  final String? errorMessage;

  const ReportsState({
    this.status = ReportsStatus.initial,
    this.bookings = const [],
    this.payments = const [],
    this.customers = const {},
    this.outstandingSearchQuery = '',
    this.outstandingSortColumn = 'remaining',
    this.outstandingSortAscending = false,
    this.errorMessage,
  });

  ReportsState copyWith({
    ReportsStatus? status,
    List<Booking>? bookings,
    List<Payment>? payments,
    Map<int, Customer>? customers,
    String? outstandingSearchQuery,
    String? outstandingSortColumn,
    bool? outstandingSortAscending,
    String? errorMessage,
  }) {
    return ReportsState(
      status: status ?? this.status,
      bookings: bookings ?? this.bookings,
      payments: payments ?? this.payments,
      customers: customers ?? this.customers,
      outstandingSearchQuery: outstandingSearchQuery ?? this.outstandingSearchQuery,
      outstandingSortColumn: outstandingSortColumn ?? this.outstandingSortColumn,
      outstandingSortAscending: outstandingSortAscending ?? this.outstandingSortAscending,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        bookings,
        payments,
        customers,
        outstandingSearchQuery,
        outstandingSortColumn,
        outstandingSortAscending,
        errorMessage,
      ];

  // ── Helper Getters ─────────────────────────────────────────────────────────

  bool _isSameDay(DateTime d1, DateTime d2) {
    return d1.year == d2.year && d1.month == d2.month && d1.day == d2.day;
  }

  // ── Daily Stats ──
  double get todayRevenue {
    final today = DateTime.now();
    return bookings
        .where((b) => !b.isCancelled && _isSameDay(b.bookingDate, today))
        .fold(0.0, (sum, b) => sum + b.totalAmount);
  }

  double get todayPayments {
    final today = DateTime.now();
    return payments
        .where((p) => _isSameDay(p.paymentDate, today))
        .fold(0.0, (sum, p) => sum + p.amount);
  }

  int get todayBookingsCount {
    final today = DateTime.now();
    return bookings.where((b) => !b.isCancelled && _isSameDay(b.bookingDate, today)).length;
  }

  double get yesterdayPayments {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return payments
        .where((p) => _isSameDay(p.paymentDate, yesterday))
        .fold(0.0, (sum, p) => sum + p.amount);
  }

  // ── Monthly Stats ──
  double get currentMonthRevenue {
    final now = DateTime.now();
    return payments
        .where((p) => p.paymentDate.year == now.year && p.paymentDate.month == now.month)
        .fold(0.0, (sum, p) => sum + p.amount);
  }

  double get previousMonthRevenue {
    final now = DateTime.now();
    var prevMonth = now.month - 1;
    var prevYear = now.year;
    if (prevMonth == 0) {
      prevMonth = 12;
      prevYear -= 1;
    }
    return payments
        .where((p) => p.paymentDate.year == prevYear && p.paymentDate.month == prevMonth)
        .fold(0.0, (sum, p) => sum + p.amount);
  }

  double get revenueDifferencePct {
    final current = currentMonthRevenue;
    final previous = previousMonthRevenue;
    if (previous == 0) {
      return current > 0 ? 100.0 : 0.0;
    }
    return ((current - previous) / previous) * 100.0;
  }

  // ── Outstanding Payments Filter & Sort ──
  List<Booking> get filteredOutstandingBookings {
    final outstanding = bookings.where((b) => !b.isCancelled && b.remainingAmount > 0).toList();
    final query = outstandingSearchQuery.toLowerCase().trim();

    final filtered = outstanding.where((b) {
      if (query.isEmpty) return true;
      final customer = customers[b.customerId];
      final name = customer?.name.toLowerCase() ?? '';
      final phone = customer?.phone ?? '';
      final num = b.bookingNumber.toLowerCase();
      return name.contains(query) || phone.contains(query) || num.contains(query);
    }).toList();

    filtered.sort((a, b) {
      int comparison = 0;
      switch (outstandingSortColumn) {
        case 'customer':
          final cA = customers[a.customerId]?.name ?? '';
          final cB = customers[b.customerId]?.name ?? '';
          comparison = cA.compareTo(cB);
          break;
        case 'bookingNumber':
          comparison = a.bookingNumber.compareTo(b.bookingNumber);
          break;
        case 'total':
          comparison = a.totalAmount.compareTo(b.totalAmount);
          break;
        case 'paid':
          comparison = a.paidAmount.compareTo(b.paidAmount);
          break;
        case 'remaining':
        default:
          comparison = a.remainingAmount.compareTo(b.remainingAmount);
          break;
      }
      return outstandingSortAscending ? comparison : -comparison;
    });

    return filtered;
  }
}

// ── BLoC ──────────────────────────────────────────────────────────────────────
class ReportsBloc extends Bloc<ReportsEvent, ReportsState> {
  final AppDatabase _db = sl<AppDatabase>();

  ReportsBloc() : super(const ReportsState()) {
    on<LoadReports>(_onLoadReports);
    on<UpdateOutstandingSearch>(_onUpdateOutstandingSearch);
    on<UpdateOutstandingSort>(_onUpdateOutstandingSort);
  }

  Future<void> _onLoadReports(
    LoadReports event,
    Emitter<ReportsState> emit,
  ) async {
    final isAdmin = sl<AuthService>().isAdmin;
    if (!isAdmin) {
      emit(state.copyWith(
        status: ReportsStatus.failure,
        errorMessage: 'غير مصرح بالدخول لغير المشرفين',
      ));
      return;
    }
    emit(state.copyWith(status: ReportsStatus.loading));
    try {
      final bookings = await _db.getAllBookings();
      final payments = await _db.getAllPayments();
      final customersList = await _db.getAllCustomers();
      final customersMap = {for (var c in customersList) c.id: c};

      emit(state.copyWith(
        status: ReportsStatus.success,
        bookings: bookings,
        payments: payments,
        customers: customersMap,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: ReportsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  void _onUpdateOutstandingSearch(
    UpdateOutstandingSearch event,
    Emitter<ReportsState> emit,
  ) {
    emit(state.copyWith(outstandingSearchQuery: event.query));
  }

  void _onUpdateOutstandingSort(
    UpdateOutstandingSort event,
    Emitter<ReportsState> emit,
  ) {
    final isSameColumn = state.outstandingSortColumn == event.column;
    emit(state.copyWith(
      outstandingSortColumn: event.column,
      outstandingSortAscending: isSameColumn ? !state.outstandingSortAscending : true,
    ));
  }
}
