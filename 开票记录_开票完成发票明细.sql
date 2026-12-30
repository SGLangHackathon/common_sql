SELECT
	OM_INVOICETYPECODE 发票编号 ,
	OM_INVOICETYPENAME 发票类型,
	OM_INVOICECODE 发票代码,
	OM_INVOICENUMBER 发票号码,
	OM_OPENDATE 开票日期,
	OM_SALENAME 销方名称,
	OM_SALETAXNO 销方编号,
	OM_BUYERNAME 购方名称,
	OM_BUYERTAXNO 购方编号 ,
	OM_NOTAXAMOUNT 金额 ,
	OM_TAXAMOUNT 税额,
	OM_TOTALAMOUNT  价税合计 ,
    case
  when OM_INVOICESTATE =0   then '正常'
  when OM_INVOICESTATE =1 then '失控'
   when OM_INVOICESTATE =2 then '作废'
   when OM_INVOICESTATE =3 then '红冲'
   when OM_INVOICESTATE =4 then '异常票'
     when OM_INVOICESTATE =7 then '部分红冲'
  else '正常'
  end  发票状态

FROM
	LEXMISCIVOUT_OPENMAIN
where OM_OPENSTATE = 2;
