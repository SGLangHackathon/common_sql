SELECT SUM(target_amount) 目标额度,
       SUM(amount) 实际额度,
       SUM(cost) 成本,
       SUM(profit) 利润,
       product
  FROM spreadsheet_test_sales
  GROUP BY product;
