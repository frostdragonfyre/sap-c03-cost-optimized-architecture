#!/usr/bin/env bash
# Module 6 demo cleanup. Run in CloudShell from the folder that holds demo.env.
# Removes the replication rule, every object version and delete marker in both buckets,
# both buckets, and the replication role.
set -uo pipefail
[ -f demo.env ] || { echo "demo.env not found."; exit 1; }
source demo.env
echo "== Replication rule"
aws s3api delete-bucket-replication --bucket $SRC --region $SRC_REGION
echo "== Empty and delete both buckets (all versions)"
python3 - "$SRC" "$SRC_REGION" "$DST" "$DST_REGION" <<'PY'
import sys, boto3
args = sys.argv[1:]
for bucket, region in ((args[0], args[1]), (args[2], args[3])):
    b = boto3.resource('s3', region_name=region).Bucket(bucket)
    try:
        b.object_versions.delete()
        b.delete()
        print('deleted', bucket)
    except Exception as e:
        print('could not delete', bucket, e)
PY
echo "== Role"
aws iam delete-role-policy --role-name $ROLE --policy-name replicate
aws iam delete-role --role-name $ROLE && rm -f demo.env && echo "CLEANUP OK"
