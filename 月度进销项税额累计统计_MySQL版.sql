SELECT
  t.年度,
  CONCAT(t.年度, '-', LPAD(t.月份, 2, '0')) AS 年月,
  t.进项税额,
  t.销项税额,
  t.应纳税额,
  t.留抵税额,
  CAST(t.进项税额 * 1.0 / NULLIF(t.销项税额, 0) AS DECIMAL(10,4)) AS 抵扣率,
  (
    SELECT SUM(t2.应纳税额)
    FROM (
      SELECT
        COALESCE(a.年度, b.年度) AS 年度,
        COALESCE(a.月份, b.月份) AS 月份,
        CASE 
          WHEN COALESCE(b.销项税额, 0) - COALESCE(a.进项税额, 0) > 0 
          THEN COALESCE(b.销项税额, 0) - COALESCE(a.进项税额, 0)
          ELSE 0 
        END AS 应纳税额
      FROM (
        SELECT
          YEAR(DEIM_INVOICEDATE) AS 年度,
          MONTH(DEIM_INVOICEDATE) AS 月份,
          SUM(DEIM_TAXAMOUNT) AS 进项税额
        FROM LEXMISCIV_DEDUINVOICEMAIN
        WHERE DEIM_INVOICEDATE IS NOT NULL
        GROUP BY YEAR(DEIM_INVOICEDATE), MONTH(DEIM_INVOICEDATE)
      ) a
      LEFT JOIN (
        SELECT
          YEAR(em_makedate) AS 年度,
          MONTH(em_makedate) AS 月份,
          SUM(EM_TAXAMOUNT) AS 销项税额
        FROM LEXMISCIV_EntinvoiceMain
        WHERE em_makedate IS NOT NULL
        GROUP BY YEAR(em_makedate), MONTH(em_makedate)
      ) b
        ON a.年度 = b.年度 AND a.月份 = b.月份

      UNION

      SELECT
        COALESCE(a.年度, b.年度),
        COALESCE(a.月份, b.月份),
        CASE 
          WHEN COALESCE(b.销项税额, 0) - COALESCE(a.进项税额, 0) > 0 
          THEN COALESCE(b.销项税额, 0) - COALESCE(a.进项税额, 0)
          ELSE 0 
        END
      FROM (
        SELECT
          YEAR(DEIM_INVOICEDATE) AS 年度,
          MONTH(DEIM_INVOICEDATE) AS 月份,
          SUM(DEIM_TAXAMOUNT) AS 进项税额
        FROM LEXMISCIV_DEDUINVOICEMAIN
        WHERE DEIM_INVOICEDATE IS NOT NULL
        GROUP BY YEAR(DEIM_INVOICEDATE), MONTH(DEIM_INVOICEDATE)
      ) a
      RIGHT JOIN (
        SELECT
          YEAR(em_makedate) AS 年度,
          MONTH(em_makedate) AS 月份,
          SUM(EM_TAXAMOUNT) AS 销项税额
        FROM LEXMISCIV_EntinvoiceMain
        WHERE em_makedate IS NOT NULL
        GROUP BY YEAR(em_makedate), MONTH(em_makedate)
      ) b
        ON a.年度 = b.年度 AND a.月份 = b.月份
    ) t2
    WHERE t2.年度 = t.年度
      AND t2.月份 <= t.月份
  ) AS 累计应纳税额
FROM (
  SELECT
    COALESCE(a.年度, b.年度) AS 年度,
    COALESCE(a.月份, b.月份) AS 月份,
    COALESCE(a.进项税额, 0) AS 进项税额,
    COALESCE(b.销项税额, 0) AS 销项税额,
    CASE 
      WHEN COALESCE(b.销项税额, 0) - COALESCE(a.进项税额, 0) > 0 
      THEN COALESCE(b.销项税额, 0) - COALESCE(a.进项税额, 0)
      ELSE 0 
    END AS 应纳税额,
    CASE 
      WHEN COALESCE(a.进项税额, 0) - COALESCE(b.销项税额, 0) > 0 
      THEN COALESCE(a.进项税额, 0) - COALESCE(b.销项税额, 0)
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
  LEFT JOIN (
    SELECT
      YEAR(em_makedate) AS 年度,
      MONTH(em_makedate) AS 月份,
      SUM(EM_TAXAMOUNT) AS 销项税额
    FROM LEXMISCIV_EntinvoiceMain
    WHERE em_makedate IS NOT NULL
    GROUP BY YEAR(em_makedate), MONTH(em_makedate)
  ) b
    ON a.年度 = b.年度 AND a.月份 = b.月份

  UNION

  SELECT
    COALESCE(a.年度, b.年度),
    COALESCE(a.月份, b.月份),
    COALESCE(a.进项税额, 0),
    COALESCE(b.销项税额, 0),
    CASE 
      WHEN COALESCE(b.销项税额, 0) - COALESCE(a.进项税额, 0) > 0 
      THEN COALESCE(b.销项税额, 0) - COALESCE(a.进项税额, 0)
      ELSE 0 
    END,
    CASE 
      WHEN COALESCE(a.进项税额, 0) - COALESCE(b.销项税额, 0) > 0 
      THEN COALESCE(a.进项税额, 0) - COALESCE(b.销项税额, 0)
      ELSE 0 
    END
  FROM (
    SELECT
      YEAR(DEIM_INVOICEDATE) AS 年度,
      MONTH(DEIM_INVOICEDATE) AS 月份,
      SUM(DEIM_TAXAMOUNT) AS 进项税额
    FROM LEXMISCIV_DEDUINVOICEMAIN
    WHERE DEIM_INVOICEDATE IS NOT NULL
    GROUP BY YEAR(DEIM_INVOICEDATE), MONTH(DEIM_INVOICEDATE)
  ) a
  RIGHT JOIN (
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
