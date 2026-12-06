-- ТРАНЗАКЦІЯ 1 (повинна відкинути зміни та заборонити конкретне бронювання)

-- Тести перед транзакцією
-- Перевіряємо стан до транзакції, слот має бути доступним до бронювання
SELECT session_id, start_time, status
FROM TestSession
WHERE session_id = 715;

-- Перевіряємо відсутність такої резервації до бронювання
SELECT *
FROM Reservation
WHERE candidate_id = 224
    AND session_id = 715;

--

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

     -- Перевіряємо доступність слота
    SELECT c.candidate_id, s.session_id, 'active'
    FROM Candidate AS c
    CROSS JOIN TestSession AS s
    JOIN TestVehicle AS v
    ON s.vehicle_id = v.vehicle_id
    WHERE c.candidate_id = 224
        AND s.session_id = 715
        AND s.status = 'available'
        AND s.start_time > TIMESTAMPTZ '2026-11-30 23:59:59+02'

        -- Перевіряємо правило 10 днів після заваленого іспиту
        AND NOT EXISTS (
            SELECT *
            FROM Reservation AS r
            JOIN TestSession AS ts
                ON r.session_id = ts.session_id
            JOIN ExamAttempt AS ea
                ON r.reservation_id = ea.reservation_id
            WHERE r.candidate_id = c.candidate_id
                AND ea.result = 'failed'
                AND s.start_time::date < ts.start_time::date + 11)

        -- Перевіряємо місячний ліміт бронювань
        AND (
            SELECT COUNT(*)
            FROM Reservation AS r
            JOIN TestSession AS ts
                ON r.session_id = ts.session_id
            WHERE r.candidate_id = c.candidate_id
                AND DATE_TRUNC('month', ts.start_time) = DATE_TRUNC('month', s.start_time)) < 4

        -- Перевіряємо сумісність коробки передач
        AND (
            c.trained_transmission = 'manual'
            OR v.transmission = 'automatic')

        -- Перевіряємо конфлікт між активними бронюваннями
        AND NOT EXISTS (
            SELECT *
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


----------------------


-- ТРАНЗАКЦІЯ 2 (повинна успішно внести зміни та виконати резервацію)
-- Тести перед транзакцією
-- Перевіряємо стан до транзакції, слот має бути доступним до бронювання
SELECT session_id, start_time, status
FROM TestSession
WHERE session_id = 719;

-- Перевіряємо відсутність такої резервації до бронювання
SELECT *
FROM Reservation
WHERE candidate_id = 224
    AND session_id = 719;

--

BEGIN;

-- Блокуємо кандидата
SELECT candidate_id
FROM Candidate
WHERE candidate_id = 224
FOR UPDATE;

-- Блокуємо обраний слот
SELECT session_id, status
FROM TestSession
WHERE session_id = 719
FOR UPDATE;

-- Перевіряємо правила букінгу. Додаємо запис в Reservations тільки якщо виконуються всі правила
WITH new_reservation AS (
    INSERT INTO Reservation (
        candidate_id,
        session_id,
        status)

     -- Перевіряємо доступність слота
    SELECT c.candidate_id, s.session_id, 'active'
    FROM Candidate AS c
    CROSS JOIN TestSession AS s
    JOIN TestVehicle AS v
    ON s.vehicle_id = v.vehicle_id
    WHERE c.candidate_id = 224
        AND s.session_id = 719
        AND s.status = 'available'
        AND s.start_time > TIMESTAMPTZ '2026-11-30 23:59:59+02'

        -- Перевіряємо правило 10 днів після заваленого іспиту
        AND NOT EXISTS (
            SELECT *
            FROM Reservation AS r
            JOIN TestSession AS ts
                ON r.session_id = ts.session_id
            JOIN ExamAttempt AS ea
                ON r.reservation_id = ea.reservation_id
            WHERE r.candidate_id = c.candidate_id
                AND ea.result = 'failed'
                AND s.start_time::date < ts.start_time::date + 11)

        -- Перевіряємо місячний ліміт бронювань
        AND (
            SELECT COUNT(*)
            FROM Reservation AS r
            JOIN TestSession AS ts
                ON r.session_id = ts.session_id
            WHERE r.candidate_id = c.candidate_id
                AND DATE_TRUNC('month', ts.start_time) = DATE_TRUNC('month', s.start_time)) < 4

        -- Перевіряємо сумісність коробки передач
        AND (
            c.trained_transmission = 'manual'
            OR v.transmission = 'automatic')

        -- Перевіряємо конфлікт між активними бронюваннями
        AND NOT EXISTS (
            SELECT *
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

--
-- Так як ми вже знаємо reservation_id нового бронювання, перевіряємо його присутність в історії після транзакції
SELECT *
FROM ReservationHistory
WHERE reservation_id = 757;

-- Перевіряємо, чи було створено нове бронювання зі статусом active після завершення транзакції
SELECT *
FROM Reservation
WHERE candidate_id = 224
    AND session_id = 719;

-- Перевіряємо, чи змінився статус обраного слота з available на booked після завершення транзакції
SELECT session_id, start_time, status
FROM TestSession
WHERE session_id = 719;




-- Відновлюємо початковий стан бази даних після транзакції 2
BEGIN;

-- Видаляємо запис про створення бронювання з історії
DELETE FROM ReservationHistory
WHERE reservation_id IN (
    SELECT reservation_id
    FROM Reservation
    WHERE candidate_id = 224
        AND session_id = 719
);

-- Видаляємо створене бронювання
DELETE FROM Reservation
WHERE candidate_id = 224
    AND session_id = 719;

-- Повертаємо іспитовому слоту статус available
UPDATE TestSession
SET status = 'available'
WHERE session_id = 719;

COMMIT;




-- Тестування місячного ліміту
-- Перевіряємо всі бронювання кадидата 224
SELECT
    r.reservation_id,
    r.candidate_id,
    r.session_id,
    r.status,
    s.start_time
FROM Reservation AS r
JOIN TestSession AS s
    ON r.session_id = s.session_id
WHERE r.candidate_id = 224
ORDER BY s.start_time;

-- Підбираємо слоти для тестування
SELECT
    s.session_id,
    s.start_time,
    s.status,
    v.transmission
FROM TestSession AS s
JOIN TestVehicle AS v
    ON s.vehicle_id = v.vehicle_id
WHERE s.status = 'available'
    AND s.start_time >= TIMESTAMPTZ '2026-12-19 08:00:00+02'
    AND s.start_time < TIMESTAMPTZ '2027-01-01 00:00:00+02'
ORDER BY s.start_time;

-- Перевіряємо доступність слотів для тестування
SELECT
    s.session_id,
    s.start_time,
    s.status,
    v.transmission
FROM TestSession AS s
JOIN TestVehicle AS v
    ON s.vehicle_id = v.vehicle_id
WHERE s.session_id IN (853, 854, 859, 862, 866)
ORDER BY s.start_time;

-- Створюємо три тимчасові скасовані бронювання
BEGIN;

INSERT INTO Reservation (
    candidate_id,
    session_id,
    status
)
VALUES
    (224, 853, 'cancelled'),
    (224, 854, 'cancelled'),
    (224, 859, 'cancelled')
RETURNING *;

-- Перевіряємо кількість бронювань після підготовки тестових даних
SELECT
    r.reservation_id,
    r.session_id,
    r.status,
    s.start_time
FROM Reservation AS r
JOIN TestSession AS s
    ON r.session_id = s.session_id
WHERE r.candidate_id = 224
    AND DATE_TRUNC('month', s.start_time) = DATE '2026-12-01'
ORDER BY s.start_time;

-- Перевіряємо можливість створення четвертого бронювання
                    -- Блокуємо кандидата
                    SELECT candidate_id
                    FROM Candidate
                    WHERE candidate_id = 224
                    FOR UPDATE;

                    -- Блокуємо слот
                    SELECT session_id, status
                    FROM TestSession
                    WHERE session_id = 862
                    FOR UPDATE;

                    WITH new_reservation AS (
                        INSERT INTO Reservation (
                            candidate_id,
                            session_id,
                            status
                        )

                        -- Перевіряємо доступність слота
                        SELECT c.candidate_id, s.session_id, 'active'
                        FROM Candidate AS c
                        CROSS JOIN TestSession AS s
                        JOIN TestVehicle AS v
                            ON s.vehicle_id = v.vehicle_id
                        WHERE c.candidate_id = 224
                            AND s.session_id = 862
                            AND s.status = 'available'
                            AND s.start_time > TIMESTAMPTZ '2026-11-30 23:59:59+02'

                            -- Перевіряємо правило 10 днів після невдалого іспиту
                            AND NOT EXISTS (
                                SELECT *
                                FROM Reservation AS r
                                JOIN TestSession AS ts
                                    ON r.session_id = ts.session_id
                                JOIN ExamAttempt AS ea
                                    ON r.reservation_id = ea.reservation_id
                                WHERE r.candidate_id = c.candidate_id
                                    AND ea.result = 'failed'
                                    AND s.start_time::date < ts.start_time::date + 11
                            )

                            -- Перевіряємо місячний ліміт
                            AND (
                                SELECT COUNT(*)
                                FROM Reservation AS r
                                JOIN TestSession AS ts
                                    ON r.session_id = ts.session_id
                                WHERE r.candidate_id = c.candidate_id
                                    AND DATE_TRUNC('month', ts.start_time) =
                                        DATE_TRUNC('month', s.start_time)
                            ) < 4

                            -- Перевіряємо сумісність коробки передач
                            AND (
                                c.trained_transmission = 'manual'
                                OR v.transmission = 'automatic'
                            )

                            -- Перевіряємо конфлікт між активними бронюваннями
                            AND NOT EXISTS (
                                SELECT *
                                FROM Reservation AS r
                                JOIN TestSession AS ts
                                    ON r.session_id = ts.session_id
                                WHERE r.candidate_id = c.candidate_id
                                    AND r.status = 'active'
                                    AND ts.start_time > s.start_time - INTERVAL '10 days'
                                    AND ts.start_time < s.start_time + INTERVAL '10 days'
                            )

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

                    -- Записуємо зміни в історію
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


-- Перевіряємо, чи кандидат тепер має чотири бронювання на грудень
SELECT
    r.reservation_id,
    r.session_id,
    r.status,
    s.start_time
FROM Reservation AS r
JOIN TestSession AS s
    ON r.session_id = s.session_id
WHERE r.candidate_id = 224
    AND DATE_TRUNC('month', s.start_time) = DATE '2026-12-01'
ORDER BY s.start_time;

-- Перевіряємо, чи змінився статус слота 862
SELECT session_id, status
FROM TestSession
WHERE session_id = 862;

-- Скасовуємо четверте бронювання для ізоляції правила місячного ліміту
UPDATE Reservation
SET status = 'cancelled'
WHERE candidate_id = 224
    AND session_id = 862
    AND status = 'active'
RETURNING *;

-- Повертаємо слоту 862 статус available
UPDATE TestSession
SET status = 'available'
WHERE session_id = 862
RETURNING *;

-- Перевіряємо поточний стан бронювань
SELECT
    r.reservation_id,
    r.session_id,
    r.status,
    s.start_time
FROM Reservation AS r
JOIN TestSession AS s
    ON r.session_id = s.session_id
WHERE r.candidate_id = 224
    AND DATE_TRUNC('month', s.start_time) = DATE '2026-12-01'
ORDER BY s.start_time;

-- Перевіряємо можливість створення п'ятого бронювання
                    -- Блокуємо кандидата
                    SELECT candidate_id
                    FROM Candidate
                    WHERE candidate_id = 224
                    FOR UPDATE;

                    -- Блокуємо слот
                    SELECT session_id, status
                    FROM TestSession
                    WHERE session_id = 866
                    FOR UPDATE;

                    WITH new_reservation AS (
                        INSERT INTO Reservation (
                            candidate_id,
                            session_id,
                            status
                        )

                        -- Перевіряємо доступність слота
                        SELECT c.candidate_id, s.session_id, 'active'
                        FROM Candidate AS c
                        CROSS JOIN TestSession AS s
                        JOIN TestVehicle AS v
                            ON s.vehicle_id = v.vehicle_id
                        WHERE c.candidate_id = 224
                            AND s.session_id = 866
                            AND s.status = 'available'
                            AND s.start_time > TIMESTAMPTZ '2026-11-30 23:59:59+02'

                            -- Перевіряємо правило 10 днів після невдалого іспиту
                            AND NOT EXISTS (
                                SELECT *
                                FROM Reservation AS r
                                JOIN TestSession AS ts
                                    ON r.session_id = ts.session_id
                                JOIN ExamAttempt AS ea
                                    ON r.reservation_id = ea.reservation_id
                                WHERE r.candidate_id = c.candidate_id
                                    AND ea.result = 'failed'
                                    AND s.start_time::date < ts.start_time::date + 11
                            )

                            -- Перевіряємо місячний ліміт
                            AND (
                                SELECT COUNT(*)
                                FROM Reservation AS r
                                JOIN TestSession AS ts
                                    ON r.session_id = ts.session_id
                                WHERE r.candidate_id = c.candidate_id
                                    AND DATE_TRUNC('month', ts.start_time) =
                                        DATE_TRUNC('month', s.start_time)
                            ) < 4

                            -- Перевіряємо сумісність коробки передач
                            AND (
                                c.trained_transmission = 'manual'
                                OR v.transmission = 'automatic'
                            )

                            -- Перевіряємо конфлікт між активними бронюваннями
                            AND NOT EXISTS (
                                SELECT *
                                FROM Reservation AS r
                                JOIN TestSession AS ts
                                    ON r.session_id = ts.session_id
                                WHERE r.candidate_id = c.candidate_id
                                    AND r.status = 'active'
                                    AND ts.start_time > s.start_time - INTERVAL '10 days'
                                    AND ts.start_time < s.start_time + INTERVAL '10 days'
                            )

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

                    -- Записуємо зміни в історію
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

-- Перевіряємо кількість бронювань після спроби створити п'яте
SELECT
    r.reservation_id,
    r.session_id,
    r.status,
    s.start_time
FROM Reservation AS r
JOIN TestSession AS s
    ON r.session_id = s.session_id
WHERE r.candidate_id = 224
    AND DATE_TRUNC('month', s.start_time) = DATE '2026-12-01'
ORDER BY s.start_time;

-- Перевіряємо, чи залишився слот 866 доступним
SELECT session_id, status
FROM TestSession
WHERE session_id = 866;

-- Перевіряємо, що нове бронювання не створилося
SELECT *
FROM Reservation
WHERE candidate_id = 224
    AND session_id = 866;

-- Видаляємо тимчасові тестові дані
ROLLBACK;

-- Перевіряємо відновлення початкового стану
SELECT
    r.reservation_id,
    r.session_id,
    r.status,
    s.start_time
FROM Reservation AS r
JOIN TestSession AS s
    ON r.session_id = s.session_id
WHERE r.candidate_id = 224
ORDER BY s.start_time;

-- Перевіряємо відновлення статусів слотів
SELECT session_id, status
FROM TestSession
WHERE session_id IN (853, 854, 859, 862, 866)
ORDER BY session_id;