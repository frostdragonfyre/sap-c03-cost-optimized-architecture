#!/usr/bin/env bash
# Module 5 demo setup. Run in CloudShell, US East (N. Virginia), standard sandbox.
# Builds the starting point: a VPC with private subnets in three AZs, one NAT gateway in AZ-a,
# a t3.micro worker in a private subnet reachable through Session Manager, a globomantics- bucket
# with a 1 GB and a 100 MB test object, and a DynamoDB table named globomantics-docs.
# Writes demo.env for cleanup_demo.sh, and commands.sh. Takes about 8 minutes.
set -euo pipefail
export AWS_REGION=us-east-1 AWS_DEFAULT_REGION=us-east-1
step() { echo; echo "== $*"; }
fail() { echo "FAILED at: $*" >&2; exit 1; }
trap 'fail "line $LINENO"' ERR

if [ -f demo.env ]; then echo "demo.env exists. Run cleanup_demo.sh first, or delete demo.env if the stack is gone."; exit 1; fi
SUFFIX=$(head -c 3 /dev/urandom | od -An -tx1 | tr -d ' \n')
tagspec() { echo "ResourceType=$1,Tags=[{Key=Name,Value=$2},{Key=Project,Value=m5-demo}]"; }
AZS=($(aws ec2 describe-availability-zones --query 'AvailabilityZones[?State==`available`].ZoneName' --output text | tr '\t' '\n' | head -3))
[ ${#AZS[@]} -eq 3 ] || fail "need three AZs"
echo "AZs: ${AZS[*]}"

step "VPC and subnets"
VPC=$(aws ec2 create-vpc --cidr-block 10.50.0.0/16 --tag-specifications "$(tagspec vpc globomantics-m5)" --query Vpc.VpcId --output text)
aws ec2 modify-vpc-attribute --vpc-id $VPC --enable-dns-hostnames
aws ec2 modify-vpc-attribute --vpc-id $VPC --enable-dns-support
PUB=$(aws ec2 create-subnet --vpc-id $VPC --cidr-block 10.50.0.0/24 --availability-zone ${AZS[0]} --tag-specifications "$(tagspec subnet public-a)" --query Subnet.SubnetId --output text)
PRIV=(); RTS=()
LETTERS=(a b c)
for i in 0 1 2; do
  S=$(aws ec2 create-subnet --vpc-id $VPC --cidr-block 10.50.$((i+1))1.0/24 --availability-zone ${AZS[$i]} --tag-specifications "$(tagspec subnet private-${LETTERS[$i]})" --query Subnet.SubnetId --output text)
  PRIV+=($S)
done
echo "VPC $VPC, public $PUB, private ${PRIV[*]}"

step "Internet gateway and public route table"
IGW=$(aws ec2 create-internet-gateway --tag-specifications "$(tagspec internet-gateway globomantics-m5)" --query InternetGateway.InternetGatewayId --output text)
aws ec2 attach-internet-gateway --internet-gateway-id $IGW --vpc-id $VPC
PUBRT=$(aws ec2 create-route-table --vpc-id $VPC --tag-specifications "$(tagspec route-table public)" --query RouteTable.RouteTableId --output text)
aws ec2 create-route --route-table-id $PUBRT --destination-cidr-block 0.0.0.0/0 --gateway-id $IGW >/dev/null
aws ec2 associate-route-table --route-table-id $PUBRT --subnet-id $PUB >/dev/null

step "NAT gateway in ${AZS[0]} (takes 1 to 2 minutes)"
EIP=$(aws ec2 allocate-address --domain vpc --tag-specifications "$(tagspec elastic-ip globomantics-m5-nat)" --query AllocationId --output text)
NAT=$(aws ec2 create-nat-gateway --subnet-id $PUB --allocation-id $EIP --tag-specifications "$(tagspec natgateway globomantics-m5)" --query NatGateway.NatGatewayId --output text)
aws ec2 wait nat-gateway-available --nat-gateway-ids $NAT
echo "NAT $NAT available"

step "Private route tables, one per AZ, default route to the NAT gateway"
for i in 0 1 2; do
  RT=$(aws ec2 create-route-table --vpc-id $VPC --tag-specifications "$(tagspec route-table private-${LETTERS[$i]})" --query RouteTable.RouteTableId --output text)
  aws ec2 create-route --route-table-id $RT --destination-cidr-block 0.0.0.0/0 --nat-gateway-id $NAT >/dev/null
  aws ec2 associate-route-table --route-table-id $RT --subnet-id ${PRIV[$i]} >/dev/null
  RTS+=($RT)
done
echo "Route tables ${RTS[*]}"

step "Bucket and test objects (the 1 GB upload takes a few minutes)"
BUCKET=globomantics-m5-$SUFFIX
aws s3api create-bucket --bucket $BUCKET >/dev/null
head -c 1073741824 /dev/zero | aws s3 cp - s3://$BUCKET/test/1gb.bin --expected-size 1073741824
head -c 104857600 /dev/zero | aws s3 cp - s3://$BUCKET/test/100mb.bin --expected-size 104857600
echo "Bucket $BUCKET"

step "DynamoDB table globomantics-docs"
aws dynamodb create-table --table-name globomantics-docs --billing-mode PAY_PER_REQUEST \
  --attribute-definitions AttributeName=docId,AttributeType=S --key-schema AttributeName=docId,KeyType=HASH >/dev/null
aws dynamodb wait table-exists --table-name globomantics-docs
for n in 1 2 3 4 5; do
  aws dynamodb put-item --table-name globomantics-docs --item "{\"docId\":{\"S\":\"doc-00$n\"},\"title\":{\"S\":\"Preview $n\"}}"
done

step "Worker role for Session Manager, S3 reads, and the DynamoDB scan"
ROLE=globomantics-m5-worker-$SUFFIX
aws iam create-role --role-name $ROLE --assume-role-policy-document '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ec2.amazonaws.com"},"Action":"sts:AssumeRole"}]}' >/dev/null
aws iam attach-role-policy --role-name $ROLE --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore
aws iam put-role-policy --role-name $ROLE --policy-name demo-data --policy-document "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":[\"s3:GetObject\",\"s3:ListBucket\"],\"Resource\":[\"arn:aws:s3:::$BUCKET\",\"arn:aws:s3:::$BUCKET/*\"]},{\"Effect\":\"Allow\",\"Action\":[\"dynamodb:Scan\",\"dynamodb:DescribeTable\"],\"Resource\":\"arn:aws:dynamodb:us-east-1:*:table/globomantics-docs\"}]}"
aws iam create-instance-profile --instance-profile-name $ROLE >/dev/null
aws iam add-role-to-instance-profile --instance-profile-name $ROLE --role-name $ROLE
echo "Waiting 15 seconds for the role to propagate"; sleep 15

step "t3.micro worker in private-a"
SG=$(aws ec2 create-security-group --vpc-id $VPC --group-name globomantics-m5-worker --description "M5 worker, egress only" --query GroupId --output text)
AMI=$(aws ssm get-parameter --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 --query Parameter.Value --output text)
for try in 1 2 3; do
  INST=$(aws ec2 run-instances --image-id $AMI --instance-type t3.micro --subnet-id ${PRIV[0]} --security-group-ids $SG \
    --iam-instance-profile Name=$ROLE --metadata-options HttpTokens=required \
    --tag-specifications "$(tagspec instance globomantics-m5-worker)" --query 'Instances[0].InstanceId' --output text 2>/dev/null) && break
  echo "Instance profile not ready yet, retrying in 10 seconds"; sleep 10
done
[ -n "${INST:-}" ] || fail "run-instances"
aws ec2 wait instance-running --instance-ids $INST
echo "Instance $INST running"

cat > demo.env <<EOF
SUFFIX=$SUFFIX
VPC=$VPC
PUB=$PUB
PRIV="${PRIV[*]}"
RTS="${RTS[*]}"
PUBRT=$PUBRT
IGW=$IGW
EIP=$EIP
NAT=$NAT
BUCKET=$BUCKET
ROLE=$ROLE
SG=$SG
INST=$INST
EOF

step "Waiting for the worker to register with Session Manager (up to 5 minutes)"
for i in $(seq 1 30); do
  S=$(aws ssm describe-instance-information --filters Key=InstanceIds,Values=$INST --query 'InstanceInformationList[0].PingStatus' --output text 2>/dev/null || true)
  [ "$S" = "Online" ] && break; sleep 10
done
[ "$S" = "Online" ] || fail "worker not online in Session Manager"
echo
echo "SETUP OK. Worker $INST is online. Bucket $BUCKET. NAT $NAT. Settings saved in demo.env."
