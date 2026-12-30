select 
a.年度,
a.单位名称,
a.档案名称,
sum(a.档案数)档案数,
isnull(sum(a.[档案销毁数]),0)档案销毁数
 from 
(
select a.*,b.档案销毁数 from (
SELECT
a.F_ID,
  	year(a.F_CREATORTIME) 年度,
	a.F_EFILE_UNIT_ID 单位id,
	b.F_NAME 单位名称,
	a.F_CLASSIFICATION_ID 档案分类id,
	c.F_NAME 档案名称,
	1 AS 档案数
FROM
	ZMXC_EFILE_ARCHIVES_LIBRARY a
LEFT JOIN ZMXC_EFILE_UNIT b ON a.F_EFILE_UNIT_ID = b.F_ID
LEFT JOIN ZMXC_EFILE_CLASSIFICATION c ON a.F_CLASSIFICATION_ID = c.F_ID
)a left JOIN
(
SELECT
a.F_ARCHIVES_LIBRARY_ID,
  	year(a.F_CREATORTIME) 年度,
	a.F_EFILE_UNIT_ID 单位id,
	b.F_NAME 单位名称,
	a.F_CLASSIFICATION_ID 档案分类id,
	c.F_NAME 档案名称,
	1 AS 档案销毁数
FROM
	ZMXC_EFILE_DESTROY_RECORD a
LEFT JOIN ZMXC_EFILE_UNIT b ON a.F_EFILE_UNIT_ID = b.F_ID
LEFT JOIN ZMXC_EFILE_CLASSIFICATION c ON a.F_CLASSIFICATION_ID = c.F_ID
) b on a.F_ID =b.F_ARCHIVES_LIBRARY_ID
)a 
 GROUP BY 
a.年度,
a.单位名称,
a.档案名称;
