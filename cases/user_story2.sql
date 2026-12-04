-- Дивимось на наявні бронювання певного кандидата

SELECT r.reservation_id, ts.start_time, sc.address AS service_center_address
FROM Reservation AS r
JOIN TestSession AS ts ON ts.session_id = r.session_id
JOIN ServiceCenter AS sc ON sc.center_id = ts.center_id
WHERE r.candidate_id = 472 AND r.status = 'active'
ORDER BY ts.start_time;


-- Відміняємо транзакцію

-- Випадок 1: Кандидат хоче відмінити свій запис більше ніж за 2 години до її початку

BEGIN;

SELECT * FROM Reservation WHERE reservation_id = 757 FOR UPDATE;

SELECT ts.session_id, ts.status
FROM TestSession AS ts
JOIN Reservation AS r ON r.session_id = ts.session_id
WHERE r.reservation_id = 757
AND ts.start_time - INTERVAL '2 hours' >= '2026-12-03 06:00:00+02';

UPDATE Reservation
SET status = 'cancelled'
WHERE reservation_id = 757;

UPDATE TestSession
SET status = 'available'
WHERE session_id = (SELECT session_id FROM Reservation WHERE reservation_id = 757);

INSERT INTO ReservationHistory (reservation_id, old_status, new_status, reason)
VALUES (757, 'active', 'cancelled', 'cancelled by candidate');

COMMIT;


-- Випадок 2: Кандидат хоче відмінити свій запис менше ніж за 2 години до її початку

BEGIN;

SELECT * FROM Reservation WHERE reservation_id = 757 FOR UPDATE;

SELECT ts.session_id, ts.status
FROM TestSession AS ts
JOIN Reservation AS r ON r.session_id = ts.session_id
WHERE r.reservation_id = 757
AND ts.start_time - INTERVAL '2 hours' >= '2026-12-03 08:00:00+02';

ROLLBACK;


-- Випадок 3: Кандидат не з'явився на екзамен

BEGIN;

SELECT * FROM Reservation WHERE reservation_id = 757 FOR UPDATE;

SELECT r.session_id
FROM Reservation AS r
JOIN TestSession AS ts ON ts.session_id = r.session_id
WHERE reservation_id = 757
AND ts.start_time + '3 minutes' <= '2026-12-03 08:33:00+02'
AND NOT EXISTS (SELECT 1 FROM ExamAttempt AS ae WHERE ae.reservation_id = r.reservation_id);

UPDATE Reservation
SET status = 'deleted'
WHERE reservation_id = 757;

UPDATE TestSession
SET status = 'completed'
WHERE session_id = (SELECT session_id FROM Reservation WHERE reservation_id = 757);

INSERT INTO ReservationHistory (reservation_id, old_status, new_status, reason)
VALUES (757, 'active', 'deleted', 'no-show');

COMMIT;


-- Перевіряємо результат

SELECT * FROM Reservation WHERE reservation_id = 757;
SELECT * FROM TestSession
WHERE session_id = (SELECT session_id FROM Reservation WHERE reservation_id = 757);
SELECT * FROM ReservationHistory WHERE reservation_id = 757 ORDER BY history_id DESC;


-- Повертаємо базу до початкового стану

-- Для випадку 1:

BEGIN;

SELECT * FROM Reservation WHERE reservation_id = 757 FOR UPDATE;

DELETE FROM ReservationHistory
WHERE reservation_id = 757
AND new_status = 'cancelled';

UPDATE TestSession
SET status = 'booked'
WHERE session_id = 650;

UPDATE Reservation
SET status = 'active'
WHERE reservation_id = 757;

COMMIT;

-- Для випадку 3:

BEGIN;

SELECT * FROM Reservation WHERE reservation_id = 757 FOR UPDATE;

DELETE FROM ReservationHistory
WHERE reservation_id = 757
AND new_status = 'deleted';

UPDATE TestSession
SET status = 'booked'
WHERE session_id = 650;

UPDATE Reservation
SET status = 'active'
WHERE reservation_id = 757;

COMMIT;