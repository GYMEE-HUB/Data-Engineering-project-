import tomllib
import snowflake.connector

with open(".streamlit/secrets.toml", "rb") as file:
    config = tomllib.load(file)["snowflake"]

conn = snowflake.connector.connect(
    account=config["account"],
    user=config["user"],
    warehouse=config["warehouse"],
    database=config["database"],
    schema=config["schema"],
    role=config["role"],
    private_key_file=config["private_key_path"]
)

cursor = conn.cursor()

cursor.execute("SELECT COUNT(*) FROM FACT_ORDER_ITEMS")
print("FACT_ORDER_ITEMS rows:", cursor.fetchone()[0])

cursor.execute("SELECT COUNT(*) FROM FACT_PAYMENTS")
print("FACT_PAYMENTS rows:", cursor.fetchone()[0])

print("SNOWFLAKE CONNECTION SUCCESSFUL!")

cursor.close()
conn.close()
