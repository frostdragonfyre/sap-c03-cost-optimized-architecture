#!/usr/bin/env bash
# Module 3 demo: upload the batch file and start a batch inference job. Start it first; jobs take a while.
# Needs: a bucket you own, and a service role Bedrock can assume with read and write on that bucket.
set -euo pipefail
BUCKET=${BUCKET:?set BUCKET to your bucket name}
ROLE_ARN=${ROLE_ARN:?set ROLE_ARN to the Bedrock batch service role}
MODEL_ID=${MODEL_ID:-us.anthropic.claude-haiku-4-5-20251001-v1:0}
aws s3 cp batch-input.jsonl s3://$BUCKET/batch/input/batch-input.jsonl
aws bedrock create-model-invocation-job \
  --job-name summaries-$(date +%Y%m%d%H%M) \
  --role-arn "$ROLE_ARN" \
  --model-id "$MODEL_ID" \
  --input-data-config "s3InputDataConfig={s3Uri=s3://$BUCKET/batch/input/}" \
  --output-data-config "s3OutputDataConfig={s3Uri=s3://$BUCKET/batch/output/}"
aws bedrock list-model-invocation-jobs --max-results 5 --query 'invocationJobSummaries[].[jobName,status]' --output table
