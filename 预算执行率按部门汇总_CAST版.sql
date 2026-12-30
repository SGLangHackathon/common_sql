SELECT
  a.预算年度,
  a.预算单位名称,
  a.部门id,
  a.部门名称,
  SUM(a.执行总额) AS 执行总额,
  SUM(a.预算总额) AS 预算总额,
  CAST(SUM(a.执行总额) * 1.0 / NULLIF(SUM(a.预算总额), 0) AS DECIMAL(18, 4)) AS 执行率,
  SUM(a.剩余金额) AS 剩余金额
FROM (
  SELECT
    a.预算年度,
    a.预算单位id,
    a.预算单位名称,
    a.部门id,
    a.部门名称,
    a.费用编号,
    a.费用名称,
    a.预算总额,
    a.执行总额,
    a.预算总额 - a.执行总额 AS 剩余金额
  FROM (
    SELECT
      a.预算年度,
      a.预算单位id,
      a.预算单位名称,
      a.部门id,
      a.部门名称,
      a.费用编号,
      a.费用名称,
      a.编制金额 + a.调整金额 AS 预算总额,
      (a.申请金额 - a.申请已报销 - a.申请报销锁定)
        + a.申请锁定
        + a.直接报销
        + a.直接报销锁定
        + a.申请已报销
        + a.申请报销锁定
        + a.超申请报销金额
        + a.超申请报销在途 AS 执行总额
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
          + sd.sd_adjust9 + sd.sd_adjust10 + sd.sd_adjust11 + sd.sd_adjust12 AS 调整金额,
        sd.sd_apply1 + sd.sd_apply2 + sd.sd_apply3 + sd.sd_apply4
          + sd.sd_apply5 + sd.sd_apply6 + sd.sd_apply7 + sd.sd_apply8
          + sd.sd_apply9 + sd.sd_apply10 + sd.sd_apply11 + sd.sd_apply12 AS 申请金额,
        ad.APPLYLOCKAMT1 + ad.APPLYLOCKAMT2 + ad.APPLYLOCKAMT3 + ad.APPLYLOCKAMT4
          + ad.APPLYLOCKAMT5 + ad.APPLYLOCKAMT6 + ad.APPLYLOCKAMT7 + ad.APPLYLOCKAMT8
          + ad.APPLYLOCKAMT9 + ad.APPLYLOCKAMT10 + ad.APPLYLOCKAMT11 + ad.APPLYLOCKAMT12 AS 申请锁定,
        ad.COVERAMT1 + ad.COVERAMT2 + ad.COVERAMT3 + ad.COVERAMT4
          + ad.COVERAMT5 + ad.COVERAMT6 + ad.COVERAMT7 + ad.COVERAMT8
          + ad.COVERAMT9 + ad.COVERAMT10 + ad.COVERAMT11 + ad.COVERAMT12 AS 直接报销,
        ad.COVERLOCKAMT1 + ad.COVERLOCKAMT2 + ad.COVERLOCKAMT3 + ad.COVERLOCKAMT4
          + ad.COVERLOCKAMT5 + ad.COVERLOCKAMT6 + ad.COVERLOCKAMT7 + ad.COVERLOCKAMT8
          + ad.COVERLOCKAMT9 + ad.COVERLOCKAMT10 + ad.COVERLOCKAMT11 + ad.COVERLOCKAMT12 AS 直接报销锁定,
        ad.APPLYCOVERAMT1 + ad.APPLYCOVERAMT2 + ad.APPLYCOVERAMT3 + ad.APPLYCOVERAMT4
          + ad.APPLYCOVERAMT5 + ad.APPLYCOVERAMT6 + ad.APPLYCOVERAMT7 + ad.APPLYCOVERAMT8
          + ad.APPLYCOVERAMT9 + ad.APPLYCOVERAMT10 + ad.APPLYCOVERAMT11 + ad.APPLYCOVERAMT12 AS 申请已报销,
        ad.APPLYCOVERLOCKAMT1 + ad.APPLYCOVERLOCKAMT2 + ad.APPLYCOVERLOCKAMT3 + ad.APPLYCOVERLOCKAMT4
          + ad.APPLYCOVERLOCKAMT5 + ad.APPLYCOVERLOCKAMT6 + ad.APPLYCOVERLOCKAMT7 + ad.APPLYCOVERLOCKAMT8
          + ad.APPLYCOVERLOCKAMT9 + ad.APPLYCOVERLOCKAMT10 + ad.APPLYCOVERLOCKAMT11 + ad.APPLYCOVERLOCKAMT12 AS 申请报销锁定,
        ad.EXCEEDAPPCOVERAMT1 + ad.EXCEEDAPPCOVERAMT2 + ad.EXCEEDAPPCOVERAMT3 + ad.EXCEEDAPPCOVERAMT4
          + ad.EXCEEDAPPCOVERAMT5 + ad.EXCEEDAPPCOVERAMT6 + ad.EXCEEDAPPCOVERAMT7 + ad.EXCEEDAPPCOVERAMT8
          + ad.EXCEEDAPPCOVERAMT9 + ad.EXCEEDAPPCOVERAMT10 + ad.EXCEEDAPPCOVERAMT11 + ad.EXCEEDAPPCOVERAMT12 AS 超申请报销金额,
        ad.EXCEEDAPPCOVERLOCKAMT1 + ad.EXCEEDAPPCOVERLOCKAMT2 + ad.EXCEEDAPPCOVERLOCKAMT3 + ad.EXCEEDAPPCOVERLOCKAMT4
          + ad.EXCEEDAPPCOVERLOCKAMT5 + ad.EXCEEDAPPCOVERLOCKAMT6 + ad.EXCEEDAPPCOVERLOCKAMT7 + ad.EXCEEDAPPCOVERLOCKAMT8
          + ad.EXCEEDAPPCOVERLOCKAMT9 + ad.EXCEEDAPPCOVERLOCKAMT10 + ad.EXCEEDAPPCOVERLOCKAMT11 + ad.EXCEEDAPPCOVERLOCKAMT12 AS 超申请报销在途
      FROM LexmisC4_BudgetSheet_Main sm
      INNER JOIN LexmisC4_BudgetSheet_Detail sd
        ON sm.SM_NO = sd.sd_sheetno
      INNER JOIN LEXMISC4_BUDGETAMTDETAIL ad
        ON sd.id = ad.SHEETID
    ) a
    WHERE 1 = 1
  ) a
  WHERE 1 = 1
) a
GROUP BY
  a.预算年度,
  a.预算单位名称,
  a.部门id,
  a.部门名称;
