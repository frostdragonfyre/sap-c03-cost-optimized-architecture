#!/usr/bin/env bash
# Module 10 demo cleanup.
set -uo pipefail
export AWS_DEFAULT_REGION=us-east-1
source ~/m10/state 2>/dev/null || true
aws rds delete-db-instance --db-instance-identifier globomantics-docs-db-1 --skip-final-snapshot >/dev/null
aws rds wait db-instance-deleted --db-instance-identifier globomantics-docs-db-1
aws rds delete-db-cluster --db-cluster-identifier globomantics-docs-db --skip-final-snapshot >/dev/null
aws dynamodb delete-table --table-name globomantics-docs >/dev/null
for P in $(aws backup list-backup-plans --query "BackupPlansList[?starts_with(BackupPlanName,'globomantics')].BackupPlanId" --output text); do
  for S in $(aws backup list-backup-selections --backup-plan-id $P --query 'BackupSelectionsList[].SelectionId' --output text); do aws backup delete-backup-selection --backup-plan-id $P --selection-id $S; done
  aws backup delete-backup-plan --backup-plan-id $P >/dev/null
done
aws backup delete-backup-vault --backup-vault-name globomantics-vault 2>/dev/null
for g in $(aws logs describe-log-groups --log-group-name-prefix /globomantics --query 'logGroups[].logGroupName' --output text); do aws logs delete-log-group --log-group-name $g; done
echo "Cleaned up."
