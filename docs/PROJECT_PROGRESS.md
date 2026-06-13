# Project Progress & Feature Checklist

## Current Status Summary
* **Current Phase**: Phase 8 (PDF Invoice UI integration) & Phase 9 (Testing)
* **Database Status**: Stable. Schema version 2, supports soft deletion, soft cancellation, payment entries, settings key-values.
* **UI Status**: Clean RTL Arabic layout, responsive tables, interactive dashboard widgets, full booking editor, detail panels, and interactive calendar.
* **Technical Status**: Clean compile, passes analysis (except pre-existing deprecations), unit and widget test coverage established.

---

## Completed Features Checklists

### [x] Phase 1: Project Setup & Config
* [x] Initialize Flutter project & configure Windows Desktop environment
* [x] Set up dependency injection with GetIt (`setupLocator()`)
* [x] Set up Routing system using `GoRouter` with layout shell
* [x] Setup global styling colors, fonts (Cairo), and custom themes
* [x] Configure localized RTL directionality

### [x] Phase 2: Database Schema (Drift)
* [x] Create `CustomersTable` (names, phones, social links)
* [x] Create `BookingsTable` (dates, times, statuses, finances)
* [x] Create `BookingServicesTable` (associated services per booking)
* [x] Create `PaymentsTable` (payment logs, methods, notes, dates)
* [x] Create `SettingsTable` (application variables)
* [x] Implement migration from v1 to v2 (cancellation fields)
* [x] Populate initial database seed data for demo testing

### [x] Phase 3: Dashboard Module
* [x] Implement dashboard statistics cards (Total, Today, Upcoming, Pending Payments)
* [x] Add 5th statistic card: "حجوزات ملغاة" (Cancelled Bookings count)
* [x] Create upcoming bookings list with search filtering and sorting
* [x] Create pending payments sidebar list with criteria sorting (Amount, Date, Customer Name)
* [x] Exclude cancelled bookings from upcoming and pending payments stats

### [x] Phase 4: Booking Management
* [x] Implement "New Booking" wizard with step validations
* [x] Create booking editing functionality prefilling customer, services, and dates
* [x] Fix edit-mode paid amount overwrite bug (fetch actual payments instead of input field overwrite)
* [x] Implement soft deletes via `isDeleted = true`
* [x] Implement booking cancellation with reason capture, date-time stamp, and system tag

### [x] Phase 5: Calendar Module
* [x] Multi-format monthly grid layout
* [x] Highlight dates with bookings (Red = Booked, Green = Available, Yellow = Partial)
* [x] Click details preview popup with quick navigation to booking details page
* [x] Month navigation headers

### [x] Phase 6: Payments & Financials
* [x] Add Payment dialog on Booking Details screen
* [x] Automatic calculation of total paid amount and remaining balance in database
* [x] Fix list-screen race condition: dispatch reload event only after payment update transaction finishes
* [x] Complete list of past payments (history table) showing payment method, notes, and dates

### [x] Phase 9: Testing & Quality Assurance
* [x] Unit test for BLoC-level paid and remaining amount recalculations (`booking_detail_bloc_test.dart`)
* [x] Smoke widget test validating application launch and navigation shell (`widget_test.dart`)

---

## In Progress & Partially Completed Features

### [/] Phase 8: PDF Invoice Generation
* [x] Create `InvoiceGenerator` class using `pdf` and `printing` packages
* [x] Implement Arabic text and layout format for customer, booking, and payment rows
* [ ] Connect PDF invoice export to the "إصدار فاتورة PDF" button in the Booking Details screen UI (currently contains `// TODO: Implement invoice generator with BLoC`)

---

## Not Started Features

### [ ] Phase 7: Notifications & Reminders
* [ ] Database table for notifications/scheduling
* [ ] Reminder system checking bookings 1 and 2 days in advance
* [ ] In-app warning banners or desktop toast alerts

### [ ] Phase 10: Release & Installer
* [ ] Generate MSIX / Windows installer package
* [ ] Final build configuration and environment variables optimization

---

## Next Recommended Tasks
1. **Connect PDF Invoice Button**: Call `InvoiceGenerator.generate` from `BookingDetailScreen`'s PDF button, passing the loaded booking, customer, services, and payments from the BLoC state.
2. **Add Notifications / Reminders**: Define notification structure and scheduler bloc to show reminders.
