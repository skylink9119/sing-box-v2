def shadowrocket_vless(user, host, number, name, q):
    """Shadowrocket-native VLESS, shared by normal exports and HAProxy QR."""
    address = '[' + host + ']' if ':' in host else host
    authority = base64.b64encode(f'auto:{user}@{address}:{number}'.encode()).decode()
    options = {'remarks': name, 'tls': '1', 'allowInsecure': '0', 'peer': q['sni']}
    if q.get('security') == 'reality':
        options.update(xtls='2', pbk=q['pbk'], sid=q['sid'], fp=q['fp'])
    elif q.get('type') == 'ws':
        options.update(obfs='websocket', obfsParam=q['host'], path=q['path'], alpn=q.get('alpn', 'http/1.1'))
    return 'vless://' + authority + '?' + urllib.parse.urlencode(options, quote_via=urllib.parse.quote)
