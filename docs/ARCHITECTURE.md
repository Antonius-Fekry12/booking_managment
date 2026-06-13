# Architecture & Project Structure

The project follows a **Feature-Oriented clean pattern** with a direct BLoC-to-Database data flow.

---

## 1. Directory Structure

```text
lib/
├── app/
│   ├── router/          # Centralized GoRouter routing configuration
│   │   └── app_router.dart
│   ├── theme/           # AppColors and global AppTheme configurations
│   │   ├── app_colors.dart
│   │   └── app_theme.dart
│   └── app.dart         # Root Material App & global BLoC injection
├── core/
│   ├── di/              # Service Locator (GetIt) registrations
│   │   └── service_locator.dart
│   ├── utils/           # Cairo font constants, formatters, and labels
│   │   └── formatters.dart
│   └── widgets/         # AppShell, AppSidebar, and global shared layout
│       └── app_shell.dart
├── database/            # Drift schema definitions & central query logic
│   ├── tables/
│   │   ├── booking_services_table.dart
│   │   ├── bookings_table.dart
│   │   ├── customers_table.dart
│   │   ├── payments_table.dart
│   │   └── settings_table.dart
│   ├── app_database.dart
│   └── app_database.g.dart
└── features/            # Feature directories (Self-contained BLoC + UI)
    ├── bookings/
    ├── calendar/
    ├── customers/
    ├── dashboard/
    ├── invoice/
    └── settings/
```

---

## 2. Feature Structure

Each module inside `features/` is split into:
1. **`bloc/`**: Manages state, events, and business logic.
   * `feature_bloc.dart`: Contains event handlers, database queries, and copyWith emissions.
2. **`presentation/`**: Views, lists, forms, and dialogs.
   * Renders the UI reactively using `BlocBuilder` and `BlocListener`.

---

## 3. Data & State Flow

The flow of data is strictly unidirectional:

```mermaid
graph LR
    UI[UI Widget] -->|Dispatches Event| BLOC[BLoC]
    BLOC -->|Queries / Mutates| DB[(AppDatabase / Drift)]
    DB -->|Returns Data| BLOC
    BLOC -->|Emits New State| UI
```

1. **User Interaction**: The user performs an action (e.g. adding a payment or updating text).
2. **Event Dispatch**: The UI dispatches a `BlocEvent` to the feature BLoC.
3. **Database Operation**: The BLoC handles the event by executing query functions in `AppDatabase`.
4. **State Transition**: The BLoC updates status, counts, or entity maps and emits a new `BlocState` extending `Equatable`.
5. **UI Rebuild**: `BlocBuilder` catches the state change and updates the layout. `BlocListener` displays toast snackbars or executes navigation redirects.

---

## 4. Dependency Flow (DI)

* **GetIt Service Locator**: The database instance is registered as a lazy singleton during main initialization:
  ```dart
  final sl = GetIt.instance;
  void setupLocator() {
    sl.registerLazySingleton<AppDatabase>(() => AppDatabase());
  }
  ```
* **Resolution**: BLoCs reference the database instance directly using `final AppDatabase _db = sl<AppDatabase>();`. This decouples the BLoCs from direct instantiation of databases.

---

## 5. Routing Architecture

* Centralized inside `app_router.dart` using **GoRouter**.
* Uses `ShellRoute` to warp all standard feature pages inside a layout shell (`AppShell`) containing a global navigation sidebar (`AppSidebar`).
* Standardized routes:
  * `/`: Dashboard
  * `/bookings`: Bookings List
  * `/bookings/create`: Add Booking wizard
  * `/bookings/:id`: Booking Details Screen
  * `/bookings/:id/edit`: Edit Booking Screen
  * `/calendar`: Calendar Monthly Grid
  * `/customers`: Customer directory
  * `/settings`: Settings Panel

---

## 6. Theme & Responsive Design

* **Windows Desktop Optimization**:
  * The layout uses a fixed-width `AppSidebar` (220px) on the right side and allocates the remaining space to the content view.
  * Layout uses `Row` columns with relative flex factors (e.g., `flex: 3` for customer names, `flex: 2` for booking numbers) to adapt fluidly to screen width changes.
* **Colors & Typography**:
  * Unified colors (dark blues, neutral grays, status-colored warning/success accents) are defined in `AppColors`.
  * The primary font is **Cairo**, which is configured specifically for clear RTL Arabic readability.
