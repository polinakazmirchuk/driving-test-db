--Бізнес-питання: Скільки успішних іспитів провів кожен екзаменатор за останній період?

SELECT
    ts.examiner_id,
    COUNT(*) AS passed_exams
FROM TestSession ts
JOIN Reservation r ON ts.session_id = r.session_id
JOIN ExamAttempt ea ON r.reservation_id = ea.reservation_id
WHERE ea.result = 'passed'
  AND ts.start_time >= DATE '2026-11-30'
GROUP BY ts.examiner_id;