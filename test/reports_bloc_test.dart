import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart';
import 'package:tomas_gallery/core/di/service_locator.dart';
import 'package:tomas_gallery/database/app_database.dart';
import 'package:tomas_gallery/features/reports/bloc/reports_bloc.dart';
import 'package:tomas_gallery/features/auth/auth_service.dart';

void main() {
  late AppDatabase db;
  late AuthService authService;

  setUp(() async {
    db = AppDatabase.memory();
    if (sl.isRegistered<AppDatabase>()) {
      sl.unregister<AppDatabase>();
    }
    sl.registerSingleton<AppDatabase>(db);

    authService = AuthService();
    await authService.login('test_admin', 'admin');
    if (sl.isRegistered<AuthService>()) {
      sl.unregister<AuthService>();
    }
    sl.registerSingleton<AuthService>(authService);

    // Clear seeded data to isolate the tests
    await db.customStatement('DELETE FROM payments;');
    await db.customStatement('DELETE FROM bookings;');
    await db.customStatement('DELETE FROM customers;');
  });

  tearDown(() async {
    await db.close();
  });

  test('ReportsBloc calculates correct daily and monthly statistics', () async {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    final prevMonthDate = DateTime(today.year, today.month - 1, 15);

    // 1. Create a customer
    final customerId = await db.insertCustomer(
      CustomersTableCompanion.insert(
        name: 'Reports Tester',
        phone: '987654321',
      ),
    );

    // 2. Create bookings
    // Booking 1: Today, total 1000, paid 400, remaining 600 (outstanding)
    final b1 = await db.insertBooking(
      BookingsTableCompanion.insert(
        bookingNumber: 'BK-TODAY-1',
        customerId: customerId,
        eventType: 'wedding',
        bookingDate: today,
        totalAmount: const Value(1000.0),
        paidAmount: const Value(400.0),
        remainingAmount: const Value(600.0),
      ),
    );

    // Booking 2: Today, total 500, paid 500, remaining 0 (fully paid)
    final b2 = await db.insertBooking(
      BookingsTableCompanion.insert(
        bookingNumber: 'BK-TODAY-2',
        customerId: customerId,
        eventType: 'portrait',
        bookingDate: today,
        totalAmount: const Value(500.0),
        paidAmount: const Value(500.0),
        remainingAmount: const Value(0.0),
      ),
    );

    // Booking 3: Previous Month, total 2000, paid 2000, remaining 0
    final b3 = await db.insertBooking(
      BookingsTableCompanion.insert(
        bookingNumber: 'BK-PREV',
        customerId: customerId,
        eventType: 'commercial',
        bookingDate: prevMonthDate,
        totalAmount: const Value(2000.0),
        paidAmount: const Value(2000.0),
        remainingAmount: const Value(0.0),
      ),
    );

    // 3. Create payments
    // Payment 1: Today, amount 400 (for b1)
    await db.addPayment(
      PaymentsTableCompanion.insert(
        bookingId: b1,
        amount: 400.0,
        paymentDate: Value(today),
      ),
    );

    // Payment 2: Today, amount 500 (for b2)
    await db.addPayment(
      PaymentsTableCompanion.insert(
        bookingId: b2,
        amount: 500.0,
        paymentDate: Value(today),
      ),
    );

    // Payment 3: Yesterday, amount 300
    await db.addPayment(
      PaymentsTableCompanion.insert(
        bookingId: b1,
        amount: 300.0,
        paymentDate: Value(yesterday),
      ),
    );

    // Payment 4: Previous Month, amount 2000
    await db.addPayment(
      PaymentsTableCompanion.insert(
        bookingId: b3,
        amount: 2000.0,
        paymentDate: Value(prevMonthDate),
      ),
    );

    final bloc = ReportsBloc();
    bloc.add(LoadReports());

    await bloc.stream.firstWhere((state) => state.status == ReportsStatus.success || state.status == ReportsStatus.failure);
    final state = bloc.state;

    expect(state.status, ReportsStatus.success);
    
    // Today's total contracted revenue should be b1 + b2 = 1000 + 500 = 1500
    final expectedTodayRevenue = 1500.0;
    // Today's actual collections should be payment 1 + payment 2 = 400 + 500 = 900
    final expectedTodayPayments = 900.0;
    // Today's booking count is 2
    final expectedTodayCount = 2;

    // Current month collected payments is payment 1 + payment 2 + payment 3 = 400 + 500 + 300 = 1200
    final expectedCurrentMonthRevenue = 1200.0;
    // Previous month collected payments is payment 4 = 2000
    final expectedPreviousMonthRevenue = 2000.0;

    // Revenue difference % = ((1200 - 2000) / 2000) * 100 = -40%
    final expectedDiffPct = -40.0;

    final outstandingBookings = state.filteredOutstandingBookings;

    expect(state.todayRevenue, expectedTodayRevenue);
    expect(state.todayPayments, expectedTodayPayments);
    expect(state.todayBookingsCount, expectedTodayCount);
    expect(state.yesterdayPayments, 300.0);
    expect(state.currentMonthRevenue, expectedCurrentMonthRevenue);
    expect(state.previousMonthRevenue, expectedPreviousMonthRevenue);
    expect(state.revenueDifferencePct, expectedDiffPct);
    expect(outstandingBookings.length, 1);
    expect(outstandingBookings.first.bookingNumber, 'BK-TODAY-1');

    await bloc.close();
  });

  test('ReportsBloc fails to load reports for non-admin user', () async {
    await authService.login('staff_user', 'staff');

    final bloc = ReportsBloc();
    bloc.add(LoadReports());

    await bloc.stream.firstWhere((state) => state.status == ReportsStatus.success || state.status == ReportsStatus.failure);
    final state = bloc.state;

    expect(state.status, ReportsStatus.failure);
    expect(state.errorMessage, 'غير مصرح بالدخول لغير المشرفين');

    await bloc.close();
  });
}
