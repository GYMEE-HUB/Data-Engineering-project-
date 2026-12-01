from datetime import datetime

from airflow.sdk import DAG
from airflow.providers.standard.operators.bash import BashOperator


PROJECT_DIR = "/opt/airflow/dbt/olist_dbt_project"
PROFILES_DIR = "/home/airflow/.dbt"


with DAG(
    dag_id="olist_dbt_pipeline",
    description="Olist Data Engineering Pipeline using dbt and Snowflake",
    start_date=datetime(2026, 11, 30),
    schedule="@daily",
    catchup=False,
    tags=["Olist", "dbt", "Snowflake"],
) as dag:

    check_connection = BashOperator(
        task_id="check_snowflake_connection",
        bash_command=f"dbt debug --project-dir {PROJECT_DIR} --profiles-dir {PROFILES_DIR}",
    )

    run_staging = BashOperator(
        task_id="run_staging",
        bash_command=f"dbt run --select path:models/staging --project-dir {PROJECT_DIR} --profiles-dir {PROFILES_DIR}",
    )

    test_staging = BashOperator(
        task_id="test_staging",
        bash_command=f"dbt test --select path:models/staging --project-dir {PROJECT_DIR} --profiles-dir {PROFILES_DIR}",
    )

    run_marts = BashOperator(
        task_id="run_marts",
        bash_command=f"dbt run --select path:models/marts --project-dir {PROJECT_DIR} --profiles-dir {PROFILES_DIR}",
    )

    test_marts = BashOperator(
        task_id="test_marts",
        bash_command=f"dbt test --select path:models/marts --project-dir {PROJECT_DIR} --profiles-dir {PROFILES_DIR}",
    )

    check_connection >> run_staging >> test_staging >> run_marts >> test_marts
