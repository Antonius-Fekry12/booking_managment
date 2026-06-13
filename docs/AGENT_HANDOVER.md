# Agent Handover Document

## 1. Project Overview
* **Name**: Studio Management System (Photography Booking App)
* **Target Platform**: Windows Desktop (Flutter)
* **Language/Direction**: Arabic (RTL default)
* **Architecture**: Direct BLoC-to-Drift clean data-flow.
* **Key Libraries**: `flutter_bloc` for state management, `drift` (with native sqlite3) for storage, `go_router` for navigation, and `pdf`/`printing` for generating invoices.

---

## 2. Current Status & Handover Context
All core flows for booking creation, list filtering, calendar visualization, and payment history are fully functional. The codebase successfully builds and runs on Windows.
The most recent changes resolved a critical logic error in edit-mode (where editing a booking overwrote the total paid amount with outdated fields, ignoring actual payments in the DB) and added a dynamic "العربون" (deposit) column to the bookings list.

---

## 3. Codebase Coordinates
* **Router**: [app_router.dart](file:///c:/Users/anton/StudioProjects/booking_managment/lib/app/router/app_router.dart) - centralized GoRouter definitions.
* **Database**: [app_database.dart](file:///c:/Users/anton/StudioProjects/booking_managment/lib/database/app_database.dart) - central CRUD queries, migrations, and stats calculations.
* **Dashboard**: [dashboard_screen.dart](file:///c:/Users/anton/StudioProjects/booking_managment/lib/features/dashboard/presentation/dashboard_screen.dart) - lists upcoming bookings and pending payments.
* **Bookings List**: [bookings_screen.dart](file:///c:/Users/anton/StudioProjects/booking_managment/lib/features/bookings/presentation/bookings_screen.dart) - interactive table with search, filters, and sorting.
* **Booking Details**: [booking_detail_screen.dart](file:///c:/Users/anton/StudioProjects/booking_managment/lib/features/bookings/presentation/booking_detail_screen.dart) - displays financial summary, cancel banners, and payments list.
* **Booking Creation/Editor**: [create_booking_screen.dart](file:///c:/Users/anton/StudioProjects/booking_managment/lib/features/bookings/presentation/create_booking_screen.dart) - dynamic form.
* **Invoice Utility**: [invoice_generator.dart](file:///c:/Users/anton/StudioProjects/booking_managment/lib/features/invoice/invoice_generator.dart) - PDF creation wrapper.

---

## 4. Pending Work
1. **Invoice Integration**:
   * Locate the PDF button in `booking_detail_screen.dart` (around line 298).
   * It currently has a `// TODO: Implement invoice generator with BLoC`.
   * Bind it to invoke `InvoiceGenerator.generate(...)`, passing:
     * `booking` (from state)
     * `customer` (from state)
     * `services` (from state)
     * `payments` (from state)
2. **Notification Module**:
   * Create a scheduler checking database bookings and triggering alert warnings if a booking date is within 2 days.

---

## 5. Important Design Decisions
* **State Scope Guard**: We moved the `BlocProvider<BookingDetailBloc>` from the local `build` method of `BookingDetailScreen` up to `app_router.dart`. This ensures dialogs spawned on top of the screen can find the BLoC context without throwing `ProviderNotFoundError`.
* **State Flow for DB Sync**: Do not trigger `LoadAllBookings` immediately after dispatching DB-modifying events (like adding a payment). Always listen to the BLoC state via `BlocListener`, and reload the list only when the state indicates the database transaction is fully finalized.
* **Calculated Fields**: The "العربون" (deposit) column is computed dynamically as `totalAmount - remainingAmount` in the UI to match the mathematical relationship perfectly.

---

## 6. Next Immediate Task for incoming agent:
Integrate `InvoiceGenerator` into `BookingDetailScreen`.
In `booking_detail_screen.dart`'s PDF button click:
```dart
onPressed: () async {
  final detailState = context.read<BookingDetailBloc>().state;
  if (detailState.status == BookingDetailStatus.success) {
    await InvoiceGenerator.generate(
      context: context,
      booking: detailState.booking!,
      customer: detailState.customer!,
      services: detailState.services,
      payments: detailState.payments,
    );
  }
}
```
Ensure you handle safety/null-checks and context usage across async boundaries.
