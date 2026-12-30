select * from 
  (SELECT
a.RM_BILL_DATE	单据日期,
b.RS_PAYACCOUNTNO	账户名称,
b.RS_PAYACCOUNTNM	付款账户名称,
b.RS_PAYBANK	付款银行名称,
b.RS_ACCOUNTNO	收款账号,
b.RS_ACCOUNTNM	收款账户名称,
b.RS_ACCOUNTBANK	收款银行名称,
b.RS_PAYAMOUNT	支付金额
from 

LEXMISCP_REVIEWMAIN a
left join LEXMISCP_REVIEWSLAVE b on a.RM_ID=b.RS_MIANID
where a.RM_STATE=0
  ) a where 1=1  ${89cb26bfb14e4b4b8fea2da5d96c3cc3};
