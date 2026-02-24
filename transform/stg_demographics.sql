-- Create Demographic Staging Tables for NYC, so we can compare collision demographic data to population-level data.
-- Source: https://popfactfinder.planning.nyc.gov/explorer/cities/NYC?compareTo=1&source=acs-current

-- ----------------------------------------------------------------------------
-- SEX
-- ----------------------------------------------------------------------------

-- Drop the table if it already exists
DROP TABLE IF EXISTS stg_demographics_sex;

-- Create the table structure with percentage-style decimals
CREATE TABLE stg_demographics_sex (
    sex VARCHAR(20),
    percentage DECIMAL(5, 2)
);

-- Insert the values as percentages
INSERT INTO stg_demographics_sex (sex, percentage) VALUES
('M', 48.00),
('F', 52.00);

-- ----------------------------------------------------------------------------
-- AGE BRACKETS
-- ----------------------------------------------------------------------------

-- Drop the table if it already exists
DROP TABLE IF EXISTS stg_demographics_age_bracket;

-- Create the table structure with percentage-style decimals
CREATE TABLE stg_demographics_age_bracket (
    age_bracket VARCHAR(20),
    percentage DECIMAL(5, 2) 
);

-- Insert the values as percentages
INSERT INTO stg_demographics_age_bracket (age_bracket, percentage) VALUES
('0 to 9', 11.28),
('10 to 19', 11.25),
('20 to 29', 14.28),
('30 to 39', 15.95),
('40 to 49', 12.66),
('50 to 59', 12.59),
('60 to 69', 11.04),
('70 to 79', 6.95),
('80 And Up', 4.00);