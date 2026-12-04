--Скільки загалом іспитів успішно склали кандидати на кожному маршруті?

SELECT
    ea.route_id,
    SUM(CASE WHEN ea.result = 'passed' THEN 1 ELSE 0 END) AS passed_exams
FROM ExamAttempt ea
JOIN Reservation r ON ea.reservation_id = r.reservation_id
GROUP BY ea.route_id;