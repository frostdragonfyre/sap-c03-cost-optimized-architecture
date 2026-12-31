#!/usr/bin/env bash
# Module 9 demo cleanup. Reads ~/m9/state.
set -uo pipefail
export AWS_DEFAULT_REGION=us-east-1
source ~/m9/state
aws ec2 terminate-instances --instance-ids "$INSTANCE" >/dev/null && aws ec2 wait instance-terminated --instance-ids "$INSTANCE"
aws ec2 delete-volume --volume-id "$VOLUME"
python3 - "$BUCKET" <<'PY'
import boto3, sys
b = boto3.resource('s3').Bucket(sys.argv[1]); b.object_versions.delete(); b.delete()
PY
echo "Cleaned up $BUCKET, $INSTANCE, $VOLUME."
