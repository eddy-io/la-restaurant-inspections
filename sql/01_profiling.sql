-- Check 1: Each inspection should have a unique serial number.
SELECT serial_number, COUNT(*) AS times_appearing
FROM raw_inspections
GROUP BY serial_number
HAVING COUNT(*) > 1
LIMIT 10;


SELECT * FROM raw_inspections WHERE serial_number = 'PASTE_ONE_HERE';

-- Test query
SELECT COUNT(*) FROM raw_inspections;

-- Check 2: Violations whose serial_number has no matching inspection
SELECT COUNT(*) AS orphan_violations
FROM raw_violations V
LEFT JOIN raw_inspections i
    ON v.serial_number = i.serial_number
WHERE i.serial_number IS NULL;

-- Check 3: Inspect the date format
SELECT activity_date
FROM raw_inspections
LIMIT 5;

-- Check 4: Count missing values in key columns
SELECT
    COUNT(*)                      AS total_rows,
    COUNT(*) - COUNT(score)       AS missing_score,
    COUNT(*) - COUNT(grade)       AS missing_grade,
    COUNT(*) - COUNT(employee_id) AS missing_inspector
FROM raw_inspections;

-- Check 5a: Distribution of grades
SELECT grade, COUNT(*) AS inspections
FROM raw_inspections
GROUP BY grade
ORDER BY inspections DESC;

-- Check 5b: Types of Inspections 
SELECT service_description, COUNT(*) AS inspections
FROM raw_inspections
GROUP BY service_description
ORDER BY inspections DESC;

-- Check 6: What scores do the ungraded inspections have? 
SELECT MIN(score::int) AS min_score, MAX(score::int) AS max_score, COUNT(*)
FROM raw_inspections
WHERE grade IS NULL;

-- Check 7: Does every grade match its score range? 
SELECT grade, MIN(score::int) AS min_score, MAX(score::int) AS max_score
FROM raw_inspections
GROUP BY grade
ORDER BY grade;