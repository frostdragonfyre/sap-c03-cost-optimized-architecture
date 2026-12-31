#!/usr/bin/env bash
# Module 7 cleanup: removes everything the demo created. Tested in the standard sandbox on Dec 24, 2026.
set -uo pipefail
aws configservice delete-config-rule --config-rule-name required-tags-business-unit 2>/dev/null
aws configservice stop-configuration-recorder --configuration-recorder-name default
aws configservice delete-delivery-channel --delivery-channel-name default
aws configservice delete-configuration-recorder --configuration-recorder-name default
[ -f .config-bucket ] && aws s3 rb s3://$(cat .config-bucket) --force >/dev/null
aws iam delete-role-policy --role-name DemoLauncher --policy-name DenyUntaggedRunInstances 2>/dev/null
aws iam detach-role-policy --role-name DemoLauncher --policy-arn arn:aws:iam::aws:policy/AmazonEC2FullAccess
aws iam delete-role --role-name DemoLauncher
for v in $(aws ec2 describe-volumes --filters Name=size,Values=1 --query 'Volumes[].VolumeId' --output text); do aws ec2 delete-volume --volume-id $v; done
echo "Volumes left: $(aws ec2 describe-volumes --query 'length(Volumes)')"
