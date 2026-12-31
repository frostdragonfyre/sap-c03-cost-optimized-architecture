#!/usr/bin/env bash
# Module 10 demo: the old high-cardinality metric, then the aggregated one.
# Run once before you start, and again during the demo.
set -euo pipefail
NS=Globomantics/Docs
# Old: one metric per document ID. Every ID is its own billed metric.
for id in doc-1001 doc-1002 doc-1003 doc-1004 doc-1005; do
  aws cloudwatch put-metric-data --namespace $NS --metric-name ProcessingTime --unit Milliseconds \
    --dimensions DocumentId=$id --value $((RANDOM % 900 + 100))
done
# New: aggregated by service and status. Three metrics, however many documents there are.
for status in success retry failed; do
  aws cloudwatch put-metric-data --namespace $NS --metric-name ProcessingTime --unit Milliseconds \
    --dimensions Service=document-api,Status=$status --value $((RANDOM % 900 + 100))
done
echo "Published. CloudWatch > Metrics > $NS"
