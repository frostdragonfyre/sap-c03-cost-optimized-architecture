# Module 5 demo files

**Demo: Taking the NAT gateway out of the data path**

## Files
- M5-NAT-vs-Endpoints.xlsx: NAT gateway against gateway endpoints, priced for a month. Yellow cells are inputs.
- setup_demo.sh: builds the starting point in CloudShell and writes demo.env
- commands.sh: the download and scan commands
- s3-endpoint-policy.json: an endpoint policy for the Globomantics buckets only
- s3-endpoint-policy-production.json: the same policy plus the AWS-owned buckets instances need (Amazon Linux repositories, SSM Agent, Patch Manager, ECR layers)
- cleanup_demo.sh: deletes everything setup_demo.sh created

## Sandbox limits
The Pluralsight AWS sandbox supports VPC, EC2, DynamoDB, and CloudWatch, but not Transit Gateway or PrivateLink, so this demo creates gateway endpoints only. Use one t3.micro instance and download the 1 GB object no more than three times.

## Set up
- CloudShell, US East (N. Virginia). Upload the files in this folder, then run `bash setup_demo.sh` (about 8 minutes).
- It builds a VPC with private subnets in three AZs, one NAT gateway in AZ-a, a t3.micro worker in a private subnet reachable through Session Manager, a globomantics- bucket with the test objects, and a DynamoDB table named globomantics-docs.
- In the worker's Session Manager shell, set the bucket name that setup prints before you run commands.sh: `export BUCKET=globomantics-m5-xxxxxx`

## Steps
1. From the private instance, download the 1 GB object. On the NAT gateway Monitoring tab, the Bytes out to source chart shows the spike.
2. Create an S3 gateway endpoint on the private route tables and check the prefix-list route.
3. Download again. The NAT metric stays flat.
4. Add a DynamoDB gateway endpoint and run the scan.
5. Review the endpoint policy in s3-endpoint-policy.json, then the production version.
6. In the workbook, compare the NAT column with the gateway endpoint column.

## Clean up
- `bash cleanup_demo.sh`. It deletes the endpoints, worker, NAT gateway and its Elastic IP, VPC, bucket, table, and role. NAT gateways bill by the hour, so run it as soon as you finish.
