
BEGIN;
-- 1. Перевіряємо бронювання
SELECT *
FROM Reservation
WHERE reservation_id = 753
FOR UPDATE;
-- 2. Записуємо результат іспиту
INSERT INTO ExamAttempt (
    reservation_id,
    route_id,
    attendance_status,
    result
)
VALUES (753, 3, 'present', 'passed');
-- 3. Додаємо зміну статусу в історію
INSERT INTO ReservationHistory (
    reservation_id,
    old_status,
    new_status,
    reason
)
VALUES (753, 'active', 'completed', 'Exam completed');
-- 4. Оновлюємо бронювання
UPDATE Reservation
SET status = 'completed'
WHERE reservation_id = 753;
-- 5. Оновлюємо екзаменаційну сесію
UPDATE TestSession
SET status = 'completed'
WHERE session_id = (
    SELECT session_id
    FROM Reservation
    WHERE reservation_id = 753
);
COMMIT;


-- Якщо кандидат завалив екзамен, код такий самий, тільки "passed" мфняємо на "failed"

-- Якщо кандидат не з'явився на іспит
BEGIN;

SELECT *
FROM Reservation
WHERE reservation_id = 753
FOR UPDATE;

INSERT INTO ExamAttempt (
    reservation_id,
    route_id,
    attendance_status,
    result
)
VALUES (753, NULL, 'absent', NULL);

INSERT INTO ReservationHistory (
    reservation_id,
    old_status,
    new_status,
    reason
)
VALUES (753, 'active', 'completed', 'Candidate did not attend');

UPDATE Reservation
SET status = 'completed'
WHERE reservation_id = 753;

UPDATE TestSession
SET status = 'completed'
WHERE session_id = (
    SELECT session_id
    FROM Reservation
    WHERE reservation_id = 753
);
COMMIT;



-- Результат іспиту
SELECT *
FROM ExamAttempt
WHERE reservation_id = 753;

-- Оновлений статус бронювання
SELECT *
FROM Reservation
WHERE reservation_id = 753;

-- Оновлений статус екзаменаційної сесії
SELECT *
FROM TestSession
WHERE session_id = (
    SELECT session_id
    FROM Reservation
    WHERE reservation_id = 753
);

-- Історія змін
SELECT *
FROM ReservationHistory
WHERE reservation_id = 753;




-- Повертаємо базу до початкового стану
BEGIN;
-- 1. Видаляємо запис про результат іспиту
DELETE FROM ExamAttempt
WHERE reservation_id = 753;
-- 2. Видаляємо запис про завершення бронювання
DELETE FROM ReservationHistory
WHERE reservation_id = 753
  AND new_status = 'completed'
  AND reason = 'Exam completed';
-- 3. Повертаємо бронювання до активного статусу
UPDATE Reservation
SET status = 'active'
WHERE reservation_id = 753;
-- 4. Повертаємо сесію до статусу booked
UPDATE TestSession
SET status = 'booked'
WHERE session_id = (
    SELECT session_id
    FROM Reservation
    WHERE reservation_id = 753
);
COMMIT;