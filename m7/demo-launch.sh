#!/usr/bin/env bash
# Module 7 demo: try a launch as DemoLauncher, without and then with the business-unit tag.
# Both are --dry-run, so no instance is ever created.
set -uo pipefail
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
AMI=$(aws ssm get-parameter --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 --query Parameter.Value --output text)
read -r AK SK ST < <(aws sts assume-role --role-arn arn:aws:iam::$ACCOUNT:role/DemoLauncher --role-session-name demo \
  --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken]' --output text)
export AWS_ACCESS_KEY_ID=$AK AWS_SECRET_ACCESS_KEY=$SK AWS_SESSION_TOKEN=$ST
echo; echo "Launch WITHOUT a business-unit tag:"
aws ec2 run-instances --dry-run --image-id "$AMI" --instance-type t3.micro 2>&1 | grep -o 'An error occurred ([A-Za-z]*)' 
echo; echo "Launch WITH business-unit=claims:"
aws ec2 run-instances --dry-run --image-id "$AMI" --instance-type t3.micro \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=business-unit,Value=claims}]' 2>&1 | grep -o 'An error occurred ([A-Za-z]*)'
echo; echo "UnauthorizedOperation = denied. DryRunOperation = it would have launched."
