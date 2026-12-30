select * from 
  (select 
HR_DATE	交易时间,
CASE 
when hr_type=0 then '收款'
when hr_type=1 then '付款'
end  '交易类型',
HR_FACCOUNTNO	账户名称,
HR_FACCOUNTNM	付款账号名称,
HR_FBANKNM	付款银行名称,
HR_TACCOUNTNO	收款账号,
HR_TACCOUNTNM	收款账号名称,
HR_TBANKNM	收款银行名称,
HR_AMT	交易金额,
HR_CUR	交易币种,
HR_IYEAR	年度,
HR_SEASON	季度,
HR_IMONTH	月份

 from LEXMISCP_HISTORYRECORD 
  )a where 1=1  ${89cb26bfb14e4b4b8fea2da5d96c3cc3};
