SELECT
  a.*,
  b.费用金额 AS 报销金额,
  CAST(b.费用金额 * 1.0 / NULLIF(a.预算总额, 0) AS DECIMAL(18, 4)) AS 本月执行占比
FROM (
  SELECT
    a.预算年度,
    a.预算单位id,
    a.预算单位名称,
    SUM(a.预算总额) AS 预算总额
  FROM (
    SELECT
      a.预算年度,
      a.预算单位id,
      a.预算单位名称,
      a.部门id,
      a.部门名称,
      a.费用编号,
      a.费用名称,
      a.编制金额,
      a.编制金额 + a.调整金额 AS 预算总额,
      a.调整金额
    FROM (
      SELECT
        sm.sm_year AS 预算年度,
        sm.sm_budgetorg AS 预算单位id,
        sm.SM_BudgetOrgNm AS 预算单位名称,
        sd.SD_ChargeNo AS 费用编号,
        sd.SD_ChargeNm AS 费用名称,
        sd.SD_999 AS 部门id,
        sd.SD_999_Nm AS 部门名称,
        sd.sd_money1 + sd.sd_money2 + sd.sd_money3 + sd.sd_money4
          + sd.sd_money5 + sd.sd_money6 + sd.sd_money7 + sd.sd_money8
          + sd.sd_money9 + sd.sd_money10 + sd.sd_money11 + sd.sd_money12 AS 编制金额,
        sd.sd_adjust1 + sd.sd_adjust2 + sd.sd_adjust3 + sd.sd_adjust4
          + sd.sd_adjust5 + sd.sd_adjust6 + sd.sd_adjust7 + sd.sd_adjust8
          + sd.sd_adjust9 + sd.sd_adjust10 + sd.sd_adjust11 + sd.sd_adjust12 AS 调整金额
      FROM LexmisC4_BudgetSheet_Main sm
      INNER JOIN LexmisC4_BudgetSheet_Detail sd
        ON sm.SM_NO = sd.sd_sheetno
      INNER JOIN LEXMISC4_BUDGETAMTDETAIL ad
        ON sd.id = ad.SHEETID
    ) a
    WHERE a.预算年度 <> 0
  ) a
  WHERE a.预算年度 = 2026
  GROUP BY
    a.预算年度,
    a.预算单位id,
    a.预算单位名称
) a
LEFT JOIN (
  SELECT
    a.CB_Year AS 年度,
    a.CB_BudgetOrg AS 预算单位代号,
    a.CB_BudgetOrgNm AS 预算单位名称,
    SUM(a.CB_Money) AS 费用金额
  FROM Lexmisc4_ChargeBill a
  WHERE a.cb_check = 0
    AND a.cb_state = 1
    AND a.CB_Fg = 2
    AND a.CB_Year = YEAR(CURDATE())
    AND a.CB_month = MONTH(CURDATE())
  GROUP BY
    a.CB_Year,
    a.CB_BudgetOrg,
    a.CB_BudgetOrgNm
) b
  ON a.预算单位id = b.预算单位代号
 AND a.预算年度 = b.年度;
