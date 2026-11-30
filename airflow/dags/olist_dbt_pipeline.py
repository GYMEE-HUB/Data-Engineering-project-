from datetime import datetime

from airflow.sdk import DAG
from airflow.providers.standard.operators.bash import BashOperator


with DAG(
    dag_id="olist_dbt_pipeline",
    description="Run Olist Data Engineering pipeline using dbt and Snowflake",
    start_date=datetime(2026, 11, 30),
    schedule="@daily",
    catchup=False,
    tags=["Olist", "dbt", "Snowflake"],
) as dag:

    dbt_build = BashOperator(
        task_id="dbt_build",
        bash_command=(
            "dbt build "
            "--project-dir /opt/airflow/dbt/olist_dbt_project "
            "--profiles-dir /home/airflow/.dbt"
        ),
    )