SELECT
    b.name                          AS 单位名称,
    SUM(a.tb_totalamt)              AS 应付总额,
    COUNT(DISTINCT a.tb_tripid)     AS 出差人数,
    CAST(
        SUM(a.tb_totalamt) * 1.0
        / NULLIF(COUNT(DISTINCT a.tb_tripid), 0)
        AS DECIMAL(18, 2)
    )                               AS 人均差旅成本
FROM lexmiscts_tmcbill a
LEFT JOIN org_unit b
    ON a.tb_belongorg = b.id
LEFT JOIN org_member c
    ON a.tb_tripid = c.id
LEFT JOIN org_unit d
    ON c.ORG_DEPARTMENT_ID = d.id
WHERE a.tb_period >= CAST(YEAR(GETDATE()) AS VARCHAR(4)) + '-01'
  AND a.tb_period <= CAST(YEAR(GETDATE()) AS VARCHAR(4)) + '-12'
GROUP BY
    b.name;
