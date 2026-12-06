-- Відновлення бази до початковго стану
BEGIN;

SELECT session_id, status
FROM TestSession
WHERE session_id = 620
FOR UPDATE;

DELETE FROM Reservation
WHERE reservation_id = 757
  AND candidate_id = 1
  AND session_id = 620;

UPDATE TestSession
SET status = 'available'
WHERE session_id = 620;

COMMIT;

--Перевіряємо чи слот доступний
SELECT session_id, status
FROM TestSession
WHERE session_id = 620;

-- Запускаємо по черзі в двох різних сесіях
BEGIN;

SELECT session_id, status
FROM TestSession
WHERE session_id = 620
FOR UPDATE;

-- Починаємо бронювання
INSERT INTO Reservation (candidate_id, session_id, status)
SELECT 1, 620, 'active'
WHERE EXISTS (
    SELECT 1
    FROM TestSession
    WHERE session_id = 620
      AND status = 'available'
);
UPDATE TestSession
SET status = 'booked'
WHERE session_id = 620
  AND status = 'available';

COMMIT;


-- Другий учасник бачить статус "booked" і повертається назад
ROLLBACK;


-- Перевіряємо результат
SELECT reservation_id, candidate_id, session_id, status
FROM Reservation
WHERE session_id = 620;

SELECT session_id, status
FROM TestSession
WHERE session_id = 620;