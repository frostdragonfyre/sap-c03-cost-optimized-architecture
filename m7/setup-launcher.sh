#!/usr/bin/env bash
# Module 7 setup: a test role that stands in for a team's deployment identity.
# It gets EC2 access plus the deny policy, so the demo never modifies cloud_user. Uses 1 of the sandbox's 10 IAM roles.
set -euo pipefail
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
aws iam create-role --role-name DemoLauncher \
  --assume-role-policy-document "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Principal\":{\"AWS\":\"arn:aws:iam::$ACCOUNT:root\"},\"Action\":\"sts:AssumeRole\"}]}" \
  --query Role.Arn --output text
aws iam attach-role-policy --role-name DemoLauncher --policy-arn arn:aws:iam::aws:policy/AmazonEC2FullAccess
echo "Role ready. Attach the deny during the demo with:"
echo "  aws iam put-role-policy --role-name DemoLauncher --policy-name DenyUntaggedRunInstances --policy-document file://deny-untagged-runinstances.json"
