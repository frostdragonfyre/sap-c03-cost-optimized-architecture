# Module 6 demo files

**Demo: Replicating only what earns its cost**

## Files
- M6-Replication-Cost.xlsx: the whole-bucket rule against the filtered rule, priced for a month. Yellow cells are inputs.
- setup_demo.sh: builds the starting point in CloudShell and writes demo.env
- commands.sh: the Bedrock call through the US inference profile
- cleanup_demo.sh: deletes everything setup_demo.sh created
- upload/contracts/sample.pdf and upload/previews/sample.jpg: the two files to upload

## Sandbox
Use the AI Cloud Sandbox: cross-Region replication and the US and global inference profiles both work there. Adding a DynamoDB replica Region is blocked in both sandboxes, so the demo leaves it out.

## Set up (about 3 minutes)
- CloudShell, US East (N. Virginia). Upload setup_demo.sh, commands.sh, and cleanup_demo.sh, then run `bash setup_demo.sh`.
- It creates globomantics-m6-docs-xxxxxx (us-east-1) and globomantics-m6-dr-xxxxxx (us-west-2), both versioned, a replication role, and the rule whole-bucket-to-oregon: whole bucket, RTC on, destination class Standard. It seeds five objects under contracts/, scratch/, and logs/, which replicate to the destination.
- The last line should read SETUP OK, and the Bedrock check should print a reply. If the Bedrock check fails, check model access for Amazon Nova Lite.

## Steps
1. Source bucket > Management > Replication rules > whole-bucket-to-oregon. Check the scope (entire bucket), RTC (enabled), and destination storage class (Standard).
2. Edit the rule: limit the scope with the prefix contracts/, turn off Replication Time Control and replication metrics, and set the destination storage class to Standard-IA. Save. If the console asks about replicating existing objects, choose No.
3. Upload the upload folder (Upload > Add folder keeps the contracts/ and previews/ prefixes). Wait about a minute (there's no time guarantee without RTC), then open the destination bucket: only contracts/sample.pdf arrived, in Standard-IA.
4. CloudShell: `bash commands.sh`. It lists the Regions the US profile can route to, then makes one call with the us. prefixed model ID.
5. In the workbook, compare the monthly cost: the whole bucket (225 TB in Standard) against 30 TB of contracts in Standard-IA.

## Clean up
- `bash cleanup_demo.sh`. It removes the rule, every object version in both buckets, both buckets, and the role.
