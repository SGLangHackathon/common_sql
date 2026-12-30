select  
   a.F_YEAR 年度 ,
   a.F_EFILE_UNIT_ID 单位id,
   b.F_NAME 单位名称
  from ZMXC_EFILE_GATHER_RECEIVE a 
  left join ZMXC_EFILE_UNIT b on a.F_EFILE_UNIT_ID=b.F_ID
where 1=1 
and a.F_YEAR IS NOT NULL 
and a.F_PERIOD IS NOT NULL;
