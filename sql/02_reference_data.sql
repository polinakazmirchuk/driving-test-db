SET search_path TO driving_test, public;

COPY ServiceCenter (center_id, name, address)
    FROM '/data/service_centers.csv' WITH (FORMAT csv, HEADER true);

COPY Examiner (examiner_id, center_id, full_name, phone)
    FROM '/data/examiners.csv' WITH (FORMAT csv, HEADER true);

COPY TestVehicle (vehicle_id, center_id, registration_number, brand, model)
    FROM '/data/test_vehicles.csv' WITH (FORMAT csv, HEADER true);

COPY Route (route_id, center_id, route_name, start_location, description, estimated_duration)
    FROM '/data/routes.csv' WITH (FORMAT csv, HEADER true);

SELECT setval(pg_get_serial_sequence('servicecenter', 'center_id'),   (SELECT max(center_id)  FROM ServiceCenter));
SELECT setval(pg_get_serial_sequence('examiner',      'examiner_id'), (SELECT max(examiner_id) FROM Examiner));
SELECT setval(pg_get_serial_sequence('testvehicle',   'vehicle_id'),  (SELECT max(vehicle_id)  FROM TestVehicle));
SELECT setval(pg_get_serial_sequence('route',         'route_id'),    (SELECT max(route_id)    FROM Route));
