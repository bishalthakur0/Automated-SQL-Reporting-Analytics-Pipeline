-- SQL Schema for Automated SQL Reporting & Analytics Pipeline

-- --- Staging Tables ---

-- raw_sales_data
CREATE TABLE raw_sales_data (
    sale_id VARCHAR(255) PRIMARY KEY,
    product_id VARCHAR(255),
    customer_id VARCHAR(255),
    sale_date DATETIME,
    amount DECIMAL(10, 2),
    quantity INT,
    -- Add other raw sales data fields as needed
    ingestion_timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- raw_user_data
CREATE TABLE raw_user_data (
    user_id VARCHAR(255) PRIMARY KEY,
    registration_date DATETIME,
    country VARCHAR(255),
    -- Add other raw user data fields as needed
    ingestion_timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- raw_transactions
CREATE TABLE raw_transactions (
    transaction_id VARCHAR(255) PRIMARY KEY,
    user_id VARCHAR(255),
    transaction_date DATETIME,
    transaction_type VARCHAR(50),
    amount DECIMAL(10, 2),
    -- Add other raw transaction data fields as needed
    ingestion_timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- --- Analytics Tables ---

-- fact_sales
CREATE TABLE fact_sales (
    fact_id INT AUTO_INCREMENT PRIMARY KEY,
    sale_id VARCHAR(255) UNIQUE,
    product_id VARCHAR(255),
    customer_id VARCHAR(255),
    sale_date DATE,
    sale_month VARCHAR(7),
    total_amount DECIMAL(10, 2),
    total_quantity INT,
    -- Add other derived sales metrics
    processed_timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- daily_kpi_summary
CREATE TABLE daily_kpi_summary (
    summary_date DATE PRIMARY KEY,
    total_revenue DECIMAL(15, 2),
    daily_active_users INT,
    repeat_customer_rate DECIMAL(5, 2),
    conversion_rate DECIMAL(5, 2),
    month_over_month_growth DECIMAL(5, 2),
    -- Add other KPIs
    processed_timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- user_activity_summary
CREATE TABLE user_activity_summary (
    activity_date DATE,
    user_id VARCHAR(255),
    total_transactions INT,
    total_spent DECIMAL(10, 2),
    PRIMARY KEY (activity_date, user_id),
    processed_timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- --- Triggers for Data Validation (Example for MySQL) ---
-- Example: Prevent NULL amount in raw_sales_data
DELIMITER //
CREATE TRIGGER before_insert_raw_sales_data
BEFORE INSERT ON raw_sales_data
FOR EACH ROW
BEGIN
    IF NEW.amount IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Amount cannot be NULL in raw_sales_data';
    END IF;
END;//
DELIMITER ;

-- --- Stored Procedures (Examples for MySQL) ---

-- sp_validate_and_clean_data
DELIMITER //
CREATE PROCEDURE sp_validate_and_clean_data()
BEGIN
    -- Example: Delete sales records with NULL amounts (or move to an error table)
    DELETE FROM raw_sales_data WHERE amount IS NULL;
    
    -- Example: Clean user data (e.g., standardize country names)
    -- UPDATE raw_user_data SET country = UPPER(country);
    
    -- Add more validation and cleaning logic here
    SELECT 'Data validation and cleaning completed.' AS Status;
END;//
DELIMITER ;

-- sp_update_analytics_tables
DELIMITER //
CREATE PROCEDURE sp_update_analytics_tables()
BEGIN
    -- Populate fact_sales from raw_sales_data
    INSERT INTO fact_sales (sale_id, product_id, customer_id, sale_date, sale_month, total_amount, total_quantity)
    SELECT
        rsd.sale_id,
        rsd.product_id,
        rsd.customer_id,
        DATE(rsd.sale_date) AS sale_date,
        DATE_FORMAT(rsd.sale_date, '%Y-%m') AS sale_month,
        rsd.amount AS total_amount,
        rsd.quantity AS total_quantity
    FROM raw_sales_data rsd
    ON DUPLICATE KEY UPDATE
        product_id = VALUES(product_id),
        customer_id = VALUES(customer_id),
        sale_date = VALUES(sale_date),
        sale_month = VALUES(sale_month),
        total_amount = VALUES(total_amount),
        total_quantity = VALUES(total_quantity);

    -- Calculate and update daily_kpi_summary
    INSERT INTO daily_kpi_summary (summary_date, total_revenue, daily_active_users, repeat_customer_rate, conversion_rate, month_over_month_growth)
    SELECT
        CURRENT_DATE() AS summary_date,
        (SELECT SUM(total_amount) FROM fact_sales WHERE sale_date = CURRENT_DATE()) AS total_revenue,
        (SELECT COUNT(DISTINCT user_id) FROM raw_user_data WHERE registration_date = CURRENT_DATE()) AS daily_active_users,
        -- Placeholder for actual KPI calculations
        0.00 AS repeat_customer_rate,
        0.00 AS conversion_rate,
        0.00 AS month_over_month_growth
    ON DUPLICATE KEY UPDATE
        total_revenue = VALUES(total_revenue),
        daily_active_users = VALUES(daily_active_users),
        repeat_customer_rate = VALUES(repeat_customer_rate),
        conversion_rate = VALUES(conversion_rate),
        month_over_month_growth = VALUES(month_over_month_growth);

    -- Populate user_activity_summary
    INSERT INTO user_activity_summary (activity_date, user_id, total_transactions, total_spent)
    SELECT
        DATE(rt.transaction_date) AS activity_date,
        rt.user_id,
        COUNT(rt.transaction_id) AS total_transactions,
        SUM(rt.amount) AS total_spent
    FROM raw_transactions rt
    WHERE DATE(rt.transaction_date) = CURRENT_DATE()
    GROUP BY DATE(rt.transaction_date), rt.user_id
    ON DUPLICATE KEY UPDATE
        total_transactions = VALUES(total_transactions),
        total_spent = VALUES(total_spent);

    SELECT 'Analytics tables updated.' AS Status;
END;//
DELIMITER ;

-- sp_generate_daily_report
DELIMITER //
CREATE PROCEDURE sp_generate_daily_report()
BEGIN
    -- This procedure would typically prepare a final dataset for reporting.
    -- For simplicity, let's assume it creates a view or populates a temporary table
    -- that daily_kpi_summary_for_report in data_driven.py can query.
    
    -- Example: Create a temporary table or view for the report
    DROP VIEW IF EXISTS daily_kpi_summary_for_report;
    CREATE VIEW daily_kpi_summary_for_report AS
    SELECT
        summary_date,
        total_revenue,
        daily_active_users,
        repeat_customer_rate,
        conversion_rate,
        month_over_month_growth
    FROM daily_kpi_summary
    WHERE summary_date = CURRENT_DATE();
    
    SELECT 'Daily report data prepared.' AS Status;
END;//
DELIMITER ;

-- Example: sp_export_report_datasets (if needed for direct SQL export)
-- DELIMITER //
-- CREATE PROCEDURE sp_export_report_datasets()
-- BEGIN
--     -- Logic to export data directly from SQL if Python is not used for final export
-- END;//
-- DELIMITER ;