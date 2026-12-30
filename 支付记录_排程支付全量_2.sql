select * from
  (SELECT
  case 
  when PR_DATASOURCETYPE =0 then '直接支付'
  when PR_DATASOURCETYPE =1 then '排程'
  end '付款数据来源',
  case
  when PR_PAYTYPE=0 then '现金'
  when PR_PAYTYPE=1 then '转账'
  end '支付类型',
	PR_MONEY 应付金额,
	PR_PAIDMONEY 已付金额,
  case 
   when PR_STATE=0 then '待支付'
   when PR_STATE=1 then '已支付'
   when PR_STATE=2 then '支付失败'
   when PR_STATE=3 then '处理中'
   when PR_STATE=4 then '作废'
   when PR_STATE=5 then '复核中'
  end  '支付状态',
  case when  PR_DESIREPAYDATE is null  then PR_PAYDATE
  else PR_PAYDATE 
  end '排程日期',
	PR_PAYBANK 付款银行名称,
	PR_PAYACCOUNTNO 账户名称
FROM
	LEXMISCP_PAYRECORD

  ) a where 1=1  ${89cb26bfb14e4b4b8fea2da5d96c3cc3};
