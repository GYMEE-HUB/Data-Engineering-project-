USE Depi_Project;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.schemas
    WHERE name = 'DW'
)
    EXEC('CREATE SCHEMA DW');
GO


CREATE TABLE DW.Dim_Customer (
    Customer_Key INT IDENTITY(1,1) PRIMARY KEY,
    customer_id NVARCHAR(50) NOT NULL,
    customer_unique_id NVARCHAR(50) NOT NULL,
    customer_zip_code_prefix INT NOT NULL,
    customer_city NVARCHAR(50) NOT NULL,
    customer_state NVARCHAR(50) NOT NULL
);
GO


INSERT INTO DW.Dim_Customer (
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    customer_city,
    customer_state
)
SELECT
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    customer_city,
    customer_state
FROM dbo.Customers;
GO


CREATE TABLE DW.Dim_Product (
    Product_Key INT IDENTITY(1,1) PRIMARY KEY,
    product_id NVARCHAR(50) NOT NULL,
    product_category_name NVARCHAR(50) NULL,
    product_category_name_english NVARCHAR(50) NULL,
    product_name_lenght TINYINT NULL,
    product_description_lenght SMALLINT NULL,
    product_photos_qty TINYINT NULL,
    product_weight_g INT NULL,
    product_length_cm TINYINT NULL,
    product_height_cm TINYINT NULL,
    product_width_cm TINYINT NULL
);
GO


INSERT INTO DW.Dim_Product (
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
SELECT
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
FROM dbo.Products;
GO


CREATE TABLE DW.Dim_Seller (
    Seller_Key INT IDENTITY(1,1) PRIMARY KEY,
    seller_id NVARCHAR(50) NOT NULL,
    seller_zip_code_prefix INT NOT NULL,
    seller_city NVARCHAR(50) NULL,
    seller_state NVARCHAR(50) NOT NULL
);
GO


INSERT INTO DW.Dim_Seller (
    seller_id,
    seller_zip_code_prefix,
    seller_city,
    seller_state
)
SELECT
    seller_id,
    seller_zip_code_prefix,
    seller_city,
    seller_state
FROM dbo.Sellers;
GO


CREATE TABLE DW.Dim_Date (
    Date_Key INT PRIMARY KEY,
    Full_Date DATE NOT NULL,
    Day_Number INT NOT NULL,
    Month_Number INT NOT NULL,
    Month_Name NVARCHAR(20) NOT NULL,
    Quarter_Number INT NOT NULL,
    Year_Number INT NOT NULL
);
GO


INSERT INTO DW.Dim_Date (
    Date_Key,
    Full_Date,
    Day_Number,
    Month_Number,
    Month_Name,
    Quarter_Number,
    Year_Number
)
SELECT DISTINCT
    CONVERT(INT, CONVERT(CHAR(8), CAST(order_purchase_timestamp AS DATE), 112)),
    CAST(order_purchase_timestamp AS DATE),
    DAY(order_purchase_timestamp),
    MONTH(order_purchase_timestamp),
    DATENAME(MONTH, order_purchase_timestamp),
    DATEPART(QUARTER, order_purchase_timestamp),
    YEAR(order_purchase_timestamp)
FROM dbo.Orders;
GO


CREATE TABLE DW.Fact_Order_Items (
    Order_Item_Key INT IDENTITY(1,1) PRIMARY KEY,

    order_id NVARCHAR(50) NOT NULL,
    order_item_id TINYINT NOT NULL,

    Customer_Key INT NOT NULL,
    Product_Key INT NOT NULL,
    Seller_Key INT NOT NULL,
    Date_Key INT NOT NULL,

    Price FLOAT NOT NULL,
    Cost FLOAT NOT NULL,
    Freight FLOAT NOT NULL,
    Gross_Profit FLOAT NOT NULL,
    Net_Profit FLOAT NOT NULL,

    CONSTRAINT FK_Fact_Customer
        FOREIGN KEY (Customer_Key)
        REFERENCES DW.Dim_Customer(Customer_Key),

    CONSTRAINT FK_Fact_Product
        FOREIGN KEY (Product_Key)
        REFERENCES DW.Dim_Product(Product_Key),

    CONSTRAINT FK_Fact_Seller
        FOREIGN KEY (Seller_Key)
        REFERENCES DW.Dim_Seller(Seller_Key),

    CONSTRAINT FK_Fact_Date
        FOREIGN KEY (Date_Key)
        REFERENCES DW.Dim_Date(Date_Key)
);
GO


INSERT INTO DW.Fact_Order_Items (
    order_id,
    order_item_id,
    Customer_Key,
    Product_Key,
    Seller_Key,
    Date_Key,
    Price,
    Cost,
    Freight,
    Gross_Profit,
    Net_Profit
)
SELECT
    oi.order_id,
    oi.order_item_id,
    dc.Customer_Key,
    dp.Product_Key,
    ds.Seller_Key,
    dd.Date_Key,
    oi.price,
    oi.cost,
    oi.freight_value,
    oi.gross_profit,
    oi.net_profit
FROM dbo.Order_Items oi
INNER JOIN dbo.Orders o
    ON oi.order_id = o.order_id
INNER JOIN DW.Dim_Customer dc
    ON o.customer_id = dc.customer_id
INNER JOIN DW.Dim_Product dp
    ON oi.product_id = dp.product_id
INNER JOIN DW.Dim_Seller ds
    ON oi.seller_id = ds.seller_id
INNER JOIN DW.Dim_Date dd
    ON CAST(o.order_purchase_timestamp AS DATE) = dd.Full_Date;
GO


CREATE OR ALTER PROCEDURE DW.usp_LoadDataWarehouse
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- 1. Load Customers
        INSERT INTO DW.Dim_Customer (
            customer_id,
            customer_unique_id,
            customer_zip_code_prefix,
            customer_city,
            customer_state
        )
        SELECT
            c.customer_id,
            c.customer_unique_id,
            c.customer_zip_code_prefix,
            c.customer_city,
            c.customer_state
        FROM dbo.Customers c
        WHERE NOT EXISTS (
            SELECT 1
            FROM DW.Dim_Customer d
            WHERE d.customer_id = c.customer_id
        );

        -- 2. Load Products
        INSERT INTO DW.Dim_Product (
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
        SELECT
            p.product_id,
            p.product_category_name,
            p.product_category_name_english,
            p.product_name_lenght,
            p.product_description_lenght,
            p.product_photos_qty,
            p.product_weight_g,
            p.product_length_cm,
            p.product_height_cm,
            p.product_width_cm
        FROM dbo.Products p
        WHERE NOT EXISTS (
            SELECT 1
            FROM DW.Dim_Product d
            WHERE d.product_id = p.product_id
        );

        -- 3. Load Sellers
        INSERT INTO DW.Dim_Seller (
            seller_id,
            seller_zip_code_prefix,
            seller_city,
            seller_state
        )
        SELECT
            s.seller_id,
            s.seller_zip_code_prefix,
            s.seller_city,
            s.seller_state
        FROM dbo.Sellers s
        WHERE NOT EXISTS (
            SELECT 1
            FROM DW.Dim_Seller d
            WHERE d.seller_id = s.seller_id
        );

        -- 4. Load Dates
        INSERT INTO DW.Dim_Date (
            Date_Key,
            Full_Date,
            Day_Number,
            Month_Number,
            Month_Name,
            Quarter_Number,
            Year_Number
        )
        SELECT DISTINCT
            CONVERT(INT, CONVERT(CHAR(8), CAST(o.order_purchase_timestamp AS DATE), 112)),
            CAST(o.order_purchase_timestamp AS DATE),
            DAY(o.order_purchase_timestamp),
            MONTH(o.order_purchase_timestamp),
            DATENAME(MONTH, o.order_purchase_timestamp),
            DATEPART(QUARTER, o.order_purchase_timestamp),
            YEAR(o.order_purchase_timestamp)
        FROM dbo.Orders o
        WHERE NOT EXISTS (
            SELECT 1
            FROM DW.Dim_Date d
            WHERE d.Full_Date = CAST(o.order_purchase_timestamp AS DATE)
        );

        -- 5. Load Fact Table
        INSERT INTO DW.Fact_Order_Items (
            order_id,
            order_item_id,
            Customer_Key,
            Product_Key,
            Seller_Key,
            Date_Key,
            Price,
            Cost,
            Freight,
            Gross_Profit,
            Net_Profit
        )
        SELECT
            oi.order_id,
            oi.order_item_id,
            dc.Customer_Key,
            dp.Product_Key,
            ds.Seller_Key,
            dd.Date_Key,
            oi.price,
            oi.cost,
            oi.freight_value,
            oi.gross_profit,
            oi.net_profit
        FROM dbo.Order_Items oi
        INNER JOIN dbo.Orders o
            ON oi.order_id = o.order_id
        INNER JOIN DW.Dim_Customer dc
            ON o.customer_id = dc.customer_id
        INNER JOIN DW.Dim_Product dp
            ON oi.product_id = dp.product_id
        INNER JOIN DW.Dim_Seller ds
            ON oi.seller_id = ds.seller_id
        INNER JOIN DW.Dim_Date dd
            ON CAST(o.order_purchase_timestamp AS DATE) = dd.Full_Date
        WHERE NOT EXISTS (
            SELECT 1
            FROM DW.Fact_Order_Items f
            WHERE f.order_id = oi.order_id
              AND f.order_item_id = oi.order_item_id
        );

        COMMIT TRANSACTION;
    END TRY

    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO


