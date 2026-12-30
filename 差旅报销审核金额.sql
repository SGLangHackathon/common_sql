SELECT
	a.tr_applyno 申请单号,
	a.tr_orgid 单位id,
	b.name 单位名称,
	a.tr_checkdate 审核日期,
	a.tr_bstmoney 金额
FROM
	lexmiscts_triprbst a
LEFT JOIN org_unit b ON a.tr_orgid = b.id
WHERE
	a.tr_checkdate IS NOT NULL
AND a.tr_bstmoney IS NOT NULL;
