/* Project: Data Analysis for a Real Estate Agency
* Solving Ad Hoc Problems
* 
*/

-- Example of Filtering Data for Outliers
-- Let's identify outliers based on percentile values:

WITH limits AS (
    SELECT  
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY total_area) AS total_area_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY rooms) AS rooms_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY balcony) AS balcony_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_h,
        PERCENTILE_DISC(0.01) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_l
    FROM real_estate.flats     
),

-- Let's find the IDs of ads that don't contain outliers:

filtered_id AS(
    SELECT id
    FROM real_estate.flats  
    WHERE 
        total_area < (SELECT total_area_limit FROM limits) 
        AND rooms < (SELECT rooms_limit FROM limits) 
        AND balcony < (SELECT balcony_limit FROM limits) 
        AND ceiling_height < (SELECT ceiling_height_limit_h FROM limits) 
        AND ceiling_height > (SELECT ceiling_height_limit_l FROM limits)
    )
    
-- We will display ads without emissions:
    
SELECT *
FROM real_estate.flats
WHERE id IN (SELECT * FROM filtered_id);


-- Task 1: Listing Activity Duration
-- The query result should answer the following questions:
-- 1. Which segments of the St. Petersburg and Leningrad Oblast real estate markets
-- have the shortest or longest listing activity periods?
-- 2. Which property characteristics, including area, average price per square meter,
-- number of rooms and balconies, and other parameters, influence listing activity periods?
-- How do these relationships vary between regions?
-- 3. Are there any differences between the results obtained for real estate in St. Petersburg and the Leningrad Oblast?



WITH limits AS (
    SELECT  
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY total_area) AS total_area_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY rooms) AS rooms_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY balcony) AS balcony_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_h,
        PERCENTILE_DISC(0.01) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_l
    FROM real_estate.flats     
),

-- Let's find the IDs of ads that don't contain outliers:

filtered_id AS(
    SELECT id
    FROM real_estate.flats  
    WHERE 
        total_area < (SELECT total_area_limit FROM limits) 
        AND rooms < (SELECT rooms_limit FROM limits) 
        AND balcony < (SELECT balcony_limit FROM limits) 
        AND ceiling_height < (SELECT ceiling_height_limit_h FROM limits) 
        AND ceiling_height > (SELECT ceiling_height_limit_l FROM limits)
    ),
    
-- We will display ads without emissions:
    
categories AS 
(SELECT a.id,
	   CASE WHEN city = 'Санкт-Петербург'
	   THEN 'Санкт-Петербург'
	   ELSE 'ЛенОбл'
	   END AS region,
	   CASE WHEN days_exposition >= 1 AND days_exposition <= 30
	   THEN '1-30 days'
	   WHEN days_exposition >=31 AND days_exposition <= 90 
	   THEN '31-90 days'
	   WHEN days_exposition >= 91 AND days_exposition <=180
	   THEN '91-180 days'
	   WHEN days_exposition >= 181
	   THEN '181+ days'
	   ELSE 'non category'
	   END AS days_activity,
	   last_price/total_area AS sq_metr_price,
	   total_area,
	   rooms,
	   ceiling_height,
	   floor,
	   balcony
FROM real_estate.advertisement AS a 
LEFT JOIN real_estate.flats AS f ON a.id=f.id
JOIN real_estate.city AS c ON f.city_id=c.city_id
WHERE type_id = 'F8EM' AND a.first_day_exposition >= '01-01-2015' AND a.first_day_exposition  <= '01-01-2019')
SELECT region, days_activity,
	   COUNT(id) AS advert_count,
	   ROUND(COUNT(id)/(SUM(COUNT(id)) OVER (PARTITION BY  region))::NUMERIC*100, 2) AS advert_perc,
	   ROUND(AVG(sq_metr_price)::NUMERIC, 2) AS avg_sq_metr_price,
	   ROUND(AVG(total_area)::NUMERIC, 2) AS avg_total_area,
	   PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY rooms) AS med_rooms,
	   PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY balcony) AS med_balcony,
	   PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY floor) AS med_floor,
	   PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY ceiling_height) AS med_ceiling_height
FROM categories
WHERE id IN (SELECT * FROM filtered_id)
GROUP BY region, days_activity
ORDER BY region, advert_count

-- Task 2: Listing Seasonality
-- The query result should answer the following questions:
-- 1. In which months is there the greatest activity in posting real estate listings?
-- And in which months is there the greatest activity in listings for sale? This shows the dynamics of buyer activity.
-- 2. Do the periods of active listings coincide with the periods
-- of increased real estate sales (by listing removal month)?
-- 3. How do seasonal fluctuations affect the average price per square meter and the average apartment size?
-- What can be said about the dependence of these parameters on the month?


WITH limits AS (
    SELECT  
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY total_area) AS total_area_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY rooms) AS rooms_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY balcony) AS balcony_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_h,
        PERCENTILE_DISC(0.01) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_l
    FROM real_estate.flats     
),


-- Let's find the IDs of ads that don't contain outliers:

filtered_id AS(
    SELECT id
    FROM real_estate.flats  
    WHERE 
        total_area < (SELECT total_area_limit FROM limits) 
        AND rooms < (SELECT rooms_limit FROM limits) 
        AND balcony < (SELECT balcony_limit FROM limits) 
        AND ceiling_height < (SELECT ceiling_height_limit_h FROM limits) 
        AND ceiling_height > (SELECT ceiling_height_limit_l FROM limits)
        AND type_id = 'F8EM'
    ),
month AS 
	(SELECT a.id, 
		    first_day_exposition, 
		    days_exposition, 
		    last_price, 
		    total_area,
		    EXTRACT(MONTH FROM first_day_exposition) AS month_start,
		    EXTRACT(MONTH FROM (first_day_exposition + days_exposition * INTERVAL '1day')) AS month_finish,
		    EXTRACT(YEAR FROM first_day_exposition) AS year_start,
        	EXTRACT(YEAR FROM (first_day_exposition + days_exposition * INTERVAL '1 day')) AS year_finish
	FROM real_estate.advertisement AS a
	JOIN real_estate.flats AS f ON a.id=f.id
	JOIN real_estate.city AS c ON f.city_id=c.city_id
	JOIN filtered_id AS fi ON a.id=fi.id
	WHERE EXTRACT(YEAR FROM first_day_exposition) BETWEEN 2015 AND 2018
	AND type_id = 'F8EM'),
statistics_start AS 
	(SELECT month_start, COUNT(*) AS count_advert_start,
		    ROUND(AVG(last_price/total_area)::NUMERIC, 2) AS avg_sq_m_price_start,
		    ROUND(AVG(total_area)::NUMERIC, 2) AS avg_S_start
	FROM month
	GROUP BY month_start
	ORDER BY month_start),
statistics_finish AS 
	(SELECT month_finish, COUNT(*) AS count_advert_finish,
		    ROUND(AVG(last_price/total_area)::NUMERIC, 2) AS avg_sq_m_price_finish,
		    ROUND(AVG(total_area)::NUMERIC, 2) AS avg_S_finish
	FROM month
	WHERE year_finish BETWEEN 2015 AND 2018
	GROUP BY month_finish
	ORDER BY month_finish)
SELECT month_start AS month,
	   count_advert_start,
	   count_advert_finish,
	   avg_sq_m_price_start,
	   avg_sq_m_price_finish,
	   avg_S_start,
	   avg_S_finish
FROM statistics_start AS s
LEFT JOIN statistics_finish AS f ON s.month_start=f.month_finish
ORDER BY month_start