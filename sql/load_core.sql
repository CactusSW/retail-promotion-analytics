BEGIN;

TRUNCATE TABLE
    core.campaign_desc,
    core.product,
    core.hh_demographic,
    core.campaign_table,
    core.coupon,
    core.coupon_redempt,
    core.transaction_data,
    core.causal_data;

INSERT INTO core.campaign_desc (description, campaign, start_day, end_day)
SELECT description, campaign::SMALLINT, start_day::SMALLINT, end_day::SMALLINT
FROM raw.campaign_desc;

INSERT INTO core.product (
    product_id, manufacturer, department, brand, commodity_desc,
    sub_commodity_desc, curr_size_of_product
)
SELECT
    product_id::INTEGER,
    NULLIF(manufacturer, '')::INTEGER,
    department,
    brand,
    commodity_desc,
    sub_commodity_desc,
    curr_size_of_product
FROM raw.product;

INSERT INTO core.hh_demographic (
    age_desc, marital_status_code, income_desc, homeowner_desc, hh_comp_desc,
    household_size_desc, kid_category_desc, household_key
)
SELECT
    age_desc, marital_status_code, income_desc, homeowner_desc, hh_comp_desc,
    household_size_desc, kid_category_desc, household_key::INTEGER
FROM raw.hh_demographic;

INSERT INTO core.campaign_table (description, household_key, campaign)
SELECT description, household_key::INTEGER, campaign::SMALLINT
FROM raw.campaign_table;

INSERT INTO core.coupon (coupon_upc, product_id, campaign)
SELECT coupon_upc, product_id::INTEGER, campaign::SMALLINT
FROM (
    SELECT DISTINCT coupon_upc, product_id, campaign
    FROM raw.coupon
) AS distinct_coupons;

INSERT INTO core.coupon_redempt (household_key, day, coupon_upc, campaign)
SELECT household_key::INTEGER, day::SMALLINT, coupon_upc, campaign::SMALLINT
FROM raw.coupon_redempt;

INSERT INTO core.transaction_data (
    household_key, basket_id, day, product_id, quantity, sales_value,
    store_id, retail_disc, trans_time, week_no, coupon_disc, coupon_match_disc
)
SELECT
    household_key::INTEGER,
    basket_id::BIGINT,
    day::SMALLINT,
    product_id::INTEGER,
    quantity::INTEGER,
    sales_value::NUMERIC(10, 2),
    store_id::INTEGER,
    retail_disc::NUMERIC(5, 2),
    MAKE_TIME(trans_time::INTEGER / 100, trans_time::INTEGER % 100, 0),
    week_no::SMALLINT,
    coupon_disc::NUMERIC(5, 2),
    coupon_match_disc::NUMERIC(5, 2)
FROM raw.transaction_data;

INSERT INTO core.causal_data (product_id, store_id, week_no, display, mailer)
SELECT product_id::INTEGER, store_id::INTEGER, week_no::SMALLINT, display, mailer
FROM raw.causal_data;

SELECT 'campaign_desc' AS table_name, COUNT(*) AS actual_rows, 30 AS expected_rows
FROM core.campaign_desc
UNION ALL
SELECT 'campaign_table', COUNT(*), 7208 FROM core.campaign_table
UNION ALL
SELECT 'causal_data', COUNT(*), 36786524 FROM core.causal_data
UNION ALL
SELECT 'coupon', COUNT(*), 119384 FROM core.coupon
UNION ALL
SELECT 'coupon_redempt', COUNT(*), 2318 FROM core.coupon_redempt
UNION ALL
SELECT 'hh_demographic', COUNT(*), 801 FROM core.hh_demographic
UNION ALL
SELECT 'product', COUNT(*), 92353 FROM core.product
UNION ALL
SELECT 'transaction_data', COUNT(*), 2595732 FROM core.transaction_data;

COMMIT;
