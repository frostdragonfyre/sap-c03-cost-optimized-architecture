# Module 3 demo files

**Demo: Pricing one AI feature three ways**

## Files
- M3-AI-Feature-Pricing.xlsx: the three patterns priced side by side. Yellow cells are inputs.
- system-prompt.txt: the shared 5,000-token instruction block
- system-prompt-sandbox.txt: a 1,500-token version for the Pluralsight AI sandbox
- sample-ticket.txt: one ticket
- call_model.py: standard, flex, and cache calls with the Converse API
- batch-input.jsonl: 120 batch records
- start_batch.sh: uploads the batch file and starts the batch inference job

## Sandbox token limit
The Pluralsight AWS AI sandbox allows at most 20,000 Bedrock tokens. In the sandbox, use SYSTEM_FILE=none for the tier calls and SYSTEM_FILE=system-prompt-sandbox.txt for the cache calls; one full run uses about 5,000 tokens. Don't run start_batch.sh or the full system-prompt.txt in the sandbox: the batch file alone is about 600,000 tokens. In your own account, the full files work as written.

## Set up
- AI Cloud Sandbox or your own account, US East (N. Virginia). Open CloudShell and upload the files in this folder.
- Update the SDK so the Flex option is recognized: `pip3 install --user -U boto3`
- Use one model for every step: Amazon Nova Pro. It supports the Flex tier and prompt caching (1,000-token minimum per checkpoint). Nova Lite does not support Flex.

```bash
export MODEL_ID=amazon.nova-pro-v1:0
SYSTEM_FILE=none python3 call_model.py flex
```

A summary, a serviceTier: flex line, and a usage block mean you're ready.
- In your own account, start the batch job first (set BUCKET and ROLE_ARN, then `bash start_batch.sh`). Batch jobs take a while.

## Steps
1. Run the standard and flex calls and compare the usage blocks.
2. Run the cache calls twice and compare the cache read tokens.
3. Look at batch-input.jsonl and start_batch.sh (in your own account, check the job status).
4. In the workbook, compare the three patterns. Flex rates are 50% of Standard, the discount the Bedrock pricing page lists for most providers.

## Clean up
- Delete the batch input and output from the bucket.
