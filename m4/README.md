# Module 4 demo files

**Demo: Raising the cache hit ratio**

## Files
- setup_demo.sh: two private preview buckets, an origin access control, an origin request policy, and a pay-as-you-go CloudFront distribution with legacy settings that forward every query string
- traffic.py: preview traffic with a session ID on every URL; prints the hit rate and the requests that went to the origin
- cleanup_demo.sh: removes the distribution and both buckets
- M4-Cache-Hit-Ratio.xlsx: turns two hit ratios into a monthly origin-side cost. Yellow cells are inputs.

## Set up
- CloudShell, US East (N. Virginia): `bash setup_demo.sh`. It waits for the distribution to deploy (5 to 15 minutes) and saves the names to demo.env.
- The distribution is created from the CLI on purpose. The console's new-distribution flow offers flat-rate plans, which don't support legacy cache settings, Origin Shield, or origin failover.

## Steps
1. `source demo.env && python3 traffic.py $DOMAIN 2000`. Note the hit rate and the requests that went to the origin.
2. Replace the legacy settings with a cache policy that keys on the w query string only, and pick the origin request policy previews-forward-query-strings.
3. Turn on Origin Shield in us-east-1.
4. Add the backup bucket as a second origin and an origin group that fails over on 500, 502, 503, and 504. Point the default behavior at it.
5. After the change deploys, run traffic.py again and compare.
6. Enter both hit ratios in the workbook (B4 and B5) and compare the monthly cost.

## Clean up
- `bash cleanup_demo.sh`
