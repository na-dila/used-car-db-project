# -*- coding: utf-8 -*-
# 第3步：清洗并映射成二手车字段，生成 clean_cars.csv
import pandas as pd

df = pd.read_csv("raw_books.csv")

# 价格去掉 £ 符号和千分位逗号，转成浮点
df["price"] = (
    df["price"].str.replace("£", "", regex=False)
               .str.replace(",", "", regex=False)
               .astype(float)
)

# 评分英文映射成数字
rating_map = {"One": 1, "Two": 2, "Three": 3, "Four": 4, "Five": 5}
df["rating_num"] = df["rating"].map(rating_map)

# 按标题+链接去重
df = df.drop_duplicates(subset=["title", "link"])

cars = pd.DataFrame({
    # car_id 用 C 开头，避免和表里已有的 000001~000012 主键冲突
    "car_id": [f"C{10000 + i}" for i in range(len(df))],
    "brand": df["title"].str.split().str[0],
    # model 列在表里是 varchar(30)，最多截 30 个字符
    "model": df["title"].str.slice(0, 30),
    "color": "未知",
    "register_date": "2020-01-01",
    "mileage": df["rating_num"].fillna(3).astype(int),
    "price": df["price"].round(2),
    "car_status": "在库",
    # 必须是 Salesperson 表里已存在的员工号（本机为 S001~S010），不能写 000001
    "staff_id": "S001",
})

cars.to_csv("clean_cars.csv", index=False, encoding="utf-8-sig")
print(cars.head())
print("清洗后条数:", len(cars))
