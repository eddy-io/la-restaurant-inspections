-- Rebuild from scratch each time
DROP TABLE IF EXISTS violations, inspections, facilities;

--1. Facilities: one row per facility, using its most recent details
CREATE TABLE facilities AS
SELECT DISTINCT ON (facility_id)
    facility_id,
    facility_name,
    facility_address,
    facility_city,
    facility_zip
FROM raw_inspections
ORDER BY facility_id, TO_DATE(activity_date, 'MM/DD/YYYY') DESC;

ALTER TABLE facilities ADD PRIMARY KEY (facility_id);

-- 2. Inspections: real types, routine flag, labeled grades
CREATE TABLE inspections AS
SELECT
    serial_number,
    facility_id,
    record_id,
    owner_id,
    owner_name,
    pe_description                              AS facility_type,
    TO_DATE(activity_date, 'MM/DD/YYYY')        AS inspection_date,
    service_description,
    service_description = 'ROUTINE INSPECTION'  AS is_routine,
    score::int                                 AS score,
    COALESCE(grade, 'Below 70')                AS grade,
    employee_id                                AS inspector_id
FROM raw_inspections;

ALTER TABLE inspections ADD PRIMARY KEY (serial_number);
ALTER TABLE inspections ADD FOREIGN KEY (facility_id) 
            REFERENCES facilities(facility_id);

-- 3. Violations:only those with a matching inspection
CREATE TABLE violations AS
SELECT
    v.serial_number,
    v.violation_code,
    v.violation_description,
    v.violation_status,
    v.points::numeric::int AS points
FROM raw_violations v
JOIN inspections i on v.serial_number = i.serial_number;

ALTER TABLE violations ADD FOREIGN KEY (serial_number) 
            REFERENCES inspections(serial_number);


---CHECK if points are fractional
--SELECT points, COUNT(*)
--FROM raw_violations
--GROUP BY points
--ORDER BY points;

SELECT 'facilities' AS table_name, COUNT(*) FROM facilities
UNION ALL SELECT 'inspections', COUNT(*) FROM inspections
UNION ALL SELECT 'violations', COUNT(*) FROM violations; 