"""Read-only HAProxy exports for Shadowrocket and v2rayN on the entry host."""
import base64
import json
import shlex
import unittest
import urllib.parse

import test_manager as manager
import test_navigation as navigation
import test_network_features as network
import test_relay

hp = network.module('haproxy')
warp = network.warp


class PassthroughQRTests(unittest.TestCase):
    script = manager.ManagerTest.script
    shell = manager.ManagerTest.shell
    configure = manager.ManagerTest.configure
    profile = test_relay.RelayTest.profile

    def setUp(self):
        manager.ManagerTest.setUp(self)
        ctl = self.root/'systemctl'
        ctl.write_text('#!/bin/sh\n[ "$1" = show ] || { echo changed >> "$0.log"; exit 1; }\n')
        ctl.chmod(0o700)
        self.prefix = 'export PATH=' + shlex.quote(str(self.root)) + ':"$PATH";'
        self.prefix += 'curl(){ echo network >> "$BASE/events";return 1; };exports(){ echo export >> "$BASE/events";return 1; };'
        self.proxy = hp.Relay(self.base, self.root/'systemd', '/usr/sbin/haproxy', self.config/'config.json')
        self.rule = dict(id='123456789abc', name='住宅出口 A | B', listen='0.0.0.0',
                         port=9443, peer='landing.example', peer_port=8443)
        self.node = self.profile('vless', 8443)
        self.node['server'] = 'landing.example'
        self.node['tls']['utls']['fingerprint'] = 'ios'
        self.key_b = self.node['tls']['reality']['public_key']
        query = dict(type='tcp', security='reality', flow=self.node['flow'], sni='node.example',
                     fp='ios', pbk=self.key_b, sid='abcdef12', encryption='none')
        self.uri = 'vless://' + self.node['uuid'] + '@landing.example:8443?' + urllib.parse.urlencode(query)
        self.capture = 'terminal_qr(){ cat; };haproxy_menu 13'

    def rules(self, *rules):
        self.proxy.root.mkdir(exist_ok=True)
        state = dict(owner=hp.OWNER, schema=1, rules=list(rules or [self.rule]))
        (self.proxy.root/'state.json').write_text(json.dumps(state))
        (self.proxy.root/'haproxy.cfg').write_text(hp.render(state))
        self.proxy.unit.write_text(self.proxy.unit_text())

    def saved(self, node=None):
        state = dict(owner=warp.OWNER, schema=1, port=8443, udp=True, provider='relay',
                     mode='direct', domains=[], configs={}, relay=node or self.node)
        (self.base/'warp-state.json').write_text(json.dumps(state))

    def snapshot(self):
        return {p.relative_to(self.root): (p.read_bytes(), p.stat().st_mtime_ns) for p in self.root.rglob('*') if p.is_file()}

    def run_qr(self, data, command=None, ok=True):
        before = self.snapshot()
        result = self.shell(self.prefix + (command or self.capture), input=data, ok=ok)
        self.assertEqual(before, self.snapshot())
        if not ok:
            self.assertNotEqual(result.returncode, 0)
        self.assertNotIn('Traceback', result.stderr)
        self.assertNotIn(self.node['uuid'], result.stdout + result.stderr)
        self.assertNotIn(self.uri, result.stdout + result.stderr)
        return result

    def inspect_uri(self, result, host, port, label=None):
        uri = result.stdout.splitlines()[-1]
        self.assertTrue(uri.startswith('vless://'))
        node = warp.relay_parse(uri)
        self.assertEqual(node, dict(self.node, server=host, server_port=port))
        args = dict(urllib.parse.parse_qsl(urllib.parse.urlsplit(uri).query))
        self.assertEqual(args['remarks'], (label or self.rule['name']) + ' · HAProxy ' + str(port))
        self.assertEqual((args['tls'], args['xtls'], args['allowInsecure']), ('1', '2', '0'))
        return uri

    def test_saved_direct_mode_reuses_b_without_modifying_exports_or_services(self):
        self.configure('1')
        metadata = self.base/'state.json'
        metadata.write_text(json.dumps(dict(json.loads(metadata.read_text()), ip='entry.example')))
        self.shell('exports >/dev/null')
        self.rules()
        self.saved()
        self.inspect_uri(self.run_qr('\n\n'), 'entry.example', 9443)
        result = self.run_qr('new.example\n2\n' + self.uri + '\n')
        self.inspect_uri(result, 'new.example', 9443)
        self.assertNotIn(self.uuid, result.stdout)

    def test_standard_and_native_one_time_links_without_local_node(self):
        self.rules()
        authority = base64.b64encode(('auto:' + self.node['uuid']+'@landing.example:8443').encode()).decode()
        native = 'vless://'+authority+'?'+urllib.parse.urlencode(dict(tls='1', xtls='2', peer='node.example',
                  pbk=self.key_b, sid='abcdef12', fp='ios', allowInsecure='0', remarks='old'))
        results = [self.inspect_uri(self.run_qr('entry.example\n' + link + '\n'), 'entry.example', 9443)
                   for link in (self.uri, native)]
        self.assertEqual(results[0], results[1])
        self.assertFalse((self.base/'warp-state.json').exists())

    def test_numbered_rules_and_ipv6_and_wrong_saved_node(self):
        self.rules(dict(self.rule, port=7443, id='987654321abc', peer='other.example'), self.rule)
        self.saved(dict(self.node, server='other.example'))
        cmd = 'LANGUAGE_CHOICE=zh_CN;' + self.capture
        result = self.run_qr('2\n2606:4700:4700::1111\n' + self.uri + '\n', cmd)
        self.assertIn('13. 生成小火箭透传二维码', self.run_qr('', 'LANGUAGE_CHOICE=zh_CN;haproxy_menu --menu').stdout)
        self.inspect_uri(result, '2606:4700:4700::1111', 9443)
        self.assertNotIn('已保存的匹配落地', result.stdout)
        self.run_qr('3\n', ok=False)
        self.run_qr('0\n')
        self.run_qr('9[$(touch BAD)]\n', ok=False)

    def test_mismatches_invalid_credentials_and_unsupported_transports(self):
        self.rules()
        for link in (self.uri.replace('landing.example', 'another.example'), self.uri.replace('8443','8444'),
                     self.uri.replace('type=tcp', 'type=xhttp'), self.uri + '&insecure=1', self.uri+'&sni=duplicate',
                     self.uri.replace('sni=', 'bad='), self.uri.replace('vision','broken'), 'vless://bad',
                     'trojan://secret@landing.example:8443', 'hy2://secret@landing.example:8443', 'vless://'+'a'*9000):
            r = self.run_qr('entry.example\n'+link+'\n', ok=False)
            self.assertNotIn('secret', r.stdout+r.stderr)
            self.assertNotIn(self.key_b, r.stdout+r.stderr)
            self.assertFalse(any(line.startswith('vless://') for line in r.stdout.splitlines()))
        for host in ('0.0.0.0', '192.168.1.1', 'entry.example:443', 'https://example.com'):
            self.run_qr(host+'\n', ok=False)

    def test_cancel_missing_rules_and_untrusted_state(self):
        self.assertIn('No passthrough rules', self.run_qr('').stdout)
        self.rules()
        self.run_qr('0\n')
        self.run_qr('entry.example\n\n')
        self.saved()
        self.run_qr('entry.example\n0\n')
        (self.proxy.root/'haproxy.cfg').write_text('modified')
        self.run_qr('entry.example\n\n', ok=False)

    def test_menu_qr_with_hidden_input_and_no_secret_in_trace_or_arguments(self):
        self.rules()
        code = navigation.NavigationTests.mocks(self) + '''
command(){ if [[ $* == '-v qrencode' ]];then return 1;fi;builtin command "$@"; }
python3(){ printf 'python %s\\n' "$*" >&2;builtin command python3 "$@"; }
LANGUAGE_CHOICE=zh_CN;set -x;main'''
        r = self.run_qr('d\n11\n13\nentry.example\n'+self.uri+'\n0\n0\nq\n', code)
        self.assertIn('13. 生成小火箭透传二维码', r.stdout)
        self.assertIn('HAProxy 9443', r.stdout)
        self.assertIn('▀', r.stdout)
        self.assertNotIn(self.key_b, r.stdout+r.stderr)
        self.assertNotIn('操作失败', r.stderr)

    def test_local_qr_identical_to_primary_and_separate_from_passthrough(self):
        self.configure('3')
        metadata = self.base/'state.json'
        metadata.write_text(json.dumps(dict(json.loads(metadata.read_text()), ip='entry.example')))
        self.shell('exports >/dev/null')
        direct = (self.base/'shadowrocket-native-nodes.txt').read_text().splitlines()[0]
        self.rules()
        self.saved()
        primary = self.run_qr('', 'terminal_qr(){ cat; };haproxy_menu 14')
        self.assertIn('direct egress', primary.stdout)
        self.assertEqual(primary.stdout.splitlines()[-1], direct)
        routed = self.inspect_uri(self.run_qr('\n1\n'), 'entry.example', 9443)
        self.assertNotEqual(direct, routed)
        u = urllib.parse.urlsplit(direct)
        self.assertEqual(base64.b64decode(u.netloc).decode(), 'auto:'+self.uuid+'@entry.example:443')
        self.assertEqual(self.run_qr('', 'terminal_qr(){ cat; };haproxy_menu 14').stdout, primary.stdout)

    def test_local_qr_warns_on_global_or_custom_egress_without_switching(self):
        self.configure('1')
        self.rules()
        p = self.config/'config.json'
        cfg = json.loads(p.read_text())
        for route, warning in (({'final':'skybyte-relay'}, 'd → 10 → 4'),
                               ({'final':'skybyte-warp'}, 'd → 9'),
                               ({'final':'direct','rules':[{'action':'sniff'}]},'custom routing')):
            cfg['route'] = route
            p.write_text(json.dumps(cfg))
            result = self.run_qr('', 'terminal_qr(){ cat >/dev/null; };haproxy_menu 14')
            self.assertIn(warning, result.stdout)
            self.assertNotIn('configured for direct egress', result.stdout)

    def test_hy2_only_local_uses_its_original_qr_and_missing_node_stops(self):
        self.run_qr('', 'haproxy_menu 14', ok=False)
        self.configure('2')
        self.shell('exports >/dev/null')
        expected = (self.base/'shadowrocket-native-nodes.txt').read_text().strip()
        actual = self.run_qr('', 'terminal_qr(){ cat; };haproxy_menu 14')
        self.assertEqual(actual.stdout.splitlines()[-1], expected)

    def test_qr_encoder_failure_propagates_without_disclosing_link(self):
        self.rules()
        self.saved()
        self.configure('1')
        for item, data in ((13,'entry.example\n1\n'),(14,'')):
            result = self.run_qr(data, 'terminal_qr(){ cat >/dev/null;return 1; };haproxy_menu '+str(item), ok=False)
            self.assertNotIn(self.key_b, result.stdout+result.stderr)

    def desktop_link(self, data, command='haproxy_menu 15'):
        before = self.snapshot()
        cmd = self.prefix + 'terminal_qr(){ return 1; };' + command
        result = self.shell(cmd, input=data)
        self.assertEqual(before, self.snapshot())
        lines = result.stdout.splitlines()
        links = [line for line in lines if line.startswith(('vless://', 'hysteria2://'))]
        self.assertEqual(len(links), 1)
        uri = links[0]
        self.assertFalse(any(c.isspace() or not c.isprintable() for c in uri))
        self.assertIn('Ctrl+V', result.stdout)
        rest = result.stdout.replace(uri, '', 1) + result.stderr
        for secret in (self.node['uuid'], self.key_b, self.public, self.uuid, self.uri):
            if secret:
                self.assertNotIn(secret, rest)
        return uri

    def test_v2rayn_saved_matches_shadowrocket_and_preserves_b(self):
        self.configure('1')
        self.rules()
        self.saved()
        self.shell('exports >/dev/null')
        uri = self.desktop_link('entry.example\n\n')
        u = urllib.parse.urlsplit(uri)
        self.assertEqual(u.netloc, self.node['uuid'] + '@entry.example:9443')
        self.assertEqual(urllib.parse.unquote(u.fragment), self.rule['name'] + ' · HAProxy 9443')
        self.assertEqual(dict(urllib.parse.parse_qsl(u.query)), dict(
            encryption='none', flow='xtls-rprx-vision', security='reality', type='tcp',
            sni='node.example', fp='ios', pbk=self.key_b, sid='abcdef12'))
        mobile = self.inspect_uri(self.run_qr('entry.example\n1\n'), 'entry.example', 9443)
        self.assertEqual(warp.relay_parse(uri), warp.relay_parse(mobile))
        self.assertNotIn('landing.example', uri)
        self.assertNotIn(self.uuid, uri)

    def test_v2rayn_fresh_link_overrides_saved_credentials_for_this_export_only(self):
        self.rules()
        self.saved()
        other = '00000000-0000-4000-8000-000000000123'
        fresh = self.uri.replace(self.node['uuid'], other)
        one = self.desktop_link('entry.example\n2\n' + fresh + '\n')
        two = self.desktop_link('entry.example\n1\n')
        self.assertEqual(urllib.parse.urlsplit(one).username, other)
        self.assertEqual(urllib.parse.urlsplit(two).username, self.node['uuid'])

    def test_v2rayn_haproxy_only_native_input_ipv6_and_rule_choice(self):
        self.rules(dict(self.rule, port=7443, id='987654321abc', peer='other.example'), self.rule)
        native = warp.shadowrocket_vless(self.node['uuid'], 'landing.example', 8443, 'B',
                  dict(security='reality', sni='node.example', fp='ios', pbk=self.key_b, sid='abcdef12'))
        with_ip = '2\n2606:4700:4700::1111\n'
        for source in (native, self.uri):
            uri = self.desktop_link(with_ip + source + '\n')
            self.assertIn('@[2606:4700:4700::1111]:9443?', uri)
            self.assertEqual(warp.relay_parse(uri), dict(self.node, server='2606:4700:4700::1111', server_port=9443))
        self.assertFalse((self.base/'warp-state.json').exists())

    def test_v2rayn_menu_hides_paste_and_keeps_credentials_out_of_arguments_and_trace(self):
        self.rules()
        code = navigation.NavigationTests.mocks(self) + '''
python3(){ printf 'python %s\\n' "$*" >&2;builtin command python3 "$@"; }
LANGUAGE_CHOICE=zh_CN;set -x;main'''
        uri = self.desktop_link('d\n11\n15\nentry.example\n' + self.uri + '\n0\n0\nq\n', code)
        self.assertEqual(warp.relay_parse(uri), dict(self.node, server='entry.example', server_port=9443))
        for lang, title in [('zh_CN','生成 v2rayN'), ('en_US','Generate v2rayN')]:
            menu = self.run_qr('', 'LANGUAGE_CHOICE='+lang+';haproxy_menu --menu').stdout
            self.assertIn('15. ' + title, menu)
            self.assertRegex(menu, r'16\. .*v2rayN')

    def test_v2rayn_cancel_and_rejection_leave_no_uri(self):
        self.run_qr('', 'haproxy_menu 16', ok=False)
        self.rules()
        for data, ok in [('0\n', True), ('entry.example\n\n', True),
                         ('entry.example\n'+self.uri.replace('8443','443')+'\n', False),
                         ('entry.example\n'+self.uri+'&insecure=1\n', False)]:
            result = self.run_qr(data, 'haproxy_menu 15', ok=ok)
            self.assertNotIn(self.key_b, result.stdout + result.stderr)
            self.assertFalse(any(x.startswith('vless://') for x in result.stdout.splitlines()))

    def test_local_v2rayn_identical_to_existing_export_with_nat_and_hy2(self):
        for mode in ('3', '2'):
            self.configure(mode)
            meta = self.base/'state.json'
            meta.write_text(json.dumps(dict(json.loads(meta.read_text()), ip='local.example',
                                           export_ports={'vless': 7443, 'hysteria2': 7444})))
            self.shell('exports >/dev/null')
            expected = (self.base/'v2rayn-nodes.txt').read_text().splitlines()[0]
            uri = self.desktop_link('', 'haproxy_menu 16')
            self.assertEqual(uri, expected)
            self.assertEqual(urllib.parse.urlsplit(uri).port, 7443 if mode=='3' else 7444)
            if mode == '2':
                self.assertIn('pinSHA256=', uri)
                self.assertIn('insecure=0', uri)

    def test_local_v2rayn_reports_existing_relay_without_switching(self):
        self.configure('1')
        p = self.config/'config.json'
        config = json.loads(p.read_text())
        config['route']['final'] = 'skybyte-relay'
        p.write_text(json.dumps(config))
        r = self.run_qr('', 'haproxy_menu 16')
        self.assertIn('d → 10 → 4', r.stdout)
        self.assertIn('vless://' + self.uuid + '@', r.stdout)
