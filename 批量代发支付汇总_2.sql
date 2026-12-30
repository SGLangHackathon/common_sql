select * from 
  (select 
PS_SOURCENM	OA协同名称,
PS_TOTALCOUNT	总笔数,
PS_TOTALMONEY	总金额,
PS_PAIDMONEY	已付金额,
  case 
  when PS_STATE=0 then '待支付' 
    when PS_STATE=1 then '已支付' 
    when PS_STATE=2 then '支付失败' 
    when PS_STATE=3 then '处理中' 
    when PS_STATE=4 then '作废' 
    when PS_STATE=5 then '复核中' 
  end '支付状态',
PS_SUBMITPAYDATE	提交支付日期,
PS_PAYBANK	付款银行名称,
PS_PAYACCOUNTNO	账户名称,
  case 
  when PS_PAYTYPE=0 then '现金'
  when PS_PAYTYPE=1 then '转账'
end 	'支付类型',
  case
   when PS_TYPE=1 then '普通支付单'
   when PS_TYPE=2 then '批量代发单'
  end '数据类型',
PS_FORMSTARTTIME	表单发起时间,
PS_DESIREPAYDATE	期望付款日期,
  case 
  when PS_DATASOURCETYPE=0 then '直接支付'
    when PS_DATASOURCETYPE=1 then '排程'
end '付款数据来源'
  from
LEXMISCP_PAYRECORD_SUMMARY
where PS_TYPE=2
  )a where 1=1  ${33440d9aed3741509a4f85f603a17bab};
