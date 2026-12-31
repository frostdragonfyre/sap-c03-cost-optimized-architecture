#!/usr/bin/env bash
# Module 4 demo cleanup: disable and delete the distribution, then empty and delete both buckets.
set -euo pipefail
source demo.env
ETAG=$(aws cloudfront get-distribution-config --id "$DIST" --query ETag --output text)
aws cloudfront get-distribution-config --id "$DIST" --query DistributionConfig > cfg.json
python3 -c "import json;c=json.load(open('cfg.json'));c['Enabled']=False;json.dump(c,open('cfg.json','w'))"
aws cloudfront update-distribution --id "$DIST" --if-match "$ETAG" --distribution-config file://cfg.json >/dev/null
echo "Disabling; waiting for Deployed"
aws cloudfront wait distribution-deployed --id "$DIST"
ETAG=$(aws cloudfront get-distribution --id "$DIST" --query ETag --output text)
aws cloudfront delete-distribution --id "$DIST" --if-match "$ETAG"
aws s3 rb "s3://$B1" --force; aws s3 rb "s3://$B2" --force
echo "Done. The sandbox deletes the origin access control and policies when it shuts down."
