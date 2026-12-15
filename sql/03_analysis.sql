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

-- Which violations cost restaurants the most points overall? 
WITH descriptions AS (
    SELECT violation_code, MIN(violation_description) AS description
    FROM violations
    GROUP BY violation_code
)
SELECT
    m.standard_code,
    d.description,
    COUNT(*)      AS times_cited,
    SUM(v.points) AS total_points_deducted,
    ROUND(100.0 * SUM(v.points) / SUM(SUM(v.points)) OVER (), 1) 
        AS pct_of_all_points

FROM violations v
JOIN inspections i   ON v.serial_number = i.serial_number
JOIN violation_map m ON v.violation_code = m.violation_code
JOIN descriptions d  ON m.standard_code = d.violation_code
WHERE i.is_routine
GROUP BY m.standard_code, d.description
ORDER BY total_points_deducted DESC
LIMIT 15;

-- Average routine inspection score by city (cities with 200+ inspections)
SELECT
    f.facility_city,
    COUNT(*)                                   AS inspections,
    ROUND(AVG(i.score), 1)                     AS avg_score,
    ROUND(100.0 * AVG((i.grade <> 'A')::int), 1) AS pct_below_a
FROM inspections i
JOIN facilities f ON i.facility_id = f.facility_id
WHERE i.is_routine
GROUP BY f.facility_city
HAVING COUNT(*) >= 200
ORDER BY avg_score ASC
LIMIT 20;

-- How much do inspectors differ? (inspectors with 300+ routine inspections)
SELECT
    i.inspector_id,
    COUNT(*)                                     AS inspections,
    COUNT(DISTINCT f.facility_city)              AS cities_covered,
    ROUND(AVG(i.score), 1)                       AS avg_score,
    ROUND(100.0 * AVG((i.grade <> 'A')::int), 1) AS pct_below_a
FROM inspections i
JOIN facilities f ON i.facility_id = f.facility_id
WHERE i.is_routine
GROUP BY i.inspector_id
HAVING COUNT(*) >= 300
ORDER BY pct_below_a DESC;

-- Summary of how inspectors differ
WITH inspector_stats AS (
    SELECT
    i.inspector_id,
    COUNT(*)                                     AS inspections,
    COUNT(DISTINCT f.facility_city)              AS cities_covered,
    100.0 * AVG((i.grade <> 'A')::int)           AS pct_below_a
    FROM inspections i
    JOIN facilities f ON i.facility_id = f.facility_id
    WHERE i.is_routine
    GROUP BY i.inspector_id
    HAVING COUNT(*) >= 300
)
SELECT
    COUNT(*)                                                    AS inspectors,
    ROUND(MIN(pct_below_a), 1)                                     AS min_pct,
    ROUND(PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY pct_below_a)::numeric, 1)
                                AS p25,
    ROUND(PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY pct_below_a)::numeric, 1)
                                AS median,
    ROUND(PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY pct_below_a)::numeric, 1)
                                AS p75,
    ROUND(MAX(pct_below_a), 1)                                      AS max_pct,
    ROUND(AVG(cities_covered), 1)                         AS avg_cities_covered
FROM inspector_stats;

-- The 10 strictest inspectors and the 3 cities each inspects most
WITH strict AS (
    SELECT inspector_id, COUNT(*) AS inspections,
         100.0 * AVG((grade <> 'A')::int) AS pct_below_a
    FROM inspections
    WHERE is_routine
    GROUP BY inspector_id
    HAVING COUNT(*) >= 300
    ORDER BY pct_below_a DESC
    LIMIT 10
),
inspector_cities AS (
    SELECT i.inspector_id, f.facility_city, COUNT(*) AS n,
        ROW_NUMBER() OVER (PARTITION BY i.inspector_id ORDER BY COUNT(*) DESC) AS rn
    FROM inspections i
    JOIN facilities f ON i.facility_id = f.facility_id
    WHERE i.is_routine
    GROUP BY i.inspector_id, f.facility_city
)
SELECT
    s.inspector_id,
    s.inspections,
    ROUND(s.pct_below_a, 1) AS pct_below_a,
    STRING_AGG(c.facility_city || ' (' || c.n || ')', ', ' ORDER BY c.n DESC) 
    AS top_cities

FROM strict s
JOIN inspector_cities c ON s.inspector_id = c.inspector_id AND c.rn <= 3
GROUP BY s.inspector_id, s.inspections, s.pct_below_a
ORDER BY s.pct_below_a DESC;

-- How each inspector scores restaurants compared to those restaurants' usual score
WITH facility_avg AS (
    ADD SELECT facility_id,
        AVG(score) AS avg_score,
        COUNT(DISTINCT inspector_id) AS inspectors_seen
    FROM inspections
    WHERE is_routine
    GROUP BY facility_id
    HAVING COUNT(DISTINCT inspector_id) >= 2
)
SELECT
    i.inspector_id,
    COUNT(*) AS inspections,
    ROUND(AVG(i.score - fa.avg_score), 2) AS avg_vs_facility_norm
FROM inspections i
JOIN facility_avg fa ON i.facility_id = fa.facility_id
WHERE i.is_routine
GROUP BY i.inspector_id
HAVING COUNT(*) >= 200
ORDER BY avg_vs_facility_norm ASC
LIMIT 15;