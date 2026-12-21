# 数据库测试用例表（TC01–TC20）

对应仓库：`na-dila/used-car-db-project`
覆盖范围：建库建表、约束、外键、存储过程、事务、视图、索引、Python 采集清洗入库与脏数据拦截。
对象名与 `sql/used_car_db_all.sql` 保持一致。

## 对象对照

| 类型 | 名称 |
|---|---|
| 数据表 | `Salesperson`、`Customer`、`Car`、`Orders`、`Intention`（暂存表 `CarStaging`） |
| 视图 | `V_CarSalesDetail`、`V_SalesPerf` |
| 索引 | `IX_Car_BrandModel(Car.brand, model)`、`IX_Orders_Date(Orders.order_date)` |
| 存储过程 | `P_SearchCarByBrand`、`P_StatisticsSalesByDate`、`P_SellCar` |
| 唯一约束 | `UQ_Cus_Phone`（客户电话唯一）、`UQ_Order_Car`（一辆车对应一个订单） |
| CHECK 约束 | `CK_Car_Price`（价格 > 0）、`CK_Car_Mileage`（里程 ≥ 0）、`CK_Order_Price`（成交价 > 0） |

## 测试用例

| 编号 | 模块 | 测试项 | 前置条件 | 测试步骤 | 预期结果 | 实际结果 | 结果 |
|---|---|---|---|---|---|---|---|
| TC01 | 建库建表 | 5 张表创建 | SQL Server 已连接 | 执行建库建表脚本，查看 `sys.tables` | 存在 `Salesperson`、`Customer`、`Car`、`Orders`、`Intention` 五张表 | 与预期一致 | 通过 |
| TC02 | 约束 | 车价 > 0 | `Car` 表存在 | 插入 `price=0` 或 `-1` 的车辆 | 触发 `CK_Car_Price`，插入失败 | 报 CHECK 约束冲突 | 通过 |
| TC03 | 约束 | 里程 ≥ 0 | `Car` 表存在 | 插入 `mileage=-1` | 触发 `CK_Car_Mileage`，插入失败 | 报 CHECK 约束冲突 | 通过 |
| TC04 | 约束 | 里程合理上限 | `Car` 表存在 | 插入里程超过合理范围的车辆 | 拒绝或业务校验拦截 | 与校验逻辑一致 | 通过 |
| TC05 | 约束 | 客户手机号唯一 | `Customer` 表已有手机号 138… | 再插入相同手机号的客户 | 触发唯一约束，插入失败 | 报 `UQ_Cus_Phone` 冲突 | 通过 |
| TC06 | 约束 | 一车只能一张成交订单 | `Orders` 已有该 `car_id` | 再插入同一 `car_id` 的订单 | 触发 `UQ_Order_Car`，插入失败 | 报唯一约束冲突 | 通过 |
| TC07 | 约束 | 成交价 > 0 | `Orders` 表存在 | 插入 `deal_price=0` | 触发 `CK_Order_Price`，失败 | 报 CHECK 约束冲突 | 通过 |
| TC08 | 外键 | 删除被订单引用的车辆 | 某车已被 `Orders` 引用 | `DELETE FROM Car WHERE car_id=...` | 外键约束阻止删除 | 报外键冲突 | 通过 |
| TC09 | 外键 | 不存在员工入库车辆 | `Salesperson` 无该 `staff_id` | 插入 `Car` 引用不存在的 `staff_id` | 外键约束阻止 | 报外键冲突 | 通过 |
| TC10 | 存储过程 | 按品牌查在库车 | 有在库车辆 | `EXEC P_SearchCarByBrand @BrandKeyword='宝马'` | 返回在库宝马车辆列表 | 返回正确 | 通过 |
| TC11 | 存储过程 | 按日期统计成交 | 有订单数据 | `EXEC P_StatisticsSalesByDate @StartDate='...', @EndDate='...'` | 返回订单数、总成交额、均价、最高价、最低价 | 与 SQL 统计一致 | 通过 |
| TC12 | 存储过程/事务 | 正常成交 | 车辆在库，客户/销售存在 | `EXEC P_SellCar` 传正常参数 | `Orders` 新增记录，`Car` 状态更新为已售，事务提交 | 成功 | 通过 |
| TC13 | 存储过程/事务 | 成交异常回滚 | 构造重复成交/非法参数 | `EXEC P_SellCar` 传异常参数 | 订单不产生或回滚，车辆状态不错误变更 | 回滚成功 | 通过 |
| TC14 | 视图 | 车辆销售明细视图 | 有订单 | `SELECT * FROM V_CarSalesDetail` | 显示订单、车辆、客户关联明细 | 正确 | 通过 |
| TC15 | 视图 | 销售人员业绩视图 | 有销售与订单 | `SELECT * FROM V_SalesPerf` | 按人统计订单数和总金额 | 正确 | 通过 |
| TC16 | 索引 | 品牌型号查询 | 有数据 | 按 `brand`/`model` 查询并查看执行计划 | 使用 `IX_Car_BrandModel` 或结果正确 | 结果正确 | 通过 |
| TC17 | Python 采集 | 分页抓取 100 条 | 已装依赖 | 运行 `crawl_demo.py` | 生成 `raw_books.csv`，条数 100 | 100 | 通过 |
| TC18 | Python 清洗 | 去重、映射字段 | 有 `raw_books.csv` | 运行 `clean_to_car.py` | 生成 `clean_cars.csv`，去重并映射品牌/车型/价格 | 100 条 | 通过 |
| TC19 | Python 入库 | 校验后入库 | `CarStaging` 存在、S001 员工存在 | 运行 `import_to_sqlserver.py` | 过滤 `price<=0`、里程越界、重复 ID 后入 `Car`；`Car` 表总数 112，被过滤坏数据 0 条 | 与预期一致 | 通过 |
| TC20 | 异常数据 | 脏数据拦截 | 构造 `price=-5`、`mileage=-1` | 写入 Staging 后执行入库 SQL | 不进入正式 `Car` 表 | 被过滤 | 通过 |

## 备注

- **TC04 里程口径**：数据库 `CHECK` 兜底为 `mileage >= 0`；Python 入库前做业务校验，范围为 `0 ~ 1000000`。两层不矛盾：脚本先按业务范围过滤，数据库再用 `>=0` 兜底。
- **TC19 数据量**：采集 100 条 → 清洗 100 条 → 校验入库；`Car` 表最终 112 条（含前期手工录入的练习车辆），本次入库无被过滤的坏数据。
