select
a.ta_no	单据编号,
a.ta_makedate	申请日期,
a.ta_begindate	开始日期,
a.ta_enddate	结束日期,
a.ta_makeid	申请人员ID,
a.ta_deptid	申请部门id,
a.ta_belongorg	所属单位id,
b.name 单位名称,
a.ta_tripid	出差人员ID,
a.ta_close	是否关闭申请,
a.ta_notcover	是否关闭报销,
a.ta_budget	申请预算金额
from
  lexmiscts_tripapply a
 left join org_unit b on a.ta_belongorg=b.id;
