SELECT
    s.年度,
    s.发票状态,
    s.数量,
    ROUND(s.数量 * 100.0 / t.年度总数, 2) AS 占比百分比
FROM
    (
        SELECT
            YEAR(PI_INVOICEDATE) AS 年度,
            CASE
                WHEN PI_INVOICEVALIDSTATE = 0 THEN '正常'
                WHEN PI_INVOICEVALIDSTATE = 1 THEN '失控'
                WHEN PI_INVOICEVALIDSTATE = 2 THEN '作废'
                WHEN PI_INVOICEVALIDSTATE = 3 THEN '红冲'
                WHEN PI_INVOICEVALIDSTATE = 7 THEN '红冲'
                WHEN PI_INVOICEVALIDSTATE = 8 THEN '红冲'
                ELSE '其他'
            END AS 发票状态,
            COUNT(DISTINCT PI_KEY) AS 数量   
        FROM
            LEXMISCIV_PUBLICINFO
        WHERE
            PI_USESTATE = 1 
        GROUP BY
            YEAR(PI_INVOICEDATE),
            CASE
                WHEN PI_INVOICEVALIDSTATE = 0 THEN '正常'
                WHEN PI_INVOICEVALIDSTATE = 1 THEN '失控'
                WHEN PI_INVOICEVALIDSTATE = 2 THEN '作废'
                WHEN PI_INVOICEVALIDSTATE = 3 THEN '红冲'
                WHEN PI_INVOICEVALIDSTATE = 7 THEN '红冲'
                WHEN PI_INVOICEVALIDSTATE = 8 THEN '红冲'
                ELSE '其他'
            END
    ) s
    INNER JOIN
    (
        SELECT
            YEAR(PI_INVOICEDATE) AS 年度,
            COUNT(DISTINCT PI_KEY) AS 年度总数
        FROM
            LEXMISCIV_PUBLICINFO
        WHERE
            PI_USESTATE = 1
        GROUP BY
            YEAR(PI_INVOICEDATE)
    ) t ON s.年度 = t.年度;
