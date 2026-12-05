USE Depi_Project;
GO

CREATE TABLE dbo.Customers (
    customer_id NVARCHAR(50) NOT NULL,
    customer_unique_id NVARCHAR(50) NOT NULL,
    customer_zip_code_prefix INT NOT NULL,
    customer_city NVARCHAR(50) NOT NULL,
    customer_state NVARCHAR(50) NOT NULL,

    CONSTRAINT PK_Customers
        PRIMARY KEY (customer_id)
);
GO

CREATE TABLE dbo.Products (
    product_id NVARCHAR(50) NOT NULL,
    product_category_name NVARCHAR(50) NULL,
    product_category_name_english NVARCHAR(50) NULL,
    product_name_lenght TINYINT NULL,
    product_description_lenght SMALLINT NULL,
    product_photos_qty TINYINT NULL,
    product_weight_g INT NULL,
    product_length_cm TINYINT NULL,
    product_height_cm TINYINT NULL,
    product_width_cm TINYINT NULL,

    CONSTRAINT PK_Products
        PRIMARY KEY (product_id)
);
GO

CREATE TABLE dbo.Sellers (
    seller_id NVARCHAR(50) NOT NULL,
    seller_zip_code_prefix INT NOT NULL,
    seller_city NVARCHAR(50) NULL,
    seller_state NVARCHAR(50) NOT NULL,

    CONSTRAINT PK_Sellers
        PRIMARY KEY (seller_id)
);
GO

CREATE TABLE dbo.Orders (
    order_id NVARCHAR(50) NOT NULL,
    customer_id NVARCHAR(50) NOT NULL,
    order_status NVARCHAR(50) NOT NULL,
    is_canceled BIT NOT NULL,
    is_delivered BIT NOT NULL,
    order_purchase_timestamp DATETIME2 NOT NULL,
    order_approved_at DATETIME2 NULL,
    order_delivered_carrier_date DATETIME2 NULL,
    order_delivered_customer_date DATETIME2 NULL,
    order_estimated_delivery_date DATETIME2 NOT NULL,
    shipping_limit_date DATETIME2 NOT NULL,
    flag_carrier_before_approval BIT NOT NULL,
    flag_delivery_before_carrier TINYINT NOT NULL,

    CONSTRAINT PK_Orders
        PRIMARY KEY (order_id),

    CONSTRAINT FK_Orders_Customers
        FOREIGN KEY (customer_id)
        REFERENCES dbo.Customers(customer_id)
);
GO


ALTER TABLE dbo.Orders
DROP COLUMN shipping_limit_date;
GO

CREATE TABLE dbo.Order_Items (
    order_id NVARCHAR(50) NOT NULL,
    order_item_id TINYINT NOT NULL,
    product_id NVARCHAR(50) NOT NULL,
    seller_id NVARCHAR(50) NOT NULL,
    shipping_limit_date DATETIME2 NOT NULL,
    is_first_item_in_order BIT NOT NULL,
    price FLOAT NOT NULL,
    freight_value FLOAT NOT NULL,
    cost FLOAT NOT NULL,
    gross_profit FLOAT NOT NULL,
    net_profit FLOAT NOT NULL,

    CONSTRAINT PK_Order_Items
        PRIMARY KEY (order_id, order_item_id),

    CONSTRAINT FK_Order_Items_Orders
        FOREIGN KEY (order_id)
        REFERENCES dbo.Orders(order_id),

    CONSTRAINT FK_Order_Items_Products
        FOREIGN KEY (product_id)
        REFERENCES dbo.Products(product_id),

    CONSTRAINT FK_Order_Items_Sellers
        FOREIGN KEY (seller_id)
        REFERENCES dbo.Sellers(seller_id)
);
GO

CREATE TABLE dbo.Payments (
    order_id NVARCHAR(50) NOT NULL,
    payment_sequential TINYINT NOT NULL,
    payment_type NVARCHAR(50) NOT NULL,
    payment_installments TINYINT NULL,
    payment_value FLOAT NOT NULL,

    CONSTRAINT PK_Payments
        PRIMARY KEY (order_id, payment_sequential),

    CONSTRAINT FK_Payments_Orders
        FOREIGN KEY (order_id)
        REFERENCES dbo.Orders(order_id)
);
GO

INSERT INTO dbo.Customers (
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    customer_city,
    customer_state
)
SELECT DISTINCT
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    customer_city,
    customer_state
FROM dbo.olist_cleaned;

INSERT INTO dbo.Products (
    product_id,
    product_category_name,
    product_category_name_english,
    product_name_lenght,
    product_description_lenght,
    product_photos_qty,
    product_weight_g,
    product_length_cm,
    product_height_cm,
    product_width_cm
)
SELECT DISTINCT
    product_id,
    product_category_name,
    product_category_name_english,
    product_name_lenght,
    product_description_lenght,
    product_photos_qty,
    product_weight_g,
    product_length_cm,
    product_height_cm,
    product_width_cm
FROM dbo.olist_cleaned;

INSERT INTO dbo.Sellers (
    seller_id,
    seller_zip_code_prefix,
    seller_city,
    seller_state
)
SELECT DISTINCT
    seller_id,
    seller_zip_code_prefix,
    seller_city,
    seller_state
FROM dbo.olist_cleaned;

INSERT INTO dbo.Orders (
    order_id,
    customer_id,
    order_status,
    is_canceled,
    is_delivered,
    order_purchase_timestamp,
    order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date,
    flag_carrier_before_approval,
    flag_delivery_before_carrier
)
SELECT DISTINCT
    order_id,
    customer_id,
    order_status,
    is_canceled,
    is_delivered,
    order_purchase_timestamp,
    order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date,
    flag_carrier_before_approval,
    flag_delivery_before_carrier
FROM dbo.olist_cleaned;

INSERT INTO dbo.Order_Items (
    order_id,
    order_item_id,
    product_id,
    seller_id,
    shipping_limit_date,
    is_first_item_in_order,
    price,
    freight_value,
    cost,
    gross_profit,
    net_profit
)
SELECT
    order_id,
    order_item_id,
    product_id,
    seller_id,
    shipping_limit_date,
    is_first_item_in_order,
    price,
    freight_value,
    cost,
    gross_profit,
    net_profit
FROM dbo.olist_cleaned;

INSERT INTO dbo.Payments (
    order_id,
    payment_sequential,
    payment_type,
    payment_installments,
    payment_value
)
SELECT
    order_id,
    payment_sequential,
    payment_type,
    payment_installments,
    payment_value
FROM dbo.order_payments_imported;

CREATE VIEW dbo.vw_Monthly_Sales
AS
SELECT
    YEAR(o.order_purchase_timestamp) AS Order_Year,
    MONTH(o.order_purchase_timestamp) AS Order_Month,

    COUNT(DISTINCT o.order_id) AS Total_Orders,

    COUNT(*) AS Total_Items,

    CAST(ROUND(SUM(oi.price), 2) AS DECIMAL(18,2))
        AS Total_Sales,

    CAST(ROUND(
        SUM(oi.price) / COUNT(DISTINCT o.order_id),
        2
    ) AS DECIMAL(18,2)) AS Average_Order_Value

FROM dbo.Orders o

INNER JOIN dbo.Order_Items oi
    ON o.order_id = oi.order_id

GROUP BY
    YEAR(o.order_purchase_timestamp),
    MONTH(o.order_purchase_timestamp);
GO

CREATE VIEW dbo.vw_Category_Sales
AS
SELECT
    p.product_category_name_english AS Product_Category,

    COUNT(DISTINCT oi.order_id) AS Total_Orders,

    COUNT(*) AS Total_Items,

    CAST(
        ROUND(SUM(oi.price), 2)
        AS DECIMAL(18,2)
    ) AS Total_Sales

FROM dbo.Order_Items oi

INNER JOIN dbo.Products p
    ON oi.product_id = p.product_id

GROUP BY
    p.product_category_name_english;
GO

CREATE VIEW dbo.vw_Order_Status
AS
SELECT
    order_status AS Order_Status,
    COUNT(*) AS Total_Orders,
    CAST(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER ()
        AS DECIMAL(5,2)
    ) AS Order_Percentage
FROM dbo.Orders
GROUP BY order_status;
GO

CREATE VIEW dbo.vw_Profit_Analysis
AS
SELECT
    CAST(ROUND(SUM(price), 2) AS DECIMAL(18,2)) AS Total_Sales,
    CAST(ROUND(SUM(cost), 2) AS DECIMAL(18,2)) AS Total_Cost,
    CAST(ROUND(SUM(gross_profit), 2) AS DECIMAL(18,2)) AS Gross_Profit,
    CAST(ROUND(SUM(freight_value), 2) AS DECIMAL(18,2)) AS Total_Freight,
    CAST(ROUND(SUM(net_profit), 2) AS DECIMAL(18,2)) AS Net_Profit,
    CAST(
        ROUND(100.0 * SUM(net_profit) / NULLIF(SUM(price), 0), 2)
        AS DECIMAL(10,2)
    ) AS Net_Profit_Margin
FROM dbo.Order_Items;
GO

CREATE VIEW dbo.vw_Payment_Analysis
AS
SELECT
    payment_type AS Payment_Method,
    COUNT(*) AS Total_Payments,
    COUNT(DISTINCT order_id) AS Total_Orders,
    CAST(
        ROUND(SUM(payment_value), 2)
        AS DECIMAL(18,2)
    ) AS Total_Payment_Value,
    CAST(
        ROUND(AVG(payment_value), 2)
        AS DECIMAL(18,2)
    ) AS Average_Payment_Value
FROM dbo.Payments
GROUP BY payment_type;
GO

CREATE VIEW dbo.vw_Seller_Analysis
AS
SELECT
    s.seller_id,
    s.seller_city,
    s.seller_state,
    COUNT(DISTINCT oi.order_id) AS Total_Orders,
    COUNT(*) AS Total_Items,
    CAST(ROUND(SUM(oi.price), 2) AS DECIMAL(18,2)) AS Total_Sales,
    CAST(ROUND(SUM(oi.net_profit), 2) AS DECIMAL(18,2)) AS Net_Profit
FROM dbo.Sellers s
INNER JOIN dbo.Order_Items oi
    ON s.seller_id = oi.seller_id
GROUP BY
    s.seller_id,
    s.seller_city,
    s.seller_state;
GO

CREATE VIEW dbo.vw_Delivery_Performance
AS
SELECT
    COUNT(*) AS Total_Delivered_Orders,

    CAST(
        ROUND(
            AVG(
                CAST(
                    DATEDIFF(
                        DAY,
                        order_purchase_timestamp,
                        order_delivered_customer_date
                    ) AS FLOAT
                )
            ), 2
        ) AS DECIMAL(10,2)
    ) AS Average_Delivery_Days,

    SUM(
        CASE
            WHEN order_delivered_customer_date > order_estimated_delivery_date
            THEN 1 ELSE 0
        END
    ) AS Late_Orders,

    SUM(
        CASE
            WHEN order_delivered_customer_date <= order_estimated_delivery_date
            THEN 1 ELSE 0
        END
    ) AS On_Time_Or_Early_Orders

FROM dbo.Orders
WHERE is_delivered = 1
  AND order_delivered_customer_date IS NOT NULL;
GO

CREATE OR ALTER VIEW dbo.vw_Customer_Analysis
AS
SELECT
    c.customer_unique_id,

    COUNT(DISTINCT o.order_id) AS Total_Orders,

    CAST(
        ROUND(SUM(oi.price), 2)
        AS DECIMAL(18,2)
    ) AS Total_Spending,

    CAST(
        ROUND(AVG(CAST(oi.price AS FLOAT)), 2)
        AS DECIMAL(18,2)
    ) AS Average_Item_Price

FROM dbo.Customers c
INNER JOIN dbo.Orders o
    ON c.customer_id = o.customer_id
INNER JOIN dbo.Order_Items oi
    ON o.order_id = oi.order_id

GROUP BY c.customer_unique_id;
GO

CREATE OR ALTER VIEW dbo.vw_Data_Quality
AS
SELECT
    COUNT(*) AS Total_Orders,

    SUM(CASE
        WHEN order_approved_at IS NULL
        THEN 1 ELSE 0
    END) AS Missing_Approval_Date,

    SUM(CASE
        WHEN order_delivered_carrier_date IS NULL
        THEN 1 ELSE 0
    END) AS Missing_Carrier_Date,

    SUM(CASE
        WHEN order_delivered_customer_date IS NULL
        THEN 1 ELSE 0
    END) AS Missing_Customer_Delivery_Date,

    SUM(CASE
        WHEN order_status = 'delivered'
         AND order_delivered_customer_date IS NULL
        THEN 1 ELSE 0
    END) AS Delivered_Without_Delivery_Date,

    SUM(CASE
        WHEN order_delivered_carrier_date < order_purchase_timestamp
          OR order_delivered_carrier_date < order_approved_at
          OR order_delivered_customer_date < order_delivered_carrier_date
        THEN 1 ELSE 0
    END) AS Orders_With_Date_Issues

FROM dbo.Orders;
GO


CREATE OR ALTER VIEW dbo.vw_Sales_By_State AS
SELECT
    c.customer_state AS State,
    COUNT(DISTINCT o.order_id) AS Total_Orders,
    CAST(SUM(oi.price) AS DECIMAL(18,2)) AS Total_Sales
FROM dbo.Orders o
JOIN dbo.Customers c
    ON o.customer_id = c.customer_id
JOIN dbo.Order_Items oi
    ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_state;
GO

SELECT *
FROM dbo.vw_Sales_By_State
ORDER BY Total_Sales DESC;


CREATE OR ALTER VIEW dbo.vw_Top10_Cities_Revenue AS
SELECT TOP 10
    c.customer_city,
    CAST(ROUND(SUM(oi.price), 2) AS DECIMAL(18,2)) AS Total_Revenue
FROM dbo.Orders o
INNER JOIN dbo.Customers c
    ON o.customer_id = c.customer_id
INNER JOIN dbo.Order_Items oi
    ON o.order_id = oi.order_id
WHERE o.is_delivered = 1
GROUP BY c.customer_city
ORDER BY Total_Revenue DESC;
GO

SELECT *
FROM dbo.vw_Top10_Cities_Revenue
ORDER BY Total_Revenue DESC;


CREATE OR ALTER VIEW dbo.vw_Top10_Slowest_Cities AS
SELECT TOP 10
    c.customer_city,
    CAST(
        ROUND(
            AVG(
                CAST(
                    DATEDIFF(
                        DAY,
                        o.order_purchase_timestamp,
                        o.order_delivered_customer_date
                    ) AS FLOAT
                )
            ),
            2
        ) AS DECIMAL(10,2)
    ) AS Avg_Delivery_Days
FROM dbo.Orders o
INNER JOIN dbo.Customers c
    ON o.customer_id = c.customer_id
WHERE o.is_delivered = 1
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_city
ORDER BY Avg_Delivery_Days DESC;
GO

SELECT *
FROM dbo.vw_Top10_Slowest_Cities
ORDER BY Avg_Delivery_Days DESC;


