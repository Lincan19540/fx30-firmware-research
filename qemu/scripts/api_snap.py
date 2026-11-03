#!/usr/bin/env python3
"""Fetch a snapshot from the console API and save it as PNG."""
import os
import sys
import urllib.request

BASE = 'http://127.0.0.1:8791'
TOKEN = sys.argv[1]
NAME = sys.argv[2] if len(sys.argv) > 2 else 'shot.png'
OUT = '/mnt/c/Users/Administrator/Documents/deepseek-harness/default-workspace/shots'
os.makedirs(OUT, exist_ok=True)

r = urllib.request.Request(BASE + '/api/snapshot')
r.add_header('X-Session-Token', TOKEN)
r.add_header('Origin', BASE)
try:
    with urllib.request.urlopen(r, timeout=60) as f:
        data = f.read()
        print('status', f.status, 'type', f.headers.get('Content-Type'), 'bytes', len(data))
        open(os.path.join(OUT, NAME), 'wb').write(data)
        print('saved', os.path.join(OUT, NAME))
except urllib.error.HTTPError as e:
    print('HTTP', e.code, e.read()[:300])
