SELECT cur.year,
       cur.biz_line AS 业务线,
       cur.biz_category AS 业务类型,
       cur.amount AS 销售额,
       cur.amount AS 本期,
       prev.amount AS 上年同期
FROM revenue_data cur
LEFT JOIN revenue_data prev 
  ON YEAR(prev.year) = YEAR(cur.year) - 1 
 AND prev.biz_line = cur.biz_line        
 AND prev.biz_category = cur.biz_category;
