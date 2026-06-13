# Studio Management System — Development & Style Rules

## 1. Architecture Rules
* **Direct Database Layer**: The project utilizes Drift (SQLite) as the central data storage and query coordinator. Business logic components (BLoCs) communicate directly with the `AppDatabase` singleton registered via the `get_it` service locator (`sl<AppDatabase>()`), bypassing extra repository abstractions for simplicity.
* **BLoC Pattern Separation**: All business logic, DB write operations, and data loading must reside in BLoCs (located in `bloc/` subdirectories). Widgets must not perform direct DB updates or fetch queries on their own.
* ** R/W Transactions & Recalculations**: For any transaction modifying money (e.g., adding a payment), the recalculation of `paidAmount` and `remainingAmount` should occur inside the database or BLoC context synchronously before reloading UI data, preventing race conditions.
* **Routing**: Page paths and argument parsing are centralized in `lib/app/router/app_router.dart` using `GoRouter`. Do not define ad-hoc navigation pathways.

---

## 2. State Management Rules
* **Bloc & BlocProvider Scope**:
  * Global Blocs (e.g., `BookingsBloc`) are provided at the root level in `app.dart`.
  * Detail-scoped Blocs (e.g., `BookingDetailBloc`) should be provided at the router page level (`app_router.dart`) to ensure ancestor availability for dialogs and builders.
* **Equatable**: All BLoC states and events must extend `Equatable` to ensure correct object comparison and avoid redundant UI rebuilds.
* **State Structuring**:
  * Always use a status enum (`initial`, `loading`, `success`, `failure`) to track asynchronous operations.
  * Use a `copyWith` pattern in states to preserve query states, filters, sorting options, and pagination.

---

## 3. Database Rules
* **Drift Schema**: Table classes extend `Table` and are defined inside `lib/database/tables/`.
* **Migrations**:
  * Any schema additions require an upgrade logic adjustment in `app_database.dart`'s `MigrationStrategy.onUpgrade` and a schema version bump.
  * Execute `dart run build_runner build` to regenerate the database models in `app_database.g.dart`.
* **Soft Deletes**: Bookings must never be permanently deleted from the DB. Use the `isDeleted` boolean flag to hide them from standard queries.
* **Soft Cancellation**: Bookings cancelled are marked with `isCancelled = true` and `status = 'cancelled'`. Additional columns `cancellationReason`, `cancelledAt`, and `cancelledBy` track the cancel telemetry.

---

## 4. UI & Styling Rules
* **Arabic RTL Layout**: The application is configured to run in Arabic RTL mode by default. Always ensure that padding, icons, alignment, and navigation flow support RTL reading order.
* **Typography**: The primary Arabic font is **Cairo**, configured in `pubspec.yaml` and standard text themes. Use `Theme.of(context).textTheme` instead of custom font weights or sizes when possible.
* **Color System**: Strictly use `AppColors` for all background, text, borders, and interactive elements. Avoid hardcoded `Colors` values.
* **Responsiveness**: The UI is designed for Windows Desktop. Use `Expanded`, `Flexible`, and grid systems instead of fixed pixel width values to allow table rows and detail sidebars to expand gracefully.

---

## 5. Coding Conventions
* **File Structure**:
  ```text
  lib/
  ├── app/        # Router, global theme, and main entrypoint configs
  ├── core/       # Global utilities, DI setup, and shared widgets (AppShell)
  ├── database/   # Database instance, schemas, and queries
  └── features/   # Modules grouped by feature (dashboard, bookings, calendar, etc.)
  ```
* **Variables & Method Names**: camelCase for variables/functions, PascalCase for classes, and snake_case for DB table names.
* **Linting**: No warnings or info messages should be ignored unless explicitly documented. Deprecated methods like `withOpacity` should be replaced with `withValues` where appropriate in newer Flutter releases.

---

## 6. Definition of Done (DoD)
1. **Compilation**: Clean builds without error on Windows Desktop (`flutter build windows --debug`).
2. **Analysis**: Zero errors and warnings from `flutter analyze`.
3. **Tests**: All tests in `/test` pass successfully (`flutter test`).
4. **Documentation**: Walkthroughs and logs updated to reflect features and bugs resolved.
