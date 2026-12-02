"""Shared managed listener registry; included at build time, no VPS imports."""
def integrated_xhttp_ports(base):
    from pathlib import Path
    import json
    root=Path(base)/'xhttp';state=root/'state.json';marker=root/'.owner'
    if not root.exists() and not root.is_symlink():return set()
    if any(p.is_symlink() for p in (root,state,marker)):raise ValueError('Unsafe XHTTP state')
    if not marker.is_file() or marker.read_text()!='SKYBYTE-SB-XHTTP/1\n':raise ValueError('Unknown XHTTP owner')
    if not state.exists():return set()
    if state.stat().st_size>4*1024*1024:raise ValueError('XHTTP state too large')
    data=json.loads(state.read_text())
    if data.get('schema')!=1 or not isinstance(data.get('nodes'),dict):raise ValueError('Invalid XHTTP state')
    ports=set()
    for kind,node in data['nodes'].items():
        p=node['port']
        if kind not in ('xhttp-reality','xhttp-tls') or type(p)!=int or not 1<=p<=65535:raise ValueError('Invalid XHTTP port')
        ports.add(p)
    return ports


def managed_reserved_ports(base, conf, *, include_users=True, include_haproxy=True, include_xhttp=True, include_udp=False):
    """Collect reserved (proto, port) or TCP port integers across managed services."""
    from pathlib import Path
    import json, re
    base = Path(base)
    if base.is_symlink():
        raise ValueError('Unsafe managed base')
    def load(path):
        if path.is_symlink() or path.parent.is_symlink() or not path.is_file() or path.stat().st_size > 4 * 1024 * 1024:
            raise ValueError('Unsafe managed node config')
        return json.loads(path.read_text())
    def valid_port(value):
        if type(value) is not int or not 1 <= value <= 65535:
            raise ValueError('Invalid managed port')
        return value
    reserved = set()
    def add(proto, number):
        number = valid_port(number)
        if include_udp:
            reserved.add((proto, number))
        elif proto == 'tcp':
            reserved.add(number)
    if include_xhttp:
        for number in integrated_xhttp_ports(base):
            add('tcp', number)
    configs = [Path(conf), base / 'argo-server.json', base / 'warp-gateway.json']
    if include_users:
        users = base / 'users'
        if users.is_symlink():
            raise ValueError('Unsafe managed users directory')
        if users.exists():
            configs += list(users.glob('*/server.json'))
    for path in configs:
        if not path.exists() and not path.is_symlink():
            continue
        cfg = load(path)
        for node in cfg.get('inbounds', []):
            if node.get('listen_port') is not None:
                add('udp' if node.get('type') == 'hysteria2' else 'tcp', node['listen_port'])
        controller = cfg.get('experimental', {}).get('clash_api', {}).get('external_controller', '')
        if controller:
            match = re.search(r':([0-9]{1,5})$', controller)
            if not match:
                raise ValueError('Invalid controller address')
            add('tcp', int(match[1]))
    for name in ('subscriptions.json', 'warp-client.json'):
        path = base / name
        if path.exists() or path.is_symlink():
            add('tcp', load(path)['port'])
    if include_haproxy:
        path = base / 'haproxy/state.json'
        if path.exists() or path.is_symlink():
            state = load(path)
            if state.get('owner') != 'SKYBYTE HAProxy TCP v1' or state.get('schema') != 1:
                raise ValueError('Invalid HAProxy state')
            for rule in state['rules']:
                add('tcp', rule['port'])
    return reserved
