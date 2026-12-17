"""Offline QR paths should never disclose URIs to processes or package managers."""
import hashlib
import unittest

import test_manager as manager


class OfflineQrTests(unittest.TestCase):
    setUp = manager.ManagerTest.setUp
    script = manager.ManagerTest.script
    shell = manager.ManagerTest.shell
    configure = manager.ManagerTest.configure
    exported = manager.ManagerTest.exported

    offline = """
unset NO_COLOR
command(){ if [[ $* == '-v qrencode' ]];then return 1;fi;builtin command "$@"; }
unexpected(){ echo "$*" >> "$BASE/unexpected";return 1; }
apt_install(){ unexpected apt; }
apt-get(){ unexpected apt-get; }
curl(){ unexpected network; }
python3(){ if [[ $* == *secret* ]];then unexpected argv;return 1;fi;builtin command python3 "$@"; }
"""

    def test_embedded_encoder_has_stable_output_and_no_external_calls(self):
        result = self.shell(self.offline+'terminal_qr', input='offline-check')
        self.assertEqual(hashlib.sha256(result.stdout.encode()).hexdigest(),
                         '9b1354c87aaa9e49ed3455aa5aae3abb515cabed1d4402e416a0fd94a251b9a7')
        self.assertFalse((self.base/'unexpected').exists())

    def test_plain_output_and_invalid_payloads(self):
        payload='vless://secret@example.invalid:443#测试'
        result=self.shell(self.offline+'NO_COLOR=1 terminal_qr', input=payload)
        self.assertNotIn('secret',result.stdout+result.stderr)
        self.assertNotIn('\x1b',result.stdout)
        self.assertIn('▀',result.stdout)
        for bad in ('', 'secret'*500):
            result=self.shell(self.offline+'terminal_qr', input=bad, ok=False)
            self.assertNotEqual(result.returncode,0)
            self.assertNotIn('secret',result.stderr+result.stdout)
        self.assertFalse((self.base/'unexpected').exists())

    def test_setup_and_node_outputs_without_apt(self):
        self.exported('3')
        result=self.shell(self.offline+'''need_root(){ :; };deployment_hopping(){ :; }
deployment_apply_selected 0 0 1''')
        self.assertIn('Offline QR codes ready',result.stdout)
        self.assertNotIn('▀',result.stdout)
        result=self.shell(self.offline+'shadowrocket_qr --reuse')
        self.assertIn('▀',result.stdout)
        self.assertNotIn(self.password,result.stdout)
        user=self.base/'users'/'sample'
        user.mkdir(parents=True,exist_ok=True)
        xhttp=self.base/'xhttp'
        xhttp.mkdir(exist_ok=True)
        (user/'shadowrocket-native-nodes.txt').write_text('vless://secret@example.invalid:443#User\n')
        (xhttp/'nodes.txt').write_text('vless://secret@example.invalid:443?type=xhttp\n')
        for action in ('check_owned(){ :; };users_qr sample --reuse',
                       'xhttp_backend(){ [[ $1 == guard ]]; };xhttp_command qr'):
            result=self.shell(self.offline+action)
            self.assertIn('▀',result.stdout)
            self.assertNotIn('secret',result.stdout+result.stderr)
        self.assertFalse((self.base/'unexpected').exists())
