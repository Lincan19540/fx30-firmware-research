#!/usr/bin/env python3
"""Drive the a7c2 console HTTP API: start the VM and report state."""
import json
import sys
import time
import urllib.request

BASE = 'http://127.0.0.1:8791'
TOKEN = sys.argv[1] if len(sys.argv) > 1 else ''
OUT = '/mnt/c/Users/Administrator/Documents/deepseek-harness/default-workspace/shots'


def req(path, data=None, timeout=60):
    r = urllib.request.Request(BASE + path, method='POST' if data is not None else 'GET')
    r.add_header('X-Session-Token', TOKEN)
    r.add_header('Origin', BASE)
    if data is not None:
        r.data = json.dumps(data).encode()
        r.add_header('Content-Type', 'application/json')
    with urllib.request.urlopen(r, timeout=timeout) as f:
        return f.status, f.read()


status, body = req('/api/start', {})
print('start:', status, body[:200])

for i in range(40):
    status, body = req('/api/state')
    s = json.loads(body)
    keys = {k: v for k, v in s.items() if k in ('state', 'ready', 'menu', 'phase', 'error', 'screen', 'fault')}
    print(i, json.dumps(keys, ensure_ascii=False)[:300])
    if s.get('ready') or s.get('state') in ('ready', 'running', 'menu'):
        break
    time.sleep(3)
else:
    print('state:', json.dumps(s, ensure_ascii=False)[:800])
