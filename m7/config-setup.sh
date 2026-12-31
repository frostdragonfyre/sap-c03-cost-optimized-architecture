#!/usr/bin/env bash
# Module 7 setup: turn on AWS Config for EBS volumes only, so the required-tags rule can evaluate.
# Run before you start. Tested in the standard sandbox on Dec 24, 2026.
set -euo pipefail
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
B=m7-config-$RANDOM$RANDOM
aws iam create-service-linked-role --aws-service-name config.amazonaws.com >/dev/null 2>&1 || true
aws configservice put-configuration-recorder --configuration-recorder name=default,roleARN=arn:aws:iam::$ACCOUNT:role/aws-service-role/config.amazonaws.com/AWSServiceRoleForConfig \
  --recording-group allSupported=false,includeGlobalResourceTypes=false,resourceTypes=AWS::EC2::Volume
aws s3 mb s3://$B >/dev/null
aws s3api put-bucket-policy --bucket $B --policy "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Principal\":{\"Service\":\"config.amazonaws.com\"},\"Action\":[\"s3:GetBucketAcl\",\"s3:ListBucket\"],\"Resource\":\"arn:aws:s3:::$B\"},{\"Effect\":\"Allow\",\"Principal\":{\"Service\":\"config.amazonaws.com\"},\"Action\":\"s3:PutObject\",\"Resource\":\"arn:aws:s3:::$B/AWSLogs/$ACCOUNT/Config/*\",\"Condition\":{\"StringEquals\":{\"s3:x-amz-acl\":\"bucket-owner-full-control\"}}}]}"
aws configservice put-delivery-channel --delivery-channel name=default,s3BucketName=$B
aws configservice start-configuration-recorder --configuration-recorder-name default
echo $B > .config-bucket
echo "AWS Config is recording EBS volumes (bucket $B)."
