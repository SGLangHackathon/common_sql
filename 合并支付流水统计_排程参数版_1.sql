SELECT
	a.请求银行流水号,
a.[支付时间],
	SUM (a.数量) 数量,
	SUM (a.支付金额) 合并支付金额
FROM
	(
		SELECT
			a.PD_TRANSNUMBER 请求银行流水号,
			1 AS 数量,
			a.PD_TYPE 支付方式,
			a.PD_IBANKNM 付款银行名称,
			a.PD_IACCOUNTNM 付款账号名称,
			a.PD_IACCOUNTNO 账户名称,
			a.PD_MONEY 支付金额,
			a.PD_PAYDATE 支付时间,
			b.PR_RECORDTYPE
		FROM
			lexmiscp_paydetail a
		LEFT JOIN LEXMISCP_PAYRECORD b ON PD_RECORDID = PR_ID
		WHERE
			a.PD_TYPE = 1
		AND b.PR_RECORDTYPE = 1
	) a where 1=1  ${d5f8d7df7352464d8a4df744635d7147}
GROUP BY
	a.请求银行流水号,a.[支付时间]
having SUM (a.数量) >1;
