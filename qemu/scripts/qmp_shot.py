#!/usr/bin/env python3
"""Grab the QEMU ramfb framebuffer through QMP screendump."""
import glob
import json
import os
import socket
import sys
import time

OUT = '/mnt/c/Users/Administrator/Documents/deepseek-harness/default-workspace/shots'
os.makedirs(OUT, exist_ok=True)
name = sys.argv[1] if len(sys.argv) > 1 else 'qmp.png'

runs = sorted(glob.glob(os.path.expanduser('~/a7c2-qemu/runtime/analysis/menu-runs/*/')), key=os.path.getmtime)
run = runs[-1]
sock_path = os.path.join(run, 'qmp.sock')
print('run:', run)
print('qmp:', sock_path, os.path.exists(sock_path))

s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(20)
s.connect(sock_path)
f = s.makefile('rwb')


def cmd(obj):
    f.write((json.dumps(obj) + '\n').encode())
    f.flush()
    while True:
        line = f.readline()
        if not line:
            raise RuntimeError('qmp closed')
        try:
            msg = json.loads(line)
        except Exception:
            continue
        if 'return' in msg or 'error' in msg:
            return msg


print('greet:', f.readline()[:120])
print(cmd({'execute': 'qmp_capabilities'}))
tmpl = os.path.join(run, 'shot.ppm')
res = cmd({'execute': 'screendump', 'arguments': {'filename': tmpl, 'format': 'ppm'}})
print('screendump:', res)
time.sleep(1)
print('ppm exists:', os.path.exists(tmpl), os.path.getsize(tmpl) if os.path.exists(tmpl) else 0)

from PIL import Image
img = Image.open(tmpl)
print('size:', img.size, 'mode:', img.mode)
img.save(os.path.join(OUT, name))
print('saved', os.path.join(OUT, name))
