# Known Issues & Technical Debt

This document tracks current compilation warnings, unimplemented code parts, and design inconsistencies.

---

## 1. Unimplemented PDF Invoice Action
* **Severity**: High
* **Status**: Open
* **Location**: [booking_detail_screen.dart:298](file:///c:/Users/anton/StudioProjects/booking_managment/lib/features/bookings/presentation/booking_detail_screen.dart#L298)
* **Description**: The PDF Invoice generation engine is fully implemented in `lib/features/invoice/invoice_generator.dart` but is not connected to the UI. The invoice button in the Booking Details screen header contains a TODO comment:
  ```dart
  // TODO: Implement invoice generator with BLoC
  ```
  Clicking the button currently does nothing.

---

## 2. Deprecated API Warnings (Info)
* **Severity**: Low
* **Status**: Open
* **Location**: Project-wide
* **Description**: `flutter analyze` reports 19 warnings regarding deprecated APIs that will be removed in future Flutter SDK releases:
  * **`withOpacity`**: Deprecated in recent Flutter builds. Recommended replacement is `.withValues(alpha: ...)` or `.withAlpha(...)` to avoid precision losses.
    * Locations: `booking_detail_screen.dart`, `bookings_screen.dart`, `create_booking_screen.dart`, `calendar_screen.dart`, `dashboard_screen.dart`.
  * **`value` in Form Fields**: `value` parameter is deprecated. Replace with `initialValue` inside FormField/Dropdown.
    * Locations: `booking_detail_screen.dart:885`, `create_booking_screen.dart:781`.
  * **`activeColor` in Switch**: Replace with `activeThumbColor` in `settings_screen.dart`.

---

## 3. Empty Utility Folders
* **Severity**: Low
* **Status**: Open
* **Location**: `lib/core/providers/`
* **Description**: Folder created during template setup is empty because state management is handled by BLoCs rather than ChangeNotifier/Riverpod providers.
* **Recommendation**: Delete the folder to keep the workspace clean.

---

## 4. Legacy Configuration Reference Mismatches
* **Severity**: Low
* **Status**: Resolved (Documented)
* **Location**: Root `RULES.md` and `PROJECT_LOG.md`
* **Description**: Roots files mistakenly referenced **Riverpod** as the active state management system. This was corrected in the `docs/` folder, specifying **BLoC (flutter_bloc)** as the unified state management library.
