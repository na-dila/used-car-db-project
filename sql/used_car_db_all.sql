-- =====================================================================
-- 二手车销售管理数据库 UsedCarDB 全量建库脚本（SQL Server）
-- 顺序：建库 → 数据表 → 视图 → 索引 → 存储过程 → 约束
-- 说明：在全新 SQL Server 实例上按本文件顺序依次执行即可
-- =====================================================================

-- 1. 建库（使用 SQL Server 默认数据目录，不写死本机磁盘路径）
CREATE DATABASE UsedCarDB;
GO
USE UsedCarDB;
GO

-- 2. 销售人员表
CREATE TABLE Salesperson (
    staff_id   CHAR(10) PRIMARY KEY,
    name       VARCHAR(20) NOT NULL,
    gender     CHAR(2),
    phone      VARCHAR(15) UNIQUE,
    hire_date  DATE,
    department VARCHAR(50) DEFAULT '销售部'
);
GO

-- 3. 客户表
CREATE TABLE Customer(
    customer_id     CHAR(10) PRIMARY KEY,
    customer_name   CHAR(20) NOT NULL,
    customer_sex    CHAR(2),
    customer_tele   VARCHAR(20) NOT NULL,
    target_car_type VARCHAR(30),
    customer_type   VARCHAR(20),
    register_time   DATETIME
);
GO

-- 4. 车辆表
CREATE TABLE Car(
    car_id        CHAR(10) PRIMARY KEY,
    brand         VARCHAR(30) NOT NULL,
    model         VARCHAR(30) NOT NULL,
    color         CHAR(10),
    register_date DATETIME,
    mileage       FLOAT,
    price         DECIMAL(10,2),
    car_status    VARCHAR(20),
    in_store_time  DATETIME,
    staff_id      CHAR(10),
    FOREIGN KEY (staff_id) REFERENCES Salesperson(staff_id)
);
GO

-- 5. 订单表
CREATE TABLE Orders(
    order_id      CHAR(10) PRIMARY KEY,
    order_date    DATETIME NOT NULL,
    deal_price    DECIMAL(10,2) NOT NULL,
    pay_method    VARCHAR(20),
    order_status  VARCHAR(20),
    car_id        CHAR(10),
    customer_id   CHAR(10),
    staff_id      CHAR(10),
    FOREIGN KEY (car_id) REFERENCES Car(car_id),
    FOREIGN KEY (customer_id) REFERENCES Customer(customer_id),
    FOREIGN KEY (staff_id) REFERENCES Salesperson(staff_id)
);
GO

-- 6. 意向表（客户与车辆之间的多对多联系）
CREATE TABLE Intention(
    customer_id  CHAR(10),
    car_id       CHAR(10),
    consult_time DATETIME NOT NULL,
    PRIMARY KEY(customer_id, car_id),
    FOREIGN KEY (customer_id) REFERENCES Customer(customer_id),
    FOREIGN KEY (car_id) REFERENCES Car(car_id)
);
GO

-- 7. 视图：车辆销售明细（关联订单、车辆、客户、销售人员）
CREATE VIEW V_CarSalesDetail
AS
SELECT
    o.order_id,
    o.order_date,
    c.car_id,
    c.brand,
    c.model,
    c.color,
    o.deal_price,
    o.pay_method,
    cu.customer_name
FROM Orders o
JOIN Car c       ON o.car_id = c.car_id
JOIN Customer cu ON o.customer_id = cu.customer_id
JOIN Salesperson s ON o.staff_id = s.staff_id;
GO

-- 8. 视图：销售人员业绩统计
CREATE VIEW V_SalesPerf
AS
SELECT
    s.staff_id,
    s.department,
    COUNT(o.order_id)  AS sell_num,
    SUM(o.deal_price)  AS total_money
FROM Salesperson s
LEFT JOIN Orders o ON s.staff_id = o.staff_id
GROUP BY s.staff_id, s.department;
GO

-- 9. 普通索引
-- 说明：客户电话的唯一性由下方唯一约束 UQ_Cus_Phone 保证，这里不再重复建唯一索引
CREATE NONCLUSTERED INDEX IX_Car_BrandModel ON Car(brand, model);
GO
CREATE NONCLUSTERED INDEX IX_Orders_Date ON Orders(order_date);
GO

-- 10. 存储过程：按品牌模糊搜索在库车辆
CREATE PROC P_SearchCar
@brand_key VARCHAR(50)
AS
BEGIN
    SELECT car_id, brand, model, price, car_status
    FROM Car
    WHERE brand LIKE '%' + @brand_key + '%' AND car_status = '在库';
END
GO

-- 11. 存储过程：按时间段统计订单数、总成交额、均价
CREATE PROC P_SaleStat
@start DATETIME, @end DATETIME
AS
BEGIN
    SELECT COUNT(order_id)        AS 订单数,
           SUM(deal_price)        AS 总成交额,
           AVG(deal_price)        AS 均价
    FROM Orders
    WHERE order_date BETWEEN @start AND @end;
END
GO

-- 12. 存储过程：成交下单（事务：插入订单 + 车辆置为已售，任意一步失败回滚）
CREATE PROC P_CarSell
@oid CHAR(10), @cid CHAR(10), @cuid CHAR(10), @sid CHAR(10),
@price DECIMAL(10,2), @pay VARCHAR(20)
AS
BEGIN
    BEGIN TRANSACTION
    BEGIN TRY
        INSERT INTO Orders(order_id, order_date, deal_price, pay_method, order_status,
                           car_id, customer_id, staff_id)
        VALUES(@oid, GETDATE(), @price, @pay, '已成交', @cid, @cuid, @sid);

        UPDATE Car SET car_status = '已售' WHERE car_id = @cid;

        COMMIT TRANSACTION;
        PRINT '销售成功';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        PRINT ERROR_MESSAGE();
    END CATCH
END
GO

-- 13. 唯一约束
ALTER TABLE Customer ADD CONSTRAINT UQ_Cus_Phone UNIQUE(customer_tele);
ALTER TABLE Orders  ADD CONSTRAINT UQ_Order_Car  UNIQUE(car_id);
GO

-- 14. CHECK 约束
ALTER TABLE Car     ADD CONSTRAINT CK_Car_Price    CHECK(price > 0);
ALTER TABLE Car     ADD CONSTRAINT CK_Car_Mileage  CHECK(mileage >= 0);
ALTER TABLE Orders  ADD CONSTRAINT CK_Order_Price   CHECK(deal_price > 0);
GO
