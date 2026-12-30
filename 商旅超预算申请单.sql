select
  a.商旅账期,
  a.行程类别,
  a.申请单号,
  a.单位名称,
  a.应付总额,
  b.ta_budget 申请预算金额
  from
  (SELECT
	CASE
WHEN a.tb_tmcid = 2 THEN
'携程'
WHEN a.tb_tmcid = 3 THEN
	'阿里'
WHEN a.tb_tmcid = 4 THEN
	'恒顺'
WHEN a.tb_tmcid = 5 THEN
	'滴滴'
WHEN a.tb_tmcid = 6 THEN
	'美亚'
WHEN a.tb_tmcid = 7 THEN
	'美团'
END '所属平台',
 a.tb_thridno 订单号,
 a.tb_regname 商旅账号,
 concat(a.tb_period ,'-01')商旅账期,
 CASE
WHEN a.tb_tripkind = 1 THEN
	'酒店'
WHEN a.tb_tripkind = 2 THEN
	'飞机'
WHEN a.tb_tripkind = 3 THEN
	'火车'
WHEN a.tb_tripkind = 4 THEN
	'用车'
WHEN a.tb_tripkind = 6 THEN
	'汽车'
END '行程类别',
 a.tb_serialno 关联编号,
 a.tb_applyno 申请单号,
 a.tb_belongorg 所属单位id,
  b.name 单位名称,
 a.tb_tripid 出行人id,
 a.tb_begincity 出发城市,
 a.tb_begincitynm 出发城市名称,
 a.tb_endcity 到达城市,
 a.tb_endcitynm 到达城市名称,
 a.tb_totalamt 应付总额,
 CASE
WHEN a.tb_orderstate = 1 THEN
	'预定'
WHEN a.tb_orderstate = 2 THEN
	'退票'
WHEN a.tb_orderstate = 3 THEN
	'改签'
END 订单状态,
case 
when  a.tb_unifybst=0 then'未报销'
when  a.tb_unifybst=1 then'报销中'
when  a.tb_unifybst=2 then'已报销'
end '财务报销状态',
case 
when  a.tb_orderbst=0 then'未报销'
when  a.tb_orderbst=1 then'报销中'
when  a.tb_orderbst=2 then'已报销'
end '个人报销状态',
 a.tb_realbegin 实际开始时间,
 a.tb_realend 实际结束时间,
case 
when  a.tb_international=0 then '国内'
when  a.tb_international=1 then '国际'
end '是否国际'
FROM
	lexmiscts_tmcbill a 
left join org_unit b on a.tb_belongorg=b.id
  )a

left join lexmiscts_tripapply  b on a.申请单号=b.ta_no
where a.单位名称 is not  null and   a.应付总额> b.ta_budget;
