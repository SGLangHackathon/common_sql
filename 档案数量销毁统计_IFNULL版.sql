SELECT
  a.年度,
  a.单位名称,
  a.档案名称,
  SUM(a.档案数) AS 档案数,
  IFNULL(SUM(a.档案销毁数), 0) AS 档案销毁数
FROM (
  SELECT
    a.*,
    b.档案销毁数
  FROM (
    SELECT
      a.F_ID,
      YEAR(a.F_CREATORTIME) AS 年度,
      a.F_EFILE_UNIT_ID AS 单位id,
      b.F_NAME AS 单位名称,
      a.F_CLASSIFICATION_ID AS 档案分类id,
      c.F_NAME AS 档案名称,
      1 AS 档案数
    FROM ZMXC_EFILE_ARCHIVES_LIBRARY a
    LEFT JOIN ZMXC_EFILE_UNIT b 
      ON a.F_EFILE_UNIT_ID = b.F_ID
    LEFT JOIN ZMXC_EFILE_CLASSIFICATION c 
      ON a.F_CLASSIFICATION_ID = c.F_ID
  ) a
  LEFT JOIN (
    SELECT
      a.F_ARCHIVES_LIBRARY_ID,
      YEAR(a.F_CREATORTIME) AS 年度,
      a.F_EFILE_UNIT_ID AS 单位id,
      b.F_NAME AS 单位名称,
      a.F_CLASSIFICATION_ID AS 档案分类id,
      c.F_NAME AS 档案名称,
      1 AS 档案销毁数
    FROM ZMXC_EFILE_DESTROY_RECORD a
    LEFT JOIN ZMXC_EFILE_UNIT b 
      ON a.F_EFILE_UNIT_ID = b.F_ID
    LEFT JOIN ZMXC_EFILE_CLASSIFICATION c 
      ON a.F_CLASSIFICATION_ID = c.F_ID
  ) b 
    ON a.F_ID = b.F_ARCHIVES_LIBRARY_ID
) a
GROUP BY
  a.年度,
  a.单位名称,
  a.档案名称;
