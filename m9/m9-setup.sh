#!/usr/bin/env bash
# Module 9 demo setup: a versioned document bucket and an index volume (100 GiB gp2) on a running t3.micro.
# Run once in CloudShell, US East (N. Virginia), before you start. Names are saved in ~/m9/state.
set -euo pipefail
export AWS_DEFAULT_REGION=us-east-1
mkdir -p ~/m9 && cd ~/m9
SUF=$(date +%s | tail -c 7)
B=globomantics-docs-$SUF
aws s3api create-bucket --bucket "$B" >/dev/null
aws s3api put-bucket-versioning --bucket "$B" --versioning-configuration Status=Enabled
# Documents: large objects that will tier, small ones that stay, and one overwrite for a noncurrent version.
for i in 1 2 3; do head -c 2000000 /dev/urandom > contract-$i.pdf; aws s3 cp contract-$i.pdf s3://$B/contracts/ --quiet; done
for i in 1 2 3; do head -c 300000 /dev/urandom > scan-$i.tif; aws s3 cp scan-$i.tif s3://$B/scans/ --quiet; done
for i in 1 2 3 4; do head -c 4000 /dev/urandom > thumb-$i.jpg; aws s3 cp thumb-$i.jpg s3://$B/thumbs/ --quiet; done
head -c 2000000 /dev/urandom > contract-1.pdf; aws s3 cp contract-1.pdf s3://$B/contracts/ --quiet
# Index volume on a running instance.
AMI=$(aws ssm get-parameter --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 --query Parameter.Value --output text)
SUBNET=$(aws ec2 describe-subnets --filters Name=default-for-az,Values=true --query 'Subnets[0].SubnetId' --output text)
AZ=$(aws ec2 describe-subnets --subnet-ids "$SUBNET" --query 'Subnets[0].AvailabilityZone' --output text)
I=$(aws ec2 run-instances --image-id "$AMI" --instance-type t3.micro --subnet-id "$SUBNET" \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=globomantics-index}]' --query 'Instances[0].InstanceId' --output text)
V=$(aws ec2 create-volume --availability-zone "$AZ" --size 100 --volume-type gp2 \
  --tag-specifications 'ResourceType=volume,Tags=[{Key=Name,Value=globomantics-index-data}]' --query VolumeId --output text)
aws ec2 wait instance-running --instance-ids "$I"
aws ec2 wait volume-available --volume-ids "$V"
aws ec2 attach-volume --volume-id "$V" --instance-id "$I" --device /dev/sdf >/dev/null
printf 'BUCKET=%s\nINSTANCE=%s\nVOLUME=%s\n' "$B" "$I" "$V" > ~/m9/state
cat ~/m9/state
echo "Ready. Bucket $B; volume $V (100 GiB gp2) attached to $I."
