select a.*,b.[费用金额] 报销金额 ,b.[费用金额]/a.[预算总额] 本月执行占比 FROM
(select 
a.预算年度,
a.预算单位id,
  a.预算单位名称,
  sum(a.预算总额)预算总额
   from 
(
select 
  a.预算年度,
  a.预算单位id,
  a.预算单位名称,
a.部门id,
a.[部门名称],
  a.费用编号,
  a.费用名称,
    a.编制金额,
  a.编制金额+a.调整金额 as 预算总额,
  a.调整金额
  from 
(
  SELECT
	sm.sm_year 预算年度,
	sm.sm_budgetorg 预算单位id,
  sm.SM_BudgetOrgNm 预算单位名称,
sd.SD_ChargeNo		费用编号,
sd.SD_ChargeNm	费用名称,
sd.SD_999 部门id,
sd.SD_999_Nm 部门名称,
	sd.sd_money1 + sd.sd_money2 + sd.sd_money3+ sd.sd_money4 + sd.sd_money5+ sd.sd_money6+ sd.sd_money7+ sd.sd_money8+ sd.sd_money9+ sd.sd_money10+ sd.sd_money11+ sd.sd_money12 as 编制金额,
	sd.sd_adjust1 + sd.sd_adjust2 + sd.sd_adjust3+ sd.sd_adjust4+ sd.sd_adjust5+ sd.sd_adjust6+ sd.sd_adjust7+ sd.sd_adjust8+ sd.sd_adjust9+ sd.sd_adjust10+ sd.sd_adjust11+ sd.sd_adjust12 as 调整金额
FROM
	LexmisC4_BudgetSheet_Main sm
INNER JOIN LexmisC4_BudgetSheet_Detail sd ON (sm.SM_NO = sd.sd_sheetno)
INNER JOIN LEXMISC4_BUDGETAMTDETAIL ad ON (sd.id = ad.SHEETID)
  )a where 1=1 and a.预算年度 <> 0
   )a 
  group by 
  a.预算年度,
a.预算单位id,
  a.预算单位名称
having  a.预算年度 =2026
)a 
  left join 
  (SELECT
a.CB_Year 年度,
	a.CB_BudgetOrg 预算单位代号,
	a.CB_BudgetOrgNm 预算单位名称,
	SUM (a.CB_Money) 费用金额
FROM
	Lexmisc4_ChargeBill a
WHERE
	a.cb_check = 0
AND a.cb_state = 1
AND a.CB_Fg = 2
AND a.CB_Year = YEAR (GETDATE())
AND a.CB_month = MONTH (GETDATE())
GROUP BY
a.CB_Year ,
	a.CB_BudgetOrg,
	a.CB_BudgetOrgNm) b on a.预算单位id=b.预算单位代号 and a.[预算年度]=b.[年度];
