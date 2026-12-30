SELECT
	a.单位名称,
a.年度,
	SUM (关联数) 关联数,
	SUM (数量) 数量 ,
SUM (关联数) / SUM (数量) AS 关联率
FROM
	(
		SELECT
			a.F_YEAR 年度,
			CAST (F_RELATION AS DECIMAL(10, 2)) 关联数,
			1 AS 数量,
			a.F_EFILE_UNIT_ID 单位id,
			b.F_NAME 单位名称
		FROM
			ZMXC_EFILE_ARCHIVES_LIBRARY a
		LEFT JOIN ZMXC_EFILE_UNIT b ON a.F_EFILE_UNIT_ID = b.F_ID
	) a
WHERE
	1 = 1
GROUP BY
	a.单位名称,
a.年度;
