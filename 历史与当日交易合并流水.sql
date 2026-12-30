select * from 
  (select 
  HR_BANK_SERIALNUMBER	 流水号,
  
HR_DATE	交易时间,
CASE 
when hr_type=0 then '收款'
when hr_type=1 then '付款'
end  '交易类型',
HR_FACCOUNTNO	付款账号,
HR_FACCOUNTNM	付款账号名称,
HR_FBANKNM	付款银行名称,
HR_TACCOUNTNO	收款账号,
HR_TACCOUNTNM	收款账号名称,
HR_TBANKNM	收款银行名称,
  	HR_SUMMARY 摘要,
HR_AMT	交易金额,
  HR_BALANCE	 余额,
HR_CUR	交易币种
 from LEXMISCP_HISTORYRECORD 
  union all
select 
  HR_BANK_SERIALNUMBER	 流水号,
HR_DATE	交易时间,
CASE 
when hr_type=0 then '收款'
when hr_type=1 then '付款'
end  '交易类型',
HR_FACCOUNTNO	付款账号,
HR_FACCOUNTNM	付款账号名称,
HR_FBANKNM	付款银行名称,
HR_TACCOUNTNO	收款账号,
HR_TACCOUNTNM	收款账号名称,
HR_TBANKNM	收款银行名称,
  	HR_SUMMARY 摘要,
HR_AMT	交易金额,
  HR_BALANCE	 余额,
HR_CUR	交易币种
 from  lexmiscp_curdayrecord 
  )a where 1=1;
