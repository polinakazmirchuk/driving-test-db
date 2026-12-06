-- про всяк випадок, бо 01 і 02 запускаються одразу разом
SET search_path TO driving_test, public;
SET timezone TO 'Europe/Kyiv';

COPY ServiceCenter (center_id, name, address)
    FROM '/data/service_centers.csv' WITH (FORMAT csv, HEADER true);

COPY Examiner (examiner_id, center_id, full_name, phone)
    FROM '/data/examiners.csv' WITH (FORMAT csv, HEADER true);

COPY TestVehicle (vehicle_id, center_id, registration_number, brand, model, transmission)
    FROM '/data/test_vehicles.csv' WITH (FORMAT csv, HEADER true);

COPY Route (route_id, center_id, route_name, start_location, description, estimated_duration)
    FROM '/data/routes.csv' WITH (FORMAT csv, HEADER true);

COPY Candidate (candidate_id, full_name, phone, email, trained_transmission)
    FROM '/data/candidates.csv' WITH (FORMAT csv, HEADER true);

COPY TestSession (session_id, center_id, examiner_id, vehicle_id, start_time, end_time, status)
    FROM '/data/test_sessions.csv' WITH (FORMAT csv, HEADER true);

COPY Reservation (reservation_id, candidate_id, session_id, status, created_at)
    FROM '/data/reservations.csv' WITH (FORMAT csv, HEADER true);

COPY ReservationHistory (history_id, reservation_id, old_status, new_status, changed_at, reason)
    FROM '/data/reservation_history.csv' WITH (FORMAT csv, HEADER true);

COPY ExamAttempt (attempt_id, reservation_id, route_id, attendance_status, result, recorded_at)
    FROM '/data/exam_attempts.csv' WITH (FORMAT csv, HEADER true);

SELECT setval(pg_get_serial_sequence('servicecenter',      'center_id'),      (SELECT max(center_id)      FROM ServiceCenter));
SELECT setval(pg_get_serial_sequence('examiner',           'examiner_id'),    (SELECT max(examiner_id)    FROM Examiner));
SELECT setval(pg_get_serial_sequence('testvehicle',        'vehicle_id'),     (SELECT max(vehicle_id)     FROM TestVehicle));
SELECT setval(pg_get_serial_sequence('route',              'route_id'),       (SELECT max(route_id)       FROM Route));
SELECT setval(pg_get_serial_sequence('candidate',          'candidate_id'),   (SELECT max(candidate_id)   FROM Candidate));
SELECT setval(pg_get_serial_sequence('testsession',        'session_id'),     (SELECT max(session_id)     FROM TestSession));
SELECT setval(pg_get_serial_sequence('reservation',        'reservation_id'), (SELECT max(reservation_id) FROM Reservation));
SELECT setval(pg_get_serial_sequence('reservationhistory', 'history_id'),     (SELECT max(history_id)     FROM ReservationHistory));
SELECT setval(pg_get_serial_sequence('examattempt',        'attempt_id'),     (SELECT max(attempt_id)     FROM ExamAttempt));
