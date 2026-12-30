SELECT
    *,
    CASE [normal_symbol]
        WHEN N'√' THEN 1   -- 出勤
        WHEN N'△' THEN 2   -- 事假
        WHEN N'○' THEN 3   -- 休息
        WHEN N'病' THEN 4   -- 病假
        WHEN N'年' THEN 5   -- 年假
        WHEN N'调' THEN 6   -- 调休假
        WHEN N'婚' THEN 7   -- 婚假
        WHEN N'产' THEN 8   -- 产假及生育假
        WHEN N'公' THEN 9   -- 公假
        WHEN N'育' THEN 10  -- 育儿假
        WHEN N'丧' THEN 11  -- 丧假
        WHEN N'加' THEN 12  -- 加班
        WHEN N'迟' THEN 13  -- 迟到
        WHEN N'早' THEN 14  -- 早退
        WHEN N'未' THEN 15  -- 未打卡
        WHEN N'×' THEN 16  -- 旷工
        WHEN N'入' THEN 17  -- 入职
        WHEN N'离' THEN 18  -- 离职
        ELSE NULL           -- 空值或未配置的符号
    END AS [考勤类型值]
FROM [attendance_record];
