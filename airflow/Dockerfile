FROM apache/airflow:3.4.0

USER airflow

COPY --chown=airflow:root constraints.txt /tmp/constraints.txt

RUN python -c "p='/tmp/constraints.txt'; s=open(p).read(); blocked=('pathspec==','more-itertools=='); open(p,'w').write('\n'.join(x for x in s.splitlines() if not x.lower().startswith(blocked)))" && pip install --no-cache-dir --constraint /tmp/constraints.txt dbt-core==1.12.6 dbt-snowflake==1.12.5