--Який відсоток іспитів успішно складають кандидати на кожному маршруті?

SELECT
    ea.route_id,
    ROUND(
        AVG(CASE WHEN ea.result = 'passed' THEN 1.0 ELSE 0 END) * 100,
        2
    ) AS pass_rate_percentage
FROM ExamAttempt ea
JOIN Reservation r ON ea.reservation_id = r.reservation_id
WHERE ea.result IS NOT NULL
GROUP BY ea.route_id;