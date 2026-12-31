"""Module 3 demo: one ticket, three ways. Run in CloudShell in the AI sandbox.

Usage:
  python3 call_model.py standard            # no service tier; prints the usage block
  python3 call_model.py flex                # serviceTier flex; same tokens, different rate
  python3 call_model.py cache               # cache checkpoint after the system prompt; run twice
Set MODEL_ID first. In the Pluralsight AI sandbox, use Nova Pro (it supports Flex and prompt caching):
  export MODEL_ID=amazon.nova-pro-v1:0
In your own account, any model that supports Flex and caching works.
SYSTEM_FILE picks the instructions: system-prompt.txt (default, about 5,000 tokens),
system-prompt-sandbox.txt (about 1,500 tokens, for the Pluralsight AI sandbox's token limit),
or none (a one-line instruction, for the short tier calls).
"""
import json, os, sys
import boto3

mode = sys.argv[1] if len(sys.argv) > 1 else 'standard'
model = os.environ.get('MODEL_ID', 'amazon.nova-pro-v1:0')
here = os.path.dirname(os.path.abspath(__file__))
system_file = os.environ.get('SYSTEM_FILE', 'system-prompt.txt')
SHORT = 'Summarize this support ticket in four labeled lines: Product, Problem, Impact, Next step. Plain text, no Markdown.'
system_text = SHORT if system_file == 'none' else open(os.path.join(here, system_file)).read()
ticket = open(os.path.join(here, 'sample-ticket.txt')).read()
client = boto3.client('bedrock-runtime', region_name=os.environ.get('AWS_REGION', 'us-east-1'))

system = [{'text': system_text}] if system_text else []
if mode == 'cache':
    if system_file == 'none':
        sys.exit('cache mode needs a system prompt: set SYSTEM_FILE')
    system.append({'cachePoint': {'type': 'default'}})
kwargs = dict(modelId=model, messages=[{'role': 'user', 'content': [{'text': ticket}]}],
              inferenceConfig={'maxTokens': 300})
if system:
    kwargs['system'] = system
if mode == 'flex':
    kwargs['serviceTier'] = {'type': 'flex'}
resp = client.converse(**kwargs)
print(next((b['text'] for b in resp['output']['message']['content'] if 'text' in b), '(no text block returned)'))
print()
if 'serviceTier' in resp:
    print('serviceTier:', resp['serviceTier'].get('type'))
print(json.dumps(resp['usage'], indent=2))
