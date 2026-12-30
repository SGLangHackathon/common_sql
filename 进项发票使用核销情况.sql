SELECT 
b.MC_NAME 注册单位,
b.MC_TAXNO 单位税号,
1 as 数量,
case 
when a.PI_USESTATE=0 then '未使用'
when a.PI_USESTATE=1 then '已使用'
when a.PI_USESTATE=2 then '部分使用'
else'已关闭'
end'使用状态',
case 
when a.PI_STATE=0 then '未核销'
when a.PI_STATE=1 then '已核销'
when a.PI_STATE=2 then '部分核销'
end '核销状态',
	a.PI_AMOUNT 发票金额,
a.PI_UNUSEDAMOUNT 未使用金额,
a.PI_USAGEAMOUNT 使用金额,
a.PI_VERIFYAMOUNT 核销金额,
  a.PI_USAGEAMOUNT + a.PI_VERIFYAMOUNT  as 已使用金额,
	a.PI_DEDUCTIONAMOUNT 可抵扣税额,
	a.PI_TAXAMOUNT 税额,
	a.PI_INVOICEDATE 开票日期,
	a.PI_MAKEDATE 上传日期
FROM
	LEXMISCIV_PUBLICINFO a
LEFT JOIN LEXMISCIV_MAINCONFIG  b on a.PI_MAINCONFIGID = b.MC_ID;
