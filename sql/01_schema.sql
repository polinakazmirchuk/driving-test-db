DROP SCHEMA IF EXISTS driving_test CASCADE;
CREATE SCHEMA driving_test;

ALTER DATABASE driving_test SET search_path TO driving_test, public;
ALTER DATABASE driving_test SET timezone TO 'Europe/Kyiv';
SET search_path TO driving_test, public;
SET timezone TO 'Europe/Kyiv';

CREATE TABLE ServiceCenter (
    center_id   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name        text NOT NULL UNIQUE,
    address     text NOT NULL
);

CREATE TABLE Candidate (
    candidate_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name    text NOT NULL,
    phone        text NOT NULL,
    email        text NOT NULL UNIQUE,
    trained_transmission text NOT NULL CHECK (trained_transmission IN ('automatic', 'manual'))
);

CREATE TABLE Examiner (
    examiner_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    center_id   integer NOT NULL REFERENCES ServiceCenter (center_id),
    full_name   text NOT NULL,
    phone       text
);

CREATE TABLE TestVehicle (
    vehicle_id          integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    center_id           integer NOT NULL REFERENCES ServiceCenter (center_id),
    registration_number text NOT NULL UNIQUE,
    brand               text NOT NULL,
    model               text NOT NULL,
    transmission        text NOT NULL CHECK (transmission IN ('automatic', 'manual'))
);

CREATE TABLE Route (
    route_id           integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    center_id          integer NOT NULL REFERENCES ServiceCenter (center_id),
    route_name         text NOT NULL,
    start_location     text NOT NULL,
    description        text,
    estimated_duration interval NOT NULL CHECK (estimated_duration >= interval '20 minutes')
);

CREATE TABLE TestSession (
    session_id  integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    center_id   integer NOT NULL REFERENCES ServiceCenter (center_id),
    examiner_id integer NOT NULL REFERENCES Examiner (examiner_id),
    vehicle_id  integer NOT NULL REFERENCES TestVehicle (vehicle_id),
    start_time  timestamptz NOT NULL,
    end_time    timestamptz NOT NULL,
    status      text NOT NULL DEFAULT 'available'
                CHECK (status IN ('available', 'booked', 'cancelled', 'completed')),
    CHECK (end_time > start_time)
);

CREATE TABLE Reservation (
    reservation_id      integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    candidate_id        integer NOT NULL REFERENCES Candidate (candidate_id),
    session_id          integer NOT NULL REFERENCES TestSession (session_id),
    status              text NOT NULL DEFAULT 'active'
                        CHECK (status IN ('active', 'cancelled', 'deleted', 'completed')),
    created_at          timestamptz NOT NULL DEFAULT now(),
    rescheduled_from_id integer UNIQUE REFERENCES Reservation (reservation_id)
);

CREATE UNIQUE INDEX one_active_reservation_per_session
    ON Reservation (session_id)
    WHERE status = 'active';

CREATE FUNCTION check_reservation_transmission()
RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    candidate_gearbox text;
    vehicle_gearbox   text;
BEGIN
    SELECT c.trained_transmission INTO candidate_gearbox
      FROM Candidate c
     WHERE c.candidate_id = NEW.candidate_id;

    SELECT v.transmission INTO vehicle_gearbox
      FROM TestSession s
      JOIN TestVehicle v ON v.vehicle_id = s.vehicle_id
     WHERE s.session_id = NEW.session_id;

    IF candidate_gearbox = 'automatic' AND vehicle_gearbox = 'manual' THEN
        RAISE EXCEPTION 'Candidate % was trained on an automatic gearbox and cannot take the exam on a manual vehicle (session %)',
            NEW.candidate_id, NEW.session_id;
    END IF;

    RETURN NEW;
END $$;

CREATE TRIGGER reservation_transmission_check
    BEFORE INSERT OR UPDATE OF candidate_id, session_id ON Reservation
    FOR EACH ROW
    EXECUTE FUNCTION check_reservation_transmission();

CREATE TABLE ReservationHistory (
    history_id     integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_id integer NOT NULL REFERENCES Reservation (reservation_id),
    old_status     text CHECK (old_status IN ('active', 'cancelled', 'deleted', 'completed')),
    new_status     text NOT NULL CHECK (new_status IN ('active', 'cancelled', 'deleted', 'completed')),
    changed_at     timestamptz NOT NULL DEFAULT now(),
    reason         text
);

CREATE TABLE ExamAttempt (
    attempt_id        integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_id    integer NOT NULL UNIQUE REFERENCES Reservation (reservation_id),
    route_id          integer REFERENCES Route (route_id),
    attendance_status text NOT NULL CHECK (attendance_status IN ('present', 'absent')),
    result            text CHECK (result IN ('passed', 'failed')),
    recorded_at       timestamptz NOT NULL DEFAULT now(),
    CHECK (
        (attendance_status = 'present' AND result IS NOT NULL AND route_id IS NOT NULL)
        OR
        (attendance_status = 'absent' AND result IS NULL AND route_id IS NULL)
    )
);
