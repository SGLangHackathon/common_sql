SELECT 
    order_date,
		product,
    quantity,
    -- 1. 半年度字段
    CASE 
        WHEN MONTH(order_date) BETWEEN 1 AND 6 THEN CONCAT(YEAR(order_date), '上半年')
        WHEN MONTH(order_date) BETWEEN 7 AND 12 THEN CONCAT(YEAR(order_date), '下半年')
    END AS half_year,

    -- 2. 季度字段
    CASE 
        WHEN MONTH(order_date) BETWEEN 1 AND 3 THEN '第一季度'
        WHEN MONTH(order_date) BETWEEN 4 AND 6 THEN '第二季度'
        WHEN MONTH(order_date) BETWEEN 7 AND 9 THEN '第三季度'
        WHEN MONTH(order_date) BETWEEN 10 AND 12 THEN '第四季度'
    END AS quarter,

    -- 3. 月份字段
    CONCAT(MONTH(order_date), '月') AS month_name
FROM spreadsheet_test_sales;
