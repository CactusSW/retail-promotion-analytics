
SELECT SUM(sales_value) as revenue,
	COUNT(DISTINCT household_key) as active_households,
	COUNT(DISTINCT basket_id) as number_of_baskets,
	SUM(sales_value) / COUNT(DISTINCT basket_id)::numeric as avg_basket_value,
	COUNT(DISTINCT basket_id) / COUNT(DISTINCT household_key)::numeric as purchase_frequency,
	SUM(sales_value) / COUNT(DISTINCT household_key)::numeric as revenue_per_household,
	SUM(sales_value - retail_disc - coupon_match_disc) as gross_sales,
	-SUM(retail_disc + coupon_match_disc) / SUM(sales_value - retail_disc - coupon_match_disc) as retail_discount_rate
FROM core.transaction_data;

WITH
week_stats as (
	SELECT week_no,
		SUM(sales_value) as revenue,
		COUNT(DISTINCT household_key)::numeric as active_households,
		COUNT(DISTINCT basket_id) as number_of_baskets,
		SUM(sales_value) / COUNT(DISTINCT basket_id)::numeric as avg_basket_value,
		COUNT(DISTINCT basket_id) / COUNT(DISTINCT household_key)::numeric as purchase_frequency,
		SUM(sales_value) / COUNT(DISTINCT household_key)::numeric as revenue_per_household,
		SUM(sales_value - retail_disc - coupon_match_disc) as gross_sales,
		-SUM(retail_disc + coupon_match_disc) / NULLIF(SUM(sales_value - retail_disc - coupon_match_disc), 0)::numeric as retail_discount_rate
	FROM core.transaction_data
	GROUP BY week_no
	ORDER BY week_no
),
wow_stats as (
	SELECT week_no,
		revenue,
		LAG(revenue) OVER (ORDER BY week_no) as prev_revenue,
		active_households,
		LAG(active_households) OVER (ORDER BY week_no) as prev_active_households,
		number_of_baskets,
		avg_basket_value,
		LAG(avg_basket_value) OVER (ORDER BY week_no) as prev_avg_basket_value,
		purchase_frequency,
		LAG(purchase_frequency) OVER (ORDER BY week_no) as prev_purchase_frequency,
		revenue_per_household,
		gross_sales,
		retail_discount_rate
	FROM week_stats
)

SELECT week_no,
	revenue,
	revenue / NULLIF(prev_revenue, 0) - 1 as revenue_wow,
	AVG(revenue) OVER (ORDER BY week_no ROWS BETWEEN 3 PRECEDING AND CURRENT ROW) as revenue_ma4,
	active_households,
	active_households / prev_active_households - 1 as households_wow,
	purchase_frequency,
	purchase_frequency / prev_purchase_frequency - 1 as purchase_frequency_wow,
	avg_basket_value,
	avg_basket_value / prev_avg_basket_value - 1 as avg_basket_value_wow,
	number_of_baskets,
	revenue_per_household,
	gross_sales,
	retail_discount_rate
FROM wow_stats
ORDER BY week_no;