--Most frequent violations in routine inspections, with old and new codes 
--combined
WITH descriptions AS (
    SELECT violation_code, MIN(violation_description) AS description
    FROM violations
    GROUP BY violation_code
)
SELECT
    m.standard_code,
    d.description,
    COUNT(*) AS times_cited,
    ROUND(AVG(v.points), 1) AS avg_points
FROM violations v
JOIN inspections i ON v.serial_number = i.serial_number
JOIN violation_map m ON v.violation_code = m.violation_code
JOIN descriptions d ON m.standard_code = d.violation_code
WHERE i.is_routine
GROUP BY m.standard_code, d.description
ORDER BY times_cited DESC
LIMIT 15; 