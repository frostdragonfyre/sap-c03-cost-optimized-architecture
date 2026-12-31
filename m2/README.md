# Module 2 demo files

**Demo: Rightsizing and scaling the document API**

## Files
- M2-Workflow-Pricing.xlsx: Step Functions Standard against Express at 2 million runs a day. Yellow cells are inputs.

## Sandbox limit
The Pluralsight AWS sandbox allows at most 4 running Fargate tasks across the account. These steps run document-api at 2 and workers at 2, with deployments capped at 100% so a redeploy never doubles them. Don't raise either count in the sandbox.

## Set up (CloudShell, US East (N. Virginia))
Paste as one block. It creates the cluster globomantics with the FARGATE and FARGATE_SPOT capacity providers and two services in the default VPC: document-api (2 tasks) and workers (1 task). It ends with "Setup done".

```bash
export AWS_REGION=us-east-1
VPC=$(aws ec2 describe-vpcs --filters Name=isDefault,Values=true --query 'Vpcs[0].VpcId' --output text)
SUBNETS=$(aws ec2 describe-subnets --filters Name=vpc-id,Values=$VPC Name=default-for-az,Values=true --query 'Subnets[0:3].SubnetId' --output text | tr '\t' ',')
SG=$(aws ec2 describe-security-groups --filters Name=vpc-id,Values=$VPC Name=group-name,Values=default --query 'SecurityGroups[0].GroupId' --output text)
echo "VPC $VPC  subnets $SUBNETS  sg $SG"
aws ecs create-cluster --cluster-name globomantics --capacity-providers FARGATE FARGATE_SPOT --default-capacity-provider-strategy capacityProvider=FARGATE,weight=1 >/dev/null
aws ecs register-task-definition --family document-api --requires-compatibilities FARGATE --network-mode awsvpc --cpu 256 --memory 512 --container-definitions '[{"name":"api","image":"public.ecr.aws/nginx/nginx:stable","essential":true,"portMappings":[{"containerPort":80}]}]' >/dev/null
aws ecs register-task-definition --family workers --requires-compatibilities FARGATE --network-mode awsvpc --cpu 256 --memory 512 --container-definitions '[{"name":"worker","image":"public.ecr.aws/docker/library/busybox:stable","essential":true,"command":["sh","-c","while true; do sleep 30; done"]}]' >/dev/null
NET="awsvpcConfiguration={subnets=[$SUBNETS],securityGroups=[$SG],assignPublicIp=ENABLED}"
aws ecs create-service --cluster globomantics --service-name document-api --task-definition document-api --desired-count 2 --capacity-provider-strategy capacityProvider=FARGATE,weight=1 --deployment-configuration maximumPercent=100,minimumHealthyPercent=0 --network-configuration "$NET" >/dev/null
aws ecs create-service --cluster globomantics --service-name workers --task-definition workers --desired-count 1 --capacity-provider-strategy capacityProvider=FARGATE,weight=1 --deployment-configuration maximumPercent=100,minimumHealthyPercent=0 --network-configuration "$NET" >/dev/null
aws ecs wait services-stable --cluster globomantics --services document-api workers && echo "Setup done"
```

If the first line prints VPC None, the Region has no default VPC; create one first.

Let document-api run for at least an hour so Health and metrics has a line to show.

## Steps
1. ECS > Clusters > globomantics > Services > document-api > Health and metrics. Check CPU utilization and the running task count (2).
2. Update service. Turn on service auto scaling: minimum 1, desired 2, maximum 2. Add a target tracking policy named cpu-60 on ECSServiceAverageCPUUtilization at 60.
3. In CloudShell, add the schedule and list it:

```bash
aws application-autoscaling put-scheduled-action --service-namespace ecs --resource-id service/globomantics/document-api --scalable-dimension ecs:service:DesiredCount --scheduled-action-name evening-min-1 --schedule "cron(0 20 ? * MON-FRI *)" --timezone America/New_York --scalable-target-action MinCapacity=1,MaxCapacity=2
aws application-autoscaling put-scheduled-action --service-namespace ecs --resource-id service/globomantics/document-api --scalable-dimension ecs:service:DesiredCount --scheduled-action-name morning-min-2 --schedule "cron(0 6 ? * MON-FRI *)" --timezone America/New_York --scalable-target-action MinCapacity=2,MaxCapacity=2
aws application-autoscaling describe-scheduled-actions --service-namespace ecs --resource-id service/globomantics/document-api --query "ScheduledActions[].[ScheduledActionName,Schedule,Timezone,ScalableTargetAction.MinCapacity,ScalableTargetAction.MaxCapacity]" --output table
```

4. Services > workers > Update service. Capacity provider strategy: FARGATE base 1, weight 1; add FARGATE_SPOT, weight 3. Desired tasks 2. Force new deployment. On the Tasks tab, the Capacity provider column shows 1 FARGATE and 1 FARGATE_SPOT.
5. In the workbook, compare B14 (Standard, $7,500) with B15 (Express, $329). B17 is the difference.

## Clean up

```bash
aws application-autoscaling deregister-scalable-target --service-namespace ecs --resource-id service/globomantics/document-api --scalable-dimension ecs:service:DesiredCount
aws ecs delete-service --cluster globomantics --service document-api --force >/dev/null
aws ecs delete-service --cluster globomantics --service workers --force >/dev/null
aws ecs wait services-inactive --cluster globomantics --services document-api workers
aws ecs delete-cluster --cluster globomantics >/dev/null && echo "Cleaned up"
```
