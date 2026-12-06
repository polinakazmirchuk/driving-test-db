-- Переглядаємо кандидатів та тип коробки передач, на якій кожен із них навчався

SELECT candidate_id, full_name, trained_transmission
FROM Candidate
ORDER BY candidate_id;


-- Переглядаємо всі автомобілі та типи їхніх коробок передач

SELECT vehicle_id, transmission
FROM TestVehicle
ORDER BY vehicle_id;


-- Кандидат, який навчався на автоматі, бачить тільки доступні сесії з автоматичними автомобілями

SELECT
    c.candidate_id,
    c.full_name,
    c.trained_transmission,
    ts.session_id,
    ts.start_time,
    tv.vehicle_id,
    tv.transmission
FROM Candidate c
JOIN TestSession ts
    ON ts.status = 'available'
JOIN TestVehicle tv
    ON tv.vehicle_id = ts.vehicle_id
WHERE c.candidate_id = 150
  AND tv.transmission = 'automatic'
   AND ts.start_time > TIMESTAMP '2026-11-30 23:59:59'
ORDER BY ts.start_time;

-- Кандидат, який навчався на механіці, бачить доступні сесії з обома типами автомобілів

SELECT
    c.candidate_id,
    c.full_name,
    c.trained_transmission,
    ts.session_id,
    ts.start_time,
    tv.vehicle_id,
    tv.transmission
FROM Candidate c
JOIN TestSession ts
    ON ts.status = 'available'
JOIN TestVehicle tv
    ON tv.vehicle_id = ts.vehicle_id
WHERE c.candidate_id = 288
  AND tv.transmission IN ('manual', 'automatic')
  AND ts.start_time > TIMESTAMP '2026-11-30 23:59:59'
ORDER BY ts.start_time;