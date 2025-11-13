import os
import pandas as pd
import mysql.connector # or cx_Oracle for Oracle

# --- Configuration ---
DB_CONFIG = {
    'host': 'localhost',
    'user': 'root',
    'password': '1234567890',
    'database': 'your_database_name'
}

REPORT_OUTPUT_DIR = 'reports'
if not os.path.exists(REPORT_OUTPUT_DIR):
    os.makedirs(REPORT_OUTPUT_DIR)

# --- Database Connection ---
def get_db_connection():
    """Establishes and returns a database connection."""
    try:
        conn = mysql.connector.connect(**DB_CONFIG)
        print("Database connection established successfully.")
        return conn
    except mysql.connector.Error as err:
        print(f"Error connecting to database: {err}")
        return None

# --- SQL Execution ---
def execute_sql_procedure(conn, procedure_name, args=None):
    """Executes a stored procedure."""
    try:
        cursor = conn.cursor()
        if args:
            cursor.callproc(procedure_name, args)
        else:
            cursor.callproc(procedure_name)
        conn.commit()
        print(f"Stored procedure '{procedure_name}' executed successfully.")
        cursor.close()
        return True
    except mysql.connector.Error as err:
        print(f"Error executing procedure '{procedure_name}': {err}")
        return False

def fetch_data_from_query(conn, query):
    """Fetches data from a SQL query."""
    try:
        df = pd.read_sql(query, conn)
        print("Data fetched successfully.")
        return df
    except pd.io.sql.DatabaseError as err:
        print(f"Error fetching data: {err}")
        return pd.DataFrame()

# --- Report Generation ---
def generate_excel_report(df, report_name):
    """Generates an Excel report from a DataFrame."""
    file_path = os.path.join(REPORT_OUTPUT_DIR, f"{report_name}.xlsx")
    try:
        df.to_excel(file_path, index=False)
        print(f"Excel report '{report_name}.xlsx' generated at {file_path}")
        return True
    except Exception as e:
        print(f"Error generating Excel report '{report_name}.xlsx': {e}")
        return False

def generate_csv_report(df, report_name):
    """Generates a CSV report from a DataFrame."""
    file_path = os.path.join(REPORT_OUTPUT_DIR, f"{report_name}.csv")
    try:
        df.to_csv(file_path, index=False)
        print(f"CSV report '{report_name}.csv' generated at {file_path}")
        return True
    except Exception as e:
        print(f"Error generating CSV report '{report_name}.csv': {e}")
        return False

# --- Main Automation Logic ---
def run_daily_pipeline():
    """Runs the daily SQL reporting and analytics pipeline."""
    conn = None
    try:
        conn = get_db_connection()
        if not conn:
            return

        # 1. Data Validation and Cleaning
        print("\n--- Step 1: Validating and Cleaning Data ---")
        if not execute_sql_procedure(conn, 'sp_validate_and_clean_data'):
            print("Data validation and cleaning failed. Aborting pipeline.")
            return

        # 2. Update Analytics Tables
        print("\n--- Step 2: Updating Analytics Tables ---")
        if not execute_sql_procedure(conn, 'sp_update_analytics_tables'):
            print("Updating analytics tables failed. Aborting pipeline.")
            return

        # 3. Generate Daily Report Data
        print("\n--- Step 3: Generating Daily Report Data ---")
        if not execute_sql_procedure(conn, 'sp_generate_daily_report'):
            print("Generating daily report data failed. Aborting pipeline.")
            return

        # 4. Fetch Data for Reporting
        print("\n--- Step 4: Fetching Data for Reports ---")
        # This query should select data prepared by sp_generate_daily_report
        report_query = "SELECT * FROM daily_kpi_summary_for_report;" # Assuming a view or table is prepared
        report_df = fetch_data_from_query(conn, report_query)

        if report_df.empty:
            print("No data fetched for daily report. Skipping report generation.")
            return

        # 5. Generate Reports
        print("\n--- Step 5: Generating Reports ---")
        generate_excel_report(report_df, "Daily_KPI_Report")
        generate_csv_report(report_df, "Daily_KPI_Report")

        print("\nAutomated SQL Reporting & Analytics Pipeline completed successfully.")

    finally:
        if conn:
            conn.close()
            print("Database connection closed.")

if __name__ == "__main__":
    run_daily_pipeline()