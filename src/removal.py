"""One-shot local undo journal. Only original paths enumerated before removal are recoverable."""
import json
import os
from pathlib import Path
import shutil
import stat
import sys
import tempfile

action, base, stage, *paths = sys.argv[1:]
base, stage = Path(base), Path(stage)
if stage.parent != base or not stage.name.startswith('.uninstall.') or stage.is_symlink():
    sys.exit('Invalid recovery directory')
index = stage / 'inventory.json'


def record(path):
    if not path.is_absolute() or '..' in path.parts or any(p.is_symlink() for p in path.parents):
        raise ValueError('Unsafe parent: ' + str(path))
    if path in inventory:
        return
    try:
        st = path.lstat()
    except FileNotFoundError:
        return
    item = dict(mode=stat.S_IMODE(st.st_mode), uid=st.st_uid, gid=st.st_gid)
    inventory[path] = item
    if stat.S_ISDIR(st.st_mode):
        item['type'] = 'directory'
        for child in path.iterdir():
            if child != base / 'xhttp/backups':
                record(child)
    elif stat.S_ISLNK(st.st_mode):
        item.update(type='link', target=os.readlink(path))
    elif stat.S_ISREG(st.st_mode):
        item.update(type='file', copy=str(len(inventory)))
        shutil.copy2(path, stage / item['copy'], follow_symlinks=False)
    else:
        raise ValueError('Unsupported file type: ' + str(path))


def recover(path, item):
    if any(p.is_symlink() for p in path.parents):
        raise ValueError('Parent replaced')
    if path.is_symlink():
        if item['type'] == 'link' and os.readlink(path) == item['target']:
            return
        raise ValueError('Unexpected link')
    # Never overwrite concurrent writes. Removal unlinks the original files.
    if path.exists():
        if item['type'] == 'directory' and path.is_dir():
            return
        if item['type'] == 'file' and path.is_file():
            return
        raise ValueError('Unexpected file type')
    if item['type'] == 'file':
        fd, tmp = tempfile.mkstemp(dir=path.parent)
        os.close(fd)
        try:
            source = stage / item['copy']
            if path == base / 'users.json' and (stage / 'final-ledger').is_file():
                source = stage / 'final-ledger'
            shutil.copy2(source, tmp)
            if os.geteuid() == 0:
                os.chown(tmp, item['uid'], item['gid'])
            os.replace(tmp, path)
        finally:
            if os.path.exists(tmp):
                os.unlink(tmp)
    elif item['type'] == 'directory':
        path.mkdir(mode=item['mode'])
        if os.geteuid() == 0:
            os.chown(path, item['uid'], item['gid'])
        path.chmod(item['mode'])
    else:
        os.symlink(item['target'], path)


if action == 'capture':
    inventory = {}
    for name in paths:
        path = Path(name)
        if path.is_dir() and path not in [base / d for d in ('acme','users','haproxy','xhttp','xhttp-core')]:
            raise ValueError('Unexpected directory: ' + name)
        record(path)
    index.write_text(json.dumps([(str(k), v) for k, v in inventory.items()]))
elif action == 'recover':
    failed = False
    for name, item in json.loads(index.read_text()):
        try:
            recover(Path(name), item)
        except (OSError, ValueError) as error:
            print('Recovery failed:', name, error, file=sys.stderr)
            failed = True
    sys.exit(int(failed))
else:
    sys.exit('Unknown recovery action')
