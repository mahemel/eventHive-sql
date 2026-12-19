-- Query 1
SELECT
  b.id AS booking_id,
  u.name AS attendee_name,
  b.event_id,
  e.title AS event_title,
  b.tickets_booked,
  b.total_price,
  b.status
FROM
  bookings AS b
  INNER JOIN users AS u ON b.attendee_id = u.id
  INNER JOIN events AS e ON b.event_id = e.id;

-- Query 2 
SELECT
  e.id as event_id,
  e.title,
  e.category
FROM
  events AS e
WHERE
  NOT EXISTS (
    SELECT
      b.event_id
    FROM
      bookings AS b
    WHERE
      b.event_id = e.id
  );

-- Query 3 
SELECT
  e.id AS event_id,
  e.title,
  e.available_seats,
  e.price
FROM
  events AS e
WHERE
  category = 'tech'
  AND available_seats > 0
  AND date >= '2027-02-01 09:00:00+06'
ORDER BY
  date ASC,
  e.id ASC;

-- Query 4
SELECT
  b.event_id,
  e.title,
  COUNT(*) as confirmed_bookings,
  sum(b.tickets_booked) as tickets_sold,
  sum(b.total_price) as revenue
FROM
  bookings AS b
  INNER JOIN events AS e ON e.id = b.event_id
WHERE
  b.status = 'confirmed'
GROUP BY
  b.event_id,
  e.title
HAVING
  COUNT(*) > 2
ORDER BY
  sum(b.total_price) DESC;