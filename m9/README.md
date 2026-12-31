# Module 9 demo files

**Demo: Tiering a bucket and resizing a volume**

## Files
- M9-Lifecycle-and-Volume.xlsx: the lifecycle rule against the volume change, priced for a month. Yellow cells are inputs.
- m9-setup.sh: builds the bucket, instance, and volume in CloudShell; names go to ~/m9/state
- m9-cleanup.sh: removes them

## Set up
- AWS sandbox or your own account, US East (N. Virginia). Upload m9-setup.sh to CloudShell (Actions > Upload file) and run `bash m9-setup.sh`.
- It creates a versioned bucket with some objects, and a t3.micro instance with a 100 GB gp2 data volume. The sandbox caps EBS volumes at 100 GB, so the demo uses 100 GB (300 IOPS baseline); the workbook prices the 1 TB case.

## Steps
1. Check versioning and the Standard storage class on every object.
2. Create a lifecycle rule with scope "Apply to all objects in the bucket": Standard-IA at 30 days, Glacier Instant Retrieval at 90, noncurrent versions deleted at 30, incomplete multipart uploads deleted at 7. Add no size filter (a size or tag filter disables the multipart upload action); the 128 KB minimum is the default and shows on the rule list.
3. Check the 100 GB gp2 volume and its 300 IOPS.
4. Modify it to gp3, 3,000 IOPS, 125 MiB/s, while the instance runs, and watch the modification state. You can make up to four modifications per volume in 24 hours, each completed before the next. The size stays the same: EBS volumes never shrink in place.
5. In the workbook, compare the two monthly savings.

## Clean up
- `bash m9-cleanup.sh`, or delete the volume and instance and empty and delete the bucket.
