-- ============================================================================
-- NYC COLLISION DATA - PERSONS STAGING TABLE
-- Creates staging table with cleaned data for persons data.
-- This staging table is later referenced by reporting tables for analytics.
-- ============================================================================


DROP TABLE IF EXISTS stg_persons;

CREATE TABLE stg_persons AS
SELECT
    -- Identifiers
    CAST(unique_id AS INTEGER) AS unique_id,
    CAST(collision_id AS INTEGER) AS collision_id,
    TRIM(CAST(vehicle_id AS TEXT)) AS vehicle_id,
    TRIM(CAST(person_id AS TEXT)) AS person_id,

    -- Time Data
    CAST(crash_date AS DATE) AS crash_date,
    CAST(crash_time AS TIME) AS crash_time,
    -- Combine date/time into timestamp for easier analysis
    (CAST(crash_date AS DATE) + CAST(crash_time AS TIME)) AS crash_timestamp,

    -- Person Data
    TRIM(CAST(person_type AS TEXT)) AS person_type,
    CASE
        WHEN TRIM(CAST(person_sex AS TEXT)) IN ('M', 'F') THEN TRIM(CAST(person_sex AS TEXT))
        ELSE NULL -- Here I am assuming that 'U' stands for Unspecified, and should thus be treated as NULL
    END AS person_sex,
    -- Remove impossible ages
    CASE
        WHEN CAST(person_age AS INTEGER) BETWEEN 0 AND 125 THEN CAST(person_age AS INTEGER)
        ELSE NULL
    END as person_age,
    -- Age Brackets
    CASE
        WHEN CAST(person_age AS INTEGER) < 0 THEN 'Unknown'
        WHEN CAST(person_age AS INTEGER) BETWEEN 0 AND 9 THEN '0 to 9'
        WHEN CAST(person_age AS INTEGER) BETWEEN 10 AND 19 THEN '10 to 19'
        WHEN CAST(person_age AS INTEGER) BETWEEN 20 AND 29 THEN '20 to 29'
        WHEN CAST(person_age AS INTEGER) BETWEEN 30 AND 39 THEN '30 to 39'
        WHEN CAST(person_age AS INTEGER) BETWEEN 40 AND 49 THEN '40 to 49'
        WHEN CAST(person_age AS INTEGER) BETWEEN 50 AND 59 THEN '50 to 59'
        WHEN CAST(person_age AS INTEGER) BETWEEN 60 AND 69 THEN '60 to 69'
        WHEN CAST(person_age AS INTEGER) BETWEEN 70 AND 79 THEN '70 to 79'
        WHEN CAST(person_age AS INTEGER) BETWEEN 80 AND 125 THEN '80 And Up'
        ELSE 'Unknown'
    END as person_age_bracket,

    -- Injury Data
    TRIM(CAST(person_injury AS TEXT)) AS person_injury,
    TRIM(CAST(ejection AS TEXT)) as ejection,
    TRIM(CAST(emotional_status AS TEXT)) as emotional_status,
    TRIM(CAST(bodily_injury AS TEXT)) as bodily_injury,
    TRIM(CAST(complaint AS TEXT)) as complaint,

    -- Situational Data
    TRIM(CAST(position_in_vehicle AS TEXT)) as position_in_vehicle,
    TRIM(CAST(safety_equipment AS TEXT)) as safety_equipment,
    TRIM(CAST(ped_location AS TEXT)) as ped_location,
    TRIM(CAST(ped_action AS TEXT)) as ped_action,
    TRIM(CAST(ped_role AS TEXT)) as ped_role,

    -- Contributing Factors Data
    TRIM(CAST(contributing_factor_1 AS TEXT)) as contributing_factor_1,
    TRIM(CAST(contributing_factor_2 AS TEXT)) as contributing_factor_2

FROM raw_collision_persons;