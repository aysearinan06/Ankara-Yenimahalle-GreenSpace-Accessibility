-- 1. Enable PostGIS Extension
CREATE EXTENSION IF NOT EXISTS postgis;

-- 2. Create Tables (6 Entities with Relational Integrity)
CREATE TABLE IF NOT EXISTS city (
    city_id SERIAL PRIMARY KEY,
    city_name VARCHAR(100) NOT NULL,
    country_code CHAR(2) NOT NULL,
    default_srid INTEGER DEFAULT 4326,
    boundary_geom GEOMETRY(Polygon, 4326)
);

CREATE TABLE IF NOT EXISTS district_or_zone (
    zone_id SERIAL PRIMARY KEY,
    city_id INTEGER NOT NULL REFERENCES city(city_id) ON DELETE CASCADE,
    zone_name VARCHAR(100) NOT NULL,
    population INTEGER NOT NULL,
    area_sqkm DOUBLE PRECISION,
    geom GEOMETRY(Polygon, 4326)
);

CREATE TABLE IF NOT EXISTS green_space (
    space_id SERIAL PRIMARY KEY,
    zone_id INTEGER NOT NULL REFERENCES district_or_zone(zone_id) ON DELETE CASCADE,
    name VARCHAR(150) NOT NULL,
    space_type VARCHAR(50),
    is_accessible BOOLEAN DEFAULT TRUE,
    status VARCHAR(30) DEFAULT 'open',
    geom GEOMETRY(Polygon, 4326)
);

CREATE TABLE IF NOT EXISTS access_point (
    point_id SERIAL PRIMARY KEY,
    space_id INTEGER NOT NULL REFERENCES green_space(space_id) ON DELETE CASCADE,
    wheelchair_accessible BOOLEAN DEFAULT TRUE,
    entry_type VARCHAR(50),
    geom GEOMETRY(Point, 4326)
);

CREATE TABLE IF NOT EXISTS stakeholder_user (
    user_id SERIAL PRIMARY KEY,
    city_id INTEGER NOT NULL REFERENCES city(city_id) ON DELETE CASCADE,
    full_name VARCHAR(100) NOT NULL,
    role VARCHAR(50),
    organization VARCHAR(100)
);

CREATE TABLE IF NOT EXISTS sdg_metric_log (
    log_id SERIAL PRIMARY KEY,
    city_id INTEGER NOT NULL REFERENCES city(city_id) ON DELETE CASCADE,
    zone_id INTEGER NOT NULL REFERENCES district_or_zone(zone_id) ON DELETE CASCADE,
    calculated_date DATE NOT NULL,
    green_per_capita DOUBLE PRECISION,
    sdg_11_7_score DOUBLE PRECISION
);

-- 3. Populate Synthetic Data (220 Records per Table = 1,320 Total)
INSERT INTO city (city_name, country_code, default_srid, boundary_geom)
SELECT
    'City_' || g,
    (ARRAY['TR','GB','DE','FR','IT','ES','NL','JP','US','CA'])[1 + (g % 10)],
    4326,
    ST_Buffer(ST_SetSRID(ST_MakePoint(28 + (g * 0.05), 39 + (g * 0.02)), 4326), 0.05)
FROM generate_series(1, 220) AS g;

INSERT INTO district_or_zone (city_id, zone_name, population, area_sqkm, geom)
SELECT
    g,
    'Zone_' || g,
    5000 + floor(random() * 45000)::INT,
    ROUND((5.0 + random() * 25.0)::NUMERIC, 2)::FLOAT,
    ST_Buffer(ST_SetSRID(ST_MakePoint(28 + (g * 0.05), 39 + (g * 0.02)), 4326), 0.02)
FROM generate_series(1, 220) AS g;

INSERT INTO green_space (zone_id, name, space_type, is_accessible, status, geom)
SELECT
    g,
    'GreenSpace_' || g,
    (ARRAY['park','forest','square','botanical_garden'])[1 + (g % 4)],
    (random() > 0.2),
    (ARRAY['open','open','open','maintenance'])[1 + (g % 4)],
    ST_Buffer(ST_SetSRID(ST_MakePoint(28 + (g * 0.05), 39 + (g * 0.02)), 4326), 0.005)
FROM generate_series(1, 220) AS g;

INSERT INTO access_point (space_id, wheelchair_accessible, entry_type, geom)
SELECT
    g,
    (random() > 0.25),
    (ARRAY['pedestrian','ramp','main_gate'])[1 + (g % 3)],
    ST_SetSRID(ST_MakePoint(28 + (g * 0.05), 39 + (g * 0.02)), 4326)
FROM generate_series(1, 220) AS g;

INSERT INTO stakeholder_user (city_id, full_name, role, organization)
SELECT
    g,
    'User_' || g,
    (ARRAY['Urban Planner','Decision Maker','GIS Manager','Citizen'])[1 + (g % 4)],
    'Municipality_' || g
FROM generate_series(1, 220) AS g;

INSERT INTO sdg_metric_log (city_id, zone_id, calculated_date, green_per_capita, sdg_11_7_score)
SELECT
    g,
    g,
    CURRENT_DATE - (g % 10),
    ROUND((3.0 + random() * 22.0)::NUMERIC, 2)::FLOAT,
    ROUND((30.0 + random() * 65.0)::NUMERIC, 2)::FLOAT
FROM generate_series(1, 220) AS g;

-- 4. Database Integrity Check (COUNT(*) per Table)
SELECT 'city' AS table_name, COUNT(*) FROM city
UNION ALL SELECT 'district_or_zone', COUNT(*) FROM district_or_zone
UNION ALL SELECT 'green_space', COUNT(*) FROM green_space
UNION ALL SELECT 'access_point', COUNT(*) FROM access_point
UNION ALL SELECT 'stakeholder_user', COUNT(*) FROM stakeholder_user
UNION ALL SELECT 'sdg_metric_log', COUNT(*) FROM sdg_metric_log;

-- 5. Analytical Queries

-- Query 1: Per-Capita Green Space & WHO Threshold (9 m2/person)
SELECT
    c.country_code,
    c.city_name,
    z.population,
    ROUND((ST_Area(g.geom::geography) / z.population)::NUMERIC, 2) AS green_sqm_per_capita,
    CASE WHEN (ST_Area(g.geom::geography) / z.population) >= 9 THEN 'Meets WHO' ELSE 'Below WHO' END AS who_status
FROM city c
JOIN district_or_zone z ON c.city_id = z.city_id
JOIN green_space g ON z.zone_id = g.zone_id
ORDER BY green_sqm_per_capita DESC
LIMIT 10;

-- Query 2: 300 m Pedestrian Accessibility (ST_DWithin)
SELECT
    z.zone_name,
    c.city_name,
    g.name AS nearby_park
FROM district_or_zone z
JOIN city c ON z.city_id = c.city_id
JOIN green_space g ON ST_DWithin(ST_Centroid(z.geom)::geography, g.geom::geography, 300)
WHERE g.is_accessible = TRUE AND g.status = 'open'
LIMIT 15;

-- Query 3: Priority Investment Zones (High Population, Low Park Area)
SELECT
    c.city_name,
    z.zone_name,
    z.population,
    ROUND(ST_Area(g.geom::geography)::NUMERIC, 2) AS park_area_sqm
FROM district_or_zone z
JOIN city c ON z.city_id = c.city_id
JOIN green_space g ON z.zone_id = g.zone_id
ORDER BY z.population DESC, park_area_sqm ASC
LIMIT 10;

-- Query 4: Wheelchair Accessibility Rate by Country
SELECT
    c.country_code,
    COUNT(a.point_id) AS total_access_points,
    ROUND(100.0 * SUM(CASE WHEN a.wheelchair_accessible THEN 1 ELSE 0 END) / COUNT(a.point_id), 2) AS wheelchair_pct
FROM city c
JOIN district_or_zone z ON c.city_id = z.city_id
JOIN green_space g ON z.zone_id = g.zone_id
JOIN access_point a ON g.space_id = a.space_id
GROUP BY c.country_code
ORDER BY wheelchair_pct DESC;

-- Query 5: Historical SDG 11.7.1 Performance by Country
SELECT
    c.country_code,
    COUNT(l.log_id) AS record_count,
    ROUND(AVG(l.sdg_11_7_score)::NUMERIC, 2) AS avg_sdg_score,
    MAX(l.calculated_date) AS latest_measurement
FROM city c
JOIN sdg_metric_log l ON c.city_id = l.city_id
GROUP BY c.country_code
ORDER BY avg_sdg_score DESC;
