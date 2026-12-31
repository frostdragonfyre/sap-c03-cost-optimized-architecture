# AWS Certified Solutions Architect - Professional (SAP-C03): Cost-Optimized Architecture Design

Exercise files for the Pluralsight course by Dr. Mycal Brown.

The course follows one company, Globomantics, through ten cost decisions an architect makes on AWS: commitments, compute, AI features, content delivery, networking, multi-Region, tagging, showback, storage, and databases. Each module ends with a demo, and each demo has a folder here.

**Course:** coming soon on Pluralsight. The link goes here when it's published. In the meantime, see [mycalbrown.com](https://mycalbrown.com).

## Demos

| Folder | Demo | What you build or price |
|---|---|---|
| [m1](m1) | Layering commitments, Spot, and On-Demand | A Savings Plans workbook and a mixed-instances Auto Scaling group |
| [m2](m2) | Rightsizing and scaling the document API | ECS target tracking, a schedule, Fargate Spot, and Step Functions pricing |
| [m3](m3) | Pricing one AI feature three ways | Bedrock standard, flex, cached, and batch calls |
| [m4](m4) | Raising the cache hit ratio | CloudFront cache policy, Origin Shield, and an origin group |
| [m5](m5) | Taking the NAT gateway out of the data path | S3 and DynamoDB gateway endpoints and an endpoint policy |
| [m6](m6) | Replicating only what earns its cost | A filtered S3 replication rule and a Bedrock cross-Region profile |
| [m7](m7) | From tag sprawl to an enforced standard | Tag Editor fixes, a tag-based deny, and an AWS Config rule |
| [m8](m8) | Showing each team its bill | Athena queries over a sample CUR 2.0 export |
| [m9](m9) | Tiering a bucket and resizing a volume | An S3 lifecycle rule and a gp2 to gp3 change |
| [m10](m10) | Cutting database, backup, and log spend | Aurora I/O-Optimized, AWS Backup plans, and log retention |

Each folder's README lists the files, the setup, the steps, and the clean-up.

## What you need

- An AWS account or a Pluralsight AWS cloud sandbox. Modules 3 and 6 need the AI Cloud Sandbox (or Bedrock model access in your own account).
- AWS CloudShell in US East (N. Virginia). I built and ran everything from CloudShell.
- Excel or any spreadsheet app that opens .xlsx files for the workbooks. Yellow cells are inputs.

## Getting started

Open CloudShell in US East (N. Virginia) and run:

```bash
git clone https://github.com/frostdragonfyre/sap-c03-cost-optimized-architecture.git
cd sap-c03-cost-optimized-architecture/m9
cat README.md
```

Swap `m9` for the module you want. If you'd rather not use git, download the zip (Code, Download ZIP) and upload the files you need with Actions > Upload file in CloudShell.

## Cost

In your own account, several demos create resources that bill by the hour: the CloudFront distribution (m4), the NAT gateway (m5), and the Aurora cluster (m10) in particular. Run each module's clean-up as soon as you finish. In a sandbox, letting it expire also works.

## Sandbox limits I hit

- Fargate: at most 4 running tasks across the account. Going over shuts the sandbox down, so m2 runs 2 and 2.
- Bedrock: the AI sandbox allows about 20,000 tokens. m3 has a smaller system prompt for it, and the batch job runs only in your own account.
- EBS volumes are capped at 100 GB, so m9 uses 100 GB and the workbook prices the 1 TB case.
- Savings Plans, Cost Explorer, Budgets, Cost Anomaly Detection, Organizations, Transit Gateway, PrivateLink, and DynamoDB replica Regions are blocked. Those parts of the course run on animations.

## Prices

The workbooks use us-east-1 list prices as of December 2026. Check the AWS pricing pages before you rely on them.

## About

Dr. Mycal Brown is a Pluralsight author and a CISSP, CCSP, AWS Solutions Architect Associate, and FinOps Certified Professional. Find him at [mycalbrown.com](https://mycalbrown.com) and on [LinkedIn](https://www.linkedin.com/in/mycal-brown).
