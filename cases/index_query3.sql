-- Індекс

CREATE INDEX idx_attempt_status
ON ExamAttempt (attendance_status, reservation_id);
