-- Проверка первичных ключей

SELECT
	COUNT(*) as total_rows,
	COUNT(DISTINCT NULLIF(campaign, '')) as unique_campaign,
	COUNT(*) - COUNT(NULLIF(campaign, '')) as nulls_campaign
FROM raw.campaign_desc;

SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT (
    COALESCE(NULLIF(basket_id, ''), '<EMPTY>'),
    COALESCE(NULLIF(product_id, ''), '<EMPTY>')
  )) AS unique_combo,
  COUNT(*) FILTER (
    WHERE NULLIF(basket_id, '') IS NULL
       OR NULLIF(product_id, '') IS NULL
  ) AS bad_rows_combo
FROM raw.transaction_data;

SET work_mem = '512MB';
SELECT
  SUM(cnt) AS total_rows,
  COUNT(*) AS unique_combo,
  SUM(bad_cnt) AS bad_rows_combo
FROM (
  SELECT
    NULLIF(store_id, '') AS s,
    NULLIF(product_id, '') AS p,
    NULLIF(week_no, '') AS w,
    COUNT(*) AS cnt,
    COUNT(*) FILTER (
      WHERE NULLIF(store_id, '') IS NULL
         OR NULLIF(product_id, '') IS NULL
         OR NULLIF(week_no, '') IS NULL
    ) AS bad_cnt
  FROM raw.causal_data
  GROUP BY 1, 2, 3
) t;
RESET work_mem;

SELECT
	COUNT(*) as total_rows,
	COUNT(DISTINCT NULLIF(product_id, '')) as unique_product_id,
	COUNT(*) - COUNT(NULLIF(product_id, '')) as nulls_product_id
FROM raw.product;

SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT (
    COALESCE(NULLIF(campaign, ''), '<EMPTY>'),
    COALESCE(NULLIF(coupon_upc, ''), '<EMPTY>'),
    COALESCE(NULLIF(product_id, ''), '<EMPTY>')
  )) AS unique_combo,
  COUNT(*) FILTER (
    WHERE NULLIF(campaign, '') IS NULL
       OR NULLIF(product_id, '') IS NULL
       OR NULLIF(coupon_upc, '') IS NULL
  ) AS bad_rows_combo
FROM raw.coupon;

SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT (
    COALESCE(NULLIF(campaign, ''), '<EMPTY>'),
    COALESCE(NULLIF(coupon_upc, ''), '<EMPTY>'),
    COALESCE(NULLIF(household_key, ''), '<EMPTY>'),
    COALESCE(NULLIF(day, ''), '<EMPTY>')
  )) AS unique_combo,
  COUNT(*) FILTER (
    WHERE NULLIF(campaign, '') IS NULL
       OR NULLIF(household_key, '') IS NULL
       OR NULLIF(coupon_upc, '') IS NULL
       OR NULLIF(day, '') IS NULL
  ) AS bad_rows_combo
FROM raw.coupon_redempt;

SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT (
    COALESCE(NULLIF(household_key, ''), '<EMPTY>'),
    COALESCE(NULLIF(campaign, ''), '<EMPTY>')
  )) AS unique_combo,
  COUNT(*) FILTER (
    WHERE NULLIF(household_key, '') IS NULL
       OR NULLIF(campaign, '') IS NULL
  ) AS bad_rows_combo
FROM raw.campaign_table;

SELECT
	COUNT(*) as total_rows,
	COUNT(DISTINCT NULLIF(household_key, '')) as unique_household_key,
	COUNT(*) - COUNT(NULLIF(household_key, '')) as nulls_household_key
FROM raw.hh_demographic;


-- Анализ дубликатов

-- coupon: 5164 лишние записи, исключаем в core через DISTINCT.
SELECT campaign,
	coupon_upc,
	product_id,
	COUNT(*) as cnt
FROM raw.coupon
GROUP BY campaign, coupon_upc, product_id
HAVING COUNT(*) > 1
ORDER BY cnt DESC;

-- causal_data: 15245 лишних записей относительно предполагаемого ключа, полных дубликатов нет.
SET work_mem = '512MB';
SELECT product_id,
	store_id,
	week_no,
	display,
	mailer,
	COUNT(*) as cnt
FROM raw.causal_data
GROUP BY product_id, store_id, week_no, display, mailer
HAVING COUNT(*) > 1
ORDER BY cnt DESC;
RESET work_mem;

SET work_mem = '512MB';
WITH
duplicates_key as (
	SELECT product_id,
		store_id,
		week_no
	FROM raw.causal_data
	GROUP BY product_id, store_id, week_no
	HAVING COUNT(*) > 1
	LIMIT 20
)
SELECT cd.product_id,
	cd.store_id,
	cd.week_no,
	cd.display,
	cd.mailer
FROM duplicates_key dk
INNER JOIN raw.causal_data cd
	ON dk.product_id = cd.product_id
		AND dk.store_id = cd.store_id
		AND dk.week_no = cd.week_no;
RESET work_mem;

-- Коды продвижения товаров

SET work_mem = '512MB';
SELECT display,
	COUNT(*) as cnt
FROM raw.causal_data
GROUP BY display;
RESET work_mem;

SET work_mem = '512MB';
SELECT mailer,
	COUNT(*) as cnt
FROM raw.causal_data
GROUP BY mailer;
RESET work_mem;

-- Проверка ссылочной целостности

SELECT td.product_id
FROM raw.transaction_data td
WHERE NOT EXISTS (
	SELECT *
	FROM raw.product p
	WHERE td.product_id = p.product_id
);

SELECT cd.product_id
FROM raw.causal_data cd
WHERE NOT EXISTS (
	SELECT *
	FROM raw.product p
	WHERE cd.product_id = p.product_id
);

SELECT c.product_id
FROM raw.coupon c
WHERE NOT EXISTS (
	SELECT *
	FROM raw.product p
	WHERE c.product_id = p.product_id
);

SELECT c.campaign
FROM raw.coupon c
WHERE NOT EXISTS (
	SELECT *
	FROM raw.campaign_desc cd
	WHERE c.campaign = cd.campaign
);

SELECT ct.campaign
FROM raw.campaign_table ct
WHERE NOT EXISTS (
	SELECT *
	FROM raw.campaign_desc cd
	WHERE ct.campaign = cd.campaign
);

SELECT cr.campaign
FROM raw.coupon_redempt cr
WHERE NOT EXISTS (
	SELECT *
	FROM raw.campaign_desc cd
	WHERE cr.campaign = cd.campaign
);

-- Проверка данных о покупках

SELECT MIN(quantity::numeric) as min_quantity,
	MAX(quantity::numeric) as max_quantity,
	COUNT(quantity) FILTER (WHERE quantity::numeric = 0) as zero_quantity,
	COUNT(quantity) FILTER (WHERE quantity::numeric < 0) as negative_quantity,

	MIN(sales_value::numeric) as min_sales_value,
	MAX(sales_value::numeric) as max_sales_value,
	COUNT(sales_value) FILTER (WHERE sales_value::numeric = 0) as zero_sales_value,
	COUNT(sales_value) FILTER (WHERE sales_value::numeric < 0) as negative_sales_value,

	MIN(retail_disc::numeric) as min_retail_disc,
	MAX(retail_disc::numeric) as max_retail_disc,
	COUNT(retail_disc) FILTER (WHERE retail_disc::numeric > 0) as positive_retail_disc,

	MIN(coupon_disc::numeric) as min_coupon_disc,
	MAX(coupon_disc::numeric) as max_coupon_disc,
	COUNT(coupon_disc) FILTER (WHERE coupon_disc::numeric > 0) as positive_coupon_disc,

	MIN(coupon_match_disc::numeric) as min_coupon_match_disc,
	MAX(coupon_match_disc::numeric) as max_coupon_match_disc,
	COUNT(coupon_match_disc) FILTER (WHERE coupon_match_disc::numeric > 0) as positive_coupon_match_disc,

	MIN(day::numeric) as min_day,
	MAX(day::numeric) as max_day,

	MIN(week_no::numeric) as min_week_no,
	MAX(week_no::numeric) as max_week_no
FROM raw.transaction_data;

SELECT COUNT(*) FILTER (WHERE NULLIF(quantity, '') IS NULL) as null_quantity,
	COUNT(*) FILTER (WHERE NULLIF(sales_value, '') IS NULL) as null_sales_value,
	COUNT(*) FILTER (WHERE NULLIF(retail_disc, '') IS NULL) as null_retail_disc,
	COUNT(*) FILTER (WHERE NULLIF(coupon_disc, '') IS NULL) as null_coupon_disc,
	COUNT(*) FILTER (WHERE NULLIF(coupon_match_disc, '') IS NULL) as null_coupon_match_disc,
	COUNT(*) FILTER (WHERE NULLIF(day, '') IS NULL) as null_day,
	COUNT(*) FILTER (WHERE NULLIF(week_no, '') IS NULL) as null_week_no
FROM raw.transaction_data;

SELECT td.quantity,
	td.product_id,
	p.brand,
	p.department,
	p.manufacturer,
	p.curr_size_of_product
FROM raw.transaction_data td
JOIN raw.product p ON td.product_id = p.product_id
ORDER BY quantity::numeric DESC
LIMIT 20;

SELECT *
FROM raw.transaction_data
WHERE retail_disc::numeric > 0;
