create database swiggy_sales_analysis;
use swiggy_sales_analysis;

select * from swiggy_data;

alter table swiggy_data
change ï»¿State State varchar(100);

SELECT `Order date`FROM swiggy_data LIMIT 5;

ALTER TABLE swiggy_data
ADD COLUMN order_date_dt DATE;

UPDATE swiggy_data
SET order_date_dt = STR_TO_DATE(`Order Date`, '%d-%m-%Y')
WHERE `Order Date` IS NOT NULL;

SELECT `Order Date`, order_date_dt
FROM swiggy_data
LIMIT 10;

ALTER TABLE swiggy_data
DROP COLUMN `Order Date`;

ALTER TABLE swiggy_data
CHANGE order_date_dt `Order date` DATE;

-- Data Validation & Cleaning
-- Null check table
SELECT
    SUM(CASE WHEN state IS NULL THEN 1 ELSE 0 END) AS null_state,
    SUM(CASE WHEN city IS NULL THEN 1 ELSE 0 END) AS null_city,
    SUM(CASE WHEN `order date` IS NULL THEN 1 ELSE 0 END) AS null_order_date,
    SUM(CASE WHEN `restaurant name` IS NULL THEN 1 ELSE 0 END) AS null_restaurant,
    SUM(CASE WHEN location IS NULL THEN 1 ELSE 0 END) AS null_location,
    SUM(CASE WHEN category IS NULL THEN 1 ELSE 0 END) AS null_category,
    SUM(CASE WHEN `dish name` IS NULL THEN 1 ELSE 0 END) AS null_dish,
    SUM(CASE WHEN `price (INR)` IS NULL THEN 1 ELSE 0 END) AS null_price,
    SUM(CASE WHEN rating IS NULL THEN 1 ELSE 0 END) AS null_rating,
    SUM(CASE WHEN `rating count` IS NULL THEN 1 ELSE 0 END) AS null_rating_count
FROM swiggy_data;

-- Blank or empty strigs
SELECT * FROM swiggy_data
WHERE
    state = ''
    OR city = ''
    OR `restaurant name` = ''
    OR location = ''
    OR category = ''
    OR `dish name` = '';

-- Duplicated Detection
SELECT
    State,
    City,
    `Order Date`,
    `Restaurant Name`,
    Location,
    Category,
    `Dish Name`,
    `Price (INR)`,
    Rating,
    `Rating Count`,
    COUNT(*) AS cnt
FROM swiggy_data
GROUP BY
    State,
    City,
    `Order Date`,
    `Restaurant Name`,
    Location,
    Category,
    `Dish Name`,
    `Price (INR)`,
    Rating,
    `Rating Count`
HAVING COUNT(*) > 1;

-- CREATING SCHEMA
-- DIMENSION TABLES
-- DATE TABLE

-- UPDATE swiggy_data
-- SET `Order date` = STR_TO_DATE(`Order date`, '%d-%m-%Y')
-- WHERE `Order date` IS NOT NULL;

CREATE TABLE dim_date (
    date_id INT AUTO_INCREMENT PRIMARY KEY,
    full_date DATE,
    year INT,
    month INT,
    month_name VARCHAR(20),
    quarter INT,
    day INT,
    week_no INT
);

SELECT * FROM dim_date;

CREATE TABLE dim_location (
  location_id INT AUTO_INCREMENT PRIMARY KEY,
  State VARCHAR(100),
  City VARCHAR(100),
  Location VARCHAR(200)
);
SELECT * FROM dim_location;

CREATE TABLE dim_restaurant (
  restaurant_id INT AUTO_INCREMENT PRIMARY KEY,
  Restaurant_Name VARCHAR(200)
);
SELECT * FROM dim_restaurant;

CREATE TABLE dim_category (
  category_id INT AUTO_INCREMENT PRIMARY KEY,
  Category VARCHAR(200)
);
SELECT * FROM dim_category;

CREATE TABLE dim_dish (
  dish_id INT AUTO_INCREMENT PRIMARY KEY,
  Dish_Name VARCHAR(200)
);
SELECT * FROM dim_dish;

CREATE TABLE fact_swiggy_orders (
  order_id INT AUTO_INCREMENT PRIMARY KEY,

  `Price (INR)` DECIMAL(10,2),
   Rating DECIMAL(4,2),
  `Rating Count` INT,

  date_id INT,
  location_id INT,
  restaurant_id INT,
  category_id INT,
  dish_id INT,

  FOREIGN KEY (date_id) REFERENCES dim_date(date_id),
  FOREIGN KEY (location_id) REFERENCES dim_location(location_id),
  FOREIGN KEY (restaurant_id) REFERENCES dim_restaurant(restaurant_id),
  FOREIGN KEY (category_id) REFERENCES dim_category(category_id),
  FOREIGN KEY (dish_id) REFERENCES dim_dish(dish_id)
);

select * from fact_swiggy_orders;

-- Insert values 

INSERT INTO dim_date
(full_date,year,month,month_name,quarter,day,week_no)
SELECT DISTINCT
    `Order date`,
    YEAR(`Order date`),
    MONTH(`Order date`),
    MONTHNAME(`Order date`),
    QUARTER(`Order date`),
    DAY(`Order date`),
    WEEK(`Order date`)
FROM swiggy_data
WHERE `Order date` IS NOT NULL;

SELECT * FROM dim_date;

INSERT INTO dim_location (State, City, Location)
SELECT DISTINCT
    State,
    City,
    Location
FROM swiggy_data;
select * FROM dim_location;

INSERT INTO dim_restaurant (Restaurant_Name)
SELECT DISTINCT
    `Restaurant Name`
FROM swiggy_data;
select * FROM dim_restaurant;

INSERT INTO dim_category (Category)
SELECT DISTINCT
    Category
FROM swiggy_data;
select * FROM dim_category;

INSERT INTO dim_dish (Dish_Name)
SELECT DISTINCT
    `Dish Name`
FROM swiggy_data;
select * FROM dim_dish;

INSERT INTO fact_swiggy_orders
(
    `Price INR`,
    Rating,
    `Rating Count`,
    date_id,
    location_id,
    restaurant_id,
    category_id,
    dish_id
)
SELECT
    s.`Price (INR)`,
    s.Rating,
    s.`Rating Count`,
    dd.date_id,
    dl.location_id,
    dr.restaurant_id,
    dc.category_id,
    dsh.dish_id
FROM swiggy_data s
JOIN dim_date dd
    ON dd.full_date = s.`Order date`
JOIN dim_location dl
    ON dl.State = s.State
   AND dl.City = s.City
   AND dl.Location = s.Location
JOIN dim_restaurant dr
    ON dr.Restaurant_Name = s.`Restaurant Name`
JOIN dim_category dc
    ON dc.Category = s.Category
JOIN dim_dish dsh
    ON dsh.Dish_Name = s.`Dish Name`;

SELECT * FROM fact_swiggy_orders;

-- Basic KPIs
-- 1: Total Orders
SELECT COUNT(*) AS Total_Orders
FROM fact_swiggy_orders;

-- 2: Total Revenue (INR)
SELECT SUM(`Price INR`) AS Total_Revenue_INR
FROM fact_swiggy_orders;

-- 3.Average Dish Price (INR)
SELECT ROUND(AVG(`Price INR`), 2) AS Average_Dish_Price
FROM fact_swiggy_orders;

-- 4.Average Rating
SELECT round(AVG(Rating),2) AS Average_Rating
FROM fact_swiggy_orders;

-- Date-Based Analysis
-- 5.Monthly Order Trends
SELECT
    d.year,
    d.month,
    d.month_name,
    COUNT(*) AS Total_Orders
FROM fact_swiggy_orders f
JOIN dim_date d
    ON f.date_id = d.date_id
GROUP BY
    d.year,
    d.month,
    d.month_name
ORDER BY
    d.year,
    d.month,
	d.month_name;

-- 6.Quarterly order trends
select
	d.year,
    d.quarter,
    count(*) as Total_orders
from fact_swiggy_orders f
join dim_date d
	on f.date_id = d.date_id
group by
	d.year,
    d.quarter
order by 
	Total_orders DESC;
    
-- 7.Yearly trends
select
	d.year,
    count(*) as Total_orders
from fact_swiggy_orders f
join dim_date d
	on f.date_id = d.date_id
group by
	d.year
order by Total_orders DESC;

-- 8.Day-of-week patterns
SELECT
    DAYNAME(d.full_date) AS day_name,
    COUNT(*) AS total_orders
FROM fact_swiggy_orders f
JOIN dim_date d
    ON f.date_id = d.date_id
GROUP BY
    DAYOFWEEK(d.full_date),
    DAYNAME(d.full_date)
ORDER BY
    DAYOFWEEK(d.full_date);

-- Location-Based Analysis
-- 9.Top 10 cities by order volume
SELECT
    l.City,
    COUNT(*) AS Total_Orders
FROM fact_swiggy_orders f
JOIN dim_location l
    ON f.location_id = l.location_id
GROUP BY l.City
ORDER BY Total_Orders DESC
LIMIT 10;

-- 10.Revenue contribution by states
SELECT
    l.State,
    SUM(f.`Price INR`) AS Total_Revenue
FROM fact_swiggy_orders f
JOIN dim_location l
    ON f.location_id = l.location_id
GROUP BY l.State
ORDER BY Total_Revenue DESC;

-- Food Performance
-- 11.Top 10 restaurants by orders
SELECT
    r.Restaurant_Name,
    COUNT(*) AS Total_Orders
FROM fact_swiggy_orders f
JOIN dim_restaurant r
    ON f.restaurant_id = r.restaurant_id
GROUP BY r.Restaurant_Name
ORDER BY Total_Orders DESC
LIMIT 10;

-- 12.Top categories (Indian, Chinese, etc.)
SELECT
    c.Category,
    COUNT(*) AS Total_Orders
FROM fact_swiggy_orders f
JOIN dim_category c
    ON f.category_id = c.category_id
GROUP BY c.Category
ORDER BY Total_Orders DESC
limit 10;

-- 13.Most ordered dishes
SELECT
    d.Dish_Name,
    COUNT(*) AS Total_Orders
FROM fact_swiggy_orders f
JOIN dim_dish d
    ON f.dish_id = d.dish_id
GROUP BY d.Dish_Name
ORDER BY Total_Orders DESC;

-- 14.Cuisine performance → Orders + Avg Rating
SELECT
    c.Category AS Cuisine,
    COUNT(*) AS Total_Orders,
    AVG(f.Rating) AS Avg_Rating
FROM fact_swiggy_orders f
JOIN dim_category c
    ON f.category_id = c.category_id
GROUP BY c.Category
ORDER BY Total_Orders DESC;

-- Customer Spending Insights
-- 15.Buckets of customer spend:
-- Under 100
-- 100–199
-- 200–299
-- 300–499
-- 500+
-- With total order distribution across these ranges.
SELECT
    CASE
        WHEN `Price INR` < 100 THEN 'Under 100'
        WHEN `Price INR` BETWEEN 100 AND 199 THEN '100–199'
        WHEN `Price INR` BETWEEN 200 AND 299 THEN '200–299'
        WHEN `Price INR` BETWEEN 300 AND 499 THEN '300–499'
        ELSE '500+'
    END AS Spend_Bucket,
    COUNT(*) AS Total_Orders
FROM fact_swiggy_orders
GROUP BY
    CASE
        WHEN `Price INR` < 100 THEN 'Under 100'
        WHEN `Price INR` BETWEEN 100 AND 199 THEN '100–199'
        WHEN `Price INR` BETWEEN 200 AND 299 THEN '200–299'
        WHEN `Price INR` BETWEEN 300 AND 499 THEN '300–499'
        ELSE '500+'
    END
ORDER BY Total_Orders DESC;

-- Ratings Analysis
-- 16. Distribution of dish ratings from 1–5.
SELECT
    Rating,
    COUNT(*) AS Total_Orders
FROM fact_swiggy_orders
WHERE Rating BETWEEN 1 AND 5
GROUP BY Rating
ORDER BY Rating;



