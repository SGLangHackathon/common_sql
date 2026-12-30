SELECT region  AS 区域,
       product AS 产品,
       yr      AS 年份,
       qty     AS 数量,
       LAG(qty) OVER w AS 上年数量,
       ROUND((qty - LAG(qty) OVER w) / LAG(qty) OVER w * 100, 2) AS 同比增幅
FROM (
    SELECT region, product, YEAR(order_date) AS yr, SUM(quantity) AS qty
    FROM spreadsheet_test_sales
    GROUP BY region, product, YEAR(order_date)
) s
WINDOW w AS (PARTITION BY region, product ORDER BY yr)
ORDER BY region, product, yr;
