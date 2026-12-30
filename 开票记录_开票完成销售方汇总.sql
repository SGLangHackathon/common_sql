select 
a.OM_SALENAME 销售方名称,
a.OM_SALETAXNO 销售方税号,
a.OM_TOTALAMOUNT 开票金额,
a.OM_TAXAMOUNT 销售税额,
case 
when  a.OM_OPENSTATE =0 then '未开票'
when  a.OM_OPENSTATE =1 then '开票中'
when  a.OM_OPENSTATE =2 then '开票完成'
when  a.OM_OPENSTATE =3 then '开票失败'
end '开票状态',

case 
when a.OM_INVOICEDATATYPE=1 then '蓝字票'
when a.OM_INVOICEDATATYPE=2 then '红字票'
end '数据类型',
a.OM_OPENDATE 开票日期
from  LEXMISCIVOUT_OPENMAIN a
where a.OM_OPENSTATE =2;
