# Module 7 demo files

**Demo: From tag sprawl to an enforced standard**

## Files
- make_sprawl.sh: eight 1 GB volumes with three spellings of one key, two untagged
- setup-launcher.sh: creates the DemoLauncher test role (EC2 access, no deny yet)
- demo-launch.sh: tries a dry-run launch as DemoLauncher, without and with the tag
- deny-untagged-runinstances.json: the IAM deny policy (stands in for a service control policy)
- tag-policy.json: an example tag policy (Organizations isn't available in a single sandbox account)
- config-required-tags.json: parameters for the required-tags rule
- config-setup.sh: turns on AWS Config for EBS volumes
- cleanup.sh: removes everything the demo created

## Set up
- AWS sandbox or your own account, US East (N. Virginia). In CloudShell, run make_sprawl.sh, setup-launcher.sh, and config-setup.sh.
- Open Tag Editor with https://us-east-1.console.aws.amazon.com/resource-groups/tag-editor/find-resources?region=us-east-1&stayInRGTE=true (the plain link opens Resource Explorer).
- Organizations isn't available in a single sandbox account, so the deny runs as an IAM policy on the DemoLauncher test role.

## Steps
1. In Tag Editor, search all resource types for resources missing business-unit.
2. Bulk-apply business-unit and fix the misspelled keys.
3. Attach the deny to DemoLauncher (setup-launcher.sh prints the command), then run `bash demo-launch.sh`. The untagged dry run returns UnauthorizedOperation.
4. The tagged dry run in the same output returns DryRunOperation, meaning it would launch. Nothing is created.
5. Turn on the required-tags Config rule and find a noncompliant resource.
6. Review tag-policy.json.

## Clean up
- `bash cleanup.sh`
