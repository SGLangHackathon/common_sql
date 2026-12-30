SELECT
    f.order_id,
    f.order_no,
    f.order_date,
    c.customer_name,
    p.product_name,
    f.sales_rep,
    f.channel,
    f.quantity,
    f.unit_price,
    f.discount,
    f.order_amount,
    f.pay_status,
    f.pay_amount,
    f.pay_date,
    f.refund_amount,
    f.order_status
FROM fact_sales_order AS f
LEFT JOIN dim_customer AS c
    ON f.customer_id = c.customer_id
LEFT JOIN dim_product AS p
    ON f.product_id = p.product_id
where  ${e38012ed16664e19a21862b2a5c15feb} and  ${5f412d46b3844b559b26eab99147aef3} and  ${8145f8ead67645e1b8e7eb1887fcf06d};
