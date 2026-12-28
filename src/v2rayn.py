def v2rayn_reality(user, host, number, name, q):
    """Standard TCP Reality/Vision URI shared by direct and forwarded nodes."""
    address = '[' + host + ']' if ':' in host else host
    params = dict(encryption='none', flow='xtls-rprx-vision', security='reality',
                  sni=q['sni'], fp=q['fp'], pbk=q['pbk'], sid=q['sid'], type='tcp')
    return 'vless://{}@{}:{}?{}#{}'.format(user, address, number, urllib.parse.urlencode(params),
                                          urllib.parse.quote(name, safe=''))
