# Database Documentation (Drift / SQLite)

The application utilizes a local SQLite database compiled and queried via the **Drift ORM**.

## 1. Entity Relationship Diagram (ERD)

```text
  +------------------+          +------------------+
  |    customers     |          |     bookings     |
  +------------------+          +------------------+
  | PK: id (Int)     | 1      * | PK: id (Int)     |
  | name (Text)      |<-------->| FK: customerId   |
  | phone (Text)     |          | bookingNumber    |
  | social (Text, N) |          | eventType        |
  | createdAt        |          | bookingDate      |
  +------------------+          | venue (Text, N)  |
                                | timeStart/End    |
                                | staff (Text, N)  |
                                | totalAmount      |
                                | paidAmount       |
                                | remainingAmount  |
  +------------------+          | status (Text)    |
  |     payments     |          | isDeleted (Bool) |
  +------------------+          | notes (Text, N)  |
  | PK: id (Int)     | *      1 | isCancelled      |
  | FK: bookingId    |<-------->| cancellation...  |
  | amount (Real)    |          | cancelledAt/By   |
  | paymentMethod    |          | createdAt/Upd... |
  | paymentDate      |          +------------------+
  | notes (Text, N)  |                    | 1
  +------------------+                    |
                                          | *
                                +------------------+
                                | booking_services |
                                +------------------+
                                | PK: id (Int)     |
                                | FK: bookingId    |
                                | serviceName      |
                                +------------------+

  +------------------+
  |     settings     |
  +------------------+
  | PK: key (Text)   |
  | value (Text)     |
  +------------------+
```
*(N = Nullable, PK = Primary Key, FK = Foreign Key)*

---

## 2. Table Schemas & Descriptions

### A. `customers`
Stores customer details linked to bookings.
* `id` (Integer, Auto-Increment, Primary Key)
* `name` (Text, max length 100) — Customer's name
* `phone` (Text, max length 20) — Phone number
* `social` (Text, Nullable) — Social media username (e.g. `@sara_photo`)
* `created_at` (DateTime, Default: current time)

### B. `bookings`
Core entity tracking schedule, status, and finances.
* `id` (Integer, Auto-Increment, Primary Key)
* `booking_number` (Text, max length 20) — E.g. `BK-1001`
* `customer_id` (Integer, Foreign Key referencing `customers(id)`)
* `event_type` (Text) — E.g. `wedding`, `photography`, `products`
* `booking_date` (DateTime) — Date and time of the event
* `venue` (Text, Nullable) — Location or studio room
* `time_start` (Text, Nullable) — Starting hour text (e.g., `4:00 م`)
* `time_end` (Text, Nullable) — Ending hour text (e.g., `6:00 م`)
* `staff` (Text, Nullable) — Photographer or staff assigned
* `total_amount` (Real, Default: 0.0) — Total booking price
* `paid_amount` (Real, Default: 0.0) — Total paid so far
* `remaining_amount` (Real, Default: 0.0) — Remaining balance to be paid
* `status` (Text, Default: `pending`) — Status values: `confirmed`, `pending`, `cancelled`
* `is_deleted` (Boolean, Default: `false`) — Soft delete flag
* `is_cancelled` (Boolean, Default: `false`) — Soft cancellation flag
* `cancellation_reason` (Text, Nullable) — Reason for cancellation
* `cancelled_at` (DateTime, Nullable) — Cancellation date-time stamp
* `cancelled_by` (Text, Nullable) — User role that executed the cancellation
* `notes` (Text, Nullable) — Special instructions
* `created_at` (DateTime, Default: current time)
* `updated_at` (DateTime, Default: current time)

### C. `booking_services`
Junction table listing services selected for a booking.
* `id` (Integer, Auto-Increment, Primary Key)
* `booking_id` (Integer, Foreign Key referencing `bookings(id)`)
* `service_name` (Text) — Key reference to service type (e.g. `photography`, `videography`, `drone`, `album`)

### D. `payments`
Tracks individual financial transactions linked to bookings.
* `id` (Integer, Auto-Increment, Primary Key)
* `booking_id` (Integer, Foreign Key referencing `bookings(id)`)
* `amount` (Real) — Payment amount
* `payment_method` (Text, Default: `cash`) — Payment method (e.g., `cash`, `network`, `transfer`)
* `payment_date` (DateTime, Default: current time)
* `notes` (Text, Nullable) — Payment details or transaction IDs

### E. `settings`
System config keys.
* `key` (Text, Primary Key) — Unique configuration identifier
* `value` (Text) — Configuration value

---

## 3. Database Migrations

### Version 1 to 2
* **Changes**: Added four cancellation tracking columns to the `bookings` table (`is_cancelled`, `cancellation_reason`, `cancelled_at`, `cancelled_by`).
* **Implementation** (`onUpgrade` in `app_database.dart`):
  ```dart
  if (from < 2) {
    await m.addColumn(bookingsTable, bookingsTable.isCancelled);
    await m.addColumn(bookingsTable, bookingsTable.cancellationReason);
    await m.addColumn(bookingsTable, bookingsTable.cancelledAt);
    await m.addColumn(bookingsTable, bookingsTable.cancelledBy);
  }
  ```

---

## 4. Unused & Missing Tables
* **Missing Tables**:
  * `notifications`: Not yet implemented. Needed for scheduled notifications and reminders.
* **Recommendations**:
  * Implement indexes on `bookings(booking_date)` and `payments(booking_id)` to ensure fast querying as the data grows.
