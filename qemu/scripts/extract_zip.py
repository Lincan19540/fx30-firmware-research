#!/usr/bin/env python3
"""Extract a zip whose UTF-8 filenames were stored without the UTF-8 flag."""
import os
import sys
import zipfile
from pathlib import Path

src = Path(sys.argv[1])
dst = Path(sys.argv[2])
dst.mkdir(parents=True, exist_ok=True)

fixes = 0
with zipfile.ZipFile(src) as z:
    for info in z.infolist():
        name = info.filename
        if not (info.flag_bits & 0x800):
            try:
                name = name.encode('cp437').decode('utf-8')
                fixes += 1
            except (UnicodeEncodeError, UnicodeDecodeError):
                pass
        target = dst / name
        if name.endswith('/'):
            target.mkdir(parents=True, exist_ok=True)
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        with z.open(info) as fsrc, open(target, 'wb') as fdst:
            fdst.write(fsrc.read())

print(f'extracted to {dst}, names repaired: {fixes}')
