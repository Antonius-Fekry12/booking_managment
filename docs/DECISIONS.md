# Architectural Decisions Log (ADR)

This document records the major design decisions made throughout the project's development.

---

## 1. Choice of State Management: BLoC (flutter_bloc)

* **Decision**: Adopted the BLoC pattern using `flutter_bloc` instead of Riverpod (which was initially referenced in old templates).
* **Reason**: BLoC provides a strict, event-driven state flow that makes tracking complex operations (like multi-step booking generation, database mutations, and reloading state) highly predictable. It is easier to enforce architectural layers where the UI only emits intent events and BLoC handles the implementation details.
* **Impact**:
  * Event-to-state mapping simplifies testing using `bloc_test`.
  * Avoids state leaking from UI layers.
  * Corrected mismatch in legacy project logs referencing Riverpod.

---

## 2. Choice of Local Database: SQLite + Drift ORM

* **Decision**: Adopted SQLite via the Drift library for local relational storage.
* **Reason**: Drift compiles SQLite schemas into type-safe Dart classes. It offers reactive streams (`watch` queries) which allow lists to update automatically when DB tables change. It also supports foreign keys and standard transaction semantics.
* **Impact**:
  * The application performs exceptionally fast without needing a constant network connection.
  * SQL migrations are safe and generated automatically via `build_runner`.
  * Drift's `LazyDatabase` uses native sqlite3 binaries, which are fast and reliable on Windows.

---

## 3. Desktop-First Approach

* **Decision**: Optimized the design for Windows Desktop.
* **Reason**: The Studio Management System is primarily used by administrators, managers, and photographers at the reception desk or back office, where desktop computers are standard.
* **Impact**:
  * Richer, denser data representation in tables.
  * Sidebar-based navigational flow rather than bottom bars.
  * Integrates native printing APIs (`printing`) for printing physical receipts or saving PDF invoices locally.

---

## 4. Omission of Repository Layer

* **Decision**: BLoCs directly reference the `AppDatabase` singleton, bypassing separate repository classes.
* **Reason**: The application is entirely local-only with no remote APIs. Adding a Repository/DataSource abstraction layer would cause excessive boilerplate mapping the same Drift tables to domain objects.
* **Impact**:
  * Significantly faster development cycle.
  * Fewer files to maintain.
  * Minor technical debt: tightly couples feature BLoCs to the Drift DB implementation. If a cloud sync or API repository is introduced in the future, a repository layer will need to be refactored back in.
