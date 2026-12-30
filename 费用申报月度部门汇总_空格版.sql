SELECT
a.CB_Year 年度,
  a.CB_BillYear 填报年度,
  a.CB_Month 填报月度,
	a.CB_BudgetOrg 预算单位代号,
	a.CB_BudgetOrgNm 预算单位名称,
  a.CB_999 部门id,
  a.CB_999_Nm 部门名称,
	SUM (a.CB_Money) 费用金额
FROM
	Lexmisc4_ChargeBill a
WHERE
	a.cb_check = 0
AND a.cb_state = 1
AND a.CB_Fg = 2
GROUP BY
a.CB_Year ,
    a.CB_BillYear ,
  a.CB_Month ,
	a.CB_BudgetOrg,
	a.CB_BudgetOrgNm,
  a.CB_999 ,
  a.CB_999_Nm;
