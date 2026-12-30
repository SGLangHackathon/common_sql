SELECT
    OM_SALENAME 销售方名称,
    OM_SALETAXNO 购买方名称,
    OM_INVOICENUMBER 发票号码,
    OM_INVOICETYPENAME 票种,
    OD_ITEMTAXCODE 服务项,
    OD_ITEMNOTAXAMOUNT +	OD_ITEMTAXAMOUNT 开票金额,
    OD_ITEMTAXRATE 税率,
    OD_ITEMNOTAXAMOUNT 明细不含税金额,
    OD_ITEMTAXAMOUNT 销项税额,
    case
    when  OM_OPENSTATE =0 then '未开票'
    when  OM_OPENSTATE =1 then '开票中'
    when  OM_OPENSTATE =2 then '开票完成'
    when  OM_OPENSTATE =3 then '开票失败'
    end '开票状态',

    case
    when OM_INVOICEDATATYPE=1 then '蓝字票'
    when OM_INVOICEDATATYPE=2 then '红字票'
    end '数据类型',
    OM_OPENDATE 开票日期
    FROM
    LEXMISCIVOUT_OPENMAIN
    JOIN LEXMISCIVOUT_OPENDETAIL ON OM_ID = OD_MAINID
    WHERE
    OM_OPENSTATE = 2
