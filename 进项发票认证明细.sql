SELECT
	pi_key 发票编号,
	PI_INVOICETYPE 发票类型,
	pi_fpdm 发票代码,
	pi_fphm 发票号码,
	PI_INVOICEDATE 开票日期,
	PI_SALERNAME 销方名称,
	PI_SALERTAXNO 销方编号,
	PI_BUYERNAME 购方名称,
	PI_BUYERTAXNO 购方编号 ,
	PI_NOTAXAMOUNT 金额 ,
	PI_TAXRATE 税率,
	PI_TAXAMOUNT 税额,
	PI_AMOUNT 价税合计 ,
  case
  when pi_invoicevalidstate =0   then '正常'
  when pi_invoicevalidstate =1 then '失控'
   when pi_invoicevalidstate =2 then '作废'
   when pi_invoicevalidstate =3 then '红冲'
   when pi_invoicevalidstate =4 then '异常票'
     when pi_invoicevalidstate =7 then '部分红冲'
  else '正常'
  end  发票状态,
  case 
    when 	DEIM_LEGALIZESTATE=1 then '已认证'
  else '未认证'
	end 认证状态,
	MC_NAME 所属公司,
	PI_VOUCHER 关联凭证号
FROM
	LEXMISCIV_PUBLICINFO
LEFT JOIN LEXMISCIV_DEDUINVOICEMAIN ON PI_MAP_KEY = DEIM_KEY
LEFT JOIN LEXMISCIV_MAINCONFIG on mc_id=pi_mainconfigid
WHERE
	PI_BILLKIND = 0;
