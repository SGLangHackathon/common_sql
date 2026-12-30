SELECT
  t.年度,
  CAST(t.年度 AS VARCHAR(4)) + '-' + RIGHT('0' + CAST(t.月份 AS VARCHAR(2)), 2) AS 年月,
  t.进项税额,
  t.销项税额,
  t.应纳税额,
  t.留抵税额,
  CAST(t.进项税额 * 1.0 / NULLIF(t.销项税额, 0) AS DECIMAL(10,4)) AS 抵扣率,
  SUM(t.应纳税额) OVER (PARTITION BY t.年度 ORDER BY t.月份) AS 累计应纳税额
FROM (
  SELECT
    ISNULL(a.年度, b.年度) AS 年度,
    ISNULL(a.月份, b.月份) AS 月份,
    ISNULL(a.进项税额, 0) AS 进项税额,
    ISNULL(b.销项税额, 0) AS 销项税额,
    CASE 
      WHEN ISNULL(b.销项税额, 0) - ISNULL(a.进项税额, 0) > 0 
      THEN ISNULL(b.销项税额, 0) - ISNULL(a.进项税额, 0)
      ELSE 0 
    END AS 应纳税额,
    CASE 
      WHEN ISNULL(a.进项税额, 0) - ISNULL(b.销项税额, 0) > 0 
      THEN ISNULL(a.进项税额, 0) - ISNULL(b.销项税额, 0)
      ELSE 0 
    END AS 留抵税额
  FROM (
    SELECT
      YEAR(DEIM_INVOICEDATE) AS 年度,
      MONTH(DEIM_INVOICEDATE) AS 月份,
      SUM(DEIM_TAXAMOUNT) AS 进项税额
    FROM LEXMISCIV_DEDUINVOICEMAIN
    WHERE DEIM_INVOICEDATE IS NOT NULL
    GROUP BY YEAR(DEIM_INVOICEDATE), MONTH(DEIM_INVOICEDATE)
  ) a
  FULL JOIN (
    SELECT
      YEAR(em_makedate) AS 年度,
      MONTH(em_makedate) AS 月份,
      SUM(EM_TAXAMOUNT) AS 销项税额
    FROM LEXMISCIV_EntinvoiceMain
    WHERE em_makedate IS NOT NULL
    GROUP BY YEAR(em_makedate), MONTH(em_makedate)
  ) b
    ON a.年度 = b.年度 AND a.月份 = b.月份
) t;
