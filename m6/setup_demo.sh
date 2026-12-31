#!/usr/bin/env bash
# Module 6 demo setup. Run in CloudShell in the AI Cloud Sandbox, US East (N. Virginia).
# Builds the starting point: a versioned source bucket in us-east-1, a versioned destination
# bucket in us-west-2, a replication role, and a whole-bucket rule with RTC on and the
# destination class set to Standard. Seeds a few objects so the destination shows the full copy.
# Checks the Bedrock US inference profile call. Writes demo.env for cleanup_demo.sh.
set -euo pipefail
SRC_REGION=us-east-1
DST_REGION=us-west-2
export AWS_REGION=$SRC_REGION AWS_DEFAULT_REGION=$SRC_REGION
step() { echo; echo "== $*"; }
fail() { echo "FAILED at: $*" >&2; exit 1; }
trap 'fail "line $LINENO"' ERR

if [ -f demo.env ]; then echo "demo.env exists. Run cleanup_demo.sh first, or delete demo.env if the stack is gone."; exit 1; fi
SUFFIX=$(head -c 3 /dev/urandom | od -An -tx1 | tr -d ' \n')
SRC=globomantics-m6-docs-$SUFFIX
DST=globomantics-m6-dr-$SUFFIX
ROLE=globomantics-m6-replication-$SUFFIX

step "Buckets with versioning"
aws s3api create-bucket --bucket $SRC --region $SRC_REGION >/dev/null
aws s3api create-bucket --bucket $DST --region $DST_REGION --create-bucket-configuration LocationConstraint=$DST_REGION >/dev/null
aws s3api put-bucket-versioning --bucket $SRC --versioning-configuration Status=Enabled
aws s3api put-bucket-versioning --bucket $DST --versioning-configuration Status=Enabled --region $DST_REGION
echo "Source $SRC ($SRC_REGION), destination $DST ($DST_REGION)"

step "Replication role"
aws iam create-role --role-name $ROLE --assume-role-policy-document '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"s3.amazonaws.com"},"Action":"sts:AssumeRole"}]}' >/dev/null
aws iam put-role-policy --role-name $ROLE --policy-name replicate --policy-document "{\"Version\":\"2012-10-17\",\"Statement\":[
 {\"Effect\":\"Allow\",\"Action\":[\"s3:GetReplicationConfiguration\",\"s3:ListBucket\"],\"Resource\":\"arn:aws:s3:::$SRC\"},
 {\"Effect\":\"Allow\",\"Action\":[\"s3:GetObjectVersionForReplication\",\"s3:GetObjectVersionAcl\",\"s3:GetObjectVersionTagging\"],\"Resource\":\"arn:aws:s3:::$SRC/*\"},
 {\"Effect\":\"Allow\",\"Action\":[\"s3:ReplicateObject\",\"s3:ReplicateDelete\",\"s3:ReplicateTags\"],\"Resource\":\"arn:aws:s3:::$DST/*\"}]}"
ROLE_ARN=$(aws iam get-role --role-name $ROLE --query Role.Arn --output text)
echo "Waiting 15 seconds for the role to propagate"; sleep 15

step "Whole-bucket rule: RTC on, destination class Standard"
cat > /tmp/m6-rule.json <<EOF
{"Role":"$ROLE_ARN","Rules":[{"ID":"whole-bucket-to-oregon","Priority":1,"Status":"Enabled",
 "Filter":{},"DeleteMarkerReplication":{"Status":"Disabled"},
 "Destination":{"Bucket":"arn:aws:s3:::$DST","StorageClass":"STANDARD",
  "ReplicationTime":{"Status":"Enabled","Time":{"Minutes":15}},
  "Metrics":{"Status":"Enabled","EventThreshold":{"Minutes":15}}}}]}
EOF
for try in 1 2 3; do
  aws s3api put-bucket-replication --bucket $SRC --replication-configuration file:///tmp/m6-rule.json && break
  echo "Role not ready yet, retrying in 10 seconds"; sleep 10
done
aws s3api get-bucket-replication --bucket $SRC --query 'ReplicationConfiguration.Rules[0].ID' --output text

step "Seed objects (they replicate under the whole-bucket rule)"
for k in contracts/2026-msa-northwind.txt contracts/2026-renewal-contoso.txt scratch/render-0001.tmp scratch/render-0002.tmp logs/2026-12-20.log; do
  echo "Globomantics sample object $k" | aws s3 cp - s3://$SRC/$k >/dev/null
done
aws s3 ls s3://$SRC --recursive

cat > demo.env <<EOF
SUFFIX=$SUFFIX
SRC=$SRC
DST=$DST
ROLE=$ROLE
SRC_REGION=$SRC_REGION
DST_REGION=$DST_REGION
EOF

step "Bedrock check: US inference profile"
if aws bedrock-runtime converse --region $SRC_REGION --model-id us.amazon.nova-lite-v1:0 \
    --messages '[{"role":"user","content":[{"text":"Reply with OK."}]}]' --query 'output.message.content[0].text' --output text; then
  echo "Bedrock US profile call works."
else
  echo "WARNING: the Bedrock call failed. Check model access for Amazon Nova Lite in this sandbox before you start."
fi

step "Waiting about 60 seconds, then checking the destination"
sleep 60
aws s3 ls s3://$DST --recursive --region $DST_REGION || true
echo
echo "SETUP OK. Source $SRC, destination $DST, role $ROLE. Settings saved in demo.env."
echo "The destination should list all five seed objects. If it is still empty, wait a minute and run: aws s3 ls s3://$DST --recursive --region $DST_REGION"
