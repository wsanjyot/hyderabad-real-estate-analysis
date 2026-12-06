-- 1. missing values must be real NULLs, not text. All three should be 0.
SELECT SUM(price_avg_lakh = 0) AS zero_prices,
       SUM(builder = 'NaN' OR locality = 'NaN') AS nan_text,
       SUM(status NOT IN ('Ongoing','Completed')) AS bad_status
FROM realestate;


-- 2. dates loaded as dates, with a sensible range
SELECT MIN(launch_date), MAX(launch_date), MIN(possession_date), MAX(possession_date) FROM realestate;


-- 3. same numbers as pandas and Power BI
SELECT status, COUNT(DISTINCT project_id) AS projects FROM realestate GROUP BY status;




-- Q1. Market snapshot: ongoing vs completed
SELECT status,
       COUNT(DISTINCT project_id) AS projects,
       COUNT(*) AS unit_listings,
       ROUND(100 * AVG(price_available = 'Yes'), 1) AS pct_with_price,
       ROUND(AVG(price_per_sqft)) AS avg_price_per_sqft
FROM realestate
GROUP BY status;



-- Q2. Costliest localities by median price per sq.ft (at least 5 priced listings)
WITH ranked AS (
    SELECT locality, price_per_sqft,
           ROW_NUMBER() OVER (PARTITION BY locality ORDER BY price_per_sqft) AS rn,
           COUNT(*)     OVER (PARTITION BY locality) AS cnt
    FROM realestate
    WHERE price_per_sqft IS NOT NULL
)
SELECT locality,
       MAX(cnt) AS priced_listings,
       AVG(price_per_sqft) AS median_price_per_sqft
FROM ranked
WHERE rn IN (FLOOR((cnt + 1) / 2), CEIL((cnt + 1) / 2))
GROUP BY locality
HAVING MAX(cnt) >= 5
ORDER BY median_price_per_sqft DESC
LIMIT 10;


-- Q3. How BHK affects price and size
SELECT bhk_label,
       COUNT(*) AS priced_listings,
       ROUND(AVG(area_avg_sqft)) AS avg_area,
       ROUND(AVG(price_avg_lakh), 1) AS avg_price_lakh,
       ROUND(AVG(price_per_sqft)) AS avg_price_per_sqft
FROM realestate
WHERE price_available = 'Yes' AND bhk IS NOT NULL
GROUP BY bhk_label, bhk
ORDER BY bhk;

-- Q4. Builders: most projects, with their pricing level (named builders only)
SELECT builder,
       COUNT(DISTINCT project_id) AS projects,
       COUNT(DISTINCT locality) AS localities,
       ROUND(AVG(price_per_sqft)) AS avg_price_per_sqft
FROM realestate
WHERE builder_listed = 'Yes'
GROUP BY builder
HAVING projects >= 5
ORDER BY projects DESC, avg_price_per_sqft DESC;

-- Q5. RERA vs price, compared within each status
SELECT status, rera_registered,
       COUNT(*) AS priced_listings,
       ROUND(AVG(price_per_sqft)) AS avg_price_per_sqft
FROM realestate
WHERE price_per_sqft IS NOT NULL
GROUP BY status, rera_registered
ORDER BY status, rera_registered;


-- Q6. Launch trend with year-over-year change (LAG)
WITH yearly AS (
    SELECT launch_year, COUNT(DISTINCT project_id) AS projects
    FROM realestate
    WHERE launch_year BETWEEN 2012 AND 2025
    GROUP BY launch_year
)
SELECT launch_year, projects,
       projects - LAG(projects) OVER (ORDER BY launch_year) AS change_vs_prev_year,
       ROUND(100 * (projects - LAG(projects) OVER (ORDER BY launch_year))
             / LAG(projects) OVER (ORDER BY launch_year), 1) AS pct_change
FROM yearly
ORDER BY launch_year;


-- Q7. Which localities have the most ongoing projects past their listed possession date?

SELECT locality,
       COUNT(DISTINCT project_id) AS ongoing_projects,
       COUNT(DISTINCT CASE WHEN possession_delayed = 'Yes' THEN project_id END) AS past_listed_date
FROM realestate
WHERE status = 'Ongoing'
GROUP BY locality
HAVING ongoing_projects >= 3
ORDER BY past_listed_date DESC
LIMIT 10;



-- Q8. Price-segment mix per locality (share of listings)
SELECT locality, price_segment,
       COUNT(*) AS listings,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY locality), 1) AS pct_of_locality
FROM realestate
WHERE price_segment IS NOT NULL
  AND locality IN (SELECT locality FROM realestate WHERE price_segment IS NOT NULL
                   GROUP BY locality HAVING COUNT(*) >= 15)
GROUP BY locality, price_segment
ORDER BY locality, MIN(price_segment_order);


-- Q9. Rank localities within each BHK size (DENSE_RANK)

SELECT * FROM (
    SELECT bhk_label, locality,
           COUNT(*) AS listings,
           ROUND(AVG(price_per_sqft)) AS avg_psf,
           DENSE_RANK() OVER (PARTITION BY bhk_label ORDER BY AVG(price_per_sqft) DESC) AS price_rank
    FROM realestate
    WHERE price_per_sqft IS NOT NULL AND bhk BETWEEN 1 AND 4
    GROUP BY bhk_label, locality
    HAVING COUNT(*) >= 5
) t
WHERE price_rank <= 3
ORDER BY bhk_label, price_rank;


-- Q10. Value for money: busy localities priced below the city average

WITH city AS (SELECT AVG(price_per_sqft) AS city_avg FROM realestate WHERE price_per_sqft IS NOT NULL)
SELECT r.locality,
       COUNT(DISTINCT r.project_id) AS projects,
       ROUND(AVG(r.price_per_sqft)) AS avg_psf,
       ROUND(c.city_avg) AS city_avg_psf,
       ROUND(100 * (AVG(r.price_per_sqft) - c.city_avg) / c.city_avg, 1) AS pct_vs_city
FROM realestate r CROSS JOIN city c
WHERE r.price_per_sqft IS NOT NULL
GROUP BY r.locality, c.city_avg
HAVING COUNT(*) >= 10 AND AVG(r.price_per_sqft) < c.city_avg
ORDER BY projects DESC
LIMIT 10;
