-- Map every violation code to one standard
-- Old codes map to their new equivalent (number + 101)
-- everything else maps to itself

DROP TABLE IF EXISTS violation_map;

CREATE TABLE violation_map AS
WITH codes AS (
    SELECT DISTINCT violation_code FROM violations
)
SELECT
    c.violation_code,
    CASE
        WHEN c.violation_code ~ '^F0[0-9]{2}$'
        AND EXISTS (
            SELECT 1 FROM codes n
            WHERE n.violation_code = 'F' || 
            (SUBSTRING(c.violation_code, 2)::int + 101)
        )
        THEN 'F' || (SUBSTRING(c.violation_code, 2)::int + 101)
        ELSE c.violation_code
    END AS standard_code
FROM codes c;

ALTER TABLE violation_map ADD PRIMARY KEY (violation_code);


SELECT COUNT(*) AS total_codes,
        COUNT(*) FILTER (WHERE violation_code <> standard_code)
FROM violation_map;
