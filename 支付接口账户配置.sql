SELECT
	IA_ID 唯一主键,
	IA_BANKNAME 开户行名称,
	IA_ACCOUNTNM 账户名称,
	IA_ACCOUNTNO 银行账号,
concat(IA_ACCOUNTNM,'(',left(IA_ACCOUNTNO,1),'****',right(IA_ACCOUNTNO,4),')')开户名称,
case 
when IA_STATE=0 then '停用'
when IA_STATE=1 then '启用'
end '状态'
FROM
	LEXMISCP_INTERFACECONFACCOUNT;
