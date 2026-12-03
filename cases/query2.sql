--Бізнес-питання: Скільки успішних іспитів провів кожен екзаменатор за останній рік?

SELECT
    ts.examiner_id,
    COUNT(*) AS passed_exams
FROM TestSession ts
JOIN Reservation r ON ts.session_id = r.session_id
JOIN ExamAttempt ea ON r.reservation_id = ea.reservation_id
WHERE ea.result = 'passed'
  AND ts.start_time >= CURRENT_DATE - INTERVAL '1 year'
GROUP BY ts.examiner_id;