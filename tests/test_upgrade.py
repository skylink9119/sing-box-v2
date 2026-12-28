"""Migration leaves old records untouched and protects active helper services."""
import subprocess
import unittest
import test_manager as manager


class UpgradeTests(unittest.TestCase):
    setUp=manager.ManagerTest.setUp
    script=manager.ManagerTest.script
    shell=manager.ManagerTest.shell
    configure=manager.ManagerTest.configure

    def test_old_service_must_be_inactive_and_disabled(self):
        unit=self.root/'systemd/skybyte-users.service'
        unit.write_text('legacy')
        for boot,status in [('enabled','inactive'),('disabled','active'),('unknown','unknown'),('disabled','inactive')]:
            code='systemctl(){ if [[ $1 == is-enabled ]];then echo '+boot+';else echo '+status+';fi;return 1; };upgrade_guard "$SYSTEMD_DIR"'
            self.assertEqual(self.shell(code,ok=False).returncode==0,(boot,status)==('disabled','inactive'))
            self.assertEqual(unit.read_text(),'legacy')

    def test_legacy_ledger_not_loaded_or_copied(self):
        self.configure('2')
        record=self.base/'users.json'
        record.write_text('unrelated')
        self.shell('systemctl(){ return 1; };configuration_apply address node.example')
        self.assertEqual(record.read_text(),'unrelated')
        self.assertTrue(list(self.backups.iterdir()))
        self.assertFalse(list(self.backups.rglob('users.json')))

    def test_removed_command_rejected_before_bootstrap(self):
        r=subprocess.run([manager.BASH,str(manager.ROOT/'singbox-v2.sh'),'--users-watch'],capture_output=True,timeout=5)
        self.assertEqual(r.returncode,2)
        self.assertNotIn(b'SKYBYTE Manager v',r.stdout)

    def test_helper_preserves_unrelated_files(self):
        target=self.root/'manager-command'
        target.write_text('unrelated')
        self.assertNotEqual(self.shell('install_service_manager',ok=False).returncode,0)
        self.assertEqual(target.read_text(),'unrelated')

    def test_token_menu_preserves_foreign_executable_and_rejects_cancelled_issue(self):
        self.configure('2')
        self.shell('online_engine init node.example 8443 cert key')
        state=self.base/'subscriptions.json'
        before=state.read_bytes()
        self.shell('online_token',input='1\nn\n')
        self.assertEqual(before,state.read_bytes())
        target=self.root/'manager-command'
        target.write_text('foreign')
        self.assertNotEqual(self.shell('online_token',input='1\ny\n',ok=False).returncode,0)
        self.assertEqual(before,state.read_bytes())
        self.assertEqual(target.read_text(),'foreign')
        target.unlink()
        result=self.shell('systemctl(){ return 1; };online_token',input='1\ny\n')
        self.assertEqual(result.stdout.count('https://node.example:8443/s/'),4)
        self.assertEqual(target.read_bytes(),(manager.ROOT/'singbox-v2.sh').read_bytes())
        self.shell('online_token',input='3\ny\n')
        self.assertNotEqual(self.shell('online_token',input='2\n',ok=False).returncode,0)

    def test_failed_route_validation_does_not_restart_running_services(self):
        self.configure('2')
        for action in ('warp_switch restricted 40000 false example.com','relay_switch global fixture'):
            result=self.shell('''warp_loopback(){ :; };warp_verify(){ :; };relay_verify(){ :; }
backup(){ echo snapshot; };warp_guard(){ :; };argo_guard(){ :; }
systemctl(){ echo "$*"; };warp_engine(){ echo "REJECT $1";return 1; }
'''+action,ok=False)
            self.assertNotEqual(result.returncode,0)
            self.assertIn('REJECT',result.stdout)
            self.assertNotIn('restart',result.stdout)
