select 
PBC_BUYERNAME 购买方名称 ,
PBC_BUYERTAXNO 购买方税号,
1 as  发票数量,
CASE
when PBC_INVOICESTATE=0 then '正常'
when PBC_INVOICESTATE=2 then '作废'
when PBC_INVOICESTATE=3 then '红字待确认'
when PBC_INVOICESTATE=7 then '部分红冲'
when PBC_INVOICESTATE=8 then '已全额红冲'
end '状态',
PBC_TOTALAMOUNT 金额,
PBC_INVOICEDATE 开票日期
from  LEXMISCIVPOOL_I_BILLCOMMON;
