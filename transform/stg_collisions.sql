-- ============================================================================
-- NYC COLLISION DATA - COLLISIONS STAGING TABLE
-- Creates staging table with cleaned data for collisions data.
-- This staging table is later referenced by reporting tables for analytics.
-- ============================================================================


DROP TABLE IF EXISTS stg_collisions;

CREATE TABLE stg_collisions AS
SELECT
    -- Identifiers
    CAST(collision_id AS INTEGER) AS collision_id,
    
    -- Time Data
    CAST(crash_date AS DATE) AS crash_date,
    CAST(crash_time AS TIME) AS crash_time,
    -- Combine date/time into timestamp for easier analysis
    (CAST(crash_date AS DATE) + CAST(crash_time AS TIME)) AS crash_timestamp,
    
    -- Geographic Data
    TRIM(CAST(borough as TEXT)) AS borough,
    TRIM(CAST(zip_code as TEXT)) AS zip_code,
    CAST(latitude AS DECIMAL(9,6)) AS latitude,
    CAST(longitude AS DECIMAL(9,6)) AS longitude,
    location, -- Keeping as Text or Point depending on your Postgres setup
    
    -- Street Info
    TRIM(CAST(on_street_name as TEXT)) AS street_name, -- renamed for simplicty
    TRIM(CAST(off_street_name as TEXT)) AS cross_street_name, -- this field seems to be mislabeled in the source dataset
    TRIM(CAST(cross_street_name as TEXT)) AS street_address, -- this field also seems to be mislabeled in the source dataset
    
    -- Injury/Fatality Metrics
    CAST(number_of_persons_injured AS INTEGER) AS number_of_persons_injured,
    CAST(number_of_persons_killed AS INTEGER) AS number_of_persons_killed,
    CAST(number_of_pedestrians_injured AS INTEGER) AS number_of_pedestrians_injured,
    CAST(number_of_pedestrians_killed AS INTEGER) AS number_of_pedestrians_killed,
    CAST(number_of_cyclist_injured AS INTEGER) AS number_of_cyclist_injured,
    CAST(number_of_cyclist_killed AS INTEGER) AS number_of_cyclist_killed,
    CAST(number_of_motorist_injured AS INTEGER) AS number_of_motorist_injured,
    CAST(number_of_motorist_killed AS INTEGER) AS number_of_motorist_killed,
    
    -- Contributing Factors
    TRIM(CAST(contributing_factor_vehicle_1 AS TEXT)) AS contributing_factor_vehicle_1,
    TRIM(CAST(contributing_factor_vehicle_2 AS TEXT)) AS contributing_factor_vehicle_2,
    TRIM(CAST(contributing_factor_vehicle_3 AS TEXT)) AS contributing_factor_vehicle_3,
    TRIM(CAST(contributing_factor_vehicle_4 AS TEXT)) AS contributing_factor_vehicle_4,
    TRIM(CAST(contributing_factor_vehicle_5 AS TEXT)) AS contributing_factor_vehicle_5,
    
    -- Vehicle Types
    TRIM(CAST(vehicle_type_code1 AS TEXT)) AS vehicle_type_code_1, -- fixes field name to use proper snake case
    TRIM(CAST(vehicle_type_code2 AS TEXT)) AS vehicle_type_code_2, -- fixes field name to use proper snake case
    TRIM(CAST(vehicle_type_code_3 AS TEXT)) AS vehicle_type_code_3,
    TRIM(CAST(vehicle_type_code_4 AS TEXT)) AS vehicle_type_code_4,
    TRIM(CAST(vehicle_type_code_5 AS TEXT)) AS vehicle_type_code_5

FROM raw_collisions;