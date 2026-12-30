SELECT
  a.请求银行流水号,
  a.支付时间,
  SUM(a.数量) AS 数量,
  SUM(a.支付金额) AS 合并支付金额
FROM (
  SELECT
    a.PD_TRANSNUMBER AS 请求银行流水号,
    1 AS 数量,
    a.PD_TYPE AS 支付方式,
    a.PD_IBANKNM AS 付款银行名称,
    a.PD_IACCOUNTNM AS 付款账号名称,
    a.PD_IACCOUNTNO AS 账户名称,
    a.PD_MONEY AS 支付金额,
    a.PD_PAYDATE AS 支付时间,
    b.PR_RECORDTYPE
  FROM lexmiscp_paydetail a
  LEFT JOIN LEXMISCP_PAYRECORD b 
    ON a.PD_RECORDID = b.PR_ID
  WHERE a.PD_TYPE = 1
    AND b.PR_RECORDTYPE = 1
) a
WHERE 1 = 1
   ${c1ab610808244a629ae7ff2b99e8bb49}
GROUP BY a.请求银行流水号, a.支付时间
HAVING SUM(a.数量) > 1;
