-- Step 1: unblended against amortized cost by business unit
SELECT tag_business_unit AS business_unit,
       ROUND(SUM(CASE WHEN line_item_line_item_type IN ('Usage','SavingsPlanCoveredUsage') THEN line_item_unblended_cost ELSE 0 END), 2) AS unblended,
       ROUND(SUM(CASE WHEN line_item_line_item_type = 'SavingsPlanCoveredUsage' THEN savings_plan_savings_plan_effective_cost
                      WHEN line_item_line_item_type = 'Usage' THEN line_item_unblended_cost ELSE 0 END), 2) AS amortized
FROM cur_sample
WHERE tag_business_unit <> '' AND tag_business_unit <> 'platform'
GROUP BY 1 ORDER BY 2 DESC;

-- Step 2: Bedrock cost by application inference profile tag
SELECT tag_application AS application, ROUND(SUM(line_item_unblended_cost), 2) AS bedrock_cost
FROM cur_sample
WHERE line_item_product_code = 'AmazonBedrock'
GROUP BY 1 ORDER BY 2 DESC;

-- Step 3: the shared EKS node, split by namespace
SELECT split_namespace AS namespace, ROUND(SUM(split_line_item_split_cost), 2) AS split_cost
FROM cur_sample
WHERE line_item_resource_id = 'i-shared-node-01'
GROUP BY 1 ORDER BY 2 DESC;
