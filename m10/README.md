# Module 10 demo files

**Demo: Cutting database, backup, and log spend**

## Files
- M10-Database-Backup-Logs.xlsx: Aurora tab, IO sample tab, Three changes tab, Savings tab, and Change inputs tab. Yellow cells are inputs.
- aurora-io-sample.csv: the daily I/O export behind the IO sample tab
- m10-setup.sh: builds the cluster, table, backup vault, role and plan, log groups, and the old metric
- m10-cleanup.sh: removes them
- metrics.sh: publishes the old per-document metric and the new aggregated one

## Set up
- AWS sandbox or your own account, US East (N. Virginia). Run `bash m10-setup.sh` in CloudShell at least 15 minutes before you start; the cluster takes about 6 to 10 minutes.
- It creates an Aurora PostgreSQL cluster on db.t4g.medium (db.serverless is blocked in the sandbox), a DynamoDB test table on on-demand, an AWS Backup plan that keeps everything warm, and log groups set to Never expire.
- A new sandbox has no Default backup vault and no AWSBackupDefaultServiceRole, so m10-setup.sh creates globomantics-vault and the role.
- Run `bash metrics.sh` once now, so the old metric has data.
- Cost: an Aurora cluster bills by the hour. Run the clean-up as soon as you finish.

## Steps
1. Check the cluster storage configuration and switch it to I/O-Optimized. The switch takes a few minutes and is allowed once every 30 days. In the Aurora tab, check the I/O share (about 40%) and both totals.
2. Switch the DynamoDB table to provisioned with auto scaling.
3. Edit the backup plan: the operational rule expires at 35 days. Then create a second plan, globomantics-compliance: cold storage after 30 days, retention 7 years, resources assigned by tag backup-tier = compliance. Resource assignments belong to a plan, not a rule.
4. Set 30-day retention on the API log groups and create a log group in the Infrequent Access class.
5. Run `bash metrics.sh` again and compare the per-document metrics with the one aggregated by service and status.
6. In the Three changes tab, find the biggest saving (Aurora). The Savings tab adds up the savings across the course.

## Clean up
- `bash m10-cleanup.sh`, or delete the cluster (skip the final snapshot), the table, both backup plans, the vault, and the log groups.
