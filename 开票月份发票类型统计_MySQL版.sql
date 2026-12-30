SELECT
  DATE_FORMAT(a.PI_INVOICEDATE, '%Y-%m') AS 开票月份,

  SUM(CASE 
        WHEN b.type = 1 
        THEN 1 ELSE 0 
      END) AS 增值税专用发票,

  SUM(CASE 
        WHEN b.type = 0 
        THEN 1 ELSE 0 
      END) AS 增值税普通发票,

  SUM(CASE 
        WHEN a.PI_INVOICETYPE NOT IN ('01','04','11') 
        THEN 1 ELSE 0 
      END) AS 电子发票,

  SUM(CASE 
        WHEN a.PI_INVOICETYPE IN ('01','04','11') 
        THEN 1 ELSE 0 
      END) AS 纸质发票,

  COUNT(*) AS 发票总数,

  SUM(a.PI_AMOUNT)    AS 金额合计,
  SUM(a.PI_TAXAMOUNT) AS 税额合计

FROM LEXMISCIV_PUBLICINFO a
LEFT JOIN LEXMISCIV_INVOICESTYPE b 
  ON a.PI_INVOICETYPE = b.code
WHERE a.PI_BILLKIND = 0
  AND a.PI_INVOICEDATE IS NOT NULL
GROUP BY DATE_FORMAT(a.PI_INVOICEDATE, '%Y-%m')
ORDER BY 开票月份;
