# 📸 Tomas Gallery — Studio Management System

**Tomas Gallery** is a modern, high-performance photography studio management application built with Flutter. Optimized for Windows Desktop, it offers studio owners a comprehensive dashboard to schedule events, track clients, issue professional PDF invoices, and monitor payment statuses (fully paid, partial deposits, outstanding, and overpayments) with role-based user management.

---

## ✨ Features

### 📅 Booking & Scheduling
* **Interactive Calendar:** Visual monthly schedule with status indicators (Pending, Confirmed, Cancelled).
* **Comprehensive Booking Engine:** Manage session dates, venues, assigned staff/crew, discount rates, and administrative fees.
* **Smart Filter & Search:** Easily filter bookings by status, search by customer names, or sort dynamically by date or price.

### 💰 Financial & Payments
* **Payment Tracker:** Maintain a historical log of payments (Cash, Bank, Wallet).
* **Automated Recalculation:** Direct pricing formula calculates:
  $$\text{Net Total} = \text{Services Catalog Price} + \text{Administrative Fees} - \text{Discount}$$
* **Eye Icon Feature:** Hide or reveal sensitive financial data on demand (Admin privilege toggle).
* **Real-time Refresh:** Instantly updates outstanding balances across the dashboard, calendar, and billing components upon record changes.

### 📄 Billing & Document Generation
* **Branded PDF Invoices:** Export beautifully designed invoices featuring the studio brand, customer details, itemized services, paid deposit breakdown, and outstanding balance.
* **Financial Exporting:** Generate summary sheets (in PDF and Excel format) for daily operations, monthly analysis, and outstanding debts.

### 🛡️ Core Infrastructure & Settings
* **Role-Based Access Control (RBAC):** Authenticate and segregate operations between **Admin** and **Staff** accounts.
* **Auto-Backup & Migration:** Built-in safety system that exports SQLite backups to a local directory (`Documents/TomasGallery/`) and allows simple system restores.
* **Toast Alerts:** Local desktop notifications on Windows for upcoming sessions or action items.
* **Localization & Theming:** Smooth transitions between Arabic (RTL) and English (LTR) alongside Light and Dark mode options.

---

## 🛠️ Tech Stack

* **Framework:** [Flutter](https://flutter.dev) (Target: Windows Desktop Client)
* **State Management:** [flutter_bloc](https://pub.dev/packages/flutter_bloc) (BLoC architecture for separate presentation and business logic layers)
* **Database & ORM:** [Drift (Reactive SQLite for Dart)](https://drift.simonbinder.eu/)
* **Routing:** [go_router](https://pub.dev/packages/go_router)
* **Dependency Injection:** [get_it](https://pub.dev/packages/get_it)
* **PDF Engine:** [pdf](https://pub.dev/packages/pdf) & [printing](https://pub.dev/packages/printing)
* **Notifications:** [local_notifier](https://pub.dev/packages/local_notifier)
* **Icons:** [Font Awesome Flutter](https://pub.dev/packages/font_awesome_flutter)

---

## 🏗️ Architecture

The codebase adheres to **Clean Architecture** principles structured by feature folders:

```text
lib/
├── app/                  # Main entry point, theme parameters, and global configurations
├── core/                 # Shared widgets, services, DI locator, app-wide models, utils, and formatters
│   ├── di/               # Dependency injection configurations
│   ├── localization/     # Translation maps (English / Arabic)
│   └── services/         # Windows toast notification and PDF generator engines
├── database/             # SQLite schema tables, migration strategies, and Drift queries
└── features/             # Feature-specific modules (auth, dashboard, bookings, calendar, customers)
    ├── [feature]/
    │   ├── bloc/         # Feature state management (Events, States, Blocs)
    │   └── presentation/ # UI components, screens, and custom templates
```

---

## 🚀 Getting Started

### Prerequisites
1. Install [Flutter SDK](https://docs.flutter.dev/get-started/install) (Ensure you are on the `stable` channel).
2. Configure C++ toolchain for Windows desktop development (Install **Desktop development with C++** workload in Visual Studio).

### Setup Instructions
1. **Clone the repository:**
   ```bash
   git clone https://github.com/your-username/tomas-gallery.git
   cd tomas-gallery
   ```

2. **Retrieve dependencies:**
   ```bash
   flutter pub get
   ```

3. **Generate code bindings (ORM models & migrations):**
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

4. **Run in development mode:**
   ```bash
   flutter run -d windows
   ```

---

## 📦 Building a Release Version

Compile a self-contained, optimized native Windows executable:

```bash
flutter build windows --release
```

The output build directory will contain:
- `booking_managment.exe` (main application binary)
- Necessary DLLs (`flutter_windows.dll`, etc.)
- `data/` assets folder

---

## 🗄️ Database & Storage Locations
* **Active Database:** `%LOCALAPPDATA%\TomasGallery\tomas_gallery.db`
* **Automated Backups:** `Documents\TomasGalleryReports\Backups\`
* **Generated Invoices:** `Documents\TomasGalleryReports\Invoices\`

---

## 🤝 Contribution Guidelines
Contributions are welcome! Please follow these guidelines:
1. Fork the Project.
2. Create a Feature Branch (`git checkout -b feature/NewFeature`).
3. Commit changes (`git commit -m 'Add NewFeature'`).
4. Push to Branch (`git push origin feature/NewFeature`).
5. Open a Pull Request.

---

© 2026 Tomas Gallery. Developed and maintained with Flutter. Licensed under the MIT License.
"# Tomas-Gallery" 
