// lib/database/app_database.dart
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'tables/customers_table.dart';
import 'tables/bookings_table.dart';
import 'tables/booking_services_table.dart';
import 'tables/payments_table.dart';
import 'tables/settings_table.dart';
import 'tables/event_types_table.dart';
import 'tables/services_catalog_table.dart';
import 'tables/users_table.dart';
import 'tables/notifications_table.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  CustomersTable,
  BookingsTable,
  BookingServicesTable,
  PaymentsTable,
  SettingsTable,
  EventTypesTable,
  ServicesCatalogTable,
  UsersTable,
  NotificationsTable,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());
  AppDatabase.memory() : super(NativeDatabase.memory());

  static late File databaseFile;

  @override
  int get schemaVersion => 9;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          // Insert default settings
          await into(settingsTable).insert(
            SettingsTableCompanion.insert(
              key: 'studio_name',
              value: 'Tomas Gallery',
            ),
          );
          await into(settingsTable).insert(
            SettingsTableCompanion.insert(
              key: 'allow_duplicate_bookings',
              value: 'false',
            ),
          );
          await into(settingsTable).insert(
            SettingsTableCompanion.insert(
              key: 'currency',
              value: 'ج.م',
            ),
          );
          await into(settingsTable).insert(
            SettingsTableCompanion.insert(
              key: 'reminder_2days',
              value: 'true',
            ),
          );
          await into(settingsTable).insert(
            SettingsTableCompanion.insert(
              key: 'reminder_1day',
              value: 'true',
            ),
          );
          // Seed catalog data
          await _seedCatalogData();
          // Seed admin user
          await _seedAdminUser();
          // Insert sample data for demo
          // await _insertSampleData();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.addColumn(bookingsTable, bookingsTable.isCancelled);
            await m.addColumn(bookingsTable, bookingsTable.cancellationReason);
            await m.addColumn(bookingsTable, bookingsTable.cancelledAt);
            await m.addColumn(bookingsTable, bookingsTable.cancelledBy);
          }
          if (from < 3) {
            await m.addColumn(bookingsTable, bookingsTable.discountAmount);
            await m.addColumn(bookingsTable, bookingsTable.discountType);
            await m.addColumn(bookingsTable, bookingsTable.discountValue);
            await m.createTable(eventTypesTable);
            await m.createTable(servicesCatalogTable);
            await _seedCatalogData();
          }
          if (from < 4) {
            // Add users table
            await m.createTable(usersTable);
            await _seedAdminUser();
            // Add createdBy column to bookings
            await m.addColumn(bookingsTable, bookingsTable.createdBy);
          }
          if (from < 5) {
            await m.addColumn(bookingsTable, bookingsTable.bookedBy);
          }
          if (from < 6) {
            await m.createTable(notificationsTable);
          }
          if (from < 7) {
            await m.addColumn(notificationsTable, notificationsTable.winToastSent);
          }
          if (from < 8) {
            // Data integrity repair: insert missing payment rows for bookings
            // that have paidAmount > 0 but no rows in the payments table.
            // This fixes the seed data bug where paidAmount was set directly
            // on the booking row without backing payment records.
            final orphanedBookings = await m.database.customSelect(
              'SELECT id, paid_amount FROM bookings '
              'WHERE paid_amount > 0 '
              'AND id NOT IN (SELECT DISTINCT booking_id FROM payments)',
            ).get();
            for (final row in orphanedBookings) {
              final bookingId = row.read<int>('id');
              final paidAmount = row.read<double>('paid_amount');
              await m.database.customStatement(
                'INSERT INTO payments (booking_id, amount, payment_method) '
                'VALUES (?, ?, ?)',
                [bookingId, paidAmount, 'cash'],
              );
            }
          }
          if (from < 9) {
            await m.addColumn(bookingsTable, bookingsTable.adminFees);
          }
        },
      );

  /// Seeds the default admin account (Thomas / 210305)
  Future<void> _seedAdminUser() async {
    final existing = await (select(usersTable)
          ..where((t) => t.username.equals('Thomas')))
        .getSingleOrNull();
    if (existing != null) return;
    await into(usersTable).insert(
      UsersTableCompanion.insert(
        username: 'Thomas',
        password: '210305',
        role: const Value('admin'),
        isActive: const Value(true),
      ),
    );
  }

  // ── Users ────────────────────────────────────────────────────
  Future<List<AppUser>> getAllUsers() =>
      (select(usersTable)..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .get();

  Future<AppUser?> getUserByUsername(String username) =>
      (select(usersTable)..where((t) => t.username.equals(username)))
          .getSingleOrNull();

  Future<AppUser?> validateLogin(String username, String password) =>
      (select(usersTable)
            ..where((t) =>
                t.username.equals(username) &
                t.password.equals(password) &
                t.isActive.equals(true)))
          .getSingleOrNull();

  Future<int> insertUser(UsersTableCompanion user) =>
      into(usersTable).insert(user);

  Future<bool> updateUser(UsersTableCompanion user) =>
      update(usersTable).replace(user);

  Future<int> deleteUser(int id) =>
      (delete(usersTable)..where((t) => t.id.equals(id))).go();

  /// Seeds default event types and services (called on fresh install and migration)
  Future<void> _seedCatalogData() async {
    final defaultEventTypes = [

    ];
    for (final name in defaultEventTypes) {
      await into(eventTypesTable).insertOnConflictUpdate(
        EventTypesTableCompanion.insert(name: name),
      );
    }

    final defaultServices = [

    ];
    for (final (name, price) in defaultServices) {
      await into(servicesCatalogTable).insertOnConflictUpdate(
        ServicesCatalogTableCompanion.insert(name: name, price: Value(price)),
      );
    }
  }

  Future<void> _insertSampleData() async {
    // Sample customers
    final c1 = await into(customersTable).insert(
      CustomersTableCompanion.insert(
        name: 'سارة العتيبي',
        phone: '+966 50 111 2222',
        social: const Value('sara_photo@'),
      ),
    );
    final c2 = await into(customersTable).insert(
      CustomersTableCompanion.insert(
        name: 'فهد القحطاني',
        phone: '+966 55 333 4444',
      ),
    );
    final c3 = await into(customersTable).insert(
      CustomersTableCompanion.insert(
        name: 'نورة محمد',
        phone: '+966 54 555 6666',
        social: const Value('noura_m@'),
      ),
    );
    final c4 = await into(customersTable).insert(
      CustomersTableCompanion.insert(
        name: 'خالد الراشد',
        phone: '+966 50 777 8888',
      ),
    );

    final now = DateTime.now();

    // Sample bookings
    final b1 = await into(bookingsTable).insert(
      BookingsTableCompanion.insert(
        bookingNumber: 'BK-1001',
        customerId: c1,
        eventType: 'photography',
        bookingDate: now.copyWith(hour: 16, minute: 0),
        venue: const Value('استوديو الرياض'),
        timeStart: const Value('4:00 م'),
        timeEnd: const Value('6:00 م'),
        totalAmount: const Value(1200),
        paidAmount: const Value(1200),
        remainingAmount: const Value(0),
        status: const Value('confirmed'),
      ),
    );
    await into(bookingServicesTable).insert(
      BookingServicesTableCompanion.insert(bookingId: b1, serviceName: 'تصوير'),
    );
    await into(paymentsTable).insert(
      PaymentsTableCompanion.insert(
        bookingId: b1,
        amount: 1200,
        paymentMethod: const Value('cash'),
      ),
    );

    final b2 = await into(bookingsTable).insert(
      BookingsTableCompanion.insert(
        bookingNumber: 'BK-1002',
        customerId: c2,
        eventType: 'products',
        bookingDate: now.add(const Duration(days: 1)).copyWith(hour: 10, minute: 0),
        timeStart: const Value('10:00 ص'),
        timeEnd: const Value('12:00 م'),
        totalAmount: const Value(3500),
        paidAmount: const Value(1500),
        remainingAmount: const Value(2000),
        status: const Value('pending'),
      ),
    );
    await into(bookingServicesTable).insert(
      BookingServicesTableCompanion.insert(bookingId: b2, serviceName: 'منتجات'),
    );
    await into(paymentsTable).insert(
      PaymentsTableCompanion.insert(
        bookingId: b2,
        amount: 1500,
        paymentMethod: const Value('bank'),
      ),
    );

    final b3 = await into(bookingsTable).insert(
      BookingsTableCompanion.insert(
        bookingNumber: 'BK-1003',
        customerId: c3,
        eventType: 'portrait',
        bookingDate: now.add(const Duration(days: 4)).copyWith(hour: 19, minute: 30),
        timeStart: const Value('7:30 م'),
        totalAmount: const Value(850),
        paidAmount: const Value(425),
        remainingAmount: const Value(425),
        status: const Value('confirmed'),
      ),
    );
    await into(paymentsTable).insert(
      PaymentsTableCompanion.insert(
        bookingId: b3,
        amount: 425,
        paymentMethod: const Value('cash'),
      ),
    );

    final b4 = await into(bookingsTable).insert(
      BookingsTableCompanion.insert(
        bookingNumber: 'BK-1004',
        customerId: c4,
        eventType: 'commercial',
        bookingDate: now.add(const Duration(days: 7)).copyWith(hour: 13, minute: 0),
        timeStart: const Value('1:00 م'),
        totalAmount: const Value(5000),
        paidAmount: const Value(2500),
        remainingAmount: const Value(2500),
        status: const Value('confirmed'),
      ),
    );
    await into(paymentsTable).insert(
      PaymentsTableCompanion.insert(
        bookingId: b4,
        amount: 2500,
        paymentMethod: const Value('cash'),
      ),
    );

    // Pending payments customers
    final pendingC1 = await into(customersTable).insert(
      CustomersTableCompanion.insert(
        name: 'ليلى إبراهيم',
        phone: '+966 55 000 1111',
      ),
    );
    final pendingC2 = await into(customersTable).insert(
      CustomersTableCompanion.insert(
        name: 'أحمد فيصل',
        phone: '+966 50 222 3333',
      ),
    );

    final b5 = await into(bookingsTable).insert(
      BookingsTableCompanion.insert(
        bookingNumber: 'BK-1005',
        customerId: pendingC1,
        eventType: 'wedding',
        bookingDate: now.add(const Duration(days: 14)),
        totalAmount: const Value(5000),
        paidAmount: const Value(2900),
        remainingAmount: const Value(2100),
        status: const Value('confirmed'),
      ),
    );
    await into(paymentsTable).insert(
      PaymentsTableCompanion.insert(
        bookingId: b5,
        amount: 2900,
        paymentMethod: const Value('cash'),
      ),
    );

    final b6 = await into(bookingsTable).insert(
      BookingsTableCompanion.insert(
        bookingNumber: 'BK-1006',
        customerId: pendingC2,
        eventType: 'engagement',
        bookingDate: now.add(const Duration(days: 21)),
        totalAmount: const Value(7500),
        paidAmount: const Value(3000),
        remainingAmount: const Value(4500),
        status: const Value('confirmed'),
      ),
    );
    await into(paymentsTable).insert(
      PaymentsTableCompanion.insert(
        bookingId: b6,
        amount: 3000,
        paymentMethod: const Value('cash'),
      ),
    );
  }

  // ── Customers ──────────────────────────────────────────────
  Future<List<Customer>> getAllCustomers() =>
      select(customersTable).get();

  Future<Customer?> getCustomerById(int id) =>
      (select(customersTable)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

  Future<int> insertCustomer(CustomersTableCompanion customer) =>
      into(customersTable).insert(customer);

  Future<bool> updateCustomer(CustomersTableCompanion customer) =>
      update(customersTable).replace(customer);

  Future<int> deleteCustomer(int id) =>
      (delete(customersTable)..where((t) => t.id.equals(id))).go();

  Future<List<Booking>> getBookingsByCustomerId(int customerId) =>
      (select(bookingsTable)
            ..where((t) => t.customerId.equals(customerId) & t.isDeleted.not())
            ..orderBy([(t) => OrderingTerm.desc(t.bookingDate)]))
          .get();

  // ── Bookings ────────────────────────────────────────────────
  Future<List<Booking>> getAllBookings() =>
      (select(bookingsTable)..where((t) => t.isDeleted.not())).get();

  Stream<List<Booking>> watchAllBookings() =>
      (select(bookingsTable)..where((t) => t.isDeleted.not())).watch();

  Future<Booking?> getBookingById(int id) =>
      (select(bookingsTable)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

  Future<List<Booking>> getBookingsByDate(DateTime date) {
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    return (select(bookingsTable)
          ..where((t) =>
              t.bookingDate.isBiggerOrEqualValue(start) &
              t.bookingDate.isSmallerThanValue(end) &
              t.isDeleted.not()))
        .get();
  }

  Future<List<Booking>> getUpcomingBookings() {
    final now = DateTime.now();
    return (select(bookingsTable)
          ..where((t) =>
              t.bookingDate.isBiggerOrEqualValue(now) &
              t.isDeleted.not())
          ..orderBy([(t) => OrderingTerm.asc(t.bookingDate)])
          ..limit(20))
        .get();
  }

  Future<List<Booking>> getTodayBookings() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    return (select(bookingsTable)
          ..where((t) =>
              t.bookingDate.isBiggerOrEqualValue(start) &
              t.bookingDate.isSmallerThanValue(end) &
              t.isDeleted.not()))
        .get();
  }

  Future<int> insertBooking(BookingsTableCompanion booking) =>
      into(bookingsTable).insert(booking);

  Future<bool> updateBooking(BookingsTableCompanion booking) =>
      update(bookingsTable).replace(booking);

  Future<int> softDeleteBooking(int id) =>
      (update(bookingsTable)..where((t) => t.id.equals(id)))
          .write(const BookingsTableCompanion(isDeleted: Value(true)));

  /// Cancel a booking (soft cancel — keeps record, marks isCancelled)
  Future<int> cancelBooking(int id, String reason, {String cancelledBy = 'system'}) =>
      (update(bookingsTable)..where((t) => t.id.equals(id))).write(
        BookingsTableCompanion(
          isCancelled: const Value(true),
          cancellationReason: Value(reason),
          cancelledAt: Value(DateTime.now()),
          cancelledBy: Value(cancelledBy),
          status: const Value('cancelled'),
        ),
      );

  /// Update paid/remaining amounts after a payment is added
  Future<int> updateBookingAmounts(
      int id, double newPaid, double newRemaining) =>
      (update(bookingsTable)..where((t) => t.id.equals(id))).write(
        BookingsTableCompanion(
          paidAmount: Value(newPaid),
          remainingAmount: Value(newRemaining),
          updatedAt: Value(DateTime.now()),
        ),
      );

  Future<bool> isDateBooked(DateTime date) async {
    final bookings = await getBookingsByDate(date);
    final activeBookings = bookings.where((b) => b.status != 'cancelled' && !b.isCancelled);
    return activeBookings.isNotEmpty;
  }

  // ── BookingServices ─────────────────────────────────────────
  Future<List<BookingService>> getServicesForBooking(int bookingId) =>
      (select(bookingServicesTable)
            ..where((t) => t.bookingId.equals(bookingId)))
          .get();

  Future<void> replaceServicesForBooking(
      int bookingId, List<String> services) async {
    await (delete(bookingServicesTable)
          ..where((t) => t.bookingId.equals(bookingId)))
        .go();
    for (final s in services) {
      await into(bookingServicesTable).insert(
        BookingServicesTableCompanion.insert(
          bookingId: bookingId,
          serviceName: s,
        ),
      );
    }
  }

  // ── Payments ────────────────────────────────────────────────
  Future<List<Payment>> getPaymentsForBooking(int bookingId) =>
      (select(paymentsTable)
            ..where((t) => t.bookingId.equals(bookingId))
            ..orderBy([(t) => OrderingTerm.desc(t.paymentDate)]))
          .get();

  Stream<List<Payment>> watchPaymentsForBooking(int bookingId) =>
      (select(paymentsTable)
            ..where((t) => t.bookingId.equals(bookingId))
            ..orderBy([(t) => OrderingTerm.desc(t.paymentDate)]))
          .watch();

  Future<int> addPayment(PaymentsTableCompanion payment) =>
      into(paymentsTable).insert(payment);

  Future<List<Payment>> getAllPayments() =>
      select(paymentsTable).get();

  // ── Settings ────────────────────────────────────────────────
  Future<String?> getSetting(String key) async {
    final row = await (select(settingsTable)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> setSetting(String key, String value) async {
    await into(settingsTable).insertOnConflictUpdate(
      SettingsTableCompanion.insert(key: key, value: value),
    );
  }

  // ── Stats ───────────────────────────────────────────────────
  Future<Map<String, dynamic>> getDashboardStats() async {
    final all = await getAllBookings();
    // Exclude cancelled bookings from core stats
    final activeBookings = all.where((b) => !b.isCancelled).toList();
    final cancelledBookings = all.where((b) => b.isCancelled).toList();
    final today = await getTodayBookings();
    final upcoming = await getUpcomingBookings();
    // Today/upcoming already exclude isDeleted; additionally exclude cancelled
    final activeToday = today.where((b) => !b.isCancelled).toList();
    final activeUpcoming = upcoming.where((b) => !b.isCancelled).toList();

    double pendingAmount = 0;
    for (final b in activeBookings) {
      pendingAmount += b.remainingAmount;
    }

    return {
      'totalBookings': activeBookings.length,
      'todayBookings': activeToday.length,
      'upcomingBookings': activeUpcoming.length,
      'pendingPayments': pendingAmount,
      'cancelledBookings': cancelledBookings.length,
    };
  }

  // ── Event Types ─────────────────────────────────────────────
  Future<List<EventType>> getAllEventTypes() =>
      (select(eventTypesTable)
            ..where((t) => t.isActive.equals(true))
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .get();

  Future<List<EventType>> getAllEventTypesIncludeInactive() =>
      (select(eventTypesTable)
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .get();

  Future<int> insertEventType(EventTypesTableCompanion entry) =>
      into(eventTypesTable).insert(entry);

  Future<bool> updateEventType(EventTypesTableCompanion entry) =>
      update(eventTypesTable).replace(entry);

  Future<int> deleteEventType(int id) =>
      (delete(eventTypesTable)..where((t) => t.id.equals(id))).go();

  // ── Services Catalog ────────────────────────────────────────
  Future<List<ServiceCatalog>> getAllServicesCatalog() =>
      (select(servicesCatalogTable)
            ..where((t) => t.isActive.equals(true))
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .get();

  Future<List<ServiceCatalog>> getAllServicesCatalogIncludeInactive() =>
      (select(servicesCatalogTable)
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .get();

  Future<int> insertServiceCatalog(ServicesCatalogTableCompanion entry) =>
      into(servicesCatalogTable).insert(entry);

  Future<bool> updateServiceCatalog(ServicesCatalogTableCompanion entry) =>
      update(servicesCatalogTable).replace(entry);

  Future<int> deleteServiceCatalog(int id) =>
      (delete(servicesCatalogTable)..where((t) => t.id.equals(id))).go();

  // ── Notifications ──────────────────────────────────────────
  Future<List<Notification>> getRecentNotifications({int limit = 20}) =>
      (select(notificationsTable)
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
            ..limit(limit))
          .get();

  Future<int> getUnreadNotificationsCount() async {
    final countExpr = notificationsTable.id.count();
    final query = selectOnly(notificationsTable)
      ..addColumns([countExpr])
      ..where(notificationsTable.isRead.equals(false));
    final row = await query.getSingle();
    return row.read(countExpr) ?? 0;
  }

  Future<int> insertNotification(NotificationsTableCompanion entry) =>
      into(notificationsTable).insert(entry);

  Future<void> markNotificationAsRead(int id) =>
      (update(notificationsTable)..where((t) => t.id.equals(id)))
          .write(const NotificationsTableCompanion(isRead: Value(true)));

  Future<void> markAllNotificationsAsRead() =>
      update(notificationsTable)
          .write(const NotificationsTableCompanion(isRead: Value(true)));

  Future<bool> hasReminderNotificationBeenSent(int bookingId, String type) async {
    final result = await (select(notificationsTable)
          ..where((t) => t.bookingId.equals(bookingId) & t.type.equals(type)))
        .get();
    return result.isNotEmpty;
  }

  /// Returns true if a Windows toast for this booking reminder was already sent.
  Future<bool> hasReminderWinToastBeenSent(int bookingId, String type) async {
    final result = await (select(notificationsTable)
          ..where((t) =>
              t.bookingId.equals(bookingId) &
              t.type.equals(type) &
              t.winToastSent.equals(true)))
        .get();
    return result.isNotEmpty;
  }

  /// Marks the win_toast_sent flag for all notifications of this bookingId+type.
  Future<void> markWinToastSent(int bookingId, String type) async {
    await (update(notificationsTable)
          ..where((t) =>
              t.bookingId.equals(bookingId) & t.type.equals(type)))
        .write(const NotificationsTableCompanion(winToastSent: Value(true)));
  }

  Future<void> updateBookingTransaction(
    BookingsTableCompanion companion,
    List<String> serviceNames,
  ) async {
    await transaction(() async {
      final bookingId = companion.id.value;

      // 1. Replace services
      await (delete(bookingServicesTable)
            ..where((t) => t.bookingId.equals(bookingId)))
          .go();
      for (final name in serviceNames) {
        await into(bookingServicesTable).insert(
          BookingServicesTableCompanion.insert(
            bookingId: bookingId,
            serviceName: name,
          ),
        );
      }

      // 2. Calculate services total based on catalog prices
      final catalog = await getAllServicesCatalogIncludeInactive();
      final servicePrices = {for (var item in catalog) item.name: item.price};
      double servicesTotal = 0.0;
      for (final name in serviceNames) {
        servicesTotal += servicePrices[name] ?? 0.0;
      }

      // 3. Get financial fields
      final adminFees = companion.adminFees.present ? companion.adminFees.value : 0.0;
      final discountType = (companion.discountType.present ? companion.discountType.value : null) ?? 'amount';
      final discountValue = (companion.discountValue.present ? companion.discountValue.value : null) ?? 0.0;

      // Calculate discount amount (percent or amount)
      double discountAmount = 0.0;
      if (discountType == 'percent') {
        discountAmount = (servicesTotal * discountValue / 100).clamp(0.0, servicesTotal);
      } else {
        discountAmount = discountValue.clamp(0.0, double.infinity);
      }

      // Formula: finalTotal = servicesTotal + adminFees - discountAmount
      // Prevent negative total using clamp(0.0, double.infinity)
      final finalTotal = (servicesTotal + adminFees - discountAmount).clamp(0.0, double.infinity);

      // Get paid amount from payments table (source of truth)
      final payments = await (select(paymentsTable)
            ..where((t) => t.bookingId.equals(bookingId)))
          .get();
      final totalPaid = payments.fold<double>(0.0, (sum, p) => sum + p.amount);

      // Prevent negative remaining using clamp(0.0, double.infinity)
      final remaining = (finalTotal - totalPaid).clamp(0.0, double.infinity);

      // 4. Perform update
      final finalCompanion = companion.copyWith(
        totalAmount: Value(finalTotal),
        paidAmount: Value(totalPaid),
        remainingAmount: Value(remaining),
        discountAmount: Value(discountAmount),
        discountType: Value(discountType),
        discountValue: Value(discountValue),
        adminFees: Value(adminFees),
        updatedAt: Value(DateTime.now()),
      );

      await update(bookingsTable).replace(finalCompanion);
    });
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    return NativeDatabase.createInBackground(AppDatabase.databaseFile);
  });
}
