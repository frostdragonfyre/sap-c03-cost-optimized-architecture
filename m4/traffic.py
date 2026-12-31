"""Module 4 demo: send preview traffic the way the app does, with a session ID on every URL.

Usage: python3 traffic.py d111111abcdef8.cloudfront.net 2000
"""
import random, sys, urllib.request, uuid, collections
from concurrent.futures import ThreadPoolExecutor
host, n = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 1000
sessions = [uuid.uuid4().hex[:12] for _ in range(80)]

def one(_):
    doc = random.randint(1, 50)
    url = f'https://{host}/previews/doc-{doc:02d}.jpg?w=320&session={random.choice(sessions)}'
    try:
        with urllib.request.urlopen(url, timeout=10) as r:
            r.read()
            return r.headers.get('X-Cache', 'unknown')
    except Exception:
        return 'error'

with ThreadPoolExecutor(max_workers=8) as pool:
    stats = collections.Counter(pool.map(one, range(n)))
total = sum(stats.values())
hits = sum(v for k, v in stats.items() if k.startswith(('Hit', 'RefreshHit')))
misses = sum(v for k, v in stats.items() if k.startswith('Miss'))
for k, v in stats.most_common():
    print(f'{k:28s} {v:6d}  {v / total:6.1%}')
print(f'\nHit rate                     {hits / total:6.1%}')
print(f'Requests that went to origin {misses:6d}')
