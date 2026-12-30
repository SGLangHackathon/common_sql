SELECT
  a.单位名称,
  a.年度,
  SUM(a.关联数) AS 关联数,
  SUM(a.数量) AS 数量,
  CAST(SUM(a.关联数) * 1.0 / NULLIF(SUM(a.数量), 0) AS DECIMAL(18, 4)) AS 关联率
FROM (
  SELECT
    a.F_YEAR AS 年度,
    CAST(a.F_RELATION AS DECIMAL(10, 2)) AS 关联数,
    1 AS 数量,
    a.F_EFILE_UNIT_ID AS 单位id,
    b.F_NAME AS 单位名称
  FROM ZMXC_EFILE_ARCHIVES_LIBRARY a
  LEFT JOIN ZMXC_EFILE_UNIT b 
    ON a.F_EFILE_UNIT_ID = b.F_ID
) a
WHERE 1 = 1
GROUP BY
  a.单位名称,
  a.年度
ORDER BY
  a.年度,
  a.单位名称;
