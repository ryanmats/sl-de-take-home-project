-- ============================================================================
-- NYC COLLISION DATA TRANSFORMATIONS
-- Creates analytical tables from raw collision, vehicle, and person data
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. COLLISION SUMMARY - Basic top-level aggregations for 2024
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS reporting_collision_summary;
CREATE TABLE reporting_collision_summary AS
SELECT
    COUNT(*) AS total_collisions,
    SUM(CASE WHEN number_of_persons_injured > 0 THEN 1 ELSE 0 END) AS injury_collisions,
    SUM(CASE WHEN number_of_persons_killed  > 0 THEN 1 ELSE 0 END) AS fatal_collisions,
    SUM(number_of_persons_injured) AS total_persons_injured,
    SUM(number_of_persons_killed) AS total_persons_killed,
    SUM(number_of_pedestrians_injured) AS pedestrians_injured,
    SUM(number_of_pedestrians_killed) AS pedestrians_killed,
    SUM(number_of_cyclist_injured) AS cyclists_injured,
    SUM(number_of_cyclist_killed) AS cyclists_killed,
    SUM(number_of_motorist_injured) AS motorists_injured,
    SUM(number_of_motorist_killed) AS motorists_killed
FROM stg_collisions;


-- ----------------------------------------------------------------------------
-- 2. Geographic Analysis - Collisions by Borough
--    Incident summary by Borough
-- ----------------------------------------------------------------------------

DROP TABLE IF EXISTS reporting_collisions_by_borough;
CREATE TABLE reporting_collisions_by_borough AS
SELECT
    borough,
    COUNT(*) as borough_count
FROM stg_collisions
GROUP BY borough
ORDER BY borough_count DESC;

-- ----------------------------------------------------------------------------
-- 3. Temporal Patterns - When Do Collisions Happen?
--    Are there days or times where incidents happen more frequently
-- ----------------------------------------------------------------------------

DROP TABLE IF EXISTS reporting_collisions_by_day;
CREATE TABLE reporting_collisions_by_day AS
SELECT
    TRIM(TO_CHAR(crash_date, 'Day')) as day_of_week,
    COUNT(*) as day_of_week_count
FROM stg_collisions
GROUP BY TRIM(TO_CHAR(crash_date, 'Day'))
ORDER BY day_of_week_count DESC;



DROP TABLE IF EXISTS reporting_collisions_by_hour;
CREATE TABLE reporting_collisions_by_hour AS
SELECT
    EXTRACT(HOUR FROM crash_time) AS hour,
    COUNT(*) as hour_count
FROM stg_collisions
GROUP BY EXTRACT(HOUR FROM crash_time)
ORDER BY hour_count DESC;

-- ----------------------------------------------------------------------------
-- 4. Demographics - Who is Most Likely?
--    Does sex, age, or person type factor in to vulnerability or likelihood of being involved?
-- ----------------------------------------------------------------------------

-- Sex
DROP TABLE IF EXISTS reporting_collisions_by_sex;
CREATE TABLE reporting_collisions_by_sex AS
SELECT
    stg_persons.person_sex as person_sex,
    COUNT(DISTINCT stg_persons.person_id) as num_persons,
    ROUND((COUNT(DISTINCT stg_persons.person_id) * 100.0) / SUM(COUNT(DISTINCT stg_persons.person_id)) OVER(), 2) AS percentage_of_total,
    stg_demographics_sex.percentage as percentage_of_population
FROM stg_persons
LEFT JOIN stg_demographics_sex ON stg_persons.person_sex = stg_demographics_sex.sex
WHERE stg_persons.person_sex IN ('M', 'F')
GROUP BY stg_persons.person_sex, stg_demographics_sex.percentage;

-- Age Brackets
DROP TABLE IF EXISTS reporting_collisions_by_age_bracket;
CREATE TABLE reporting_collisions_by_age_bracket AS
SELECT
    stg_persons.person_age_bracket,
    COUNT(DISTINCT stg_persons.person_id) as num_persons,
    ROUND((COUNT(DISTINCT stg_persons.person_id) * 100.0) / SUM(COUNT(DISTINCT stg_persons.person_id)) OVER(), 2) AS percentage_of_total,
    stg_demographics_age_bracket.percentage as percentage_of_population
FROM stg_persons
LEFT JOIN stg_demographics_age_bracket ON stg_persons.person_age_bracket = stg_demographics_age_bracket.age_bracket
WHERE person_age_bracket != 'Unknown'
GROUP BY stg_persons.person_age_bracket, stg_demographics_age_bracket.percentage;

-- Person Type
DROP TABLE IF EXISTS reporting_collisions_by_person_type;
CREATE TABLE reporting_collisions_by_person_type AS
SELECT
    person_type,
    count(DISTINCT person_id) as num_persons
FROM stg_persons
GROUP BY person_type
ORDER BY num_persons DESC;

-- ----------------------------------------------------------------------------
-- 5. Vehicle Analysis - Vehicle Types and Safety
--    What vehicle types are more than likely to be in a crash and are there vehicles safer than others?
-- ----------------------------------------------------------------------------

-- Note: Safety rates analysis could be extended more. For injuries/deaths per collision, we might want to
-- also look at the vehicle types / models for the other vehicles involved in the accident and do more advanced
-- correlation analysis. This could be a huge data science project.

-- Vehicle Type
DROP TABLE IF EXISTS reporting_collisions_by_vehicle_type;
CREATE TABLE reporting_collisions_by_vehicle_type AS
SELECT
    vehicle_type,
    COUNT(*) as count
FROM stg_vehicles
GROUP BY vehicle_type
ORDER BY count DESC;

-- Vehicle Make
DROP TABLE IF EXISTS reporting_collisions_by_vehicle_make;
CREATE TABLE reporting_collisions_by_vehicle_make AS
SELECT
    vehicle_make,
    COUNT(*) as count
FROM stg_vehicles
GROUP BY vehicle_make
ORDER BY count DESC;

-- Safety By Vehicle Type
DROP TABLE IF EXISTS reporting_vehicle_safety;
CREATE TABLE reporting_vehicle_safety AS

-- Get # of persons killed/injured in a collision involving a given vehicle.
WITH vehicle_stats AS (
    SELECT
        v.vehicle_type,
        v.collision_id,
        -- We use MAX because these values are same for the whole crash
        c.number_of_persons_killed,
        c.number_of_persons_injured
    FROM stg_vehicles v
    JOIN stg_collisions c ON v.collision_id = c.collision_id
    WHERE v.vehicle_type IS NOT NULL
),

-- Get # of occupants across all vehicles involved in a given accident.
occupancy_stats AS (
    SELECT
        collision_id,
        SUM(COALESCE(vehicle_occupants, 0)) AS crash_occupants
    FROM stg_vehicles
    GROUP BY collision_id
)

-- For each vehicle type, calculate injury/death rates per collision and per occupant.
SELECT
    vs.vehicle_type,
    COUNT(DISTINCT vs.collision_id) AS total_collisions,
    SUM(vs.number_of_persons_killed) AS total_killed,
    SUM(vs.number_of_persons_injured) AS total_injured,
    SUM(os.crash_occupants) AS total_occupants_all_involved_vehicles,

    -- Injury/Death per Collision (Using NULLIF to prevent division by zero)
    ROUND(CAST(SUM(vs.number_of_persons_injured) AS DECIMAL) / NULLIF(COUNT(DISTINCT vs.collision_id), 0), 4) AS injury_rate_per_collision,
    ROUND(CAST(SUM(vs.number_of_persons_killed) AS DECIMAL) / NULLIF(COUNT(DISTINCT vs.collision_id), 0), 4) AS fatality_rate_per_collision,
    
    -- Injury/Death per Occupant (Using NULLIF to prevent division by zero)
    ROUND(CAST(SUM(vs.number_of_persons_injured) AS DECIMAL) / NULLIF(SUM(os.crash_occupants), 0), 4) AS injury_rate_per_occupant,
    ROUND(CAST(SUM(vs.number_of_persons_killed) AS DECIMAL) / NULLIF(SUM(os.crash_occupants), 0), 4) AS fatality_rate_per_occupant
FROM vehicle_stats vs
LEFT JOIN occupancy_stats os ON vs.collision_id = os.collision_id
GROUP BY vs.vehicle_type
HAVING COUNT(DISTINCT vs.collision_id) > 100
ORDER BY fatality_rate_per_occupant DESC;


-- ----------------------------------------------------------------------------
-- 6. Safety Equipment Analysis - Does It Save Lives?
--    Does safety equipemnt make a difference?
-- ----------------------------------------------------------------------------

-- Does wearing a lap belt and/or harness reduce injury/fatality rates for people in sedans?
DROP TABLE IF EXISTS reporting_safety_equipment_sedans;
CREATE TABLE reporting_safety_equipment_sedans AS
SELECT
    CASE
        WHEN p.safety_equipment LIKE '%Lap Belt%' OR p.safety_equipment LIKE '%Harness%' THEN 'Lap Belt and/or Harness'
        ELSE 'Lap Belt/Harness Status Unknown'
    END AS lap_belt_harness_status,
    COUNT(*) as total_involved,
    SUM(CASE WHEN p.person_injury='Injured' THEN 1 ELSE 0 END) as total_injured,
    SUM(CASE WHEN p.person_injury='Killed' THEN 1 ELSE 0 END) as total_killed,
    ROUND(100.0 * SUM(CASE WHEN p.person_injury='Injured' THEN 1 ELSE 0 END) / COUNT(*), 2) AS injury_rate_pct,
    ROUND(100.0 * SUM(CASE WHEN p.person_injury='Killed' THEN 1 ELSE 0 END) / COUNT(*), 2) AS killed_rate_pct
FROM stg_persons p
LEFT JOIN stg_vehicles v on CAST(p.vehicle_id AS INTEGER) = v.unique_id
WHERE p.person_type='Occupant' and v.vehicle_type='Sedan'
GROUP BY lap_belt_harness_status;

-- Do collisions with injuries/deaths have more unknown values for safety equipment?
-- I wanted to look at this because there are a HUGE number of datapoints that have NULL or blank values for 
-- safety equipment.
-- I Only look at sedans here for simplicity.
-- I believe there may be a selection bias effect at play here: more severe collisions that
-- result in injuries/fatalities may result in more detailed notes about the accident including safety equipment.
-- This may result in data suggesting (incorrectly) that safety equipment is not effective.
DROP TABLE IF EXISTS reporting_safety_equipment_reporting_status_by_collision_severity;
CREATE TABLE reporting_safety_equipment_reporting_status_by_collision_severity AS
SELECT
    CASE
        WHEN c.number_of_persons_killed > 0 OR c.number_of_persons_injured > 0 THEN 'Injuries/Fatalities Reported'
        ELSE 'No Injuries/Fatalities'
    END AS collision_severity,
    -- Count as "Reported" only if it's not null, not empty, and not 'UNKNOWN'
    SUM(CASE 
        WHEN p.safety_equipment IS NULL OR TRIM(p.safety_equipment) = '' OR UPPER(p.safety_equipment) = 'UNKNOWN' 
        THEN 0 ELSE 1 END) as safety_equipment_reported,
    COUNT(*) as total_involved,
    ROUND(100.0 * SUM(CASE 
        WHEN p.safety_equipment IS NULL OR TRIM(p.safety_equipment) = '' OR UPPER(p.safety_equipment) = 'UNKNOWN' 
        THEN 0 ELSE 1 END) / NULLIF(COUNT(*), 0), 2) AS safety_equipment_reporting_pct
FROM stg_persons p
LEFT JOIN stg_collisions c on p.collision_id = c.collision_id
LEFT JOIN stg_vehicles v on CAST(p.vehicle_id AS INTEGER) = v.unique_id
WHERE p.person_type='Occupant' and v.vehicle_type='Sedan'
GROUP BY collision_severity;


-- Does wearing a helmet reduce injury/fatality rates for bicyclists?
DROP TABLE IF EXISTS reporting_safety_equipment_bikers;
CREATE TABLE reporting_safety_equipment_bikers AS
SELECT
    CASE
        WHEN safety_equipment IN ('Helmet Only (In-Line Skater/Bicyclist)', 'Helmet/Other (In-Line Skater/Bicyclist)', 'Helmet (Motorcycle Only)') THEN 'Helmet'
        ELSE 'Helmet Status Unknown'
    END AS helmet_status,
    COUNT(*) as total_involved,
    SUM(CASE WHEN person_injury='Injured' THEN 1 ELSE 0 END) as total_injured,
    SUM(CASE WHEN person_injury='Killed' THEN 1 ELSE 0 END) as total_killed,
    ROUND(100.0 * SUM(CASE WHEN person_injury='Injured' THEN 1 ELSE 0 END) / COUNT(*), 2) AS injury_rate_pct,
    ROUND(100.0 * SUM(CASE WHEN person_injury='Killed' THEN 1 ELSE 0 END) / COUNT(*), 2) AS killed_rate_pct
FROM stg_persons
WHERE person_type='Bicyclist'
GROUP BY helmet_status;


-- ----------------------------------------------------------------------------
-- 7. Contributing Factors - What Causes Collisions?
-- ----------------------------------------------------------------------------

-- Create staging table with one row per collison per contributing factor. This allows us to properly examine
-- situations where there were multiple contributing factors to a collision. Filter out Unspecified/Unknown factors.
DROP TABLE IF EXISTS stg_contributing_factors;
CREATE TABLE stg_contributing_factors AS
SELECT 
    collision_id,
    TRIM(UPPER(factor)) AS factor,
    CASE 
        WHEN number_of_persons_injured > 0 THEN TRUE
        ELSE FALSE 
    END AS is_injury_collision,
    CASE 
        WHEN number_of_persons_killed > 0 THEN TRUE
        ELSE FALSE 
    END AS is_fatality_collision
FROM stg_collisions,
LATERAL (VALUES 
    (contributing_factor_vehicle_1),
    (contributing_factor_vehicle_2),
    (contributing_factor_vehicle_3),
    (contributing_factor_vehicle_4),
    (contributing_factor_vehicle_5)
) AS v(factor)
WHERE factor IS NOT NULL 
  AND factor NOT IN ('Unspecified', 'UNKNOWN', '')
ORDER BY collision_id;


-- How many collisions were caused (in part or in full) by certain *categories* of factors?
-- And which *categories* of factors are most likely to cause injuries and fatalities?
DROP TABLE IF EXISTS reporting_contributing_factors_categorized;
CREATE TABLE reporting_contributing_factors_categorized AS
SELECT 
    CASE

        -- Categorize contributing factors into several major buckets
        WHEN factor IN ('DRIVER INATTENTION/DISTRACTION', 'PASSENGER DISTRACTION', 'CELL PHONE (HAND-HELD)', 'CELL PHONE (HANDS-FREE)', 'TEXTING', 'EATING OR DRINKING', 'USING ON BOARD NAVIGATION DEVICE', 'OUTSIDE CAR DISTRACTION') THEN 'Driver Inattention'
        WHEN factor IN ('FAILURE TO YIELD RIGHT-OF-WAY', 'FOLLOWING TOO CLOSELY', 'PASSING OR LANE USAGE IMPROPER', 'BACKING UNSAFELY', 'TURNING IMPROPERLY', 'UNSAFE LANE CHANGING', 'PASSING TOO CLOSELY', 'FAILURE TO KEEP RIGHT') THEN 'Dangerous Maneuvers'
        WHEN factor IN ('UNSAFE SPEED', 'AGGRESSIVE DRIVING/ROAD RAGE', 'TRAFFIC CONTROL DISREGARDED') THEN 'Aggressive/Reckless Driving'
        WHEN factor IN ('ALCOHOL INVOLVEMENT', 'DRUGS (ILLEGAL)', 'FELL ASLEEP', 'FATIGUED/DROWSY', 'ILLNES', 'LOST CONSCIOUSNESS', 'PRESCRIPTION MEDICATION', 'PHYSICAL DISABILITY') THEN 'Impairment & Fatigue'
        WHEN factor IN ('PAVEMENT SLIPPERY', 'VIEW OBSTRUCTED/LIMITED', 'GLARE', 'OBSTRUCTION/DEBRIS', 'ANIMALS ACTION', 'PAVEMENT DEFECTIVE') THEN 'Environmental/Road Conditions'
        WHEN factor IN ('BRAKES DEFECTIVE', 'STEERING FAILURE', 'TIRE FAILURE/INADEQUATE', 'ACCELERATOR DEFECTIVE', 'HEADLIGHTS DEFECTIVE', 'OTHER LIGHTING DEFECTS') THEN 'Vehicle Mechanical Failure'

        -- Keep individual contributing factors that are hard to categorize
        WHEN factor = 'OTHER VEHICULAR' THEN 'Other Vehicular' -- standardizing casing
        when factor = 'DRIVER INEXPERIENCE' THEN 'Driver Inexperience' -- standardizing casing
        when factor = 'PEDESTRIAN/BICYCLIST/OTHER PEDESTRIAN ERROR/CONFUSION' THEN 'Pedestrian/Bicyclist Error/Confusion' -- standardizing casing
        WHEN factor = 'REACTION TO UNINVOLVED VEHICLE' THEN 'Reaction to Uninvolved Vehicle' -- standardizing casing
        ELSE 'Other'
    END AS contributing_factor_categorized,
     -- Count unique collisions associated with this categorized factor.
    COUNT(DISTINCT collision_id) as total_crashes,
    -- Count unique collisions with this factor where an injury occurred
    COUNT(DISTINCT CASE WHEN is_injury_collision THEN collision_id END) as injury_crashes,
    -- Calculate the probability for an injury given a contributing factor
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN is_injury_collision THEN collision_id END) 
        / NULLIF(COUNT(DISTINCT collision_id), 0), 
    2) AS injury_probability_pct,
    -- Count unique collisions with this factor where a fatality occurred
    COUNT(DISTINCT CASE WHEN is_fatality_collision THEN collision_id END) as fatality_crashes,
    -- Calculate the probability for a fatality given a contributing factor
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN is_fatality_collision THEN collision_id END) 
        / NULLIF(COUNT(DISTINCT collision_id), 0), 
    2) AS fatality_probability_pct
FROM stg_contributing_factors -- Using the unpivoted table from before
GROUP BY 1
ORDER BY 2 DESC;


-- How many collisions were caused (in part or in full) by certain factors?
-- And which factors are most likely to cause injuries and fatalities?
DROP TABLE IF EXISTS reporting_contributing_factors;
CREATE TABLE reporting_contributing_factors AS
SELECT 
    factor,
    -- Count unique collisions associated with this factor
    COUNT(DISTINCT collision_id) as total_crashes,
    -- Count unique collisions with this factor where an injury occurred
    COUNT(DISTINCT CASE WHEN is_injury_collision THEN collision_id END) as injury_crashes,
    -- Calculate the probability for an injury given a contributing factor
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN is_injury_collision THEN collision_id END) 
        / NULLIF(COUNT(DISTINCT collision_id), 0), 
    2) AS injury_probability_pct,
    -- Count unique collisions with this factor where a fatality occurred
    COUNT(DISTINCT CASE WHEN is_fatality_collision THEN collision_id END) as fatality_crashes,
    -- Calculate the probability for a fatality given a contributing factor
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN is_fatality_collision THEN collision_id END) 
        / NULLIF(COUNT(DISTINCT collision_id), 0), 
    2) AS fatality_probability_pct
FROM stg_contributing_factors
GROUP BY 1
HAVING COUNT(DISTINCT collision_id) > 50  -- Only look at common collision factors.
ORDER BY injury_probability_pct DESC;
