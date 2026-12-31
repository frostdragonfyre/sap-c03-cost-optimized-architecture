#!/usr/bin/env bash
# Module 5 demo cleanup. Run in CloudShell from the folder that holds demo.env.
# Deletes everything setup_demo.sh created. The NAT gateway and its Elastic IP bill by the hour,
# so run this as soon as you finish.
set -uo pipefail
export AWS_REGION=us-east-1 AWS_DEFAULT_REGION=us-east-1
[ -f demo.env ] || { echo "demo.env not found."; exit 1; }
source demo.env
echo "== Endpoints"
EPS=$(aws ec2 describe-vpc-endpoints --filters Name=vpc-id,Values=$VPC --query 'VpcEndpoints[].VpcEndpointId' --output text)
[ -n "$EPS" ] && aws ec2 delete-vpc-endpoints --vpc-endpoint-ids $EPS >/dev/null
echo "== Worker"
aws ec2 terminate-instances --instance-ids $INST >/dev/null && aws ec2 wait instance-terminated --instance-ids $INST
echo "== NAT gateway (takes about a minute)"
aws ec2 delete-nat-gateway --nat-gateway-id $NAT >/dev/null && aws ec2 wait nat-gateway-deleted --nat-gateway-ids $NAT
aws ec2 release-address --allocation-id $EIP
echo "== Route tables, subnets, gateway, VPC"
for RT in $RTS $PUBRT; do
  for A in $(aws ec2 describe-route-tables --route-table-ids $RT --query 'RouteTables[0].Associations[?!Main].RouteTableAssociationId' --output text); do
    aws ec2 disassociate-route-table --association-id $A; done
  aws ec2 delete-route-table --route-table-id $RT
done
for S in $PRIV $PUB; do aws ec2 delete-subnet --subnet-id $S; done
aws ec2 delete-security-group --group-id $SG
aws ec2 detach-internet-gateway --internet-gateway-id $IGW --vpc-id $VPC
aws ec2 delete-internet-gateway --internet-gateway-id $IGW
aws ec2 delete-vpc --vpc-id $VPC
echo "== Bucket, table, role"
aws s3 rb s3://$BUCKET --force >/dev/null
aws dynamodb delete-table --table-name globomantics-docs >/dev/null
aws iam remove-role-from-instance-profile --instance-profile-name $ROLE --role-name $ROLE
aws iam delete-instance-profile --instance-profile-name $ROLE
aws iam detach-role-policy --role-name $ROLE --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore
aws iam delete-role-policy --role-name $ROLE --policy-name demo-data
aws iam delete-role --role-name $ROLE
mv demo.env demo.env.deleted
echo "CLEANUP DONE"
