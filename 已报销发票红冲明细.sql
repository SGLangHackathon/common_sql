select a.*,b.MUS_SUMMARYID  from
    (SELECT
    a.PI_KEY,
    CASE
    when a.pi_invoicevalidstate=0 then '正常'
    when a.pi_invoicevalidstate=1 then '失控'
    when a.pi_invoicevalidstate=2 then '作废'
    when a.pi_invoicevalidstate=3 then '红冲'
    when a.pi_invoicevalidstate=7 then '部分红冲'
    when a.pi_invoicevalidstate=8 then '全额红冲'
    else''
    end '发票状态',
    case
    when a.PI_USESTATE=0 then '未使用'
    when a.PI_USESTATE=1 then '已使用'
    when a.PI_USESTATE=2 then '部分使用'
    else'已关闭'
    end'使用状态',
    a.PI_INVOICEDATE 开票日期
    FROM
    LEXMISCIV_PUBLICINFO a
    where a.PI_USESTATE=1 and a.pi_invoicevalidstate in(3,7,8)
    )a LEFT JOIN LEXMISCIV_MORE_USE_SUMMARY  b on a.PI_KEY=b.MUS_PIKEY
