CREATE DATABASE IF NOT EXISTS realestate_db;
USE realestate_db;

DROP TABLE IF EXISTS realestate;
CREATE TABLE realestate (
    project_id           VARCHAR(20),
    project              VARCHAR(255),
    builder              VARCHAR(255),
    builder_listed       VARCHAR(3),
    locality             VARCHAR(100),
    property_type        VARCHAR(30),
    unit_type            VARCHAR(60),
    bhk                  DECIMAL(3,1),
    status               VARCHAR(20),
    rera_registered      VARCHAR(3),
    launch_date          DATE,
    launch_year          INT,
    possession_date      DATE,
    possession_year      INT,
    construction_years   DECIMAL(4,1),
    area_min_sqft        DECIMAL(10,1),
    area_max_sqft        DECIMAL(10,1),
    area_avg_sqft        DECIMAL(10,1),
    area_available       VARCHAR(3),
    price_min_lakh       DECIMAL(10,2),
    price_max_lakh       DECIMAL(10,2),
    price_avg_lakh       DECIMAL(10,2),
    price_per_sqft       DECIMAL(10,0),
    price_available      VARCHAR(3),
    price_segment        VARCHAR(30),
    size_segment         VARCHAR(30),
    url                  VARCHAR(500),
    possession_delayed   VARCHAR(3),
    price_segment_order  INT,
    size_segment_order   INT,
    bhk_label            VARCHAR(20),
    location             VARCHAR(150)
);