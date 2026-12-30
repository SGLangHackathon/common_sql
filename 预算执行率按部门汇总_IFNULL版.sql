SELECT
  a.预算年度,
  a.预算单位id,
  a.预算单位名称,
  a.部门id,
  a.部门名称,
  SUM(a.预算总额) AS 预算总额,
  SUM(a.执行总额) AS 执行总额,
  CAST(SUM(a.执行总额) * 1.0 / NULLIF(SUM(a.预算总额), 0) AS DECIMAL(18, 4)) AS 执行率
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
    a.调整金额,
    a.申请锁定 AS 申请在途,
    a.申请金额 - a.申请已报销 - a.申请报销锁定 AS 申请占用,
    a.直接报销 + a.申请已报销 + a.超申请报销金额 AS 执行在途,
    a.直接报销锁定 + a.申请报销锁定 + a.超申请报销在途 AS 支出占用,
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
      IFNULL(sd.sd_money1,0) + IFNULL(sd.sd_money2,0) + IFNULL(sd.sd_money3,0) + IFNULL(sd.sd_money4,0)
        + IFNULL(sd.sd_money5,0) + IFNULL(sd.sd_money6,0) + IFNULL(sd.sd_money7,0) + IFNULL(sd.sd_money8,0)
        + IFNULL(sd.sd_money9,0) + IFNULL(sd.sd_money10,0) + IFNULL(sd.sd_money11,0) + IFNULL(sd.sd_money12,0) AS 编制金额,
      IFNULL(sd.sd_adjust1,0) + IFNULL(sd.sd_adjust2,0) + IFNULL(sd.sd_adjust3,0) + IFNULL(sd.sd_adjust4,0)
        + IFNULL(sd.sd_adjust5,0) + IFNULL(sd.sd_adjust6,0) + IFNULL(sd.sd_adjust7,0) + IFNULL(sd.sd_adjust8,0)
        + IFNULL(sd.sd_adjust9,0) + IFNULL(sd.sd_adjust10,0) + IFNULL(sd.sd_adjust11,0) + IFNULL(sd.sd_adjust12,0) AS 调整金额,
      IFNULL(sd.sd_apply1,0) + IFNULL(sd.sd_apply2,0) + IFNULL(sd.sd_apply3,0) + IFNULL(sd.sd_apply4,0)
        + IFNULL(sd.sd_apply5,0) + IFNULL(sd.sd_apply6,0) + IFNULL(sd.sd_apply7,0) + IFNULL(sd.sd_apply8,0)
        + IFNULL(sd.sd_apply9,0) + IFNULL(sd.sd_apply10,0) + IFNULL(sd.sd_apply11,0) + IFNULL(sd.sd_apply12,0) AS 申请金额,
      IFNULL(ad.APPLYLOCKAMT1,0) + IFNULL(ad.APPLYLOCKAMT2,0) + IFNULL(ad.APPLYLOCKAMT3,0) + IFNULL(ad.APPLYLOCKAMT4,0)
        + IFNULL(ad.APPLYLOCKAMT5,0) + IFNULL(ad.APPLYLOCKAMT6,0) + IFNULL(ad.APPLYLOCKAMT7,0) + IFNULL(ad.APPLYLOCKAMT8,0)
        + IFNULL(ad.APPLYLOCKAMT9,0) + IFNULL(ad.APPLYLOCKAMT10,0) + IFNULL(ad.APPLYLOCKAMT11,0) + IFNULL(ad.APPLYLOCKAMT12,0) AS 申请锁定,
      IFNULL(ad.COVERAMT1,0) + IFNULL(ad.COVERAMT2,0) + IFNULL(ad.COVERAMT3,0) + IFNULL(ad.COVERAMT4,0)
        + IFNULL(ad.COVERAMT5,0) + IFNULL(ad.COVERAMT6,0) + IFNULL(ad.COVERAMT7,0) + IFNULL(ad.COVERAMT8,0)
        + IFNULL(ad.COVERAMT9,0) + IFNULL(ad.COVERAMT10,0) + IFNULL(ad.COVERAMT11,0) + IFNULL(ad.COVERAMT12,0) AS 直接报销,
      IFNULL(ad.COVERLOCKAMT1,0) + IFNULL(ad.COVERLOCKAMT2,0) + IFNULL(ad.COVERLOCKAMT3,0) + IFNULL(ad.COVERLOCKAMT4,0)
        + IFNULL(ad.COVERLOCKAMT5,0) + IFNULL(ad.COVERLOCKAMT6,0) + IFNULL(ad.COVERLOCKAMT7,0) + IFNULL(ad.COVERLOCKAMT8,0)
        + IFNULL(ad.COVERLOCKAMT9,0) + IFNULL(ad.COVERLOCKAMT10,0) + IFNULL(ad.COVERLOCKAMT11,0) + IFNULL(ad.COVERLOCKAMT12,0) AS 直接报销锁定,
      IFNULL(ad.APPLYCOVERAMT1,0) + IFNULL(ad.APPLYCOVERAMT2,0) + IFNULL(ad.APPLYCOVERAMT3,0) + IFNULL(ad.APPLYCOVERAMT4,0)
        + IFNULL(ad.APPLYCOVERAMT5,0) + IFNULL(ad.APPLYCOVERAMT6,0) + IFNULL(ad.APPLYCOVERAMT7,0) + IFNULL(ad.APPLYCOVERAMT8,0)
        + IFNULL(ad.APPLYCOVERAMT9,0) + IFNULL(ad.APPLYCOVERAMT10,0) + IFNULL(ad.APPLYCOVERAMT11,0) + IFNULL(ad.APPLYCOVERAMT12,0) AS 申请已报销,
      IFNULL(ad.APPLYCOVERLOCKAMT1,0) + IFNULL(ad.APPLYCOVERLOCKAMT2,0) + IFNULL(ad.APPLYCOVERLOCKAMT3,0) + IFNULL(ad.APPLYCOVERLOCKAMT4,0)
        + IFNULL(ad.APPLYCOVERLOCKAMT5,0) + IFNULL(ad.APPLYCOVERLOCKAMT6,0) + IFNULL(ad.APPLYCOVERLOCKAMT7,0) + IFNULL(ad.APPLYCOVERLOCKAMT8,0)
        + IFNULL(ad.APPLYCOVERLOCKAMT9,0) + IFNULL(ad.APPLYCOVERLOCKAMT10,0) + IFNULL(ad.APPLYCOVERLOCKAMT11,0) + IFNULL(ad.APPLYCOVERLOCKAMT12,0) AS 申请报销锁定,
      IFNULL(ad.EXCEEDAPPCOVERAMT1,0) + IFNULL(ad.EXCEEDAPPCOVERAMT2,0) + IFNULL(ad.EXCEEDAPPCOVERAMT3,0) + IFNULL(ad.EXCEEDAPPCOVERAMT4,0)
        + IFNULL(ad.EXCEEDAPPCOVERAMT5,0) + IFNULL(ad.EXCEEDAPPCOVERAMT6,0) + IFNULL(ad.EXCEEDAPPCOVERAMT7,0) + IFNULL(ad.EXCEEDAPPCOVERAMT8,0)
        + IFNULL(ad.EXCEEDAPPCOVERAMT9,0) + IFNULL(ad.EXCEEDAPPCOVERAMT10,0) + IFNULL(ad.EXCEEDAPPCOVERAMT11,0) + IFNULL(ad.EXCEEDAPPCOVERAMT12,0) AS 超申请报销金额,
      IFNULL(ad.EXCEEDAPPCOVERLOCKAMT1,0) + IFNULL(ad.EXCEEDAPPCOVERLOCKAMT2,0) + IFNULL(ad.EXCEEDAPPCOVERLOCKAMT3,0) + IFNULL(ad.EXCEEDAPPCOVERLOCKAMT4,0)
        + IFNULL(ad.EXCEEDAPPCOVERLOCKAMT5,0) + IFNULL(ad.EXCEEDAPPCOVERLOCKAMT6,0) + IFNULL(ad.EXCEEDAPPCOVERLOCKAMT7,0) + IFNULL(ad.EXCEEDAPPCOVERLOCKAMT8,0)
        + IFNULL(ad.EXCEEDAPPCOVERLOCKAMT9,0) + IFNULL(ad.EXCEEDAPPCOVERLOCKAMT10,0) + IFNULL(ad.EXCEEDAPPCOVERLOCKAMT11,0) + IFNULL(ad.EXCEEDAPPCOVERLOCKAMT12,0) AS 超申请报销在途
    FROM LexmisC4_BudgetSheet_Main sm
    INNER JOIN LexmisC4_BudgetSheet_Detail sd
      ON sm.SM_NO = sd.sd_sheetno
    INNER JOIN LEXMISC4_BUDGETAMTDETAIL ad
      ON sd.id = ad.SHEETID
  ) a
  WHERE a.预算年度 <> 0
) a
GROUP BY
  a.预算年度,
  a.预算单位id,
  a.预算单位名称,
  a.部门id,
  a.部门名称;
