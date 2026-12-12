"""Rotate only completed, unmodified script backups. Never touch configuration archives."""
import hashlib
import json
import os
from pathlib import Path
import re
import sys
import tempfile
import time

directory, version, lib, command, action, *args = sys.argv[1:]
root = Path(directory)
if root.is_symlink():
    sys.exit('Unsafe manager history directory')
root.mkdir(mode=0o700, exist_ok=True)
policy = root / '.keep'
if policy.is_symlink():
    sys.exit('Unsafe retention path')
keep = int(policy.read_text()) if policy.exists() else 10
marker = '.skybyte-update.json'


def hashes(folder):
    result = {}
    for f in folder.iterdir():
        if f.is_symlink() or not f.is_file():
            raise ValueError('Unexpected entry')
        if f.name == marker:
            continue
        if f.name not in (lib, command, 'active-services'):
            raise ValueError('Foreign file')
        result[f.name] = hashlib.sha256(f.read_bytes()).hexdigest()
    return result


if action == 'complete':
    target = Path(args[0])
    if target.parent != root or target.is_symlink():
        sys.exit('Unmanaged backup location')
    data = dict(version=version, created=time.time_ns(), files=hashes(target))
    with (target / marker).open('x') as out:
        json.dump(data, out)
elif action in ('preview', 'set'):
    keep = int(args[0])
else:
    sys.exit('Invalid history action')
if not 1 <= keep <= 1000:
    sys.exit('Retention must be 1–1000 / 保留数量应在 1–1000 之间')
if action == 'set':
    fd, name = tempfile.mkstemp(dir=root)
    with os.fdopen(fd, 'w') as out:
        out.write(str(keep))
    os.replace(name, policy)

entries = []
for folder in root.iterdir():
    if folder.is_symlink() or not folder.is_dir() or not re.fullmatch(r'\d{8}-\d{6}-\d+', folder.name):
        continue
    meta = folder / marker
    if meta.is_symlink() or not meta.is_file():
        continue
    try:
        info = json.loads(meta.read_text())
        if isinstance(info, dict) and type(info.get('created')) is int and info.get('files') == hashes(folder):
            entries.append((info['created'], folder, info))
    except (OSError, ValueError):
        continue
for _, folder, info in sorted(entries, reverse=True)[keep:]:
    if action == 'complete' and folder == target:
        continue
    print('清理 / Prune:', folder)
    if action != 'preview':
        for filename in info['files']:
            (folder / filename).unlink()
        (folder / marker).unlink()
        folder.rmdir()
