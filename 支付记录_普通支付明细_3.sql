select * from
  (SELECT
	PR_BILLNAME 单据名称,
	PR_BILLNO 单据编号,
	PR_BILLDATE 单据日期,
	PR_SOURCEID OA协同号,
	PR_FORMID 表单ID,
	PR_FORMRECORDID 表单数据ID,
	PR_ROWID OA协同行号,
	PR_ACCOUNTNM 收款单位,
	PR_ACCOUNTNO 收款账号,
	PR_BANKNAME 收款银行,
	PR_MONEY 交易金额,
	PR_PAIDMONEY 已付金额,
	PR_CURMONEY 本次支付金额,
case 
when PR_STATE=0 then '待支付' 
when PR_STATE=1 then '已支付' 
when PR_STATE=2 then '支付失败' 
when PR_STATE=3 then '处理中' 
when PR_STATE=4 then '作废' 
when PR_STATE=5 then '复核中' 
end  '单据状态',
	PR_CREATETIME 创建时间,
	PR_CREATEUSERNO 创建人ID,
	PR_CREATEUSERNM 创建人名称,
	PR_SUBMITPAYDATE 提交支付日期,
	PR_PAYDATE 实际支付日期,
	PR_PAYUSERNO 提交支付人员ID,
	PR_PAYUSERNM 提交支付人员名称,
	PR_PAYBANK 付款银行名称,
	PR_PAYACCOUNTNO 账户名称,
case 
when  PR_PAYTYPE=0 then '现金'
when  PR_PAYTYPE=1 then '转账'
	 end '支付类型',
case 
when PR_RECORDTYPE=1 then '普通支付'
when PR_RECORDTYPE=2 then '批量代发'
end'支付数据类型',
    case 
  when PR_DATASOURCETYPE=0 then '直接支付'
    when PR_DATASOURCETYPE=1 then '排程'
end '付款数据来源'
FROM
	LEXMISCP_PAYRECORD where PR_RECORDTYPE=1 
  )a where 1=1  ${89cb26bfb14e4b4b8fea2da5d96c3cc3};
