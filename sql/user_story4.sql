-- ТРАНЗАКЦІЯ
BEGIN;

-- Блокуємо кандидата
SELECT candidate_id
FROM Candidate
WHERE candidate_id = 224
FOR UPDATE;

-- Блокуємо обраний слот
SELECT session_id, status
FROM TestSession
WHERE session_id = 715
FOR UPDATE;

-- Перевіряємо правила букінгу. Додаємо запис в Reservations тільки якщо виконуються всі правила
WITH new_reservation AS (
    INSERT INTO Reservation (
        candidate_id,
        session_id,
        status)

     -- Перевіряємо доступність слота. функція NOW() повертає яка повертає поточну дату та час, щоб перевірити чи іспит ще не відбувся
    SELECT c.candidate_id, s.session_id, 'active'
    FROM Candidate AS c
    CROSS JOIN TestSession AS s
    WHERE c.candidate_id = 224
        AND s.session_id = 715
        AND s.status = 'available'
        AND s.start_time > NOW()

        -- Перевіряємо правило 10 днів після заваленого іспиту
        AND NOT EXISTS (
            SELECT 1
            FROM Reservation AS r
            JOIN TestSession AS ts
                ON r.session_id = ts.session_id
            JOIN ExamAttempt AS ea
                ON r.reservation_id = ea.reservation_id
            WHERE r.candidate_id = c.candidate_id
                AND ea.result = 'failed'
                AND s.start_time < ts.start_time + INTERVAL '10 days')

        -- Перевіряємо місячний ліміт бронювань
        AND (
            SELECT COUNT(*)
            FROM Reservation AS r
            JOIN TestSession AS ts
                ON r.session_id = ts.session_id
            WHERE r.candidate_id = c.candidate_id
                AND DATE_TRUNC('month', ts.start_time) = DATE_TRUNC('month', s.start_time)) < 4

        -- Перевіряємо конфлікт між активними бронюваннями
        AND NOT EXISTS (
            SELECT 1
            FROM Reservation AS r
            JOIN TestSession AS ts
                ON r.session_id = ts.session_id
            WHERE r.candidate_id = c.candidate_id
                AND r.status = 'active'
                AND ts.start_time > s.start_time - INTERVAL '10 days'
                AND ts.start_time < s.start_time + INTERVAL '10 days')

    RETURNING reservation_id, session_id
),

-- Оновлюємо статус слота
updated_session AS (
    UPDATE TestSession AS s
    SET status = 'booked'
    FROM new_reservation AS nr
    WHERE s.session_id = nr.session_id
    RETURNING s.session_id
)

-- Додаємо зміну в статусі
INSERT INTO ReservationHistory (
    reservation_id,
    old_status,
    new_status,
    reason
)
SELECT
    nr.reservation_id,
    NULL,
    'active',
    'repeat exam booking'
FROM new_reservation AS nr
JOIN updated_session AS us
    ON nr.session_id = us.session_id
RETURNING *;

COMMIT;