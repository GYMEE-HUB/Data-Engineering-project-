import streamlit as st
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
import snowflake.connector
import tomllib

st.set_page_config(
    page_title="Olist Analytics",
    page_icon="🛒",
    layout="wide"
)

st.markdown("""
<style>
.main {
    background-color: #F5F7FB;
}
[data-testid="stMetric"] {
    background: white;
    padding: 20px;
    border-radius: 12px;
    border: 1px solid #E5E7EB;
}
h1, h2, h3 {
    color: #172554;
}
</style>
""", unsafe_allow_html=True)


@st.cache_data(ttl=600)
def load_data():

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

    order_query = """
    SELECT
        F.ORDER_ID,
        F.ORDER_ITEM_ID,
        F.PRODUCT_ID,
        F.SELLER_ID,
        F.PRICE,
        F.FREIGHT_VALUE,
        F.ITEM_TOTAL,
        F.COST,
        F.GROSS_PROFIT,
        F.NET_PROFIT,
        S.ORDER_PURCHASE_TIMESTAMP,
        S.ORDER_STATUS,
        S.IS_CANCELED,
        S.CUSTOMER_CITY,
        S.CUSTOMER_STATE,
        S.PRODUCT_CATEGORY_NAME
    FROM OLIST_DB.MARTS.FACT_ORDER_ITEMS F
    LEFT JOIN (
        SELECT
            ORDER_ID,
            ORDER_ITEM_ID,
            ORDER_PURCHASE_TIMESTAMP,
            ORDER_STATUS,
            IS_CANCELED,
            CUSTOMER_CITY,
            CUSTOMER_STATE,
            PRODUCT_CATEGORY_NAME
        FROM OLIST_DB.STAGING.STG_OLIST
        QUALIFY ROW_NUMBER() OVER (
            PARTITION BY ORDER_ID, ORDER_ITEM_ID
            ORDER BY PAYMENT_SEQUENTIAL
        ) = 1
    ) S
    ON F.ORDER_ID = S.ORDER_ID
    AND F.ORDER_ITEM_ID = S.ORDER_ITEM_ID
    """

    payment_query = """
    SELECT
        ORDER_ID,
        PAYMENT_SEQUENTIAL,
        PAYMENT_TYPE,
        PAYMENT_INSTALLMENTS,
        PAYMENT_VALUE
    FROM OLIST_DB.MARTS.FACT_PAYMENTS
    """

    orders = pd.read_sql(order_query, conn)
    payments = pd.read_sql(payment_query, conn)

    conn.close()

    orders.columns = orders.columns.str.upper()
    payments.columns = payments.columns.str.upper()

    orders["ORDER_PURCHASE_TIMESTAMP"] = pd.to_datetime(
        orders["ORDER_PURCHASE_TIMESTAMP"], errors="coerce"
    )

    return orders, payments


try:
    orders, payments = load_data()

except Exception as e:
    st.error("Could not connect to Snowflake or load data.")
    st.exception(e)
    st.stop()


st.sidebar.title("🛒 Olist Analytics")
st.sidebar.caption("Brazilian E-Commerce Intelligence")

page = st.sidebar.radio(
    "Navigation",
    [
        "Executive Overview",
        "Sales Analysis",
        "Orders Analysis",
        "Payments Analysis",
        "Profit Analysis"
    ]
)

st.sidebar.divider()

st.sidebar.subheader("Filters")

states = sorted(
    orders["CUSTOMER_STATE"].dropna().unique().tolist()
)

selected_states = st.sidebar.multiselect(
    "Customer State",
    states,
    default=states
)

categories = sorted(
    orders["PRODUCT_CATEGORY_NAME"].dropna().unique().tolist()
)

selected_categories = st.sidebar.multiselect(
    "Product Category",
    categories,
    default=categories
)

filtered = orders[
    orders["CUSTOMER_STATE"].isin(selected_states)
    & orders["PRODUCT_CATEGORY_NAME"].isin(selected_categories)
].copy()

if filtered.empty:
    st.warning("No data available for the selected filters.")
    st.stop()

filtered_payments = payments[
    payments["ORDER_ID"].isin(filtered["ORDER_ID"].unique())
].copy()

total_orders = filtered["ORDER_ID"].nunique()
total_revenue = filtered["ITEM_TOTAL"].sum()
total_profit = filtered["NET_PROFIT"].sum()
total_payments = filtered_payments["PAYMENT_VALUE"].sum()

st.title("🛒 Olist E-Commerce Analytics")
st.caption("End-to-End Data Engineering Project | Snowflake + dbt + Streamlit")

st.divider()


if page == "Executive Overview":

    st.subheader("Executive Overview")

    c1, c2, c3, c4 = st.columns(4)

    c1.metric("Total Orders", f"{total_orders:,}")
    c2.metric("Item Revenue", f"${total_revenue:,.2f}")
    c3.metric("Net Profit", f"${total_profit:,.2f}")
    c4.metric("Payment Value", f"${total_payments:,.2f}")

    st.divider()

    left, right = st.columns(2)

    monthly = (
        filtered.dropna(subset=["ORDER_PURCHASE_TIMESTAMP"])
        .assign(
            MONTH=lambda x: x["ORDER_PURCHASE_TIMESTAMP"].dt.to_period("M").astype(str)
        )
        .groupby("MONTH", as_index=False)["ITEM_TOTAL"].sum()
    )

    fig = px.line(
        monthly,
        x="MONTH",
        y="ITEM_TOTAL",
        markers=True,
        title="Monthly Revenue Trend",
        template="plotly_white"
    )

    left.plotly_chart(fig, width='stretch')

    state_sales = (
        filtered.groupby("CUSTOMER_STATE", as_index=False)["ITEM_TOTAL"]
        .sum()
        .sort_values("ITEM_TOTAL", ascending=False)
    )

    fig = px.bar(
        state_sales,
        x="CUSTOMER_STATE",
        y="ITEM_TOTAL",
        title="Revenue by State",
        template="plotly_white"
    )

    right.plotly_chart(fig, width='stretch')

    left, right = st.columns(2)

    status = filtered.groupby("ORDER_STATUS").size().reset_index(name="COUNT")

    fig = px.pie(
        status,
        names="ORDER_STATUS",
        values="COUNT",
        hole=0.5,
        title="Order Status Distribution"
    )

    left.plotly_chart(fig, width='stretch')

    category = (
        filtered.groupby("PRODUCT_CATEGORY_NAME", as_index=False)["ITEM_TOTAL"]
        .sum()
        .nlargest(10, "ITEM_TOTAL")
    )

    fig = px.bar(
        category.sort_values("ITEM_TOTAL"),
        x="ITEM_TOTAL",
        y="PRODUCT_CATEGORY_NAME",
        orientation="h",
        title="Top 10 Product Categories",
        template="plotly_white"
    )

    right.plotly_chart(fig, width='stretch')


elif page == "Sales Analysis":

    st.subheader("Sales Performance")

    left, right = st.columns(2)

    category = (
        filtered.groupby("PRODUCT_CATEGORY_NAME", as_index=False)["ITEM_TOTAL"]
        .sum()
        .nlargest(15, "ITEM_TOTAL")
    )

    fig = px.bar(
        category.sort_values("ITEM_TOTAL"),
        x="ITEM_TOTAL",
        y="PRODUCT_CATEGORY_NAME",
        orientation="h",
        title="Revenue by Product Category"
    )

    left.plotly_chart(fig, width='stretch')

    monthly = (
        filtered.dropna(subset=["ORDER_PURCHASE_TIMESTAMP"])
        .assign(
            MONTH=lambda x: x["ORDER_PURCHASE_TIMESTAMP"].dt.to_period("M").astype(str)
        )
        .groupby("MONTH", as_index=False)["ITEM_TOTAL"].sum()
    )

    fig = px.area(
        monthly,
        x="MONTH",
        y="ITEM_TOTAL",
        title="Monthly Sales Trend"
    )

    right.plotly_chart(fig, width='stretch')

    st.subheader("Top 10 Sellers")

    sellers = (
        filtered.groupby("SELLER_ID", as_index=False)["ITEM_TOTAL"]
        .sum()
        .nlargest(10, "ITEM_TOTAL")
    )

    fig = px.bar(
        sellers,
        x="SELLER_ID",
        y="ITEM_TOTAL",
        title="Top Sellers by Revenue"
    )

    st.plotly_chart(fig, width='stretch')


elif page == "Orders Analysis":

    st.subheader("Order Intelligence")

    c1, c2, c3 = st.columns(3)

    c1.metric("Total Orders", f"{total_orders:,}")

    canceled = filtered[
        filtered["IS_CANCELED"].astype(str).str.upper().isin(["TRUE", "1", "YES"])
    ]["ORDER_ID"].nunique()

    c2.metric("Canceled Orders", f"{canceled:,}")

    c3.metric(
        "Cancellation Rate",
        f"{(canceled / total_orders * 100) if total_orders else 0:.2f}%"
    )

    left, right = st.columns(2)

    status = filtered.groupby("ORDER_STATUS").size().reset_index(name="COUNT")

    fig = px.pie(
        status,
        names="ORDER_STATUS",
        values="COUNT",
        hole=0.45,
        title="Orders by Status"
    )

    left.plotly_chart(fig, width='stretch')

    state_orders = (
        filtered.groupby("CUSTOMER_STATE")["ORDER_ID"]
        .nunique()
        .reset_index(name="ORDERS")
        .sort_values("ORDERS", ascending=False)
    )

    fig = px.bar(
        state_orders,
        x="CUSTOMER_STATE",
        y="ORDERS",
        title="Orders by Customer State"
    )

    right.plotly_chart(fig, width='stretch')

    st.subheader("Order Data")

    st.dataframe(filtered.head(100), width='stretch')


elif page == "Payments Analysis":

    st.subheader("Payment Intelligence")

    c1, c2, c3 = st.columns(3)

    c1.metric("Payment Records", f"{len(filtered_payments):,}")

    c2.metric(
        "Total Payment Value",
        f"${filtered_payments['PAYMENT_VALUE'].sum():,.2f}"
    )

    c3.metric(
        "Average Installments",
        f"{filtered_payments['PAYMENT_INSTALLMENTS'].mean():.2f}"
    )

    left, right = st.columns(2)

    methods = (
        filtered_payments.groupby("PAYMENT_TYPE", as_index=False)["PAYMENT_VALUE"]
        .sum()
    )

    fig = px.pie(
        methods,
        names="PAYMENT_TYPE",
        values="PAYMENT_VALUE",
        hole=0.5,
        title="Payment Methods"
    )

    left.plotly_chart(fig, width='stretch')

    installments = (
        filtered_payments.groupby("PAYMENT_INSTALLMENTS")
        .size()
        .reset_index(name="COUNT")
    )

    fig = px.bar(
        installments,
        x="PAYMENT_INSTALLMENTS",
        y="COUNT",
        title="Payment Installments Distribution"
    )

    right.plotly_chart(fig, width='stretch')

    st.subheader("Payment Records")

    st.dataframe(filtered_payments, width='stretch')


elif page == "Profit Analysis":

    st.subheader("Profitability Analysis")

    c1, c2, c3 = st.columns(3)

    c1.metric("Revenue", f"${filtered['ITEM_TOTAL'].sum():,.2f}")

    c2.metric("Gross Profit", f"${filtered['GROSS_PROFIT'].sum():,.2f}")

    c3.metric("Net Profit", f"${filtered['NET_PROFIT'].sum():,.2f}")

    left, right = st.columns(2)

    profit = (
        filtered.groupby("PRODUCT_CATEGORY_NAME", as_index=False)
        [["GROSS_PROFIT", "NET_PROFIT"]]
        .sum()
        .nlargest(10, "NET_PROFIT")
    )

    fig = go.Figure()

    fig.add_trace(go.Bar(
        name="Gross Profit",
        x=profit["PRODUCT_CATEGORY_NAME"],
        y=profit["GROSS_PROFIT"]
    ))

    fig.add_trace(go.Bar(
        name="Net Profit",
        x=profit["PRODUCT_CATEGORY_NAME"],
        y=profit["NET_PROFIT"]
    ))

    fig.update_layout(
        title="Gross Profit vs Net Profit",
        barmode="group",
        template="plotly_white"
    )

    left.plotly_chart(fig, width='stretch')

    sellers = (
        filtered.groupby("SELLER_ID", as_index=False)["NET_PROFIT"]
        .sum()
        .nlargest(10, "NET_PROFIT")
    )

    fig = px.bar(
        sellers,
        x="SELLER_ID",
        y="NET_PROFIT",
        title="Top 10 Sellers by Net Profit"
    )

    right.plotly_chart(fig, width='stretch')


st.divider()

st.caption(
    "Olist Data Engineering Project | Python | Streamlit | Snowflake | dbt | Apache Airflow"
)

st.markdown("""
<style>

/* Main background */
.stApp {
    background:
        radial-gradient(ellipse at 10% 10%, rgba(95, 0, 255, 0.20), transparent 35%),
        radial-gradient(ellipse at 90% 20%, rgba(0, 180, 255, 0.16), transparent 35%),
        radial-gradient(ellipse at 50% 100%, rgba(255, 0, 170, 0.12), transparent 40%),
        #030306;
    color: #FFFFFF;
}

/* Main content */
section[data-testid="stMain"] {
    background: transparent;
}

/* Sidebar */
section[data-testid="stSidebar"] {
    background: linear-gradient(180deg, #080817, #100923, #05050A);
    border-right: 1px solid rgba(139, 92, 246, 0.35);
}

/* Titles */
h1 {
    background: linear-gradient(90deg, #00E5FF, #A855F7, #FF36B7);
    -webkit-background-clip: text;
    -webkit-text-fill-color: transparent;
    font-weight: 900 !important;
}

h2, h3 {
    color: #DCCBFF !important;
}

/* KPI Cards */
[data-testid="stMetric"] {
    background: linear-gradient(135deg,
        rgba(25, 20, 55, 0.95),
        rgba(8, 15, 35, 0.95));
    border: 1px solid rgba(0, 229, 255, 0.45);
    border-radius: 18px;
    padding: 22px;
    box-shadow:
        0 0 12px rgba(0, 229, 255, 0.12),
        0 0 25px rgba(168, 85, 247, 0.12);
    transition: all 0.3s ease;
}

[data-testid="stMetric"]:hover {
    transform: translateY(-5px);
    border-color: #A855F7;
    box-shadow: 0 0 25px rgba(168, 85, 247, 0.45);
}

[data-testid="stMetricLabel"] {
    color: #A5B4FC !important;
}

[data-testid="stMetricValue"] {
    color: #00E5FF !important;
    font-weight: 800;
}

/* Charts containers */
div[data-testid="stPlotlyChart"] {
    background: rgba(12, 12, 28, 0.75);
    border: 1px solid rgba(168, 85, 247, 0.25);
    border-radius: 18px;
    padding: 10px;
    box-shadow: 0 0 18px rgba(0, 100, 255, 0.10);
}

/* Buttons */
.stButton button {
    background: linear-gradient(90deg, #6D28D9, #2563EB);
    color: white;
    border: none;
    border-radius: 10px;
}

/* Sidebar text */
section[data-testid="stSidebar"] * {
    color: #E0E7FF;
}

/* Dividers */
hr {
    border-color: rgba(139, 92, 246, 0.35);
}

/* Captions */
.stCaption {
    color: #94A3B8;
}

</style>
""", unsafe_allow_html=True)


