# Global-Urban-Green-Space-Accessibility-GIS

## 2. Problem Definition
Rapid urbanization worldwide creates unequal access to public green spaces (parks, urban forests, recreational squares). Many municipalities lack a standardized, scalable geospatial database to measure how close residents live to accessible green areas, whether those spaces support people with disabilities, and how green space per capita changes over time.

Instead of building a city-specific tool limited to a single location (e.g., only Ankara), this project designs a **universal, multi-city geospatial engineering system**. By structuring the database with global reference fields (`city_id`, `country_code`, `default_srid`, `timezone`), the exact same schema and SQL analysis pipeline can be deployed for any city worldwide.

## 3. Linkage with UN Sustainable Development Goals (SDGs)
This system directly supports **SDG 11: Sustainable Cities and Communities**.
* **Target 11.7:** *By 2030, provide universal access to safe, inclusive and accessible, green and public spaces, in particular for women and children, older persons and persons with disabilities.*
* **Indicator 11.7.1:** *Average share of the built-up area of cities that is open space for public use for all, by sex, age and persons with disabilities.*
**3.1. Aktörler (Stakeholders) ve Sistemi Nasıl Kullanacakları:**
**Urban Planner (Şehir Plancısı):** Yeni park ve yeşil alan yatırımlarına karar vermek için 300 m / 500 m yürüme mesafesi erişilebilirlik açıklarını ve kişi başına düşen yeşil alan oranlarını sorgular.
**Municipal Decision-Maker (Belediye Yöneticisi):** Şehir genelindeki SDG 11.7.1 skorlarını, tarihsel gelişimi ve engelli erişilebilirliği yüzdelerini inceleyip raporlar.
**GIS / Data Manager (CBS / Veri Yöneticisi):** Farklı şehirlerin sınır, nüfus ve OpenStreetMap park verilerini sisteme yükler, doğrular ve günceller.
**Citizen (Vatandaş):** Kendisine en yakın, açık ve engelli erişimine uygun kamusal yeşil alanı ve giriş noktalarını görüntüler.
**3.2. ER Diyagramı (Entity-Relationship — 6 Varlık):**

Biz dünyadaki herhangi bir şehre uyarlanabilir 6 varlıklı PostGIS uyumlu bir şema kurduk:

  erDiagram
    CITY ||--o{ DISTRICT_OR_ZONE : contains
    CITY ||--o{ STAKEHOLDER_USER : has
    DISTRICT_OR_ZONE ||--o{ GREEN_SPACE : hosts
    GREEN_SPACE ||--o{ ACCESS_POINT : provides
    CITY ||--o{ SDG_METRIC_LOG : tracks
    DISTRICT_OR_ZONE ||--o{ SDG_METRIC_LOG : measured_in

    CITY {
        int city_id PK
        string city_name
        string country_code
        int default_srid
        geometry boundary_geom
    }

    DISTRICT_OR_ZONE {
        int zone_id PK
        int city_id FK
        string zone_name
        int population
        float area_sqkm
        geometry geom
    }

    GREEN_SPACE {
        int space_id PK
        int zone_id FK
        string name
        string space_type
        boolean is_accessible
        string status
        geometry geom
    }

    ACCESS_POINT {
        int point_id PK
        int space_id FK
        boolean wheelchair_accessible
        string entry_type
        geometry geom
    }

    STAKEHOLDER_USER {
        int user_id PK
        int city_id FK
        string full_name
        string role
        string organization
    }

    SDG_METRIC_LOG {
        int log_id PK
        int city_id FK
        int zone_id FK
        date calculated_date
        float green_per_capita
        float sdg_11_7_score
    }
**3.3 Ek Diyagram 2: Class Diagram:**
classDiagram
    class City {
        +int city_id
        +String city_name
        +String country_code
        +int default_srid
        +Polygon boundary_geom
        +getTotalGreenArea() float
        +calculateCitySDGScore() float
    }

    class DistrictOrZone {
        +int zone_id
        +String zone_name
        +int population
        +float area_sqkm
        +Polygon geom
        +calculateGreenPerCapita() float
        +isWithin300m() boolean
    }

    class GreenSpace {
        +int space_id
        +String name
        +String space_type
        +boolean is_accessible
        +String status
        +Polygon geom
        +updateStatus(newStatus) void
    }

    class AccessPoint {
        +int point_id
        +boolean wheelchair_accessible
        +String entry_type
        +Point geom
        +checkInclusiveAccess() boolean
    }

    class StakeholderUser {
        +int user_id
        +String full_name
        +String role
        +String organization
        +authenticate() boolean
    }

    class SDGMetricLog {
        +int log_id
        +Date calculated_date
        +float green_per_capita
        +float sdg_11_7_score
        +exportReport() String
    }

    City "1" *-- "1..*" DistrictOrZone : contains
    City "1" o-- "0..*" StakeholderUser : serves
    DistrictOrZone "1" *-- "0..*" GreenSpace : hosts
    GreenSpace "1" *-- "1..*" AccessPoint : has
    DistrictOrZone "1" --> "0..*" SDGMetricLog : records

**3.5: Ek Diyagram 3: Sequence Diagram:**
sequenceDiagram
    actor Planner as Urban Planner
    participant UI as GIS Dashboard UI
    participant API as Spatial Analysis Service
    participant DB as PostGIS Database
    participant Report as SDG Report Module

    Planner->>UI: Request SDG 11.7.1 Report (city_id)
    UI->>API: triggerAnalysis(city_id)
    API->>DB: Query zones, green spaces & access points
    DB-->>API: Return spatial geometries & population data
    API->>API: Compute ST_DWithin (300m) & green per capita
    API->>DB: INSERT results into SDG_METRIC_LOG
    DB-->>API: Confirm log saved
    API->>Report: Generate summary metrics
    Report-->>UI: Return SDG 11.7.1 Report (JSON/PDF)
    UI-->>Planner: Display map, scores & underserved zones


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

## Literature Review (Scopus-Indexed Paper)

**Reference:**
Giuliani, G., Petri, E., Interwies, E., Vysna, V., Guigoz, Y., Ray, N., & Dickie, I. (2021). Modelling Accessibility to Urban Green Areas Using Open Earth Observations Data: A Novel Approach to Support the Urban SDG in Four European Cities. *Remote Sensing*, 13(3), 422. https://doi.org/10.3390/rs13030422

**Summary of the Paper:**
The study addresses the challenge of monitoring UN Sustainable Development Goal indicator **SDG 11.7.1** (*average share of the built-up area of cities that is open space for public use for all*) and the related EU indicator *"Share of urban population without green urban areas in their neighbourhood."* Because consistent, comparable data on public green spaces are lacking globally, the authors combine open satellite data (**Sentinel-2**) and crowdsourced data (**OpenStreetMap**) with **AccessMod** to model physical accessibility to urban green areas across four European cities. Their methodology demonstrates that combining open Earth Observation (EO) data with spatially disaggregated population data offers a consistent, low-cost, and scalable way to compare cities internationally.

**How the Findings Are Utilized in Our System Design:**
1. **Multi-City & Global Applicability:** Inspired by the paper's goal of enabling cross-city comparisons without relying solely on disparate local records, our database schema introduces a top-level `City` entity with global attributes (`city_id`, `country`, `default_srid`).
2. **Public vs. Private & Openness Filtering:** The paper highlights the need to distinguish *publicly accessible* green spaces from private/closed ones. Accordingly, our `Green_Space` table includes an `is_accessible` flag and operational `status`, while the `Access_Point` table tracks `wheelchair_accessible` entry nodes.
3. **Proximity Thresholds & Open Data Integration:** Reflecting the paper's spatial proximity analysis (such as the 300 m walking threshold noted in European urban statistics) and use of OpenStreetMap, our system integrates real-life OpenStreetMap park polygons and evaluates accessibility via PostGIS `ST_DWithin` queries.
