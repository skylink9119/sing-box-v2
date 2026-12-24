"""Parse a single proxy specification as data. Never run commands or open pasted URLs."""
import shlex


class ProxyInputError(ValueError):
    """Only fixed strings may reach the terminal. Never include input or parser exceptions."""


class ProxyNeedsPassword(ValueError):
    pass


def proxy_line(path):
    p = Path(path)
    if p.is_symlink() or not p.is_file():
        raise OSError('Invalid private input file')
    if p.stat().st_size > 8192:
        raise ProxyInputError('输入过长，请只粘贴一条代理 / Paste one proxy only (8 KiB limit)')
    try:
        text = p.read_bytes().decode('utf-8-sig')
    except UnicodeError:
        raise ProxyInputError('无法读取粘贴内容，请使用 UTF-8 / Expected UTF-8 input') from None
    # read -r preserves terminal bracketed-paste sequences. Remove matched
    # wrappers only, without trimming whitespace from a literal password.
    text = re.sub(r'\r?\n\Z', '', text)
    for start, end in (('\x1b[200~', '\x1b[201~'), ('^[[200~', '^[[201~')):
        if text.startswith(start) and text.endswith(end):
            text = text[len(start):-len(end)]
            break
    if any(c in text for c in '\r\n\x1b\x00'):
        raise ProxyInputError('检测到换行或终端控制字符，请改用选项 4 或粘贴单行 / Unexpected line break or terminal control')
    return text


def proxy_curl_fields(text):
    # Bright Data's unquoted placeholder contains spaces. Keep that placeholder
    # together while tokenizing the ONE line. Only proxy options are imported.
    text = re.sub(r'(?i)(?<=:)\[replace with password\](?=\s|$)', "'[replace with password]'", text)
    try:
        words = shlex.split(text, comments=False, posix=True)
    except ValueError:
        raise ProxyInputError('curl 引号不完整，请复制完整单行 / Unbalanced curl quotes') from None
    aliases = {'-x': 'server', '--proxy': 'server', '-U': 'auth', '--proxy-user': 'auth'}
    fields = {}
    tokens = iter(words[1:])
    for word in tokens:
        key, eq, value = word.partition('=')
        if key in aliases:
            field = aliases[key]
            if field in fields:
                raise ProxyInputError('curl 包含重复代理参数 / Duplicate proxy option')
            fields[field] = value if eq else next(tokens, '')
        elif word in ('-i', '--include', '-s', '-S', '-sS', '--silent', '--show-error'):
            continue
        elif not re.match(r'(?i)^https?\\?://', word):
            raise ProxyInputError('仅支持单行 curl 代理示例，请移除额外参数 / Unsupported curl option or extra text')
    if not fields.get('server') or not fields.get('auth'):
        raise ProxyInputError('curl 缺少 --proxy 或 --proxy-user / Both proxy options are required')
    return fields['server'], fields['auth']


def proxy_import(source, protocol, password_file=None):
    text = proxy_line(source).lstrip(' \t\ufeff\u200b\u3000')
    if protocol == 'bright':
        # The shortcut never accepts an arbitrary host or embedded password.
        if not re.fullmatch(r'brd-customer-[A-Za-z0-9_.-]+-zone-[A-Za-z0-9_.-]+', text.strip()):
            raise ProxyInputError('请只粘贴 brd-customer- 开头的完整用户名 / Paste the Bright Data username only')
        text = 'brd.superproxy.io:44445:' + text.strip()
        protocol = 'http'
    if protocol not in ('http','https','socks5'):
        raise ProxyInputError('不支持此代理协议 / Unsupported proxy protocol')
    curl = bool(re.match(r'(?i)^curl(?:\.exe)?\s', text))
    if curl:
        text, auth = proxy_curl_fields(text)
    scheme = re.match(r'(?i)^([a-z0-9]+)://', text)
    if scheme:
        if scheme.group(1).lower() != protocol:
            raise ProxyInputError('协议和菜单选项不一致，请重新选择 / Proxy scheme does not match the selected protocol')
        text = text[scheme.end():]
    if text.startswith('['):
        host, closing, tail = text[1:].partition(']')
        try:
            host = str(ipaddress.IPv6Address(host))
        except ValueError:
            raise ProxyInputError('IPv6 地址无效，请用 [地址]:端口 / Invalid bracketed IPv6') from None
        if not closing or tail[:1] not in (':','：'):
            raise ProxyInputError('IPv6 后需要端口 / Missing port after [IPv6]')
        tail = tail[1:]
    else:
        pair = re.split(r'[:：]', text, maxsplit=1)
        if len(pair) != 2:
            raise ProxyInputError('未识别到主机和端口。只有用户名时请选 4 / Expected host:port or use option 4 for Bright Data')
        host, tail = pair
    host = host.strip().lower()
    if curl:
        port = tail
    else:
        parts = re.split(r'[:：]', tail, maxsplit=1)
        if len(parts) != 2:
            raise ProxyInputError('缺少用户名，请输入 host:port:username / Username missing after host:port')
        port, auth = parts
    port = port.strip()
    if not re.fullmatch('[0-9]{1,5}', port) or not 1 <= int(port) <= 65535:
        raise ProxyInputError('端口须为 1–65535，IPv6 地址请用 [] 包围 / Invalid port or missing IPv6 brackets')
    pair = re.split(r'[:：]', auth, maxsplit=1)
    user = pair[0].strip()
    password = pair[1] if len(pair) == 2 else ''
    if not user or not user.isprintable():
        raise ProxyInputError('用户名为空或含控制字符 / Missing or invalid username')
    if not re.fullmatch(r'[a-zA-Z](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?', host):
        try:
            if '%' in host:
                raise ValueError
            host = relay_address(host)
        except ValueError:
            raise ProxyInputError('代理主机无效，请检查域名或 IP / Invalid proxy hostname or IP') from None
    if not password.strip() or password.strip().lower() == '[replace with password]':
        if password_file is None:
            raise ProxyNeedsPassword()
        password = proxy_line(password_file)
    if not password.strip() or password.strip().lower() == '[replace with password]' or not password.isprintable():
        raise ProxyInputError('请提供有效的代理密码 / Missing or invalid proxy password')
    d = dict(type='http', server=host, server_port=int(port), username=user, password=password)
    if protocol == 'https':
        d['tls'] = dict(enabled=True, server_name=host, insecure=False)
    elif protocol == 'socks5':
        d.update(type='socks', version='5', network='tcp')
    try:
        return proxy_normalize(d)
    except ValueError:
        raise ProxyInputError('请检查用户名和密码长度，SOCKS5 每项最多 255 字节 / Invalid credential length') from None
