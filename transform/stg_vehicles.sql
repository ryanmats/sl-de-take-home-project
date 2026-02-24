-- ============================================================================
-- NYC COLLISION DATA - VEHICLES STAGING TABLE
-- Creates staging table with cleaned data for vehicles data.
-- This staging table is later referenced by reporting tables for analytics.
-- ============================================================================


DROP TABLE IF EXISTS stg_vehicles;

CREATE TABLE stg_vehicles AS
SELECT
    -- Identifiers
    CAST(unique_id AS INTEGER) AS unique_id,
    CAST(collision_id AS INTEGER) AS collision_id,
    TRIM(CAST(vehicle_id AS TEXT)) AS vehicle_id,

    -- Time Data
    CAST(crash_date AS DATE) AS crash_date,
    CAST(crash_time AS TIME) AS crash_time,
    -- Combine date/time into timestamp for easier analysis
    (CAST(crash_date AS DATE) + CAST(crash_time AS TIME)) AS crash_timestamp,

    -- Vehicle Attributes
    TRIM(CAST(state_registration AS TEXT)) as state_registration,
    TRIM(CAST(vehicle_type AS TEXT)) as vehicle_type,
    TRIM(CAST(vehicle_make AS TEXT)) as vehicle_make,

    -- It seems like vehicle_model is no longer a field in the dataset. Uncomment this line below if it comes back!
    -- TRIM(CAST(vehicle_model AS TEXT)) as vehicle_model,

    -- Cleaning Vehicle Year: filter out impossible years
    CASE
        WHEN CAST(vehicle_year AS INTEGER) BETWEEN 1900 and 2025 THEN CAST(vehicle_year AS INTEGER)
        ELSE NULL
    END as vehicle_year,

    -- Driver Demographics
    CASE
        WHEN TRIM(CAST(driver_sex AS TEXT)) IN ('M', 'F') THEN TRIM(CAST(driver_sex AS TEXT))
        ELSE NULL -- Here I am assuming that 'U' stands for Unspecified, and should thus be treated as NULL
    END AS driver_sex,
    TRIM(CAST(driver_license_status AS TEXT)) as driver_license_status,
    TRIM(CAST(driver_license_jurisdiction AS TEXT)) as driver_license_jurisdiction,

    -- Crash Details
    TRIM(CAST(travel_direction AS TEXT)) as travel_direction,
    -- Clean Vehicle Occupants: filter out implausible values
    CASE
        WHEN CAST(vehicle_occupants AS INTEGER) BETWEEN 0 and 100 THEN CAST(vehicle_occupants AS INTEGER)
        ELSE NULL
    END as vehicle_occupants,
    TRIM(CAST(pre_crash AS TEXT)) as pre_crash_action,
    TRIM(CAST(point_of_impact AS TEXT)) as point_of_impact,

    -- Damage Data
    TRIM(CAST(vehicle_damage AS TEXT)) as vehicle_damage,
    TRIM(CAST(vehicle_damage_1 AS TEXT)) as vehicle_damage_1,
    TRIM(CAST(vehicle_damage_2 AS TEXT)) as vehicle_damage_2,
    TRIM(CAST(vehicle_damage_3 AS TEXT)) as vehicle_damage_3,
    CASE
        WHEN TRIM(CAST(public_property_damage AS TEXT)) = 'Yes' THEN True
        WHEN TRIM(CAST(public_property_damage AS TEXT)) = 'No' THEN False
        ELSE NULL
    END as public_property_damage,
    TRIM(CAST(public_property_damage_type AS TEXT)) as public_property_damage_type,

    -- Contributing Factors Data
    TRIM(CAST(contributing_factor_1 AS TEXT)) as contributing_factor_1,
    TRIM(CAST(contributing_factor_2 AS TEXT)) as contributing_factor_2

FROM raw_collision_vehicles;