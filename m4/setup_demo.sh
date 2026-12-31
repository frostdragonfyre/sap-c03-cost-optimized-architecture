#!/usr/bin/env bash
# Module 4 demo setup. Run in CloudShell, US East (N. Virginia), before you start.
# Creates two private preview buckets, an origin access control, an origin request policy,
# and a pay-as-you-go CloudFront distribution that uses legacy settings and forwards every query string.
# The distribution is created from the CLI on purpose: the console's new-distribution flow offers
# flat-rate plans, and those plans don't support legacy cache settings, Origin Shield, or origin failover.
set -euo pipefail
export AWS_REGION=us-east-1 AWS_DEFAULT_REGION=us-east-1
SUFFIX=$(head -c 3 /dev/urandom | od -An -tx1 | tr -d ' \n')
B1="m4-previews-$SUFFIX"; B2="m4-previews-backup-$SUFFIX"
ACCT=$(aws sts get-caller-identity --query Account --output text)

echo "Creating buckets"
aws s3api create-bucket --bucket "$B1" >/dev/null
aws s3api create-bucket --bucket "$B2" >/dev/null

echo "Uploading 50 preview files to both buckets"
mkdir -p previews
for i in $(seq -w 1 50); do head -c 20000 /dev/urandom > previews/doc-$i.jpg; done
aws s3 cp previews "s3://$B1/previews/" --recursive --content-type image/jpeg --only-show-errors
aws s3 cp previews "s3://$B2/previews/" --recursive --content-type image/jpeg --only-show-errors

echo "Creating the origin access control"
OAC=$(aws cloudfront create-origin-access-control --origin-access-control-config \
  "Name=m4-previews-oac-$SUFFIX,SigningProtocol=sigv4,SigningBehavior=always,OriginAccessControlOriginType=s3" \
  --query OriginAccessControl.Id --output text)

echo "Creating the origin request policy you'll pick during the demo"
aws cloudfront create-origin-request-policy --origin-request-policy-config '{
  "Name": "previews-forward-query-strings",
  "Comment": "Forward every query string to the origin without adding it to the cache key",
  "HeadersConfig": {"HeaderBehavior": "none"},
  "CookiesConfig": {"CookieBehavior": "none"},
  "QueryStringsConfig": {"QueryStringBehavior": "all"}
}' >/dev/null 2>&1 || echo "  (origin request policy already exists, reusing it)"

echo "Creating the distribution (legacy settings, every query string in the cache key)"
cat > dist.json <<JSON
{
  "CallerReference": "m4-demo-$SUFFIX",
  "Comment": "Globomantics previews",
  "Enabled": true,
  "PriceClass": "PriceClass_100",
  "Origins": {"Quantity": 1, "Items": [{
    "Id": "previews-primary",
    "DomainName": "$B1.s3.us-east-1.amazonaws.com",
    "OriginAccessControlId": "$OAC",
    "S3OriginConfig": {"OriginAccessIdentity": ""}
  }]},
  "DefaultCacheBehavior": {
    "TargetOriginId": "previews-primary",
    "ViewerProtocolPolicy": "redirect-to-https",
    "AllowedMethods": {"Quantity": 2, "Items": ["GET", "HEAD"], "CachedMethods": {"Quantity": 2, "Items": ["GET", "HEAD"]}},
    "Compress": true,
    "ForwardedValues": {
      "QueryString": true,
      "QueryStringCacheKeys": {"Quantity": 0},
      "Cookies": {"Forward": "none"},
      "Headers": {"Quantity": 0}
    },
    "TrustedSigners": {"Enabled": false, "Quantity": 0},
    "MinTTL": 0, "DefaultTTL": 86400, "MaxTTL": 31536000
  }
}
JSON
DIST=$(aws cloudfront create-distribution --distribution-config file://dist.json --query Distribution.Id --output text)
DOMAIN=$(aws cloudfront get-distribution --id "$DIST" --query Distribution.DomainName --output text)
ARN="arn:aws:cloudfront::$ACCT:distribution/$DIST"

echo "Letting CloudFront read both buckets"
for B in "$B1" "$B2"; do
  aws s3api put-bucket-policy --bucket "$B" --policy "{
    \"Version\": \"2012-10-17\",
    \"Statement\": [{\"Effect\": \"Allow\", \"Principal\": {\"Service\": \"cloudfront.amazonaws.com\"},
      \"Action\": \"s3:GetObject\", \"Resource\": \"arn:aws:s3:::$B/*\",
      \"Condition\": {\"StringEquals\": {\"AWS:SourceArn\": \"$ARN\"}}}]}"
done

cat > demo.env <<ENV
export DIST=$DIST DOMAIN=$DOMAIN B1=$B1 B2=$B2 OAC=$OAC
ENV
echo
echo "Distribution $DIST is deploying. Domain: $DOMAIN"
echo "Primary bucket: $B1   Backup bucket: $B2"
echo "Saved to demo.env. After a reconnect, run: source demo.env"
echo "Waiting for Deployed (usually 5 to 15 minutes)"
aws cloudfront wait distribution-deployed --id "$DIST"
echo "Deployed. Quick check (expect a 200):"
curl -s -o /dev/null -w "%{http_code}  %header{x-cache}\n" "https://$DOMAIN/previews/doc-01.jpg?w=320&session=test"
