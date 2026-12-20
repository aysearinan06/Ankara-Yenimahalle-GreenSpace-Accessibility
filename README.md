# Global-Urban-Green-Space-Accessibility-GIS

## 2. Problem Definition
Rapid urbanization worldwide creates unequal access to public green spaces (parks, urban forests, recreational squares). Many municipalities lack a standardized, scalable geospatial database to measure how close residents live to accessible green areas, whether those spaces support people with disabilities, and how green space per capita changes over time.

Instead of building a city-specific tool limited to a single location (e.g., only Ankara), this project designs a **universal, multi-city geospatial engineering system**. By structuring the database with global reference fields (`city_id`, `country_code`, `default_srid`, `timezone`), the exact same schema and SQL analysis pipeline can be deployed for any city worldwide.

## 3. Linkage with UN Sustainable Development Goals (SDGs)
This system directly supports **SDG 11: Sustainable Cities and Communities**.
* **Target 11.7:** *By 2030, provide universal access to safe, inclusive and accessible, green and public spaces, in particular for women and children, older persons and persons with disabilities.*
* **Indicator 11.7.1:** *Average share of the built-up area of cities that is open space for public use for all, by sex, age and persons with disabilities.*

**How our system contributes to measuring SDG 11.7.1:**
1. Stores polygon geometries of urban administrative zones (`District_Or_Zone`) and green spaces (`Green_Space`) alongside population counts.
2. Stores entry nodes (`Access_Point`) with wheelchair/disability accessibility flags.
3. Automates the calculation of **green space per capita (m²/person)**, **proximity/accessibility coverage** (e.g., percentage of zones within 300 m / 500 m of an accessible park), and historical progress logs (`SDG_Metric_Log`).

## 4. Mini-World Description
The mini-world represents an abstract, global municipal monitoring environment. Any city can be registered with its official boundary and coordinate reference system (EPSG code). Each city is divided into administrative zones (districts/neighborhoods) containing aggregated population statistics. Public green spaces are mapped within these zones along with their operational status (open, under maintenance, closed) and specific physical access points. Municipal planners, decision-makers, GIS data managers, and citizens interact with this system to monitor urban livability and guide infrastructure investments.

## 5. Legal and Ethical Aspects
Because the system is designed for global applicability, it adheres to international data privacy and open-data principles:
* **Data Privacy & Protection (GDPR / KVKK Compliance):** The system strictly avoids storing Personally Identifiable Information (PII) of individual citizens. Population metrics are stored exclusively as **aggregated zone-level statistics** (e.g., total residents per neighborhood/grid), preventing location tracking of individuals.
* **Open Data Licensing:** Real-world spatial datasets used in the system (such as OpenStreetMap park polygons) are integrated in compliance with their respective licenses (e.g., **ODbL — Open Database License**), with proper attribution maintained.
* **Ethical Fairness & Inclusivity:** Tracking disability access (`wheelchair_accessible`) ensures that urban planning queries do not optimize only for total park area, but actively highlight underserved communities, elderly residents, and persons with disabilities.
* **Data Integrity & Transparency:** All calculated SDG scores are logged with timestamps so decisions made by municipalities remain auditable and transparent.

## 6. High-Level System Requirements (I)
* **FR1 (Multi-City Support):** The database must support multiple cities across different countries and coordinate systems (`SRID`).
* **FR2 (Spatial Representation):** Administrative zones, city boundaries, and green spaces must be stored as spatial polygons; access points as spatial points.
* **FR3 (Accessibility Tracking):** Each green space must link to access points indicating whether wheelchair/inclusive entry is available.
* **FR4 (SDG Calculation):** The system must compute per-capita green space and spatial proximity metrics via SQL/PostGIS queries.
* **FR5 (Historical Monitoring):** Calculated indicator results must be archived over time to track progress toward UN SDG 11.7.1.
