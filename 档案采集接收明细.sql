SELECT
	a.F_YEAR 年度,
	a.F_CLASSIFICATION_ID 档案分类id,
c.F_NAME 档案名称,
	a.F_OTHER_ATTACHMENT_COUNT 附件数,
	a.F_EFILE_UNIT_ID 单位id,
case 
when a.F_GATHER_WAY=2 then '自动任务'
when a.F_GATHER_WAY=3 then '手动同步'
when a.F_GATHER_WAY=4 then '表单推送'
when a.F_GATHER_WAY=6 then '接口推送'
end 采集方式,
	b.F_NAME 单位名称
FROM
	ZMXC_EFILE_GATHER_RECEIVE a
LEFT JOIN ZMXC_EFILE_UNIT b ON a.F_EFILE_UNIT_ID = b.F_ID
left join ZMXC_EFILE_CLASSIFICATION c on a.F_CLASSIFICATION_ID=c.F_ID

and a.F_YEAR IS NOT NULL 
and a.F_PERIOD IS NOT NULL;
