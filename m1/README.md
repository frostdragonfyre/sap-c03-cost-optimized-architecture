# Module 1 demo files

**Demo: Layering commitments, Spot, and On-Demand**

## Files
- M1-Commitment-Plans.xlsx: Usage tab (one week of hourly usage) and Plans tab (three plans priced). Yellow cells are inputs.

## Set up
- AWS sandbox or your own account, US East (N. Virginia). The default VPC is all you need.
- In Plans!B4, enter the current 1-year, no-upfront Compute Savings Plans rate for m5.large from the AWS pricing page. The value there ($0.071) is an example.

## Steps

### The workbook
1. Usage tab: read the floor (40), the average (53), and the peak (80).
2. Plans tab: compare committing at the average, committing at the floor, and running everything On-Demand. The green row is the lowest total.

### The launch template
1. EC2 > Launch templates > Create launch template.
2. Name: indexing-worker. Image: Quick Start > Amazon Linux 2023 (64-bit x86).
3. Instance type: Don't include in launch template. Key pair: Don't include. Security group: default.
4. Create launch template.

### The Auto Scaling group
1. EC2 > Auto Scaling groups > Create Auto Scaling group. Name: indexing-workers. Launch template: indexing-worker.
2. Instance type requirements: Manually add instance types. Use six types: t3.micro, t3.small, t3.medium, t3a.micro, t3a.small, m5.large.
3. Instances distribution: On-Demand base capacity 1, % On-Demand above base 0 (100% Spot). Allocation strategy: Price capacity optimized, with Capacity Rebalancing on.
4. Network: default VPC, subnets in us-east-1a, us-east-1b, and us-east-1c.
5. Group size: maximum 6, desired 4, minimum 1. No scaling policies. Create the group.

### Where the instances came from
1. EC2 > Instances. After about 30 seconds, four instances are running.
2. Check the Instance type and Availability Zone columns.
3. Filter by Instance lifecycle = spot: three Spot instances. The fourth is the On-Demand base.

## Sandbox notes
- Savings Plans purchases, recommendations, and Cost Explorer are blocked in the sandbox.
- If an instance type is refused, remove it and keep at least four types across the three zones.

## Clean up
1. Delete the Auto Scaling group indexing-workers. This terminates its instances.
2. Delete the launch template indexing-worker.
