#!/usr/bin/env bash
# Module 7 setup: eight small gp3 volumes with three spellings of one key, and two with no tag at all.
set -euo pipefail
AZ=${AZ:-us-east-1a}
mk() { aws ec2 create-volume --availability-zone $AZ --size 1 --volume-type gp3 ${1:+--tag-specifications "ResourceType=volume,Tags=[$1]"} --query VolumeId --output text; }
mk "{Key=CostCenter,Value=legal}"
mk "{Key=CostCenter,Value=claims}"
mk "{Key=costcenter,Value=finance}"
mk "{Key=costcenter,Value=Finanse}"
mk "{Key=cost-center,Value=hr}"
mk "{Key=cost-center,Value=claims}"
mk ""
mk ""
echo "Cleanup later: aws ec2 describe-volumes --filters Name=size,Values=1 --query 'Volumes[].VolumeId' --output text | xargs -n1 aws ec2 delete-volume --volume-id"
