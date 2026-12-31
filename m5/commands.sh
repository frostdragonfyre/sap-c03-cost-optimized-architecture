#!/usr/bin/env bash
# Module 5 demo commands. Run steps 1 and 3 on the private instance through Session Manager.
# Steps 1 and 3: download the 1 GB test object (once before the endpoint, once after).
# It streams into wc -c, so nothing is written to disk, and the byte count (1073741824) proves the whole object arrived.
BUCKET=${BUCKET:?set BUCKET}
aws s3 cp s3://$BUCKET/test/1gb.bin - | wc -c

# One-time setup, from CloudShell: create the 1 GB test object by streaming zeros straight to S3
#   head -c 1073741824 /dev/zero | aws s3 cp - s3://$BUCKET/test/1gb.bin --expected-size 1073741824

# Step 4: scan the DynamoDB test table from the private instance
#   aws dynamodb scan --table-name globomantics-docs --select COUNT
