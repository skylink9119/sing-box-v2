"""Credentialed HTTP(S)/SOCKS5 relay tests. No Internet or customer account."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'src'))
import warp


class ProxyTest(unittest.TestCase):
    def setUp(self):
        tmp=tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root=Path(tmp.name)
        self.source=self.root/'source'
        self.conf=self.root/'server.json'
        self.baseline={'inbounds':[], 'outbounds':[{'type':'direct','tag':'direct'}],
                       'route':{'final':'direct'}}
        self.conf.write_text(json.dumps(self.baseline))
        self.secret=r'abc:secret%20#@\$:tail '
        self.line='proxy.example:44445:test-user:'+self.secret

    def parse(self,kind='http',line=None):
        self.source.write_text((self.line if line is None else line)+'\n',encoding='utf-8')
        return warp.proxy_import(self.source,kind)

    def test_literal_password_and_protocol(self):
        for kind in ('http','https','socks5'):
            d=self.parse(kind)
            self.assertEqual(d,warp.relay_normalize(d))
            self.assertEqual(d['password'],self.secret)
            self.assertEqual(d['username'],'test-user')
            self.assertEqual(d['server_port'],44445)
            self.assertEqual(d['type'],'socks' if kind=='socks5' else 'http')
            if kind=='https':
                self.assertEqual(d['tls'],dict(enabled=True,insecure=False,server_name='proxy.example'))
            else:self.assertNotIn('tls',d)
            if kind=='socks5':self.assertEqual((d['version'],d['network']),('5','tcp'))

    def test_addresses(self):
        for kind in ('http','https','socks5'):
            for host,expected in [('BrD.Superproxy.IO','brd.superproxy.io'),('192.0.2.1','192.0.2.1'),
                                  ('[2001:0DB8::1]','2001:db8::1')]:
                d=self.parse(kind,host+':65535:alice:p:a')
                self.assertEqual(d['server'],expected)
                self.assertEqual(warp.relay_normalize(d),d)

    def test_malformed_and_unsafe_input(self):
        for value in ('', 'example.org:0:u:p', 'bad host:1:u:p','example.org:65536:u:p',
                      'example.org:3:user','example.org:1::p','example.org:1:u:',
                      'example.org:+80:u:p','https://example.org:80:u:p',
                      'example.org:80:user:pass\nother','[::1]:1:u:\x1b[2J','[1.2.3.4]:80:u:p'):
            with self.subTest(value=value),self.assertRaises(ValueError):self.parse('http',value)
        with self.assertRaises(ValueError):self.parse('socks4')
        with self.assertRaises(ValueError):self.parse('socks5','example.org:1:u:'+'你'*86)
        d=self.parse('https')
        for change in ({'insecure':True},{'enabled':False},{'server_name':'evil.example'},
                       {'certificate_path':'/private'},{'insecure':0}):
            with self.assertRaises(ValueError):warp.relay_normalize(dict(d,tls={**d['tls'],**change}))
        for bad in (dict(d,detour='direct'),dict(self.parse('socks5'),version='4'),
                    dict(self.parse('socks5'),network='udp')):
            with self.assertRaises(ValueError):warp.relay_normalize(bad)

    def test_terminal_wrappers_and_delimiters_preserve_password(self):
        expected=self.parse()
        for text in ('  '+self.line, '\ufeff'+self.line, '\x1b[200~'+self.line+'\x1b[201~',
                     '^[[200~'+self.line+'^[[201~',self.line.replace(':','：',3),
                     'http://'+self.line, '  proxy.example : 44445 : test-user :'+self.secret):
            self.assertEqual(self.parse('http',text),expected)
        with self.assertRaises(warp.ProxyInputError):self.parse('http','\x1b[200~'+self.line)

    def test_curl_template_and_separate_password(self):
        username='brd-customer-example-zone-isp-country-us'
        template=r'curl --proxy brd.superproxy.io:44445 --proxy-user '+username+r':[replace with password] "https\://geo.brdtest.com/welcome.txt?product=isp&method=native"'
        pw=self.root/'password'
        pw.write_text(self.secret+'\n')
        expected=self.parse('http','brd.superproxy.io:44445:'+username+':'+self.secret)
        for protocol,text in [('http',template),('bright',username),
                              ('http','brd.superproxy.io:44445:'+username),
                              ('http','brd.superproxy.io:44445:'+username+':')]:
            with self.assertRaises(warp.ProxyNeedsPassword):self.parse(protocol,text)
            self.assertEqual(warp.proxy_import(self.source,protocol,pw),expected)
        with self.assertRaises(warp.ProxyInputError):self.parse('bright','proxy.example:123:other:secret')

    def test_curl_is_data_and_ignores_target(self):
        for kind in ('http','https','socks5'):
            expected=self.parse(kind)
            text="curl -i -x "+kind+"://proxy.example:44445 -U 'test-user:"+self.secret+"' https://example.org"
            with patch.object(warp.subprocess,'run',side_effect=AssertionError('must not execute curl')):
                self.assertEqual(self.parse(kind,text),expected)
        literal='$(touch-NOT-A-COMMAND):$HOME'
        self.assertEqual(self.parse('http',"curl --proxy=proxy.example:81 --proxy-user='u:"+literal+"'")['password'],literal)
        for text in ('curl --proxy proxy.example:80', 'curl -x x:1 -x y:2 -U u:secret',
                     'curl -x https://x:1 -U u:secret', 'curl -x x:1 -U "unclosed',
                     'curl -x x:1 -U u:p ; echo hello','curl -x x:1 -U u:p --config /tmp/file'):
            with self.assertRaises(warp.ProxyInputError):self.parse('http',text)

    def test_specific_errors_do_not_print_credentials(self):
        def command(out):
            return subprocess.run([sys.executable,str(ROOT/'src/warp.py'),str(self.root),str(self.conf),
                                   'sing-box','relay_proxy',str(self.source),str(out),'http'],
                                  capture_output=True,timeout=10)
        for line,reason in [('bad host:443:user:privatevalue',b'hostname'),
                            ('proxy.example:99999:user:privatevalue',b'port'),
                            ('proxy.example:80::privatevalue',b'username'),
                            ('privatevalue',b'host:port')]:
            self.source.write_text(line)
            result=command(self.root/'profile')
            self.assertEqual(result.returncode,4)
            self.assertIn(reason,result.stderr)
            self.assertNotIn(b'privatevalue',result.stderr+result.stdout)
        self.source.write_text(self.line)
        result=command(self.root/'missing'/'profile')
        self.assertEqual(result.returncode,1)
        self.assertIn(b'I/O failed',result.stderr)
        self.assertNotIn(b'abc:secret',result.stderr+result.stdout)

    def test_route_modes_and_restore(self):
        for kind in ('http','https','socks5'):
            d=self.parse(kind)
            with patch.object(warp.subprocess,'run',return_value=subprocess.CompletedProcess([],0)):
                def apply(mode):
                    warp.switch(self.root,self.conf,'sing-box',mode,44445,True,['example.org'],d)
                    return json.loads(self.conf.read_text())
                cfg=apply('global')
                self.assertFalse(warp.read_state(self.root)['udp'])
                self.assertEqual(cfg['route']['final'],'skybyte-relay')
                self.assertEqual(cfg['route']['rules'],[{'network':'udp','action':'reject'}])
                cfg=apply('restricted')
                self.assertEqual(cfg['route']['final'],'direct')
                self.assertEqual(cfg['route']['rules'][1],dict(network='udp',domain_suffix=['example.org'],action='reject'))
                self.assertEqual(cfg['route']['rules'][2]['outbound'],'skybyte-relay')
                self.assertEqual(apply('direct'),self.baseline)

    def test_invalid_candidate_keeps_current_config(self):
        before=self.conf.read_bytes()
        with patch.object(warp.subprocess,'run',return_value=subprocess.CompletedProcess([],1)):
            with self.assertRaises(ValueError):
                warp.switch(self.root,self.conf,'sing-box','global',44445,False,['example.org'],self.parse())
        self.assertEqual(self.conf.read_bytes(),before)
        self.assertIsNone(warp.read_state(self.root))

    def test_status_and_forget(self):
        def cli(*args):
            return subprocess.run([sys.executable,str(ROOT/'src/warp.py'),str(self.root),str(self.conf),
                                   'sing-box',*args],capture_output=True,text=True,timeout=10)
        for kind in ('http','https','socks5'):
            d=self.parse(kind)
            with patch.object(warp.subprocess,'run',return_value=subprocess.CompletedProcess([],0)):
                warp.switch(self.root,self.conf,'sing-box','global',44445,False,['example.org'],d)
            for lang in ('zh_CN','en_US'):
                r=cli('relay_status',lang)
                self.assertEqual(r.returncode,0,r.stderr)
                self.assertIn(kind.upper(),r.stdout)
                self.assertNotIn('test-user',r.stdout+r.stderr)
                self.assertNotIn('abc:secret',r.stdout+r.stderr)
            self.assertNotEqual(cli('relay_forget').returncode,0)
            with patch.object(warp.subprocess,'run',return_value=subprocess.CompletedProcess([],0)):
                warp.switch(self.root,self.conf,'sing-box','direct',44445,False,['example.org'],d)
            self.assertEqual(cli('relay_forget').returncode,0)
            self.assertNotIn('relay',warp.read_state(self.root))

    @unittest.skipUnless(shutil.which('bash') and shutil.which('python3'),'bash and python3 required')
    def test_real_menu_prepare_cancel_and_cleanup(self):
        code='''
source "$1"
BASE=.
LANGUAGE_CHOICE=zh_CN
check_owned(){ :; }
warp_guard(){ :; }
relay_switch(){ cp "$2" selected.json; printf 'mode=%s domains=%s\\n' "$1" "$3"; }
relay_menu 7
'''
        def menu(data,ok=True):
            p=subprocess.run(['bash','-c',code,'menu',(ROOT/'singbox-v2.sh').as_posix()],cwd=self.root,
                             input=data.encode(),capture_output=True,timeout=15)
            self.assertEqual(p.returncode==0,ok,(p.stdout+p.stderr).decode())
            self.assertNotIn(b'abc:secret',p.stdout+p.stderr)
            self.assertFalse(list(self.root.glob('relay-import.*')))
            return p.stdout.decode()
        out=self.root/'selected.json'
        menu('0\n')
        menu('1\n'+self.line+'\n0\n')
        menu('2\n'+self.line+'\n1\nn\n')
        menu('1\nbad:abc:secret\n',False)
        menu('4\nbrd-customer-example-zone-isp\n\n')
        menu('1\nbad:abc:secret\n\n')
        self.assertFalse(out.exists())
        name='brd-customer-example-zone-isp'
        for data in ['4\n'+name,
                     '1\nbad:abc:secret\nbrd.superproxy.io:44445:'+name,
                     '1\ncurl --proxy brd.superproxy.io:44445 --proxy-user '+name+':[replace with password] https://example.org']:
            log=menu(data+'\n'+self.secret+'\n1\ny\n')
            self.assertNotIn(name,log)
            self.assertIn('brd.superproxy.io:44445',log)
            self.assertEqual(warp.relay_profile(out),self.parse('http','brd.superproxy.io:44445:'+name+':'+self.secret))
            out.unlink()
        for choice,kind in enumerate(('http','https','socks5'),1):
            log=menu(str(choice)+'\n'+self.line+'\n2\nexample.org\ny\n')
            self.assertIn('mode=restricted domains=example.org',log)
            self.assertEqual(warp.relay_profile(out),self.parse(kind))
            if os.name=='posix':self.assertEqual(out.stat().st_mode & 0o077,0)
            out.unlink()


if __name__=='__main__':unittest.main()
