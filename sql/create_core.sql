CREATE TABLE IF NOT EXISTS core.campaign_desc (
    description TEXT NOT NULL,
    campaign SMALLINT PRIMARY KEY,
    start_day SMALLINT NOT NULL,
    end_day SMALLINT NOT NULL
);

CREATE TABLE IF NOT EXISTS core.product (
    product_id INTEGER PRIMARY KEY,
    manufacturer INTEGER,
    department TEXT,
    brand TEXT,
    commodity_desc TEXT,
    sub_commodity_desc TEXT,
    curr_size_of_product TEXT
);

CREATE TABLE IF NOT EXISTS core.hh_demographic (
    age_desc TEXT,
    marital_status_code TEXT,
    income_desc TEXT,
    homeowner_desc TEXT,
    hh_comp_desc TEXT,
    household_size_desc TEXT,
    kid_category_desc TEXT,
    household_key INTEGER PRIMARY KEY
);

CREATE TABLE IF NOT EXISTS core.campaign_table (
    description TEXT NOT NULL,
    household_key INTEGER,
    campaign SMALLINT REFERENCES core.campaign_desc (campaign),
    PRIMARY KEY (household_key, campaign)
);

CREATE TABLE IF NOT EXISTS core.coupon (
    coupon_upc TEXT,
    product_id INTEGER REFERENCES core.product (product_id),
    campaign SMALLINT REFERENCES core.campaign_desc (campaign),
    PRIMARY KEY (campaign, coupon_upc, product_id)
);

CREATE TABLE IF NOT EXISTS core.coupon_redempt (
    household_key INTEGER,
    day SMALLINT,
    coupon_upc TEXT,
    campaign SMALLINT REFERENCES core.campaign_desc (campaign),
    PRIMARY KEY (household_key, campaign, coupon_upc, day)
);

CREATE TABLE IF NOT EXISTS core.transaction_data (
    household_key INTEGER NOT NULL,
    basket_id BIGINT,
    day SMALLINT NOT NULL,
    product_id INTEGER REFERENCES core.product (product_id),
    quantity INTEGER NOT NULL,
    sales_value NUMERIC(10, 2) NOT NULL,
    store_id INTEGER NOT NULL,
    retail_disc NUMERIC(5, 2) NOT NULL,
    trans_time TIME NOT NULL,
    week_no SMALLINT NOT NULL,
    coupon_disc NUMERIC(5, 2) NOT NULL,
    coupon_match_disc NUMERIC(5, 2) NOT NULL,
    PRIMARY KEY (basket_id, product_id)
);

CREATE TABLE IF NOT EXISTS core.causal_data (
    product_id INTEGER REFERENCES core.product (product_id),
    store_id INTEGER,
    week_no SMALLINT,
    display TEXT,
    mailer TEXT,
    PRIMARY KEY (product_id, store_id, week_no, display, mailer)
);
