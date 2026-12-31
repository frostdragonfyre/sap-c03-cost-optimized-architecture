#!/usr/bin/env bash
# Module 10 demo setup, US East (N. Virginia). Run in CloudShell at least 15 minutes before you start.
# Creates: an Aurora PostgreSQL cluster on Standard storage (db.t4g.medium), a DynamoDB table on demand,
# a backup plan that keeps everything warm, API log groups set to Never expire, and the old per-document metric.
set -euo pipefail
export AWS_DEFAULT_REGION=us-east-1
mkdir -p ~/m10 && cd ~/m10
PW=$(head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 20)
aws rds create-db-cluster --db-cluster-identifier globomantics-docs-db --engine aurora-postgresql \
  --master-username dbadmin --master-user-password "$PW" --storage-type aurora \
  --tags Key=backup-tier,Value=operational >/dev/null
aws rds create-db-instance --db-instance-identifier globomantics-docs-db-1 --db-cluster-identifier globomantics-docs-db \
  --engine aurora-postgresql --db-instance-class db.t4g.medium >/dev/null
aws dynamodb create-table --table-name globomantics-docs --billing-mode PAY_PER_REQUEST \
  --attribute-definitions AttributeName=docId,AttributeType=S --key-schema AttributeName=docId,KeyType=HASH \
  --tags Key=backup-tier,Value=compliance >/dev/null
# Backup plan as found: one rule, everything tagged backup-tier kept warm for seven years.
# A new sandbox has no Default vault and no AWSBackupDefaultServiceRole, so create both.
aws backup create-backup-vault --backup-vault-name globomantics-vault >/dev/null 2>&1 || true
ROLE=$(aws iam get-role --role-name AWSBackupDefaultServiceRole --query Role.Arn --output text 2>/dev/null || true)
if [ -z "$ROLE" ]; then
  ROLE=$(aws iam create-role --role-name AWSBackupDefaultServiceRole --path /service-role/ \
    --assume-role-policy-document '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"backup.amazonaws.com"},"Action":"sts:AssumeRole"}]}' \
    --query Role.Arn --output text)
  aws iam attach-role-policy --role-name AWSBackupDefaultServiceRole --policy-arn arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForBackup
  aws iam attach-role-policy --role-name AWSBackupDefaultServiceRole --policy-arn arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForRestores
  sleep 10
fi
PLAN=$(aws backup create-backup-plan --backup-plan '{"BackupPlanName":"globomantics-backups","Rules":[{"RuleName":"daily-warm","TargetBackupVaultName":"globomantics-vault","ScheduleExpression":"cron(0 5 * * ? *)","Lifecycle":{"DeleteAfterDays":2555}}]}' --query BackupPlanId --output text)
aws backup create-backup-selection --backup-plan-id "$PLAN" --backup-selection "{\"SelectionName\":\"all-tagged\",\"IamRoleArn\":\"$ROLE\",\"ListOfTags\":[{\"ConditionType\":\"STRINGEQUALS\",\"ConditionKey\":\"backup-tier\",\"ConditionValue\":\"operational\"},{\"ConditionType\":\"STRINGEQUALS\",\"ConditionKey\":\"backup-tier\",\"ConditionValue\":\"compliance\"}]}" >/dev/null
for g in /globomantics/api/requests /globomantics/api/errors; do aws logs create-log-group --log-group-name $g 2>/dev/null || true; done
bash "$(dirname "$0")/metrics.sh" 2>/dev/null || true
printf 'PLAN=%s\n' "$PLAN" > ~/m10/state
echo "Created. The cluster takes 10 minutes or more: aws rds wait db-instance-available --db-instance-identifier globomantics-docs-db-1"
