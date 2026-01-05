use energydb2;
select *from consumption;
select *from country;
select *from emission_3;
select *from gdp_3;
select *from population;
select *from production;





-- 1.What is the total emission per country for the most recent year available?
SELECT country, SUM(emission) AS total_emission FROM emission_3
WHERE year = (SELECT MAX(year) FROM emission_3) GROUP BY country ORDER BY total_emission DESC;


-- 2.What are the top 5 countries by GDP in the most recent year?
SELECT country, value AS gdp_value FROM gdp_3
WHERE year = (SELECT MAX(year) FROM gdp_3) ORDER BY value DESC LIMIT 5;


-- 3.Which energy types contribute most to emissions across all countries?
SELECT energy_type,SUM(emission) AS total_emission FROM emission_3
GROUP BY energy_type ORDER BY total_emission DESC;

-- 4.Which energy types contribute most to emissions across all countries?
SELECT
  energy_type,
  SUM(emission) AS total_emission
FROM emission_3
GROUP BY energy_type
ORDER BY total_emission DESC;


-- 5.How has population growth affected total emissions in each country?
SELECT
  country,
  year,
  population_change,
  emission_change
FROM (
  SELECT
    p.countries AS country,
    p.year,
    p.value - LAG(p.value) OVER (PARTITION BY p.countries ORDER BY p.year) AS population_change,
    e.emission - LAG(e.emission) OVER (PARTITION BY p.countries ORDER BY p.year) AS emission_change
  FROM population p
  JOIN emission_3 e
    ON p.countries = e.country AND p.year = e.year
) t
WHERE population_change IS NOT NULL
  AND emission_change IS NOT NULL;







-- 6.Has energy consumption increased or decreased over the years for major economies?
SELECT country,year,SUM(consumption) AS total_consumption
FROM consumption WHERE country IN ('United States', 'China', 'India', 'Japan', 'Germany')
GROUP BY country, year
ORDER BY country, year;








-- 7.What is the average yearly change in emissions per capita for each country?

SELECT
  country,
  year,
  emission,
  emission - LAG(emission) OVER (
    PARTITION BY country
    ORDER BY year
  ) AS yearly_change
FROM emission_3;









-- 8.What is the emission-to-GDP ratio for each country by year?

SELECT g.country, g.year,SUM(e.emission) / SUM(g.value) AS emission_to_gdp_ratio
FROM gdp_3 g jOIN emission_3 e ON g.country = e.country AND g.year = e.year
GROUP BY g.country, g.year ORDER BY g.country, g.year;







-- 9.What is the energy consumption per capita for each country over the last decade?
SELECT
  c.country,
  c.year,
  ROUND(
    SUM(c.consumption) / NULLIF(p.value, 0),
    4
  ) AS energy_consumption_per_capita
FROM consumption c
JOIN population p
  ON c.country = p.countries
 AND c.year = p.year
WHERE c.year >= (SELECT MAX(year) - 10 FROM consumption)
GROUP BY c.country, c.year, p.value
ORDER BY c.country, c.year;





-- 10.How does energy production per capita vary across countries?
SELECT
  pr.country,
  pr.year,
  ROUND(
    SUM(pr.production) / NULLIF(p.value, 0),
    4
  ) AS energy_production_per_capita
FROM production pr
JOIN population p
  ON pr.country = p.countries
 AND pr.year = p.year
GROUP BY pr.country, pr.year, p.value
ORDER BY energy_production_per_capita DESC;




-- 11.Which countries have the highest energy consumption relative to GDP?

SELECT
  g.country,
  g.year,
  ROUND(
    SUM(c.consumption) / NULLIF(SUM(g.value), 0),
    4
  ) AS energy_to_gdp_ratio
FROM gdp_3 g
JOIN consumption c
  ON g.country = c.country
 AND g.year = c.year
GROUP BY g.country, g.year
ORDER BY energy_to_gdp_ratio DESC;




-- 12.What is the correlation between GDP growth and energy production growth?

WITH growth_data AS (
  SELECT
    g.country,
    g.year,
    g.value - LAG(g.value) OVER (PARTITION BY g.country ORDER BY g.year) AS gdp_growth,
    p.production - LAG(p.production) OVER (PARTITION BY p.country ORDER BY p.year) AS energy_growth
  FROM gdp_3 g
  JOIN production p
    ON g.country = p.country
   AND g.year = p.year
)
SELECT
  country,
  gdp_growth,
  energy_growth
FROM growth_data
WHERE gdp_growth IS NOT NULL
  AND energy_growth IS NOT NULL;






-- 13.What are the top 10 countries by population and how do their emissions compare?
WITH top_pop AS (
  SELECT
    countries,
    value
  FROM population
  WHERE year = (SELECT MAX(year) FROM population)
  ORDER BY value DESC
  LIMIT 10
)
SELECT
  tp.countries,
  tp.value,
  e.emission AS total_emission
FROM top_pop tp
JOIN emission_3 e
  ON tp.countries = e.country
 AND e.year = (SELECT MAX(year) FROM emission_3)
ORDER BY tp.value DESC;





-- 14.Which countries have improved (reduced) their per capita emissions the most over the last decade?
WITH decade_data AS (SELECT country,year,per_capita_emission
FROM emission_3 WHERE year IN (
(SELECT MAX(year) FROM emission_3),
    (SELECT MAX(year) - 10 FROM emission_3)
  )
),
comparison AS (
  SELECT
    country,
    MAX(CASE 
        WHEN year = (SELECT MAX(year) FROM emission_3) 
        THEN per_capita_emission END) AS emission_latest,
    MAX(CASE 
        WHEN year = (SELECT MAX(year) - 10 FROM emission_3) 
        THEN per_capita_emission END) AS emission_10y_ago
  FROM decade_data
  GROUP BY country
)
SELECT
  country,
  emission_10y_ago,
  emission_latest,
  ROUND(emission_latest - emission_10y_ago, 3) AS emission_change
FROM comparison
WHERE emission_latest IS NOT NULL
  AND emission_10y_ago IS NOT NULL
ORDER BY emission_change ASC
LIMIT 10;



-- 15. What is the global share (%) of emissions by country?
SELECT
  country,
  SUM(emission) AS country_emission,
  ROUND(
    (SUM(emission) * 100.0) /
    (SELECT SUM(emission) FROM emission_3 WHERE year = (SELECT MAX(year) FROM emission_3)),
    2
  ) AS emission_share_pct
FROM emission_3
WHERE year = (SELECT MAX(year) FROM emission_3)
GROUP BY country
ORDER BY emission_share_pct DESC;




-- 16.What is the global average GDP, emission, and population by year?

SELECT gdp_3.year,AVG(gdp_3.value) AS avg_gdp,
AVG(emission_3.emission)    AS avg_emission,
  AVG(population.value)  AS avg_population
FROM gdp_3 
JOIN emission_3 ON gdp_3.country = emission_3.country AND gdp_3.year = emission_3.year
JOIN population ON gdp_3.country = population.countries AND gdp_3.year = population.year
GROUP BY gdp_3.year ORDER BY gdp_3.year;




