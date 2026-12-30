-- mysql 数据库
-- 创建时间：2026-03-17

-- 关联查询（人员表、井下明细表、考勤表与钉钉打卡表关联）
-- 确保所有人员都能显示，即使没有下井和钉钉数据
-- 每个人每天最多一条记录，有数据就显示，没数据就不显示

SELECT
    '出勤明细' AS 出勤明细,
    p.field0001 AS 姓名,
    p.field0011 AS 现单位,
    p.field0012 AS 原单位,
    TRIM(REPLACE(t.考勤组, '兖矿矿业', '')) AS 钉钉单位,
    COALESCE(gi.SHOWVALUE, p.field0013) AS 岗位类别,
    COALESCE(ei.SHOWVALUE, p.field0014) AS 员工性质,
    p.field0015 AS 内部关联号,
    p.field0016 AS 身份证号,
    p.field0017 AS 定位卡号,
    p.field0018 AS 休假方式,
    p.field0019 AS 年份,
    p.field0020 AS 月份,
    CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0')) AS 人员年月,
    d.工号,
    d.排序号,
    d.部门,
    d.工种,
    d.班次,
    d.下井时刻,
    d.出井时刻,
    d.合计工时,
    d.工数,
    d.统工标识,
    d.记工日期,
    d.考勤月份,
    d.考勤开始日期,
    d.考勤结束日期,
    d.标准工时,
    d.管理人员工时,
    d.非管理人员工时,
    d.井下制度天数,
    -- 入井个数
    CASE
    WHEN d.部门 IS NULL OR d.部门 = '' THEN 0
    WHEN d.部门 IN ('机电工区（维修）', '综合服务中心（后勤）', '财务管理部', '人力资源部', '调度室（煤场）', '选煤厂', '纪委', '党支部') THEN 0
    WHEN d.部门 = '矿领导' THEN 1
    WHEN d.部门 IN ('党群工作部', '通防管理部', '调度室', '生产技术部', '机电设备部', '防冲管理部', '地质测量部') AND d.标准工时 >= 120 THEN 1
    WHEN d.部门 NOT IN ('机电工区（维修）', '综合服务中心（后勤）', '财务管理部', '人力资源部', '调度室（煤场）', '选煤厂', '纪委', '党支部', '矿领导', '党群工作部', '通防管理部', '调度室', '生产技术部', '机电设备部', '防冲管理部', '地质测量部') THEN
    CASE
    WHEN d.工种 = '管理人员' AND d.标准工时 >= d.管理人员工时 THEN 1
    WHEN d.工种 = '本科见习人员' AND d.标准工时 >= d.非管理人员工时 THEN 1
    ELSE 0
    END
    ELSE 0
    END AS 入井个数,
    -- 状态判断逻辑
    CASE
    -- 未排班优先判断
    WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN ' '
    WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
    AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
    AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
    AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
    OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
    OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
    WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
    -- 无井下数据且无关联审批且钉钉班次为空但有打卡记录：显示未
    WHEN (t.关联审批 IS NULL OR t.关联审批 = '')
    AND (t.钉钉班次 IS NULL OR t.钉钉班次 = '')
    AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
    OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
    OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
    AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN ' '
    WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
    WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
    -- 关联审批识别：出差→差，积休→积，事假→事，其他显示班次简称
    WHEN t.关联审批 IS NOT NULL AND t.关联审批 LIKE '%出差%' THEN '差'
    WHEN t.关联审批 IS NOT NULL AND t.关联审批 LIKE '%积休%' THEN '积'
    WHEN t.关联审批 IS NOT NULL AND t.关联审批 LIKE '%事假%' THEN '事'
    WHEN t.关联审批 IS NOT NULL AND s.field0019 IS NOT NULL THEN s.field0019
    -- 关联审批与班次名称对比，如果相等则显示简称
    WHEN t.关联审批 IS NOT NULL AND s.field0018 IS NOT NULL AND TRIM(t.关联审批) = TRIM(s.field0018) THEN s.field0019
    -- 缺卡检测：显示班次简称+缺（如"早缺""夜缺"）
    WHEN t.下班1打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
    WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
    WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
    WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
    WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
    -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
    WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
    OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
    OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
    AND d.出井时刻 IS NULL
    THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
    -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
    WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
    -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
    WHEN (
    -- 上班1正常或为空
    (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
    -- 下班1正常或为空（含下班不打卡）
    AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
    -- 上班2正常或为空
    AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
    -- 下班2正常或为空（含下班不打卡）
    AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
    -- 上班3正常或为空
    AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
    -- 下班3正常或为空（含下班不打卡）
    AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
    -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
    AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
    OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
    OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
    )
    THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
    -- 打卡结果与班次名称对比，如果相等则显示简称（直接查询班次表）
    WHEN EXISTS (
    SELECT 1 FROM formmain_0017 s2
    WHERE (
    (t.上班1打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班1打卡结果))
    OR (t.下班1打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班1打卡结果))
    OR (t.上班2打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班2打卡结果))
    OR (t.下班2打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班2打卡结果))
    OR (t.上班3打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班3打卡结果))
    OR (t.下班3打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班3打卡结果))
    )
    ) THEN (
    SELECT s2.field0019 FROM formmain_0017 s2
    WHERE (
    (t.上班1打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班1打卡结果))
    OR (t.下班1打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班1打卡结果))
    OR (t.上班2打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班2打卡结果))
    OR (t.下班2打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班2打卡结果))
    OR (t.上班3打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班3打卡结果))
    OR (t.下班3打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班3打卡结果))
    )
    LIMIT 1
    )
    ELSE NULL
    END AS 状态,
    t.考勤组,
    t.钉钉部门,
    t.职位,
    t.钉钉计工日期,
    t.钉钉星期,
    t.钉钉班次,
    CASE WHEN t.钉钉班次 IS NULL OR t.钉钉班次 = '' THEN COALESCE(s.field0019, '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' WHEN t.钉钉班次 = '未排班' THEN '未' ELSE COALESCE(s.field0019, '') END AS 简称,
    t.上班1打卡时间,
    t.上班1打卡结果,
    t.下班1打卡时间,
    t.下班1打卡结果,
    t.上班2打卡时间,
    t.上班2打卡结果,
    t.下班2打卡时间,
    t.下班2打卡结果,
    t.上班3打卡时间,
    t.上班3打卡结果,
    t.下班3打卡时间,
    t.下班3打卡结果,
    t.钉钉考勤开始日期,
    t.钉钉考勤结束日期,
    t.钉钉考勤月份,
    t.关联审批,
    s.field0032 AS 上班1开始时间,
    s.field0033 AS 上班1结束时间,
    s.field0034 AS 下班1开始时间,
    s.field0035 AS 下班1结束时间,
    s.field0036 AS 上班2开始时间,
    s.field0037 AS 上班2结束时间,
    s.field0038 AS 下班2开始时间,
    s.field0039 AS 下班2结束时间,
    s.field0040 AS 上班3开始时间,
    s.field0041 AS 上班3结束时间,
    s.field0042 AS 下班3开始时间,
    s.field0043 AS 下班3结束时间,
    d.节假日标记,
    t.钉钉节假日标记,
    -- 统计日期：优先取钉钉计工日期，为空则取下井时刻的日期部分，再为空则取人员年月后两位拼接-01
    COALESCE(t.钉钉计工日期, SUBSTRING(d.下井时刻, 1, 8), CONCAT(RIGHT(p.field0019, 2), '-', LPAD(p.field0020, 2, '0'), '-01')) AS 统计日期,
    -- 统计星期：优先取钉钉星期，为空则根据统计日期计算星期几
    COALESCE(t.钉钉星期, ELT(WEEKDAY(STR_TO_DATE(CONCAT('20', COALESCE(t.钉钉计工日期, SUBSTRING(d.下井时刻, 1, 8), CONCAT(RIGHT(p.field0019, 2), '-', LPAD(p.field0020, 2, '0'), '-01'))), '%Y-%m-%d')) + 1, '星期一', '星期二', '星期三', '星期四', '星期五', '星期六', '星期日')) AS 统计星期,
    -- 出勤天数：状态为早、中、夜（含井早、井中、井夜）、值、积、差、学、疗、培时计数，带"/"的班制算2个
    CASE
    WHEN (CASE
    WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
    AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
    AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
    AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
    OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
    OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
    WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
    WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
    WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
    WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
    WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
    WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
    WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
    WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
    -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
    WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
    OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
    OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
    AND d.出井时刻 IS NULL
    THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
    -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
    WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
    -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
    WHEN (
    -- 上班1正常或为空
    (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
    -- 下班1正常或为空（含下班不打卡）
    AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
    -- 上班2正常或为空
    AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
    -- 下班2正常或为空（含下班不打卡）
    AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
    -- 上班3正常或为空
    AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
    -- 下班3正常或为空（含下班不打卡）
    AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
    -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
    AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
    OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
    OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
    )
    THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
    -- 打卡结果与班次名称对比，如果相等则显示简称（直接查询班次表）
    WHEN EXISTS (
    SELECT 1 FROM formmain_0017 s2
    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
    ) THEN (
    SELECT s2.field0019 FROM formmain_0017 s2
    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
    )
    ELSE NULL
    END) REGEXP '^(井)?(早|中|夜)$' THEN 1
    WHEN (CASE
    WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
    AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
    AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
    AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
    OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
    OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
    WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
    WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
    WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
    WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
    WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
    WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
    WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
    WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
    -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
    WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
    OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
    OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
    AND d.出井时刻 IS NULL
    THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
    -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
    WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
    -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
    WHEN (
    -- 上班1正常或为空
    (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
    -- 下班1正常或为空（含下班不打卡）
    AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
    -- 上班2正常或为空
    AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
    -- 下班2正常或为空（含下班不打卡）
    AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
    -- 上班3正常或为空
    AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
    -- 下班3正常或为空（含下班不打卡）
    AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
    -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
    AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
    OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
    OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
    )
    THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
    -- 打卡结果与班次名称对比，如果相等则显示简称（直接查询班次表）
    WHEN EXISTS (
    SELECT 1 FROM formmain_0017 s2
    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
    ) THEN (
    SELECT s2.field0019 FROM formmain_0017 s2
    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
    )
    ELSE NULL
    END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
    WHEN (CASE
    WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
    AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
    AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
    AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
    OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
    OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
    WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
    WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
    WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
    WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
    WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
    WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
    WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
    WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
    -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
    WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
    OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
    OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
    AND d.出井时刻 IS NULL
    THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
    -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
    WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
    -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
    WHEN (
    -- 上班1正常或为空
    (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
    -- 下班1正常或为空（含下班不打卡）
    AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
    -- 上班2正常或为空
    AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
    -- 下班2正常或为空（含下班不打卡）
    AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
    -- 上班3正常或为空
    AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
    -- 下班3正常或为空（含下班不打卡）
    AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
    -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
    AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
    OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
    OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
    )
    THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
    -- 打卡结果与班次名称对比，如果相等则显示简称（直接查询班次表）
    WHEN EXISTS (
    SELECT 1 FROM formmain_0017 s2
    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
    ) THEN (
    SELECT s2.field0019 FROM formmain_0017 s2
    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
    )
    ELSE NULL
    END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
    WHEN (CASE
    WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
    AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
    AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
    AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
    OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
    OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
    WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
    WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
    WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
    WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
    WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
    WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
    WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
    WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
    -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
    WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
    OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
    OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
    AND d.出井时刻 IS NULL
    THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
    -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
    WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
    WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
    WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
    -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
    WHEN (
    -- 上班1正常或为空
    (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
    -- 下班1正常或为空（含下班不打卡）
    AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
    -- 上班2正常或为空
    AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
    -- 下班2正常或为空（含下班不打卡）
    AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
    -- 上班3正常或为空
    AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
    -- 下班3正常或为空（含下班不打卡）
    AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
    -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
    AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
    OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
    OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) REGEXP '^值/.*$' THEN 1
        ELSE NULL
    END AS 出勤天数,
    -- 加班天数：与出勤天数逻辑相同，但只统计节假日标记或钉钉节假日标记为三薪节假日的数据
    CASE
        WHEN d.节假日标记 = '三薪节假日' OR t.钉钉节假日标记 = '三薪节假日' THEN
            CASE
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        -- 打卡结果与班次名称对比，如果相等则显示简称
                        WHEN s.field0018 IS NOT NULL
                             AND (
                                 (t.上班1打卡结果 IS NOT NULL AND t.上班1打卡结果 = s.field0018)
                                 OR (t.下班1打卡结果 IS NOT NULL AND t.下班1打卡结果 = s.field0018)
                                 OR (t.上班2打卡结果 IS NOT NULL AND t.上班2打卡结果 = s.field0018)
                                 OR (t.下班2打卡结果 IS NOT NULL AND t.下班2打卡结果 = s.field0018)
                                 OR (t.上班3打卡结果 IS NOT NULL AND t.上班3打卡结果 = s.field0018)
                                 OR (t.下班3打卡结果 IS NOT NULL AND t.下班3打卡结果 = s.field0018)
                             )
                        THEN s.field0019
                        ELSE NULL
                    END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        -- 打卡结果与班次名称对比，如果相等则显示简称
                        WHEN s.field0018 IS NOT NULL
                             AND (
                                 (t.上班1打卡结果 IS NOT NULL AND t.上班1打卡结果 = s.field0018)
                                 OR (t.下班1打卡结果 IS NOT NULL AND t.下班1打卡结果 = s.field0018)
                                 OR (t.上班2打卡结果 IS NOT NULL AND t.上班2打卡结果 = s.field0018)
                                 OR (t.下班2打卡结果 IS NOT NULL AND t.下班2打卡结果 = s.field0018)
                                 OR (t.上班3打卡结果 IS NOT NULL AND t.上班3打卡结果 = s.field0018)
                                 OR (t.下班3打卡结果 IS NOT NULL AND t.下班3打卡结果 = s.field0018)
                             )
                        THEN s.field0019
                        ELSE NULL
                    END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        ELSE NULL
                    END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        ELSE NULL
                    END) REGEXP '^值/.*$' THEN 1
                ELSE NULL
            END
        ELSE NULL
    END AS 加班天数,
    -- 地面夜班工数：状态为早/中、夜/早、夜/中、中、夜时计1
    CASE
        WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) IN ('早/中', '夜/早', '夜/中', '中', '夜') THEN 1
        ELSE 0
    END AS 地面夜班工数,
    -- 井下前夜班工数：管理岗的井中、井夜，工人岗的井中
    CASE
        WHEN (COALESCE(gi.SHOWVALUE, p.field0013) = '管理岗' AND (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) IN ('井中', '井夜'))
        OR (COALESCE(gi.SHOWVALUE, p.field0013) = '工人岗' AND (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '井中') THEN 1
        ELSE 0
    END AS 井下前夜班工数,
    -- 井下后夜班工数：工人岗的井夜
    CASE
        WHEN COALESCE(gi.SHOWVALUE, p.field0013) = '工人岗' AND (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '井夜' THEN 1
        ELSE 0
    END AS 井下后夜班工数,
    -- 假期相关字段
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '年' THEN 1 ELSE 0 END AS 年假工数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '探' THEN 1 ELSE 0 END AS 探亲假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) IN ('婚', '丧') THEN 1 ELSE 0 END AS 婚丧假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
        THEN COALESCE(s.field0019, '正常')
                ELSE NULL
            END) = '病' THEN 1 ELSE 0 END AS 病假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '伤' THEN 1 ELSE 0 END AS 伤假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '旷' THEN 1 ELSE 0 END AS 旷工天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '产' THEN 1 ELSE 0 END AS 产假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '育' THEN 1 ELSE 0 END AS 育儿假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '护' THEN 1 ELSE 0 END AS 生育男方护理假,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '子护' THEN 1 ELSE 0 END AS 子女护理假,
    -- 事假天数
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '事' THEN 1 ELSE 0 END AS 事假天数,
    -- 积班个数：出勤天数-制度天数(21)，0<结果<4填实际值，结果<0填空，结果>=4填4（仅积休制）
    CASE
        WHEN p.field0018 != '积休制' THEN NULL
        WHEN (CASE
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        ELSE NULL
                    END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        -- 打卡结果与班次名称对比，如果相等则显示简称
                        WHEN s.field0018 IS NOT NULL
                             AND (
                                 (t.上班1打卡结果 IS NOT NULL AND t.上班1打卡结果 = s.field0018)
                                 OR (t.下班1打卡结果 IS NOT NULL AND t.下班1打卡结果 = s.field0018)
                                 OR (t.上班2打卡结果 IS NOT NULL AND t.上班2打卡结果 = s.field0018)
                                 OR (t.下班2打卡结果 IS NOT NULL AND t.下班2打卡结果 = s.field0018)
                                 OR (t.上班3打卡结果 IS NOT NULL AND t.上班3打卡结果 = s.field0018)
                                 OR (t.下班3打卡结果 IS NOT NULL AND t.下班3打卡结果 = s.field0018)
                             )
                        THEN s.field0019
                        ELSE NULL
                    END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        ELSE NULL
                    END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        ELSE NULL
                    END) REGEXP '^值/.*$' THEN 1
                ELSE NULL
            END) IS NULL THEN NULL
        ELSE
            CASE
                WHEN ((CASE
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^值/.*$' THEN 1
                        ELSE NULL
                    END) - COALESCE(t.钉钉制度天数, d.井下制度天数, 21)) < 0 THEN NULL
                WHEN ((CASE
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^值/.*$' THEN 1
                        ELSE NULL
                    END) - COALESCE(t.钉钉制度天数, d.井下制度天数, 21)) >= 4 THEN 4
                ELSE ((CASE
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^值/.*$' THEN 1
                        ELSE NULL
                    END) - COALESCE(t.钉钉制度天数, d.井下制度天数, 21))
            END
    -- 积班个数：使用窗口函数计算每人每月总出勤，再计算积班（仅积休制）
    CASE
        WHEN p.field0018 != '积休制' THEN NULL
        ELSE
            CASE
                WHEN (SUM(CASE
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                        ELSE NULL
                    END) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))) - COALESCE(MAX(t.钉钉制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), MAX(d.井下制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), 21)) < 0 THEN NULL
                WHEN (SUM(CASE
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                        ELSE NULL
                    END) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))) - COALESCE(MAX(t.钉钉制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), MAX(d.井下制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), 21)) >= 4 THEN 4
                ELSE SUM(CASE
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                        ELSE NULL
                    END) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))) - COALESCE(MAX(t.钉钉制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), MAX(d.井下制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), 21))
            END
    END AS 积班个数,
    -- 修改后出勤天数 = 月度总出勤 - 积班个数（仅积休制）
    CASE
        WHEN p.field0018 != '积休制' THEN NULL
        ELSE SUM(CASE
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                        ELSE NULL
                    END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                        ELSE NULL
                    END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                        ELSE NULL
                    END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                ELSE NULL
            END) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))) -
            CASE
                WHEN p.field0018 != '积休制' THEN NULL
                ELSE
                    CASE
                        WHEN (SUM(CASE
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                                ELSE NULL
                            END) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))) - COALESCE(MAX(t.钉钉制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), MAX(d.井下制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), 21)) < 0 THEN NULL
                        WHEN (SUM(CASE
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                                ELSE NULL
                            END) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))) - COALESCE(MAX(t.钉钉制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), MAX(d.井下制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), 21)) >= 4 THEN 4
                        ELSE SUM(CASE
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                                ELSE NULL
                            END) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))) - COALESCE(MAX(t.钉钉制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), MAX(d.井下制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), 21))
                    END
    END AS 修改后出勤天数
FROM formmain_0019 p
LEFT JOIN ctp_enum_item gi ON p.field0013 = gi.id
LEFT JOIN ctp_enum_item ei ON p.field0014 = ei.id

-- 钉钉数据：按姓名和钉钉计工日期分组，确保每天每人只有一条记录
LEFT JOIN (
    SELECT
        MAX(t.field0004) AS 姓名,
        SUBSTRING(t.field0104, 1, 8) AS 钉钉计工日期,
        MAX(t.field0068) AS 考勤组,
        MAX(t.field0005) AS 钉钉部门,
        MAX(t.field0070) AS 职位,
        MAX(SUBSTRING(t.field0104, 10)) AS 钉钉星期,
        MAX(t.field0107) AS 排班状态,
        MAX(CASE
            WHEN t.field0107 IS NULL OR t.field0107 = '' THEN t.field0107
            WHEN t.field0107 = '未排班' THEN t.field0107
            ELSE TRIM(SUBSTRING(t.field0107, 1, REGEXP_INSTR(t.field0107, '[0-9]')-1))
        END) AS 钉钉班次,
        MAX(t.field0006) AS 上班1打卡时间,
        MAX(t.field0007) AS 上班1打卡结果,
        MAX(t.field0008) AS 下班1打卡时间,
        MAX(t.field0009) AS 下班1打卡结果,
        MAX(t.field0010) AS 上班2打卡时间,
        MAX(t.field0011) AS 上班2打卡结果,
        MAX(t.field0012) AS 下班2打卡时间,
        MAX(t.field0013) AS 下班2打卡结果,
        MAX(t.field0014) AS 上班3打卡时间,
        MAX(t.field0015) AS 上班3打卡结果,
        MAX(t.field0016) AS 下班3打卡时间,
        MAX(t.field0017) AS 下班3打卡结果,
        MAX(t.field0109) AS 钉钉节假日标记,
        MAX(tt.field0001) AS 钉钉考勤开始日期,
        MAX(tt.field0002) AS 钉钉考勤结束日期,
        MAX(DATE_FORMAT(tt.field0003, '%Y-%m')) AS 钉钉考勤月份,
        MAX(tt.field0110) AS 钉钉制度天数,
        MAX(REGEXP_SUBSTR(t.field0111, '[\\u4e00-\\u9fa5]+')) AS 关联审批
    FROM formson_0022 t
    LEFT JOIN formmain_0021 tt ON t.formmain_id = tt.id
    WHERE DATE_FORMAT(tt.field0003, '%Y-%m') = '2026-07'
      and DATE_FORMAT(tt.field0003, '%Y-%m') <= '2026-08'
    GROUP BY t.field0004, SUBSTRING(t.field0104, 1, 8)
) t ON p.field0001 = t.姓名

-- 下井数据：按姓名和下井日期分组，通过钉钉计工日期关联
LEFT JOIN (
    SELECT
        MAX(d.field0008) AS 姓名,
        MAX(d.field0006) AS 定位卡号,
        MAX(d.field0005) AS 工号,
        MAX(d.field0007) AS 排序号,
        MAX(d.field0009) AS 部门,
        MAX(d.field0010) AS 工种,
        MAX(d.field0011) AS 班次,
        MAX(d.field0012) AS 下井时刻,
        MAX(d.field0013) AS 出井时刻,
        SUM(CAST(d.field0014 AS DECIMAL(10,2))) AS 合计工时,
        MAX(d.field0015) AS 工数,
        MAX(d.field0016) AS 统工标识,
        DATE_FORMAT(d.field0012, '%y-%m-%d') AS 记工日期,
        MAX(d.field0049) AS 节假日标记,
        MAX(DATE_FORMAT(a.field0001, '%Y-%m')) AS 考勤月份,
        MAX(a.field0002) AS 考勤开始日期,
        MAX(a.field0003) AS 考勤结束日期,
        MAX(a.field0004) AS 标准工时,
        MAX(a.field0050) AS 管理人员工时,
        MAX(a.field0051) AS 非管理人员工时,
        MAX(a.field0052) AS 井下制度天数
    FROM formson_0016 d
    LEFT JOIN formmain_0015 a ON d.formmain_id = a.id
    WHERE DATE_FORMAT(a.field0001, '%Y-%m') = '2026-07'
      and DATE_FORMAT(a.field0001, '%Y-%m') <= '2026-08'

    GROUP BY d.field0008, DATE_FORMAT(d.field0012, '%y-%m-%d')
) d ON p.field0001 = d.姓名 AND t.钉钉计工日期 = d.记工日期

-- 考勤时间表：按班次名称分组匹配，确保同一班次始终返回相同的上下班时间
LEFT JOIN (
    SELECT field0018,
           MAX(field0019) AS field0019,
           MAX(field0032) AS field0032,
           MAX(field0033) AS field0033, MAX(field0034) AS field0034,
           MAX(field0035) AS field0035,
           MAX(field0036) AS field0036,
           MAX(field0037) AS field0037, MAX(field0038) AS field0038,
           MAX(field0039) AS field0039,
           MAX(field0040) AS field0040,
           MAX(field0041) AS field0041, MAX(field0042) AS field0042,
           MAX(field0043) AS field0043
    FROM formmain_0017
    GROUP BY field0018
) s ON s.field0018 = COALESCE(
        CASE
            WHEN t.排班状态 IS NULL OR t.排班状态 = '' THEN d.班次
            WHEN t.排班状态 = '未排班' THEN d.班次
            ELSE TRIM(SUBSTRING(t.排班状态, 1, REGEXP_INSTR(t.排班状态, '[0-9]')-1))
        END, d.班次, t.钉钉班次
    )

WHERE CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0')) = '2026-07'
  AND (t.考勤组 IS NULL OR TRIM(REPLACE(t.考勤组, '兖矿矿业', '')) LIKE '%')
  AND (p.field0011 IS NULL OR p.field0011 LIKE '%')
  AND (p.field0012 IS NULL OR p.field0012 LIKE '%')
  AND (p.field0001 IS NULL OR p.field0001 LIKE '%')
  -- 过滤掉既没有下井数据也没有钉钉数据的记录（只显示有数据的日期）
  AND (d.记工日期 IS NOT NULL OR t.钉钉计工日期 IS NOT NULL)
  and p.field0001 like '%张玉腾%'







  新的语句



  -- 兖矿新疆矿业有限公司硫磺沟煤矿 SQL语句
-- mysql 数据库
-- 创建时间：2026-03-17

-- 关联查询（人员表、井下明细表、考勤表与钉钉打卡表关联）
-- 确保所有人员都能显示，即使没有下井和钉钉数据
-- 每个人每天最多一条记录，有数据就显示，没数据就不显示

SELECT
    '出勤明细' AS 出勤明细,
    p.field0001 AS 姓名,
    p.field0011 AS 现单位,
    p.field0012 AS 原单位,
    TRIM(REPLACE(t.考勤组, '兖矿矿业', '')) AS 钉钉单位,
    COALESCE(gi.SHOWVALUE, p.field0013) AS 岗位类别,
    COALESCE(ei.SHOWVALUE, p.field0014) AS 员工性质,
    p.field0015 AS 内部关联号,
    p.field0016 AS 身份证号,
    p.field0017 AS 定位卡号,
    p.field0018 AS 休假方式,
    p.field0019 AS 年份,
    p.field0020 AS 月份,
    CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0')) AS 人员年月,
    d.工号,
    d.排序号,
    d.部门,
    d.工种,
    d.班次,
    d.下井时刻,
    d.出井时刻,
    d.合计工时,
    d.工数,
    d.统工标识,
    d.记工日期,
    d.考勤月份,
    d.考勤开始日期,
    d.考勤结束日期,
    d.标准工时,
    d.管理人员工时,
    d.非管理人员工时,
    d.井下制度天数,
    -- 入井个数
    CASE
        WHEN d.部门 IS NULL OR d.部门 = '' THEN 0
        WHEN d.部门 IN ('机电工区（维修）', '综合服务中心（后勤）', '财务管理部', '人力资源部', '调度室（煤场）', '选煤厂', '纪委', '党支部') THEN 0
        WHEN d.部门 = '矿领导' THEN 1
        WHEN d.部门 IN ('党群工作部', '通防管理部', '调度室', '生产技术部', '机电设备部', '防冲管理部', '地质测量部') AND d.标准工时 >= 120 THEN 1
        WHEN d.部门 NOT IN ('机电工区（维修）', '综合服务中心（后勤）', '财务管理部', '人力资源部', '调度室（煤场）', '选煤厂', '纪委', '党支部', '矿领导', '党群工作部', '通防管理部', '调度室', '生产技术部', '机电设备部', '防冲管理部', '地质测量部') THEN
            CASE
                WHEN d.工种 = '管理人员' AND d.标准工时 >= d.管理人员工时 THEN 1
                WHEN d.工种 = '本科见习人员' AND d.标准工时 >= d.非管理人员工时 THEN 1
                ELSE 0
            END
        ELSE 0
    END AS 入井个数,
    -- 状态判断逻辑
    CASE
        -- 未排班优先判断
        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN ' '
        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
        -- 无井下数据且无关联审批且钉钉班次为空但有打卡记录：显示未
        WHEN (t.关联审批 IS NULL OR t.关联审批 = '')
             AND (t.钉钉班次 IS NULL OR t.钉钉班次 = '')
             AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                  OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                  OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN ' '
        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
         -- 关联审批识别：出差→差，积休→积，事假→事，其他显示班次简称
        WHEN t.关联审批 IS NOT NULL AND t.关联审批 LIKE '%出差%' THEN '差'
        WHEN t.关联审批 IS NOT NULL AND t.关联审批 LIKE '%积休%' THEN '积'
        WHEN t.关联审批 IS NOT NULL AND t.关联审批 LIKE '%事假%' THEN '事'
        WHEN t.关联审批 IS NOT NULL AND s.field0019 IS NOT NULL THEN s.field0019
        -- 关联审批与班次名称对比，如果相等则显示简称
        WHEN t.关联审批 IS NOT NULL AND s.field0018 IS NOT NULL AND TRIM(t.关联审批) = TRIM(s.field0018) THEN s.field0019
        -- 缺卡检测：显示班次简称+缺（如"早缺""夜缺"）
         WHEN t.下班1打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
        -- 打卡结果与班次名称对比，如果相等则显示简称（直接查询班次表）
        WHEN EXISTS (
            SELECT 1 FROM formmain_0017 s2
            WHERE (
                (t.上班1打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班1打卡结果))
                OR (t.下班1打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班1打卡结果))
                OR (t.上班2打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班2打卡结果))
                OR (t.下班2打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班2打卡结果))
                OR (t.上班3打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班3打卡结果))
                OR (t.下班3打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班3打卡结果))
            )
        ) THEN (
            SELECT s2.field0019 FROM formmain_0017 s2
            WHERE (
                (t.上班1打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班1打卡结果))
                OR (t.下班1打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班1打卡结果))
                OR (t.上班2打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班2打卡结果))
                OR (t.下班2打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班2打卡结果))
                OR (t.上班3打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班3打卡结果))
                OR (t.下班3打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班3打卡结果))
            )
            LIMIT 1
        )
        ELSE NULL
    END AS 状态,
    t.考勤组,
    t.钉钉部门,
    t.职位,
    t.钉钉计工日期,
    t.钉钉星期,
    t.钉钉班次,
    CASE WHEN t.钉钉班次 IS NULL OR t.钉钉班次 = '' THEN COALESCE(s.field0019, '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' WHEN t.钉钉班次 = '未排班' THEN '未' ELSE COALESCE(s.field0019, '') END AS 简称,
    t.上班1打卡时间,
    t.上班1打卡结果,
    t.下班1打卡时间,
    t.下班1打卡结果,
    t.上班2打卡时间,
    t.上班2打卡结果,
    t.下班2打卡时间,
    t.下班2打卡结果,
    t.上班3打卡时间,
    t.上班3打卡结果,
    t.下班3打卡时间,
    t.下班3打卡结果,
    t.钉钉考勤开始日期,
    t.钉钉考勤结束日期,
    t.钉钉考勤月份,
    t.关联审批,
    s.field0032 AS 上班1开始时间,
    s.field0033 AS 上班1结束时间,
    s.field0034 AS 下班1开始时间,
    s.field0035 AS 下班1结束时间,
    s.field0036 AS 上班2开始时间,
    s.field0037 AS 上班2结束时间,
    s.field0038 AS 下班2开始时间,
    s.field0039 AS 下班2结束时间,
    s.field0040 AS 上班3开始时间,
    s.field0041 AS 上班3结束时间,
    s.field0042 AS 下班3开始时间,
    s.field0043 AS 下班3结束时间,
    d.节假日标记,
    t.钉钉节假日标记,
    -- 统计日期：优先取钉钉计工日期，为空则取下井时刻的日期部分，再为空则取人员年月后两位拼接-01
    COALESCE(t.钉钉计工日期, SUBSTRING(d.下井时刻, 1, 8), CONCAT(RIGHT(p.field0019, 2), '-', LPAD(p.field0020, 2, '0'), '-01')) AS 统计日期,
    -- 统计星期：优先取钉钉星期，为空则根据统计日期计算星期几
    COALESCE(t.钉钉星期, ELT(WEEKDAY(STR_TO_DATE(CONCAT('20', COALESCE(t.钉钉计工日期, SUBSTRING(d.下井时刻, 1, 8), CONCAT(RIGHT(p.field0019, 2), '-', LPAD(p.field0020, 2, '0'), '-01'))), '%Y-%m-%d')) + 1, '星期一', '星期二', '星期三', '星期四', '星期五', '星期六', '星期日')) AS 统计星期,
    -- 出勤天数：状态为早、中、夜（含井早、井中、井夜）、值、积、差、学、疗、培时计数，带"/"的班制算2个
    CASE
        WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                -- 打卡结果与班次名称对比，如果相等则显示简称（直接查询班次表）
                WHEN EXISTS (
                    SELECT 1 FROM formmain_0017 s2
                    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
                ) THEN (
                    SELECT s2.field0019 FROM formmain_0017 s2
                    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
                )
                ELSE NULL
            END) REGEXP '^(井)?(早|中|夜)$' THEN 1
        WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                -- 打卡结果与班次名称对比，如果相等则显示简称（直接查询班次表）
                WHEN EXISTS (
                    SELECT 1 FROM formmain_0017 s2
                    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
                ) THEN (
                    SELECT s2.field0019 FROM formmain_0017 s2
                    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
                )
                ELSE NULL
            END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
        WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                -- 打卡结果与班次名称对比，如果相等则显示简称（直接查询班次表）
                WHEN EXISTS (
                    SELECT 1 FROM formmain_0017 s2
                    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
                ) THEN (
                    SELECT s2.field0019 FROM formmain_0017 s2
                    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
                )
                ELSE NULL
            END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
        WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) REGEXP '^值/.*$' THEN 1
        ELSE NULL
    END AS 出勤天数,
    -- 加班天数：与出勤天数逻辑相同，但只统计节假日标记或钉钉节假日标记为三薪节假日的数据
    CASE
        WHEN d.节假日标记 = '三薪节假日' OR t.钉钉节假日标记 = '三薪节假日' THEN
            CASE
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        -- 打卡结果与班次名称对比，如果相等则显示简称
                        WHEN s.field0018 IS NOT NULL
                             AND (
                                 (t.上班1打卡结果 IS NOT NULL AND t.上班1打卡结果 = s.field0018)
                                 OR (t.下班1打卡结果 IS NOT NULL AND t.下班1打卡结果 = s.field0018)
                                 OR (t.上班2打卡结果 IS NOT NULL AND t.上班2打卡结果 = s.field0018)
                                 OR (t.下班2打卡结果 IS NOT NULL AND t.下班2打卡结果 = s.field0018)
                                 OR (t.上班3打卡结果 IS NOT NULL AND t.上班3打卡结果 = s.field0018)
                                 OR (t.下班3打卡结果 IS NOT NULL AND t.下班3打卡结果 = s.field0018)
                             )
                        THEN s.field0019
                        ELSE NULL
                    END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        -- 打卡结果与班次名称对比，如果相等则显示简称
                        WHEN s.field0018 IS NOT NULL
                             AND (
                                 (t.上班1打卡结果 IS NOT NULL AND t.上班1打卡结果 = s.field0018)
                                 OR (t.下班1打卡结果 IS NOT NULL AND t.下班1打卡结果 = s.field0018)
                                 OR (t.上班2打卡结果 IS NOT NULL AND t.上班2打卡结果 = s.field0018)
                                 OR (t.下班2打卡结果 IS NOT NULL AND t.下班2打卡结果 = s.field0018)
                                 OR (t.上班3打卡结果 IS NOT NULL AND t.上班3打卡结果 = s.field0018)
                                 OR (t.下班3打卡结果 IS NOT NULL AND t.下班3打卡结果 = s.field0018)
                             )
                        THEN s.field0019
                        ELSE NULL
                    END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        ELSE NULL
                    END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        ELSE NULL
                    END) REGEXP '^值/.*$' THEN 1
                ELSE NULL
            END
        ELSE NULL
    END AS 加班天数,
    -- 地面夜班工数：状态为早/中、夜/早、夜/中、中、夜时计1
    CASE
        WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) IN ('早/中', '夜/早', '夜/中', '中', '夜') THEN 1
        ELSE 0
    END AS 地面夜班工数,
    -- 井下前夜班工数：管理岗的井中、井夜，工人岗的井中
    CASE
        WHEN (COALESCE(gi.SHOWVALUE, p.field0013) = '管理岗' AND (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) IN ('井中', '井夜'))
        OR (COALESCE(gi.SHOWVALUE, p.field0013) = '工人岗' AND (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '井中') THEN 1
        ELSE 0
    END AS 井下前夜班工数,
    -- 井下后夜班工数：工人岗的井夜
    CASE
        WHEN COALESCE(gi.SHOWVALUE, p.field0013) = '工人岗' AND (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '井夜' THEN 1
        ELSE 0
    END AS 井下后夜班工数,
    -- 假期相关字段
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '年' THEN 1 ELSE 0 END AS 年假工数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '探' THEN 1 ELSE 0 END AS 探亲假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) IN ('婚', '丧') THEN 1 ELSE 0 END AS 婚丧假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
        THEN COALESCE(s.field0019, '正常')
                ELSE NULL
            END) = '病' THEN 1 ELSE 0 END AS 病假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '伤' THEN 1 ELSE 0 END AS 伤假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '旷' THEN 1 ELSE 0 END AS 旷工天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '产' THEN 1 ELSE 0 END AS 产假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '育' THEN 1 ELSE 0 END AS 育儿假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '护' THEN 1 ELSE 0 END AS 生育男方护理假,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '子护' THEN 1 ELSE 0 END AS 子女护理假,
    -- 事假天数
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '事' THEN 1 ELSE 0 END AS 事假天数,
    -- 积班个数：使用窗口函数计算每人每月总出勤，再计算积班（仅积休制）
    CASE
        WHEN p.field0018 != '积休制' THEN NULL
        ELSE
            CASE
                WHEN (SUM(CASE
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                        ELSE NULL
                    END) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))) - COALESCE(MAX(t.钉钉制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), MAX(d.井下制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), 21)) < 0 THEN NULL
                WHEN (SUM(CASE
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                        ELSE NULL
                    END) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))) - COALESCE(MAX(t.钉钉制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), MAX(d.井下制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), 21)) >= 4 THEN 4
                ELSE SUM(CASE
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                     OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                     OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                ELSE NULL
                            END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                        ELSE NULL
                    END) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))) - COALESCE(MAX(t.钉钉制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), MAX(d.井下制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), 21)
            END
    END AS 积班个数,
    -- 修改后出勤天数 = 月度总出勤 - 积班个数（仅积休制）
    CASE
        WHEN p.field0018 != '积休制' THEN NULL
        ELSE SUM(CASE
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                        ELSE NULL
                    END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                        ELSE NULL
                    END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                        ELSE NULL
                    END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                ELSE NULL
            END) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))) -
            CASE
                WHEN p.field0018 != '积休制' THEN NULL
                ELSE
                    CASE
                        WHEN (SUM(CASE
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                                ELSE NULL
                            END) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))) - COALESCE(MAX(t.钉钉制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), MAX(d.井下制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), 21)) < 0 THEN NULL
                        WHEN (SUM(CASE
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                                ELSE NULL
                            END) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))) - COALESCE(MAX(t.钉钉制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), MAX(d.井下制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), 21)) >= 4 THEN 4
                        ELSE SUM(CASE
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                                WHEN (CASE
                                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '迟')
                                        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '退')
                                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
                                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
                                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
                                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
                                        AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                                             OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                                             OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
                                        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                                        ELSE NULL
                                    END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                                ELSE NULL
                            END) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))) - COALESCE(MAX(t.钉钉制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), MAX(d.井下制度天数) OVER (PARTITION BY p.field0001, CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0'))), 21)
                END
            END
    END AS 修改后出勤天数
FROM formmain_0019 p
LEFT JOIN ctp_enum_item gi ON p.field0013 = gi.id
LEFT JOIN ctp_enum_item ei ON p.field0014 = ei.id

-- 钉钉数据：按姓名和钉钉计工日期分组，确保每天每人只有一条记录
LEFT JOIN (
    SELECT
        MAX(t.field0004) AS 姓名,
        SUBSTRING(t.field0104, 1, 8) AS 钉钉计工日期,
        MAX(t.field0068) AS 考勤组,
        MAX(t.field0005) AS 钉钉部门,
        MAX(t.field0070) AS 职位,
        MAX(SUBSTRING(t.field0104, 10)) AS 钉钉星期,
        MAX(t.field0107) AS 排班状态,
        MAX(CASE
            WHEN t.field0107 IS NULL OR t.field0107 = '' THEN t.field0107
            WHEN t.field0107 = '未排班' THEN t.field0107
            ELSE TRIM(SUBSTRING(t.field0107, 1, REGEXP_INSTR(t.field0107, '[0-9]')-1))
        END) AS 钉钉班次,
        MAX(t.field0006) AS 上班1打卡时间,
        MAX(t.field0007) AS 上班1打卡结果,
        MAX(t.field0008) AS 下班1打卡时间,
        MAX(t.field0009) AS 下班1打卡结果,
        MAX(t.field0010) AS 上班2打卡时间,
        MAX(t.field0011) AS 上班2打卡结果,
        MAX(t.field0012) AS 下班2打卡时间,
        MAX(t.field0013) AS 下班2打卡结果,
        MAX(t.field0014) AS 上班3打卡时间,
        MAX(t.field0015) AS 上班3打卡结果,
        MAX(t.field0016) AS 下班3打卡时间,
        MAX(t.field0017) AS 下班3打卡结果,
        MAX(t.field0109) AS 钉钉节假日标记,
        MAX(tt.field0001) AS 钉钉考勤开始日期,
        MAX(tt.field0002) AS 钉钉考勤结束日期,
        MAX(DATE_FORMAT(tt.field0003, '%Y-%m')) AS 钉钉考勤月份,
        MAX(tt.field0110) AS 钉钉制度天数,
        MAX(REGEXP_SUBSTR(t.field0111, '[\\u4e00-\\u9fa5]+')) AS 关联审批
    FROM formson_0022 t
    LEFT JOIN formmain_0021 tt ON t.formmain_id = tt.id
    WHERE DATE_FORMAT(tt.field0003, '%Y-%m') = '2026-07'
      and DATE_FORMAT(tt.field0003, '%Y-%m') <= '2026-08'
    GROUP BY t.field0004, SUBSTRING(t.field0104, 1, 8)
) t ON p.field0001 = t.姓名

-- 下井数据：按姓名和下井日期分组，通过钉钉计工日期关联
LEFT JOIN (
    SELECT
        MAX(d.field0008) AS 姓名,
        MAX(d.field0006) AS 定位卡号,
        MAX(d.field0005) AS 工号,
        MAX(d.field0007) AS 排序号,
        MAX(d.field0009) AS 部门,
        MAX(d.field0010) AS 工种,
        MAX(d.field0011) AS 班次,
        MAX(d.field0012) AS 下井时刻,
        MAX(d.field0013) AS 出井时刻,
        SUM(CAST(d.field0014 AS DECIMAL(10,2))) AS 合计工时,
        MAX(d.field0015) AS 工数,
        MAX(d.field0016) AS 统工标识,
        DATE_FORMAT(d.field0012, '%y-%m-%d') AS 记工日期,
        MAX(d.field0049) AS 节假日标记,
        MAX(DATE_FORMAT(a.field0001, '%Y-%m')) AS 考勤月份,
        MAX(a.field0002) AS 考勤开始日期,
        MAX(a.field0003) AS 考勤结束日期,
        MAX(a.field0004) AS 标准工时,
        MAX(a.field0050) AS 管理人员工时,
        MAX(a.field0051) AS 非管理人员工时,
        MAX(a.field0052) AS 井下制度天数
    FROM formson_0016 d
    LEFT JOIN formmain_0015 a ON d.formmain_id = a.id
    WHERE DATE_FORMAT(a.field0001, '%Y-%m') = '2026-07'
      and DATE_FORMAT(a.field0001, '%Y-%m') <= '2026-08'

    GROUP BY d.field0008, DATE_FORMAT(d.field0012, '%y-%m-%d')
) d ON p.field0001 = d.姓名 AND t.钉钉计工日期 = d.记工日期

-- 考勤时间表：按班次名称分组匹配，确保同一班次始终返回相同的上下班时间
LEFT JOIN (
    SELECT field0018,
           MAX(field0019) AS field0019,
           MAX(field0032) AS field0032,
           MAX(field0033) AS field0033, MAX(field0034) AS field0034,
           MAX(field0035) AS field0035,
           MAX(field0036) AS field0036,
           MAX(field0037) AS field0037, MAX(field0038) AS field0038,
           MAX(field0039) AS field0039,
           MAX(field0040) AS field0040,
           MAX(field0041) AS field0041, MAX(field0042) AS field0042,
           MAX(field0043) AS field0043
    FROM formmain_0017
    GROUP BY field0018
) s ON s.field0018 = COALESCE(
        CASE
            WHEN t.排班状态 IS NULL OR t.排班状态 = '' THEN d.班次
            WHEN t.排班状态 = '未排班' THEN d.班次
            ELSE TRIM(SUBSTRING(t.排班状态, 1, REGEXP_INSTR(t.排班状态, '[0-9]')-1))
        END, d.班次, t.钉钉班次
    )

WHERE CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0')) = '2026-07'
  AND (t.考勤组 IS NULL OR TRIM(REPLACE(t.考勤组, '兖矿矿业', '')) LIKE '%')
  AND (p.field0011 IS NULL OR p.field0011 LIKE '%')
  AND (p.field0012 IS NULL OR p.field0012 LIKE '%')
  AND (p.field0001 IS NULL OR p.field0001 LIKE '%')
  -- 过滤掉既没有下井数据也没有钉钉数据的记录（只显示有数据的日期）
  AND (d.记工日期 IS NOT NULL OR t.钉钉计工日期 IS NOT NULL)
  and p.field0001 like '%张玉腾%'

















  -- 兖矿新疆矿业有限公司硫磺沟煤矿 SQL语句
-- mysql 数据库
-- 创建时间：2026-03-17

-- 关联查询（人员表、井下明细表、考勤表与钉钉打卡表关联）
-- 确保所有人员都能显示，即使没有下井和钉钉数据
-- 每个人每天最多一条记录，有数据就显示，没数据就不显示

SELECT
    '出勤明细' AS 出勤明细,
    p.field0001 AS 姓名,
    p.field0011 AS 现单位,
    p.field0012 AS 原单位,
    TRIM(REPLACE(t.考勤组, '兖矿矿业', '')) AS 钉钉单位,
    COALESCE(gi.SHOWVALUE, p.field0013) AS 岗位类别,
    COALESCE(ei.SHOWVALUE, p.field0014) AS 员工性质,
    p.field0015 AS 内部关联号,
    p.field0016 AS 身份证号,
    p.field0017 AS 定位卡号,
    p.field0018 AS 休假方式,
    p.field0019 AS 年份,
    p.field0020 AS 月份,
    CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0')) AS 人员年月,
    d.工号,
    d.排序号,
    d.部门,
    d.工种,
    d.班次,
    d.下井时刻,
    d.出井时刻,
    d.合计工时,
    d.工数,
    d.统工标识,
    d.记工日期,
    d.考勤月份,
    d.考勤开始日期,
    d.考勤结束日期,
    d.标准工时,
    d.管理人员工时,
    d.非管理人员工时,
    d.井下制度天数,
    -- 入井个数
    CASE
        WHEN d.部门 IS NULL OR d.部门 = '' THEN 0
        WHEN d.部门 IN ('机电工区（维修）', '综合服务中心（后勤）', '财务管理部', '人力资源部', '调度室（煤场）', '选煤厂', '纪委', '党支部') THEN 0
        WHEN d.部门 = '矿领导' THEN 1
        WHEN d.部门 IN ('党群工作部', '通防管理部', '调度室', '生产技术部', '机电设备部', '防冲管理部', '地质测量部') AND d.标准工时 >= 120 THEN 1
        WHEN d.部门 NOT IN ('机电工区（维修）', '综合服务中心（后勤）', '财务管理部', '人力资源部', '调度室（煤场）', '选煤厂', '纪委', '党支部', '矿领导', '党群工作部', '通防管理部', '调度室', '生产技术部', '机电设备部', '防冲管理部', '地质测量部') THEN
            CASE
                WHEN d.工种 = '管理人员' AND d.标准工时 >= d.管理人员工时 THEN 1
                WHEN d.工种 = '本科见习人员' AND d.标准工时 >= d.非管理人员工时 THEN 1
                ELSE 0
            END
        ELSE 0
    END AS 入井个数,
    -- 状态判断逻辑
    CASE
        -- 未排班优先判断
        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
        -- 无井下数据且无关联审批且钉钉班次为空但有打卡记录：显示未
        WHEN (t.关联审批 IS NULL OR t.关联审批 = '')
             AND (t.钉钉班次 IS NULL OR t.钉钉班次 = '')
             AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                  OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                  OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN '未'
        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
         -- 关联审批识别：出差→差，积休→积，事假→事，其他显示班次简称
        WHEN t.关联审批 IS NOT NULL AND t.关联审批 LIKE '%出差%' THEN '差'
        WHEN t.关联审批 IS NOT NULL AND t.关联审批 LIKE '%积休%' THEN '积'
        WHEN t.关联审批 IS NOT NULL AND t.关联审批 LIKE '%事假%' THEN '事'
        WHEN t.关联审批 IS NOT NULL AND s.field0019 IS NOT NULL THEN s.field0019
        -- 关联审批与班次名称对比，如果相等则显示简称
        WHEN t.关联审批 IS NOT NULL AND s.field0018 IS NOT NULL AND TRIM(t.关联审批) = TRIM(s.field0018) THEN s.field0019
        -- 缺卡检测：显示班次简称+缺（如"早缺""夜缺"）
         WHEN t.下班1打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡' THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
        -- 打卡结果与班次名称对比，如果相等则显示简称（直接查询班次表）
        WHEN EXISTS (
            SELECT 1 FROM formmain_0017 s2
            WHERE (
                (t.上班1打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班1打卡结果))
                OR (t.下班1打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班1打卡结果))
                OR (t.上班2打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班2打卡结果))
                OR (t.下班2打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班2打卡结果))
                OR (t.上班3打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班3打卡结果))
                OR (t.下班3打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班3打卡结果))
            )
        ) THEN (
            SELECT s2.field0019 FROM formmain_0017 s2
            WHERE (
                (t.上班1打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班1打卡结果))
                OR (t.下班1打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班1打卡结果))
                OR (t.上班2打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班2打卡结果))
                OR (t.下班2打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班2打卡结果))
                OR (t.上班3打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.上班3打卡结果))
                OR (t.下班3打卡结果 IS NOT NULL AND TRIM(s2.field0018) = TRIM(t.下班3打卡结果))
            )
            LIMIT 1
        )
        ELSE NULL
    END AS 状态,
    t.考勤组,
    t.钉钉部门,
    t.职位,
    t.钉钉计工日期,
    t.钉钉星期,
    t.钉钉班次,
    CASE WHEN t.钉钉班次 IS NULL OR t.钉钉班次 = '' THEN COALESCE(s.field0019, '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' WHEN t.钉钉班次 = '未排班' THEN '未' ELSE COALESCE(s.field0019, '') END AS 简称,
    t.上班1打卡时间,
    t.上班1打卡结果,
    t.下班1打卡时间,
    t.下班1打卡结果,
    t.上班2打卡时间,
    t.上班2打卡结果,
    t.下班2打卡时间,
    t.下班2打卡结果,
    t.上班3打卡时间,
    t.上班3打卡结果,
    t.下班3打卡时间,
    t.下班3打卡结果,
    t.钉钉考勤开始日期,
    t.钉钉考勤结束日期,
    t.钉钉考勤月份,
    t.关联审批,
    s.field0032 AS 上班1开始时间,
    s.field0033 AS 上班1结束时间,
    s.field0034 AS 下班1开始时间,
    s.field0035 AS 下班1结束时间,
    s.field0036 AS 上班2开始时间,
    s.field0037 AS 上班2结束时间,
    s.field0038 AS 下班2开始时间,
    s.field0039 AS 下班2结束时间,
    s.field0040 AS 上班3开始时间,
    s.field0041 AS 上班3结束时间,
    s.field0042 AS 下班3开始时间,
    s.field0043 AS 下班3结束时间,
    d.节假日标记,
    t.钉钉节假日标记,
    -- 统计日期：优先取钉钉计工日期，为空则取下井时刻的日期部分，再为空则取人员年月后两位拼接-01
    COALESCE(t.钉钉计工日期, SUBSTRING(d.下井时刻, 1, 8), CONCAT(RIGHT(p.field0019, 2), '-', LPAD(p.field0020, 2, '0'), '-01')) AS 统计日期,
    -- 统计星期：优先取钉钉星期，为空则根据统计日期计算星期几
    COALESCE(t.钉钉星期, ELT(WEEKDAY(STR_TO_DATE(CONCAT('20', COALESCE(t.钉钉计工日期, SUBSTRING(d.下井时刻, 1, 8), CONCAT(RIGHT(p.field0019, 2), '-', LPAD(p.field0020, 2, '0'), '-01'))), '%Y-%m-%d')) + 1, '星期一', '星期二', '星期三', '星期四', '星期五', '星期六', '星期日')) AS 统计星期,
    -- 出勤天数：状态为早、中、夜（含井早、井中、井夜）、值、积、差、学、疗、培时计数，带"/"的班制算2个
    CASE
        WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                -- 打卡结果与班次名称对比，如果相等则显示简称（直接查询班次表）
                WHEN EXISTS (
                    SELECT 1 FROM formmain_0017 s2
                    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
                ) THEN (
                    SELECT s2.field0019 FROM formmain_0017 s2
                    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
                )
                ELSE NULL
            END) REGEXP '^(井)?(早|中|夜)$' THEN 1
        WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                -- 打卡结果与班次名称对比，如果相等则显示简称（直接查询班次表）
                WHEN EXISTS (
                    SELECT 1 FROM formmain_0017 s2
                    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
                ) THEN (
                    SELECT s2.field0019 FROM formmain_0017 s2
                    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
                )
                ELSE NULL
            END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
        WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                -- 打卡结果与班次名称对比，如果相等则显示简称（直接查询班次表）
                WHEN EXISTS (
                    SELECT 1 FROM formmain_0017 s2
                    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
                ) THEN (
                    SELECT s2.field0019 FROM formmain_0017 s2
                    WHERE TRIM(s2.field0018) = TRIM(COALESCE(t.上班1打卡结果, t.下班1打卡结果, t.上班2打卡结果, t.下班2打卡结果, t.上班3打卡结果, t.下班3打卡结果))
                )
                ELSE NULL
            END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
        WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) REGEXP '^值/.*$' THEN 1
        ELSE NULL
    END AS 出勤天数,
    -- 加班天数：与出勤天数逻辑相同，但只统计节假日标记或钉钉节假日标记为三薪节假日的数据
    CASE
        WHEN d.节假日标记 = '三薪节假日' OR t.钉钉节假日标记 = '三薪节假日' THEN
            CASE
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        -- 打卡结果与班次名称对比，如果相等则显示简称
                        WHEN s.field0018 IS NOT NULL
                             AND (
                                 (t.上班1打卡结果 IS NOT NULL AND t.上班1打卡结果 = s.field0018)
                                 OR (t.下班1打卡结果 IS NOT NULL AND t.下班1打卡结果 = s.field0018)
                                 OR (t.上班2打卡结果 IS NOT NULL AND t.上班2打卡结果 = s.field0018)
                                 OR (t.下班2打卡结果 IS NOT NULL AND t.下班2打卡结果 = s.field0018)
                                 OR (t.上班3打卡结果 IS NOT NULL AND t.上班3打卡结果 = s.field0018)
                                 OR (t.下班3打卡结果 IS NOT NULL AND t.下班3打卡结果 = s.field0018)
                             )
                        THEN s.field0019
                        ELSE NULL
                    END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        -- 打卡结果与班次名称对比，如果相等则显示简称
                        WHEN s.field0018 IS NOT NULL
                             AND (
                                 (t.上班1打卡结果 IS NOT NULL AND t.上班1打卡结果 = s.field0018)
                                 OR (t.下班1打卡结果 IS NOT NULL AND t.下班1打卡结果 = s.field0018)
                                 OR (t.上班2打卡结果 IS NOT NULL AND t.上班2打卡结果 = s.field0018)
                                 OR (t.下班2打卡结果 IS NOT NULL AND t.下班2打卡结果 = s.field0018)
                                 OR (t.上班3打卡结果 IS NOT NULL AND t.上班3打卡结果 = s.field0018)
                                 OR (t.下班3打卡结果 IS NOT NULL AND t.下班3打卡结果 = s.field0018)
                             )
                        THEN s.field0019
                        ELSE NULL
                    END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        ELSE NULL
                    END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        ELSE NULL
                    END) REGEXP '^值/.*$' THEN 1
                ELSE NULL
            END
        ELSE NULL
    END AS 加班天数,
    -- 地面夜班工数：状态为早/中、夜/早、夜/中、中、夜时计1
    CASE
        WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) IN ('早/中', '夜/早', '夜/中', '中', '夜') THEN 1
        ELSE 0
    END AS 地面夜班工数,
    -- 井下前夜班工数：管理岗的井中、井夜，工人岗的井中
    CASE
        WHEN (COALESCE(gi.SHOWVALUE, p.field0013) = '管理岗' AND (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) IN ('井中', '井夜'))
        OR (COALESCE(gi.SHOWVALUE, p.field0013) = '工人岗' AND (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '井中') THEN 1
        ELSE 0
    END AS 井下前夜班工数,
    -- 井下后夜班工数：工人岗的井夜
    CASE
        WHEN COALESCE(gi.SHOWVALUE, p.field0013) = '工人岗' AND (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '井夜' THEN 1
        ELSE 0
    END AS 井下后夜班工数,
    -- 假期相关字段
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '年' THEN 1 ELSE 0 END AS 年假工数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '探' THEN 1 ELSE 0 END AS 探亲假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) IN ('婚', '丧') THEN 1 ELSE 0 END AS 婚丧假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
        THEN COALESCE(s.field0019, '正常')
                ELSE NULL
            END) = '病' THEN 1 ELSE 0 END AS 病假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '伤' THEN 1 ELSE 0 END AS 伤假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '旷' THEN 1 ELSE 0 END AS 旷工天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '产' THEN 1 ELSE 0 END AS 产假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '育' THEN 1 ELSE 0 END AS 育儿假天数,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '护' THEN 1 ELSE 0 END AS 生育男方护理假,
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '子护' THEN 1 ELSE 0 END AS 子女护理假,
    -- 事假天数
    CASE WHEN (CASE
                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 = '旷工' OR t.下班1打卡结果 = '旷工'
             OR t.上班2打卡结果 = '旷工' OR t.下班2打卡结果 = '旷工'
             OR t.上班3打卡结果 = '旷工' OR t.下班3打卡结果 = '旷工' THEN NULL
        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0033) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0037) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) < TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND TIME(s.field0041) > TIME(d.下井时刻) THEN s.field0019
        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) < TIME(d.出井时刻) THEN s.field0019
        -- 有缺卡但没有井下数据：显示班次简称+缺（如"早缺""夜缺"）
        WHEN (t.上班1打卡结果 = '缺卡' OR t.下班1打卡结果 = '缺卡'
              OR t.上班2打卡结果 = '缺卡' OR t.下班2打卡结果 = '缺卡'
              OR t.上班3打卡结果 = '缺卡' OR t.下班3打卡结果 = '缺卡')
             AND d.出井时刻 IS NULL
        THEN CONCAT(COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '' END), '缺')
        -- 有上班打卡但下班打卡为空：没有井下数据给空白，有出井时刻且在下班时间范围内给班次简称
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班1打卡结果 IS NULL AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0034) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班2打卡结果 IS NULL AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0038) <= TIME(d.出井时刻) THEN s.field0019
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND d.出井时刻 IS NULL THEN NULL
        WHEN t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡') AND t.下班3打卡结果 IS NULL AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND TIME(s.field0042) <= TIME(d.出井时刻) THEN s.field0019
        -- 正常打卡判断：所有有打卡的班次都正常（允许多个班次同时正常）
        WHEN (
            -- 上班1正常或为空
            (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班1正常或为空（含下班不打卡）
            AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班2正常或为空
            AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班2正常或为空（含下班不打卡）
            AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 上班3正常或为空
            AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过', '上班不打卡'))
            -- 下班3正常或为空（含下班不打卡）
            AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过', '下班不打卡'))
            -- 至少有一个打卡记录不为空（排除全NULL的情况，全NULL在前面已经处理）
            AND (t.上班1打卡结果 IS NOT NULL OR t.下班1打卡结果 IS NOT NULL
                 OR t.上班2打卡结果 IS NOT NULL OR t.下班2打卡结果 IS NOT NULL
                 OR t.上班3打卡结果 IS NOT NULL OR t.下班3打卡结果 IS NOT NULL)
        )
        THEN COALESCE(s.field0019, CASE WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE '正常' END)
                ELSE NULL
            END) = '事' THEN 1 ELSE 0 END AS 事假天数,
    -- 积班个数：出勤天数-制度天数(21)，0<结果<4填实际值，结果<0填空，结果>=4填4（仅积休制）
    CASE
        WHEN p.field0018 != '积休制' THEN NULL
        WHEN (CASE
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        ELSE NULL
                    END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        -- 打卡结果与班次名称对比，如果相等则显示简称
                        WHEN s.field0018 IS NOT NULL
                             AND (
                                 (t.上班1打卡结果 IS NOT NULL AND t.上班1打卡结果 = s.field0018)
                                 OR (t.下班1打卡结果 IS NOT NULL AND t.下班1打卡结果 = s.field0018)
                                 OR (t.上班2打卡结果 IS NOT NULL AND t.上班2打卡结果 = s.field0018)
                                 OR (t.下班2打卡结果 IS NOT NULL AND t.下班2打卡结果 = s.field0018)
                                 OR (t.上班3打卡结果 IS NOT NULL AND t.上班3打卡结果 = s.field0018)
                                 OR (t.下班3打卡结果 IS NOT NULL AND t.下班3打卡结果 = s.field0018)
                             )
                        THEN s.field0019
                        ELSE NULL
                    END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        ELSE NULL
                    END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                WHEN (CASE
                        WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                             AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                             AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                             AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                        WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                        WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                        WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                        WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                        WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                        WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                        WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                        WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                        WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                        WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                        AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                        THEN COALESCE(s.field0019, '正常')
                        ELSE NULL
                    END) REGEXP '^值/.*$' THEN 1
                ELSE NULL
            END) IS NULL THEN NULL
        ELSE
            CASE
                WHEN ((CASE
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^值/.*$' THEN 1
                        ELSE NULL
                    END) - COALESCE(t.钉钉制度天数, d.井下制度天数, 21)) < 0 THEN NULL
                WHEN ((CASE
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^值/.*$' THEN 1
                        ELSE NULL
                    END) - COALESCE(t.钉钉制度天数, d.井下制度天数, 21)) >= 4 THEN 4
                ELSE ((CASE
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^(井)?(早|中|夜)$' THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^(井)?(早/中|夜/早|夜/中)$' THEN 2
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) IN ('值', '积', '差', '学', '疗', '培') THEN 1
                        WHEN (CASE
                                WHEN t.上班1打卡结果 IS NULL AND t.下班1打卡结果 IS NULL
                                     AND t.上班2打卡结果 IS NULL AND t.下班2打卡结果 IS NULL
                                     AND t.上班3打卡结果 IS NULL AND t.下班3打卡结果 IS NULL
                                     AND d.下井时刻 IS NULL AND d.出井时刻 IS NULL THEN NULL
                                WHEN d.合计工时 IS NOT NULL AND d.标准工时 IS NOT NULL AND d.合计工时 >= d.标准工时 THEN CONCAT('井', CASE WHEN d.班次 IS NOT NULL AND d.班次 != '' THEN REPLACE(d.班次, '班', '') WHEN t.钉钉班次 LIKE '%早%' THEN '早' WHEN t.钉钉班次 LIKE '%中%' THEN '中' WHEN t.钉钉班次 LIKE '%夜%' THEN '夜' ELSE COALESCE(REPLACE(d.班次, '班', ''), REPLACE(t.钉钉班次, '班', '')) END)
                                WHEN t.排班状态 = '未排班' OR t.钉钉班次 = '未排班' THEN '未'
                                WHEN t.上班1打卡结果 = '迟到' OR t.上班2打卡结果 = '迟到' OR t.上班3打卡结果 = '迟到' THEN '迟到'
        WHEN t.下班1打卡结果 = '早退' OR t.下班2打卡结果 = '早退' OR t.下班3打卡结果 = '早退' THEN '早退'
                                WHEN t.上班1打卡结果 = '缺卡' AND s.field0033 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0033 > d.下井时刻 THEN s.field0019
                                WHEN t.下班1打卡结果 = '缺卡' AND s.field0034 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0034 < d.出井时刻 THEN s.field0019
                                WHEN t.上班2打卡结果 = '缺卡' AND s.field0037 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0037 > d.下井时刻 THEN s.field0019
                                WHEN t.下班2打卡结果 = '缺卡' AND s.field0038 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0038 < d.出井时刻 THEN s.field0019
                                WHEN t.上班3打卡结果 = '缺卡' AND s.field0041 IS NOT NULL AND d.下井时刻 IS NOT NULL AND s.field0041 > d.下井时刻 THEN s.field0019
                                WHEN t.下班3打卡结果 = '缺卡' AND s.field0042 IS NOT NULL AND d.出井时刻 IS NOT NULL AND s.field0042 < d.出井时刻 THEN s.field0019
                                WHEN (t.上班1打卡结果 IS NULL OR t.上班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班1打卡结果 IS NULL OR t.下班1打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班2打卡结果 IS NULL OR t.上班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班2打卡结果 IS NULL OR t.下班2打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.上班3打卡结果 IS NULL OR t.上班3打卡结果 IN ('正常', '补卡审批通过'))
                                AND (t.下班3打卡结果 IS NULL OR t.下班3打卡结果 IN ('正常', '补卡审批通过'))
                                THEN COALESCE(s.field0019, '正常')
                                ELSE NULL
                            END) REGEXP '^值/.*$' THEN 1
                        ELSE NULL
                    END) - COALESCE(t.钉钉制度天数, d.井下制度天数, 21))
            END
    END AS 积班个数
FROM formmain_0019 p
LEFT JOIN ctp_enum_item gi ON p.field0013 = gi.id
LEFT JOIN ctp_enum_item ei ON p.field0014 = ei.id

-- 钉钉数据：按姓名和钉钉计工日期分组，确保每天每人只有一条记录
LEFT JOIN (
    SELECT
        MAX(t.field0004) AS 姓名,
        SUBSTRING(t.field0104, 1, 8) AS 钉钉计工日期,
        MAX(t.field0068) AS 考勤组,
        MAX(t.field0005) AS 钉钉部门,
        MAX(t.field0070) AS 职位,
        MAX(SUBSTRING(t.field0104, 10)) AS 钉钉星期,
        MAX(t.field0107) AS 排班状态,
        MAX(CASE
            WHEN t.field0107 IS NULL OR t.field0107 = '' THEN t.field0107
            WHEN t.field0107 = '未排班' THEN t.field0107
            ELSE TRIM(SUBSTRING(t.field0107, 1, REGEXP_INSTR(t.field0107, '[0-9]')-1))
        END) AS 钉钉班次,
        MAX(t.field0006) AS 上班1打卡时间,
        MAX(t.field0007) AS 上班1打卡结果,
        MAX(t.field0008) AS 下班1打卡时间,
        MAX(t.field0009) AS 下班1打卡结果,
        MAX(t.field0010) AS 上班2打卡时间,
        MAX(t.field0011) AS 上班2打卡结果,
        MAX(t.field0012) AS 下班2打卡时间,
        MAX(t.field0013) AS 下班2打卡结果,
        MAX(t.field0014) AS 上班3打卡时间,
        MAX(t.field0015) AS 上班3打卡结果,
        MAX(t.field0016) AS 下班3打卡时间,
        MAX(t.field0017) AS 下班3打卡结果,
        MAX(t.field0109) AS 钉钉节假日标记,
        MAX(tt.field0001) AS 钉钉考勤开始日期,
        MAX(tt.field0002) AS 钉钉考勤结束日期,
        MAX(DATE_FORMAT(tt.field0003, '%Y-%m')) AS 钉钉考勤月份,
        MAX(tt.field0110) AS 钉钉制度天数,
        MAX(REGEXP_SUBSTR(t.field0111, '[\\u4e00-\\u9fa5]+')) AS 关联审批
    FROM formson_0022 t
    LEFT JOIN formmain_0021 tt ON t.formmain_id = tt.id
    WHERE DATE_FORMAT(tt.field0003, '%Y-%m') = '$(年月_考勤)'
      and DATE_FORMAT(tt.field0003, '%Y-%m') <= '2026-10'
    GROUP BY t.field0004, SUBSTRING(t.field0104, 1, 8)
) t ON p.field0001 = t.姓名

-- 下井数据：按姓名和下井日期分组，通过钉钉计工日期关联
LEFT JOIN (
    SELECT
        MAX(d.field0008) AS 姓名,
        MAX(d.field0006) AS 定位卡号,
        MAX(d.field0005) AS 工号,
        MAX(d.field0007) AS 排序号,
        MAX(d.field0009) AS 部门,
        MAX(d.field0010) AS 工种,
        MAX(d.field0011) AS 班次,
        MAX(d.field0012) AS 下井时刻,
        MAX(d.field0013) AS 出井时刻,
        SUM(CAST(d.field0014 AS DECIMAL(10,2))) AS 合计工时,
        MAX(d.field0015) AS 工数,
        MAX(d.field0016) AS 统工标识,
        DATE_FORMAT(d.field0012, '%y-%m-%d') AS 记工日期,
        MAX(d.field0049) AS 节假日标记,
        MAX(DATE_FORMAT(a.field0001, '%Y-%m')) AS 考勤月份,
        MAX(a.field0002) AS 考勤开始日期,
        MAX(a.field0003) AS 考勤结束日期,
        MAX(a.field0004) AS 标准工时,
        MAX(a.field0050) AS 管理人员工时,
        MAX(a.field0051) AS 非管理人员工时,
        MAX(a.field0052) AS 井下制度天数
    FROM formson_0016 d
    LEFT JOIN formmain_0015 a ON d.formmain_id = a.id
    WHERE DATE_FORMAT(a.field0001, '%Y-%m') = '$(年月_考勤)'
      and DATE_FORMAT(a.field0001, '%Y-%m') <= '2026-10'

    GROUP BY d.field0008, DATE_FORMAT(d.field0012, '%y-%m-%d')
) d ON p.field0001 = d.姓名 AND t.钉钉计工日期 = d.记工日期

-- 考勤时间表
LEFT JOIN formmain_0017 s ON s.field0018 = COALESCE(
        CASE
            WHEN t.排班状态 IS NULL OR t.排班状态 = '' THEN d.班次
            WHEN t.排班状态 = '未排班' THEN d.班次
            ELSE TRIM(SUBSTRING(t.排班状态, 1, REGEXP_INSTR(t.排班状态, '[0-9]')-1))
        END, d.班次
    )
WHERE  CONCAT(p.field0019, '-', LPAD(p.field0020, 2, '0')) = '$(年月_考勤)'
  AND (d.考勤月份 IS NULL OR d.考勤月份 = '$(年月_考勤)')
  AND (t.钉钉考勤月份 IS NULL OR t.钉钉考勤月份 = '$(年月_考勤)')$(钉钉单位_考勤)$(现单位_考勤)$(原单位_考勤)$(姓名)
  -- 过滤条件改为宽松模式，允许没有下井和钉钉数据的人员
  -- 钉钉单位过滤
  AND (t.考勤组 IS NULL OR TRIM(REPLACE(t.考勤组, '兖矿矿业', '')) LIKE '%')
  -- 现单位过滤
  AND (p.field0011 IS NULL OR p.field0011 LIKE '%')
  -- 原单位过滤
  AND (p.field0012 IS NULL OR p.field0012 LIKE '%')
  -- 姓名过滤
  AND (p.field0001 IS NULL OR p.field0001 LIKE '%')
