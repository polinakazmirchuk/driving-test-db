-- ІНДЕКС
CREATE INDEX idx_reservation_candidate_status
ON Reservation (candidate_id, status);
