-- Додаємо нового кандидата до списку

INSERT INTO Candidate (full_name, phone, email, trained_transmission)
VALUES ('Марина Біла', '+380677015987', 'candidate472@example.com', 'manual')
RETURNING candidate_id;

-- В залежності від коробки передач, на якій навчався кандидат, дивимось доступні
-- сесії для цього кандидата

SELECT ts.session_id, ts.start_time, ts.end_time, sc.name AS service_center_name,
       sc.address AS service_center_address, tv.registration_number, tv.brand, tv.model
FROM Candidate AS c
CROSS JOIN TestSession AS ts
JOIN TestVehicle AS tv ON tv.vehicle_id = ts.vehicle_id
JOIN ServiceCenter AS sc ON sc.center_id = tv.center_id
WHERE c.candidate_id = 472
AND ts.status = 'available'
AND (c.trained_transmission = 'manual' OR tv.transmission = 'automatic')
AND start_time > TIMESTAMPTZ '2026-11-30 23:59:59+02'
ORDER BY ts.start_time;


-- Бронюємо будь-який вільний слот для кандидата

BEGIN;

SELECT * FROM TestSession WHERE session_id = 650 FOR UPDATE;

INSERT INTO Reservation (candidate_id, session_id, status)
VALUES (472, 650, 'active');

UPDATE TestSession
SET status = 'booked'
WHERE session_id = 650;

INSERT INTO ReservationHistory (reservation_id, old_status, new_status, reason)
SELECT reservation_id, NULL, 'active', 'booked by candidate'
FROM Reservation
WHERE session_id = 650 AND status = 'active';

COMMIT;


-- Перевіряємо результат

SELECT * FROM Candidate ORDER BY candidate_id DESC;
SELECT * FROM Reservation WHERE session_id = 650;
SELECT * FROM TestSession WHERE session_id = 650;
SELECT * FROM ReservationHistory ORDER BY history_id DESC;


-- Повертаємо базу до початкового стану

BEGIN;

SELECT * FROM TestSession WHERE session_id = 650 FOR UPDATE;

DELETE FROM ReservationHistory
WHERE reservation_id = (SELECT reservation_id FROM Reservation WHERE candidate_id = 472);

DELETE FROM Reservation
WHERE candidate_id = 472;

UPDATE TestSession
SET status = 'available'
WHERE session_id = 650;

DELETE FROM Candidate
WHERE candidate_id = 472;

COMMIT;
