#!/usr/bin/env bash
# Module 6 demo commands. Run in CloudShell (US East, N. Virginia) during the demo.
# 1. Show where the US inference profile can route: the same model in each US Region it uses.
aws bedrock get-inference-profile --region us-east-1 \
  --inference-profile-identifier us.amazon.nova-lite-v1:0 \
  --query 'models[].modelArn' --output table
# 2. Call Amazon Nova Lite through the profile: the "us." prefix on the model ID is the only change.
aws bedrock-runtime converse \
  --region us-east-1 \
  --model-id us.amazon.nova-lite-v1:0 \
  --messages '[{"role":"user","content":[{"text":"Summarize: contract renewal due in 30 days."}]}]' \
  --query 'output.message.content[0].text' --output text
