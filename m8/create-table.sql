-- Module 8: a flattened CUR 2.0 slice. Upload cur-sample.csv to s3://YOUR_BUCKET/cur-sample/ first.
CREATE EXTERNAL TABLE IF NOT EXISTS cur_sample (
  line_item_usage_start_date string,
  line_item_line_item_type string,
  line_item_product_code string,
  line_item_resource_id string,
  line_item_unblended_cost double,
  savings_plan_savings_plan_effective_cost double,
  tag_business_unit string,
  tag_application string,
  split_namespace string,
  split_line_item_split_cost double
)
ROW FORMAT DELIMITED FIELDS TERMINATED BY ','
LOCATION 's3://YOUR_BUCKET/cur-sample/'
TBLPROPERTIES ('skip.header.line.count'='1');
