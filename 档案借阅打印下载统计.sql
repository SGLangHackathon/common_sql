select 
年度 ,
单位id,
档案id,
单位名称,
档案名称,
sum(借阅数) 借阅数,
sum(打印数) 打印数,
sum(下载数) 下载数,
sum(实物借阅数) 实物借阅数,
sum(业务流程查看数)业务流程查看数
  from 
  (select  
   a.F_YEAR 年度 ,
   a.F_EFILE_UNIT_ID 单位id,
  a.F_CLASSIFICATION_ID 档案id,
  	b.F_NAME 单位名称,
	c.F_NAME 档案名称,
  case
  when  a.F_BORROW_STATE =4 then 1 
    when  a.F_BORROW_STATE <> 4 then 0
  end '借阅数'  ,
   case
  when  a.F_PRINT_STATE ='true' then 1 
    when  a.F_PRINT_STATE ='false' then 0
  end '打印数'  ,
  case
  when  a.F_DOWNLOAD_STATE ='true' then 1 
    when  a.F_DOWNLOAD_STATE ='false' then 0
  end '下载数'  ,
    case
  when  a.F_ENTITY_STATE ='true' then 1 
    when  a.F_ENTITY_STATE ='false' then 0
  end '实物借阅数'  ,
     case
  when  a.F_LOOK_BILLS_STATE ='true' then 1 
    when  a.F_LOOK_BILLS_STATE ='false' then 0
  end '业务流程查看数'  
  from ZMXC_EFILE_BORROW_RECORD a 
  left join ZMXC_EFILE_UNIT b on a.F_EFILE_UNIT_ID=b.F_ID
LEFT JOIN ZMXC_EFILE_CLASSIFICATION c ON a.F_CLASSIFICATION_ID = c.F_ID
  )a where  1=1 
grouP by  
年度 ,
单位id,
档案id,
单位名称,
档案名称;
