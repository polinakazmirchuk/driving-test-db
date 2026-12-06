-- ІНДЕКС
CREATE INDEX idx_reservation_candidate_status
ON Reservation (candidate_id, status);

-- Функція, що видаляє індекс
-- DROP INDEX IF EXISTS idx_reservation_candidate_status;