# EventHive | Event Management Database

## About the Project

EventHive is a relational database project built with PostgreSQL to support an event discovery and ticket reservation platform.

The system maintains user accounts, event information, and ticket reservations.

The database also provides information about booking activity, events without reservations, ticket availability, and revenue generated from confirmed bookings.

## Database Design Decisions

The schema consists of three interconnected entities: `users`, `events`, and `bookings`.

Several decisions were made to maintain data consistency and support the platform's requirements:

- **Account types:** Every user has a role that identifies them as an attendee or organizer. New accounts receive the attendee role by default.
- **Event ownership:** An event is associated with one organizer through the `organizer_id` foreign key. An organizer may manage multiple events.
- **Reservation history:** Each booking is stored as an independent record. This allows the same user to reserve tickets for the same event more than once.
- **Booking lifecycle:** Reservations are initially marked as `confirmed`. They can subsequently be changed to `cancelled`, with no other status values permitted.
- **Seat management:** The event's available capacity must never become negative or exceed its original capacity. The backend checks availability before accepting a reservation.
- **Cancellation handling:** Cancelled reservations remain in the database. Their records are retained for historical tracking, while their tickets are returned to the event's available capacity.
- **Historical pricing:** The booking record stores the calculated amount at reservation time. Changes to an event's current ticket price do not modify previously recorded booking totals.
- **Financial values:** Event prices and booking totals use `DECIMAL(10,2)` to store monetary amounts with two decimal places.
- **Account security:** User passwords are stored as securely hashed values rather than readable passwords.
- **Record timestamps:** All three tables contain `created_at` and `updated_at` columns for tracking record creation and modification.

---

## Schema Overview

### 1. Users

This table contains the platform's registered accounts.

| Column       | Description                                       |
| ------------ | ------------------------------------------------- |
| `id`         | Auto-generated primary key                        |
| `name`       | User's full name                                  |
| `email`      | Unique email address                              |
| `password`   | Hashed password                                   |
| `role`       | `attendee` or `organizer`; defaults to `attendee` |
| `created_at` | Account creation timestamp                        |
| `updated_at` | Last modification timestamp                       |

### 2. Events

This table stores the information and ticket capacity of events published by organizers.

| Column            | Description                                                         |
| ----------------- | ------------------------------------------------------------------- |
| `id`              | Auto-generated primary key                                          |
| `title`           | Event name                                                          |
| `description`     | Event details                                                       |
| `category`        | Event classification                                                |
| `date`            | Scheduled event date and time                                       |
| `location`        | Event venue or location                                             |
| `total_seats`     | Original ticket capacity; must be positive                          |
| `available_seats` | Remaining capacity; cannot exceed total capacity or fall below zero |
| `price`           | Ticket price; cannot be negative                                    |
| `organizer_id`    | Foreign key referencing `users.id`                                  |
| `created_at`      | Record creation timestamp                                           |
| `updated_at`      | Last modification timestamp                                         |

### 3. Bookings

This table records ticket reservations and connects users with the events they select.

| Column           | Description                                         |
| ---------------- | --------------------------------------------------- |
| `id`             | Auto-generated primary key                          |
| `event_id`       | Foreign key referencing `events.id`                 |
| `attendee_id`    | Foreign key referencing `users.id`                  |
| `tickets_booked` | Number of tickets reserved; must be positive        |
| `total_price`    | Reservation amount calculated at booking time       |
| `status`         | `confirmed` or `cancelled`; defaults to `confirmed` |
| `created_at`     | Booking creation timestamp                          |
| `updated_at`     | Last modification timestamp                         |

---

## How the Tables Connect

The foreign keys establish the following associations:

| Connection        | Cardinality | Explanation                                                                                                                                               |
| ----------------- | ----------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Users → Events    | 1:N         | An organizer account may be associated with several events. Each event has one organizer.                                                                 |
| Users → Bookings  | 1:N         | A user may create multiple reservations. Each reservation identifies one user.                                                                            |
| Events → Bookings | 1:N         | An event may have multiple reservations. Each reservation refers to one event.                                                                            |
| Users ↔ Events    | M:N         | Users can reserve tickets for different events, and events can receive reservations from different users. The bookings table implements this association. |

The organizer-to-event association is independent of the attendee-to-event booking association.

---

## Entity Relationship Diagram

**EventHive ERD:** [View the database diagram](https://drawsql.app/teams/mahbub-hasan-ph/diagrams/eventhive)

The diagram illustrates the three entities, their key fields, and the foreign-key connections that define how records are related.

---

## SQL Query Documentation

The four database queries are maintained in a separate file named `queries.sql`. Each query addresses a different data retrieval requirement.

### Query 1 — Joining Related Records

**Objective:** Retrieve reservation records together with the corresponding user's name and event title.

**Approach:**

The query starts with `bookings` and connects it to `users` through `attendee_id`. A second `INNER JOIN` connects each reservation to its event through `event_id`.

This produces a combined result containing reservation details and descriptive information from both related tables. Since there is no status filter, both confirmed and cancelled reservations are included.

### Query 2 — Identifying Events Without Reservation History

**Objective:** Return events that have no associated booking records.

**Approach:**

A correlated subquery examines the `bookings` table for each event. The `NOT EXISTS` condition selects an event only when the subquery cannot find a matching `event_id`.

The check considers every booking status. Consequently, an event with cancelled reservations is not treated as an event that has never been booked.

### Query 3 — Filtering Upcoming Tech Events

**Objective:** Retrieve technology events with remaining ticket capacity that begin at or after February 1, 2027, at 09:00 Dhaka time.

**Approach:**

The `WHERE` clause applies three conditions:

1. The category must match `tech`.
2. At least one seat must remain available.
3. The scheduled date must meet the specified fixed cutoff.

The `AND` operator requires all three conditions to be satisfied.

The output uses two sorting criteria: event date first and event ID second, both in ascending order. This provides consistent ordering when multiple events share the same start time.

### Query 4 — Aggregating Confirmed Reservation Activity

**Objective:** Identify events with more than two confirmed bookings and calculate their booking counts, ticket quantities, and revenue.

**Approach:**

The query joins `bookings` with `events` to include the event title in the report.

Before aggregation, `WHERE` removes cancelled reservations. The remaining records are grouped by event ID and title.

Three calculations are performed:

- `COUNT(*)` determines the number of confirmed booking records.
- `SUM(tickets_booked)` calculates the combined number of tickets reserved.
- `SUM(total_price)` calculates revenue from those confirmed reservations.

The `HAVING` clause retains only groups with more than two confirmed booking records. The final report is ordered by revenue, with higher amounts appearing first.

---

## SQL Concepts Demonstrated

| SQL feature  | Application in EventHive                                       |
| ------------ | -------------------------------------------------------------- |
| `INNER JOIN` | Combining reservation, user, and event information             |
| `NOT EXISTS` | Checking for events without booking records                    |
| `WHERE`      | Restricting results using status, category, capacity, and date |
| `AND`        | Applying multiple filtering requirements                       |
| `GROUP BY`   | Producing event-level booking summaries                        |
| `HAVING`     | Filtering aggregated booking groups                            |
| `COUNT()`    | Measuring confirmed reservation records                        |
| `SUM()`      | Calculating tickets sold and revenue                           |
| `ORDER BY`   | Controlling the presentation order of results                  |

---

## Final Remarks

The EventHive database provides a structured foundation for managing event ownership, ticket reservations, and booking records.

Its three-table model avoids unnecessary duplication while preserving the relationships between accounts, events, and reservations. The accompanying SQL queries demonstrate how this structure can be used to retrieve operational information and produce useful booking and revenue reports.
