# 二手车销售管理数据库系统

基于 **SQL Server** 的二手车销售管理数据库设计，配套一段 **Python** 采集 → 清洗 → 入库的演示脚本，完成"采集 → 清洗 → 暂存 → 校验 → 入库 → 统计"的完整链路。

## 技术栈

- 数据库：SQL Server（实例 `SQLEXPRESS`）
- 连接驱动：ODBC Driver 17 for SQL Server（`pyodbc`）
- 脚本语言：Python 3.10+（`requests` / `beautifulsoup4` / `pandas` / `pyodbc`）

## 目录结构

```text
used-car-db-project/
├─ README.md                     # 项目说明（本文件）
├─ .gitignore
├─ sql/
│  └─ used_car_db_all.sql       # 全量建库脚本：表 / 视图 / 索引 / 存储过程 / 约束
├─ crawl/                       # 采集清洗入库脚本
│  ├─ crawl_demo.py             # 1. 抓取公开练习站，生成 raw_books.csv
│  ├─ clean_to_car.py           # 2. 清洗并映射二手车字段，生成 clean_cars.csv
│  └─ import_to_sqlserver.py     # 3. 写入暂存表校验后合并入正式表 Car
├─ docs/                        # 技术文档与说明（含身份的说明书原件在 docs/_private，不入库）
└─ screenshots/                 # 运行与查询结果截图（可选）
```

> 本地另有 `data/`（原始销售记录）、`frontend/`（Java 前台旧版本地备份）、`sql/source/`（早期草稿 SQL）、`docs/_private/`（含姓名/学号/本机路径的原件），均已在 `.gitignore` 中排除，不纳入公开仓库。

## 数据库设计

### 数据表（5 张）

| 表名 | 含义 | 主要字段 |
|---|---|---|
| `Salesperson` | 销售人员 | staff_id, name, gender, phone, hire_date, department |
| `Customer` | 客户 | customer_id, customer_name, customer_sex, customer_tele, target_car_type, customer_type, register_time |
| `Car` | 车辆 | car_id, brand, model, color, register_date, mileage, price, car_status, in_store_time, staff_id |
| `Orders` | 销售订单 | order_id, order_date, deal_price, pay_method, order_status, car_id, customer_id, staff_id |
| `Intention` | 购车意向 | customer_id, car_id, consult_time |

### 实体联系

- 销售人员 1:n 车辆（一个销售录入多辆车，车辆由一名销售负责入库）
- 客户 m:n 车辆（意向联系，用 `Intention` 表落地）
- 销售人员、客户、车辆 与 订单 关联：一个订单对应一辆车、一名客户、一名销售

### 数据库对象

- **视图**：`V_CarSalesDetail`（车辆销售明细）、`V_SalesPerf`（销售人员业绩）
- **索引**：`IX_Car_BrandModel(Car.brand, model)`、`IX_Orders_Date(Orders.order_date)`
- **存储过程**：
  - `P_SearchCarByBrand`：按品牌模糊搜索在库车辆，按价格排序
  - `P_StatisticsSalesByDate`：按日期段统计订单数、总成交额、均价、最高价、最低价
  - `P_SellCar`：成交下单（事务：写入订单并关联车辆、客户、销售与支付方式，车辆置已售；任意一步失败整体回滚）
- **唯一约束**：`UQ_Cus_Phone`（客户电话唯一）、`UQ_Order_Car`（一辆车对应一个订单）
- **CHECK 约束**：`CK_Car_Price`（价格 > 0）、`CK_Car_Mileage`（里程 ≥ 0）、`CK_Order_Price`（成交价 > 0）

## 本地运行步骤

### 1. 建库

在 SSMS 中连接本地 `SQLEXPRESS`，执行 `sql/used_car_db_all.sql`，创建 `UsedCarDB` 及全部表、视图、索引、存储过程和约束。

### 2. 准备 Python 环境

```bat
cd crawl
python -m venv venv
venv\Scripts\activate
pip install requests beautifulsoup4 pandas pyodbc
```

### 3. 依次运行脚本

```bat
python crawl_demo.py
python clean_to_car.py
python import_to_sqlserver.py
```

- `crawl_demo.py`：抓取公开练习站 `books.toscrape.com`，输出 `raw_books.csv`
- `clean_to_car.py`：清洗价格、评分映射、去重，映射为二手车字段，输出 `clean_cars.csv`
- `import_to_sqlserver.py`：先写入暂存表 `CarStaging`，校验（价格 > 0、里程 0~1000000、ID 不重复）后合并入正式表 `Car`，末尾打印 `Car` 表总数

> 入库脚本会自动创建暂存表 `CarStaging`；重复运行通过 `NOT EXISTS` 判重，不会插入重复车辆。

### 4. 连接配置

入库脚本默认连接本机 SQL Server：

```text
DRIVER={ODBC Driver 17 for SQL Server}
SERVER=localhost\SQLEXPRESS
DATABASE=UsedCarDB
Trusted_Connection=yes
```

若实例名或库名不同，在 `import_to_sqlserver.py` 连接串中修改。

## 数据说明

- 采集来源为公开教学练习站，字段经映射后作为演示用二手车结构，**非真实车源数据**。
- 脚本低频请求、不绕过验证码，仅用于数据库设计与数据入库流程练习。
