"""Read-only process and memory snapshots for sing-box and Xray."""
from pathlib import Path
import re
import subprocess
import sys

KIB = 1024
MIB_KIB = 1024


def processes(text, base, binary):
    """Select exact managed executable/config prefixes; never expose argv."""
    prefix = str(binary) + ' run -c '
    xhttp_prefix = str(base / 'xhttp-core/xray') + ' run -config '
    result = []
    for line in text.splitlines():
        fields = line.split(None, 2)
        if (len(fields) != 3 or not fields[0].isdigit() or not fields[1].isdigit()
                or not fields[2].startswith((prefix, xhttp_prefix))):
            continue
        result.append({'pid': int(fields[0]), 'rss': int(fields[1]),
                       'core': 'Xray' if fields[2].startswith(xhttp_prefix) else 'sing-box'})
    return result


def read_number(path):
    try:
        value = path.read_text().strip()
        return int(value) if value.isdigit() else None
    except OSError:
        return None


def memory_snapshot(proc=Path('/proc'), cgroup=Path('/sys/fs/cgroup')):
    """Use MemAvailable and any visible cgroup ceiling, in KiB."""
    try:
        fields = dict(re.findall(r'^(MemTotal|MemAvailable):\s+(\d+)\s+kB$',
                                 (proc / 'meminfo').read_text(), re.M))
    except OSError:
        fields = {}
    total = int(fields['MemTotal']) if 'MemTotal' in fields else None
    available = int(fields['MemAvailable']) if 'MemAvailable' in fields else None
    # Walk the task's v2 hierarchy, including parent slices. The root also covers
    # containers that expose their cgroup as the namespace root.
    paths = [cgroup]
    try:
        for line in (proc / 'self/cgroup').read_text().splitlines():
            if not line.startswith('0::'):
                continue
            relative = Path(line[3:].lstrip('/'))
            if '..' not in relative.parts:
                path = cgroup / relative
                while path != cgroup:
                    paths.append(path)
                    path = path.parent
    except OSError:
        pass
    legacy = [cgroup / 'memory']
    try:
        for line in (proc / 'self/cgroup').read_text().splitlines():
            fields = line.split(':', 2)
            if len(fields) != 3 or 'memory' not in fields[1].split(','):
                continue
            relative = Path(fields[2].lstrip('/'))
            if '..' in relative.parts:
                continue
            path = cgroup / 'memory' / relative
            while path != cgroup / 'memory':
                legacy.append(path)
                path = path.parent
    except OSError:
        pass
    limits = [(path, 'memory.max', 'memory.current') for path in paths]
    limits += [(path, 'memory.limit_in_bytes', 'memory.usage_in_bytes') for path in legacy]
    limited = False
    for path, limit_file, usage_file in limits:
        limit = read_number(path / limit_file)
        if limit is None or (limit_file == 'memory.limit_in_bytes' and limit >= 1 << 60):
            continue
        limited = True
        used = read_number(path / usage_file)
        limit_kib = limit // KIB
        total = min(total, limit_kib) if total is not None else limit_kib
        remaining = max(0, limit - used) // KIB if used is not None else None
        available = min(available, remaining) if available is not None and remaining is not None else None
    if total is not None and available is not None:
        available = min(total, max(0, available))
    return total, available, limited


def pss_snapshot(records, proc=Path('/proc')):
    values = []
    for record in records:
        try:
            text = (proc / str(record['pid']) / 'smaps_rollup').read_text()
        except OSError:
            return None
        match = re.search(r'^Pss:\s+(\d+)\s+kB$', text, re.M)
        if match is None:
            return None
        values.append(int(match[1]))
    return sum(values) if values else None


def render(records, total, available, limited, pss, en):
    def label(zh, english):
        return english if en else zh
    lines = []
    for core in ('sing-box', 'Xray'):
        rows = [row for row in records if row['core'] == core]
        if core == 'Xray' and not rows:
            continue
        lines.append(core + label(' 进程数 / RSS：', ' processes / RSS: ') +
                     f"{len(rows)} / {sum(row['rss'] for row in rows)/MIB_KIB:.1f} MiB")
    if pss is not None:
        lines.append(label('核心合计 PSS（按比例计入共享页）：', 'Core PSS (shared pages apportioned): ') + f'{pss/MIB_KIB:.1f} MiB')
    else:
        lines.append(label('PSS：不可用；RSS 合计可能重复计算共享内存。', 'PSS unavailable; summed RSS may count shared pages repeatedly.'))
    if total is not None and available is not None:
        lines.append(label('可用 / 有效总内存：', 'Available / effective total RAM: ') + f'{available/MIB_KIB:.1f} / {total/MIB_KIB:.1f} MiB')
    else:
        lines.append(label('可用内存未知。', 'Available RAM unknown.'))
    if limited:
        lines.append(label('已计入可见的 cgroup 内存限制。', 'Visible cgroup memory limits applied.'))
    if total and available is not None:
        lines.append(label('可用内存占比：', 'Available RAM: ') + f'{available / total:.1%}')
        if available < max(256 * MIB_KIB, total // 4):
            lines.append(label('内存余量不足，建议检查进程占用。', 'Insufficient headroom. Check process memory use.'))
    return '\n'.join(lines)


def main():
    base, binary, language = sys.argv[1:]
    result = subprocess.run(['ps', '-eo', 'pid=,rss=,args='], capture_output=True,
                            text=True, check=True, timeout=5)
    records = processes(result.stdout, Path(base), Path(binary))
    total, available, limited = memory_snapshot()
    print(render(records, total, available, limited, pss_snapshot(records), language == 'en_US'))
    try:
        load = Path('/proc/loadavg').read_text().split()[:3]
        print(('Load (1/5/15 min): ' if language == 'en_US' else '负载（1/5/15 分钟）：') + ' '.join(load))
    except OSError:
        pass


if __name__ == '__main__':
    main()
