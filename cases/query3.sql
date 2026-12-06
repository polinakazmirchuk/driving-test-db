--Бізнес-питання: Скільки кандидатів не з'явилися на іспит до кожного екзаменатора протягом останнього періоду?

SELECT
    ts.examiner_id,
    COUNT(*) AS total_absences
FROM ExamAttempt ea
JOIN Reservation r ON ea.reservation_id = r.reservation_id
JOIN TestSession ts ON r.session_id = ts.session_id
WHERE ea.attendance_status = 'absent'
  AND ts.start_time >= DATE '2026-11-30'
GROUP BY ts.examiner_id
ORDER BY total_absences DESC;

-- Індекс

CREATE INDEX idx_attempt_status
ON ExamAttempt (attendance_status, reservation_id);