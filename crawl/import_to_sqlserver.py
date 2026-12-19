# -*- coding: utf-8 -*-
# 第4步：先写暂存表 CarStaging，校验后合并入正式表 Car（跳过已存在 ID）
import pandas as pd
import pyodbc

df = pd.read_csv("clean_cars.csv")

conn = pyodbc.connect(
    "DRIVER={ODBC Driver 17 for SQL Server};"
    "SERVER=localhost\\SQLEXPRESS;"
    "DATABASE=UsedCarDB;"
    "Trusted_Connection=yes;"
)
cur = conn.cursor()

# 1) 暂存表不存在则自动创建
cur.execute("""
IF OBJECT_ID('dbo.CarStaging','U') IS NULL
CREATE TABLE dbo.CarStaging(
    car_id        CHAR(10) PRIMARY KEY,
    brand         VARCHAR(30),
    model         VARCHAR(30),
    color         CHAR(10),
    register_date DATE,
    mileage       INT,
    price         DECIMAL(10,2),
    car_status    VARCHAR(20),
    staff_id      CHAR(10)
)
""")

# 2) 清空暂存表后逐行写入
cur.execute("TRUNCATE TABLE dbo.CarStaging")
for _, r in df.iterrows():
    cur.execute("""
        INSERT INTO dbo.CarStaging
        (car_id, brand, model, color, register_date, mileage, price, car_status, staff_id)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    """, r.car_id, r.brand, r.model, r.color, r.register_date,
        int(r.mileage), float(r.price), r.car_status, r.staff_id)
conn.commit()

# 3) 清洗校验后合并入正式表：ID 不重复、价格>0、里程在 0~1000000 之间
cur.execute("""
    INSERT INTO dbo.Car
    (car_id, brand, model, color, register_date, mileage, price, car_status, in_store_time, staff_id)
    SELECT s.car_id, s.brand, s.model, s.color, s.register_date, s.mileage,
           s.price, s.car_status, GETDATE(), s.staff_id
    FROM dbo.CarStaging s
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Car c WHERE c.car_id = s.car_id)
      AND s.price > 0
      AND s.mileage BETWEEN 0 AND 1000000
""")
conn.commit()

cur.execute("SELECT COUNT(*) FROM dbo.Car")
print("Car表总数:", cur.fetchone()[0])
conn.close()
