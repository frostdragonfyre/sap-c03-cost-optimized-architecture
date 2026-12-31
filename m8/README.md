# Module 8 demo files

**Demo: Showing each team its bill**

## Files
- cur-sample.csv: a flattened CUR 2.0 slice for November 2026 (sample data; the account ID is the AWS documentation placeholder)
- create-table.sql: creates the Athena table over the sample
- queries.sql: the three queries

## Set up
- AWS sandbox or your own account, US East (N. Virginia). Upload cur-sample.csv to s3://YOUR_BUCKET/cur-sample/, set the Athena query result location, and run create-table.sql.
- Budgets and Cost Anomaly Detection are blocked in both sandboxes. In your own account you can try them on real billing data.

## Steps
1. Query 1: unblended against amortized cost by business unit. Find the team whose number moves most (claims).
2. Query 2: Bedrock cost by application.
3. Query 3: the shared node split by namespace.

## Clean up
- Drop the table and empty the bucket.
