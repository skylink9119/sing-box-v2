"""Read-only HAProxy exports. A owns the TCP endpoint and B owns Reality."""

class QrTargetMismatch(ValueError):
    pass


def qr_entry(value):
    if not isinstance(value, str) or '%' in value:
        raise ValueError('Invalid entry')
    host = relay_address(value)
    try:
        addr = ipaddress.ip_address(host)
    except ValueError:
        return host
    if not addr.is_global or addr.is_multicast:
        raise ValueError('Public address required')
    return host


def qr_entry_hint(base, listen, peer):
    # HAProxy also works with no sing-box installation on A. Never look up its IP online.
    candidates = [listen]
    path = base / 'state.json'
    if not path.is_symlink() and path.is_file():
        try:
            if path.stat().st_size <= 131072:
                candidates.append(json.loads(path.read_text()).get('ip'))
        except (OSError, ValueError, AttributeError, RecursionError):
            pass
    for candidate in candidates:
        try:
            host = qr_entry(candidate)
            if host != relay_address(peer):
                return host
        except ValueError:
            pass
    return ''


def qr_landing(outbound, peer, peer_port):
    node = relay_normalize(outbound)
    if node['type'] != 'vless' or node.get('network') == 'udp':
        raise ValueError('Expected TCP Reality/Vision')
    if node['server'] != relay_address(peer) or node['server_port'] != int(peer_port):
        raise QrTargetMismatch()
    return node


def qr_saved_landing(base, peer, peer_port):
    state = read_state(base)
    if not state or 'relay' not in state:
        raise ValueError('No saved landing')
    return qr_landing(state['relay'], peer, peer_port)


def qr_action(base, action, args):
    if action == 'relay_qr_info':
        listen, peer, peer_port = args
        try:
            qr_saved_landing(base, peer, peer_port)
            saved = 'yes'
        except (ValueError, TypeError, KeyError, AttributeError, OSError, RecursionError):
            saved = 'no'
        print(saved + '|' + qr_entry_hint(base, listen, peer))
        return
    source, entry, number, peer, peer_port, name = args
    try:
        host = qr_entry(entry)
    except ValueError:
        raise SystemExit('请填写 A 的公网 IP 或域名，不带协议和端口。 / Enter only the public IP or hostname of A.') from None
    if host == relay_address(peer) and int(number) == int(peer_port):
        raise SystemExit('入口不能与落地完全相同。 / Entry and landing endpoints must differ.')
    if source == 'saved':
        node = qr_saved_landing(base, peer, peer_port)
    elif source == 'paste':
        with os.fdopen(3, 'rb') as pipe:
            data = pipe.read(8193)
        if len(data) > 8192 or not data.startswith(b'vless://'):
            raise ValueError('Expected one VLESS URI')
        text = data.decode('utf-8')
        # Require an explicit SNI. Never silently replace B's handshake name with A.
        uri = urllib.parse.urlsplit(text)
        query = dict(urllib.parse.parse_qsl(uri.query, keep_blank_values=True))
        if not (query.get('sni') if '@' in uri.netloc else query.get('peer')):
            raise ValueError('Missing Reality SNI')
        node = qr_landing(relay_parse(text), peer, peer_port)
    else:
        raise ValueError('Unknown QR source')
    tls = node['tls']
    reality = tls['reality']
    query = dict(security='reality', sni=tls['server_name'], fp=tls['utls']['fingerprint'],
                 pbk=reality['public_key'], sid=reality.get('short_id', ''))
    label = f'{name} · HAProxy {number}'
    encode = v2rayn_reality if action == 'relay_v2rayn' else shadowrocket_vless
    print(encode(node['uuid'], host, int(number), label, query), end='')
