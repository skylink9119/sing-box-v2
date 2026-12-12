"""Use temporary unit files, fake systemd and offline release metadata."""
import json
import shlex
import unittest
import test_manager as manager

MOCK = r'''
need_root(){ :; }
flock(){ :; }
LOCK=$BASE/job.lock
systemctl(){ echo "$*" >> "$BASE/events"; return 0; }
curl(){ echo unexpected-network >> "$BASE/events"; return 1; }
'''


class ScheduleTests(unittest.TestCase):
    script = manager.ManagerTest.script
    shell = manager.ManagerTest.shell
    configure = manager.ManagerTest.configure

    def setUp(self):
        manager.ManagerTest.setUp(self)
        self.units = self.root/'systemd'
        self.shell(MOCK+'manager_shortcut_install')

    def deploy(self):
        self.configure('2')
        self.bin.write_text('#!/bin/sh\necho "sing-box version 1.9.4"\n')
        self.shell(MOCK+'setup_service')

    def timer(self, task):
        return self.units/('skybyte-'+task+'.timer')

    def test_choices_and_defaults(self):
        for n,action in [(8,'debian_security_update'),(9,'manager_schedule'),(10,'core_schedule')]:
            result=self.shell('sub_menu 5; echo "$MAIN_ACTION"',input=str(n)+'\n')
            self.assertEqual(result.stdout.splitlines()[-1],action)
        self.shell(MOCK+'manager_schedule 2',input='\nn\n')
        self.shell(MOCK+'core_schedule 3',input='24:00\ny\n',ok=False)
        self.assertFalse(list(self.units.iterdir()))
        self.assertFalse((self.base/'events').exists())

    def test_timers_are_independent_and_do_not_run_at_enable(self):
        self.deploy()
        self.shell(MOCK+'manager_schedule 2;core_schedule 3;retire_auto_update',input='\ny\n02:35\ny\n')
        manager_timer=self.timer('manager-check').read_text()
        core_timer=self.timer('core-update').read_text()
        self.assertIn('OnCalendar=*-*-* 09:00:00',manager_timer)
        self.assertIn('Persistent=true',manager_timer)
        self.assertIn('OnCalendar=Mon *-*-* 02:35:00',core_timer)
        self.assertIn('Persistent=false',core_timer)
        self.assertIn('--scheduled-core-update',self.timer('core-update').with_suffix('.service').read_text())
        self.assertNotIn('restart',(self.base/'events').read_text())
        self.assertFalse(list(self.backups.iterdir()))
        self.shell(MOCK+'core_schedule 4',input='y\n')
        self.assertFalse(self.timer('core-update').exists())
        self.assertEqual(self.timer('manager-check').read_text(),manager_timer)

    def test_manager_check_is_notify_only_and_cache_has_no_network(self):
        self.shell(MOCK+'manager_schedule 3',input='\ny\n')
        before=(self.root/'manager-lib').read_bytes()
        r=self.shell(MOCK+'''manager_latest(){ echo 3.10.1; }
scheduled_entry manager-check''')
        self.assertIn('3.10.1',r.stdout)
        self.assertIn('f → 4',self.shell(MOCK+'schedule_status manager-check banner').stdout)
        self.assertEqual(self.shell(MOCK+'MANAGER_VERSION=3.10.1; schedule_status manager-check banner').stdout,'')
        self.assertEqual(before,(self.root/'manager-lib').read_bytes())
        self.assertNotIn('restart',(self.base/'events').read_text())
        self.assertNotIn('unexpected-network',(self.base/'events').read_text())

    def test_foreign_unit_and_modified_timer_are_kept(self):
        timer=self.timer('manager-check')
        timer.write_text('foreign')
        self.assertNotEqual(self.shell(MOCK+'manager_schedule 2',input='\ny\n',ok=False).returncode,0)
        self.assertEqual(timer.read_text(),'foreign')
        timer.unlink()
        self.shell(MOCK+'manager_schedule 2',input='\ny\n')
        timer.write_text(timer.read_text()+'Changed=yes\n')
        self.assertNotEqual(self.shell(MOCK+'manager_schedule 4',input='y\n',ok=False).returncode,0)
        self.assertIn('Changed=yes',timer.read_text())

    def test_enable_failure_restores_previous_schedule(self):
        self.shell(MOCK+'manager_schedule 2',input='\ny\n')
        before=self.timer('manager-check').read_text()
        result=self.shell(MOCK+'''systemctl(){ [[ $1 != enable || ${2:-} != --now ]]; }
manager_schedule 3''',input='\ny\n',ok=False)
        self.assertNotEqual(result.returncode,0)
        self.assertEqual(self.timer('manager-check').read_text(),before)

    def test_preview_does_not_apply_or_back_up(self):
        self.deploy()
        result=self.shell(MOCK+'latest(){ echo 1.10.0; };core_schedule 1')
        self.assertIn('1.10.0',result.stdout)
        self.assertFalse(list(self.backups.iterdir()))
        self.assertNotIn('restart',(self.base/'events').read_text())

    def test_skip_busy_disabled_inactive_and_unmanaged(self):
        self.deploy()
        self.shell(MOCK+'core_schedule 3',input='\ny\n')
        for mocks in ['flock(){ return 1; }', 'systemctl(){ [[ $1 != is-enabled ]]; }',
                      'systemctl(){ [[ $1 != is-active ]]; }']:
            self.shell(MOCK+mocks+'; scheduled_entry core-update')
        (self.units/'sing-box.service').write_text('foreign')
        self.assertNotEqual(self.shell(MOCK+'scheduled_entry core-update',ok=False).returncode,0)
        self.assertNotIn('unexpected-network',(self.base/'events').read_text())

    def test_never_downgrade_cross_major_or_install_preview_versions(self):
        self.deploy()
        for version in ('1.9.4','1.8.0','2.0.0','1.14.0-beta.1','xyz'):
            result=self.shell(MOCK+'latest(){ echo '+shlex.quote(version)+'; };schedule_check core-update timer',ok=False)
            self.assertEqual(result.returncode==0,version in ('1.9.4','1.8.0','2.0.0'))
        self.assertFalse(list(self.backups.iterdir()))
        self.assertNotIn('unexpected-network',(self.base/'events').read_text())

    def candidate(self,version='1.10.2'):
        return MOCK + r'''
latest(){ echo 1.10.2; }
download_binary(){
 printf '%s\n' '#!/bin/sh' 'echo "sing-box version VERSION"' > "$2"
 chmod 755 "$2"
}
service_healthy(){ :; }
'''.replace('VERSION',version)

    def test_upgrade_validates_installed_version_and_creates_backup(self):
        self.deploy()
        self.shell(MOCK+'core_schedule 2',input='\ny\n')
        old=self.bin.read_bytes()
        self.shell(self.candidate()+'scheduled_entry core-update')
        self.assertEqual(next(self.backups.glob('*/sing-box.bin')).read_bytes(),old)
        self.assertIn('1.10.2',self.bin.read_text())
        self.assertEqual(json.loads((self.base/'core-version.json').read_text())['version'],'1.10.2')
        self.assertIn('updated',(self.base/'skybyte-core-update.status').read_text())
        self.shell(self.candidate()+'scheduled_entry core-update')
        self.assertEqual(len(list(self.backups.iterdir())),1)

    def test_restart_failure_restores_binary_and_reports_result(self):
        self.deploy()
        old=self.bin.read_bytes()
        r=self.shell(self.candidate()+'''service_healthy(){ grep -q '1.9.4' "$BIN"; }
schedule_check core-update timer''',ok=False)
        self.assertNotEqual(r.returncode,0)
        self.assertIn('Previous binary',r.stderr)
        self.assertEqual(self.bin.read_bytes(),old)
        self.assertEqual((self.base/'events').read_text().count('restart sing-box.service'),2)
        self.assertIn('failed',(self.base/'skybyte-core-update.status').read_text())
        self.assertFalse((self.base/'core-version.json').exists())
        self.assertFalse(list(self.root.glob('.skybyte-core.*')))

    def test_wrong_version_or_backup_error_keeps_binary(self):
        self.deploy()
        old=self.bin.read_bytes()
        for setup in [self.candidate('1.8.1'),self.candidate()+'backup(){ return 1; };']:
            result=self.shell(setup+'schedule_check core-update timer',ok=False)
            self.assertNotEqual(result.returncode,0)
            self.assertEqual(self.bin.read_bytes(),old)
        self.assertNotIn('restart',(self.base/'events').read_text())

    def test_uninstall_removes_only_related_timers(self):
        self.deploy()
        self.shell(MOCK+'manager_schedule 3;core_schedule 3;uninstall_manager services',input='\ny\n\ny\ny\n')
        self.assertTrue(self.timer('manager-check').exists())
        self.assertFalse(self.timer('core-update').exists())
        self.shell(MOCK+'uninstall_manager manager',input='y\n')
        self.assertFalse(self.timer('manager-check').exists())
        self.assertFalse((self.root/'manager-lib').exists())

    def test_menu_navigation_and_notification(self):
        result=self.shell(MOCK+'''startup_info(){ :; };users_summary(){ :; }
manager_latest(){ echo 3.12.1; }
main''',input='f\n9\n1\n0\n0\nf\n10\n0\n0\nq\n')
        self.assertIn('Manager v3.12.1 available',result.stdout)
        self.assertIn('No catch-up runs',result.stdout)
        self.assertFalse(list(self.units.iterdir()))

    def test_missing_stability_flag_is_not_trusted(self):
        release={'tag_name':'v3.4.0','assets':[{'name':'singbox-v2.sh','digest':'sha256:'+'f'*64}]}
        result=self.shell(MOCK+'curl(){ echo '+shlex.quote(json.dumps(release))+' > "${*: -1}"; };manager_schedule 1',ok=False)
        self.assertNotEqual(result.returncode,0)
        self.assertIn('failed',(self.base/'skybyte-manager-check.status').read_text())

    def test_commit_failure_restores_scheduler_with_deployment(self):
        self.deploy()
        self.shell(MOCK+'core_schedule 2',input='\ny\n')
        before=self.timer('core-update').read_text()
        r=self.shell(MOCK+'remove_owned_manager(){ return 1; };uninstall_manager full',input='y\n',ok=False)
        self.assertNotEqual(r.returncode,0)
        self.assertEqual(before,self.timer('core-update').read_text())
        self.assertTrue(self.timer('core-update').with_suffix('.service').exists())
        self.assertIn('start skybyte-core-update.timer',(self.base/'events').read_text())

    def test_failed_service_restarted_again_after_rollback(self):
        self.deploy()
        (self.units/'skybyte-argo-node.service').write_text('test')
        old=self.bin.read_bytes()
        r=self.shell(self.candidate()+'''systemctl(){
 echo "$*" >> "$BASE/events"
 if [[ $1 == restart && $2 == skybyte-argo-node.service ]];then grep -q 1.9.4 "$BIN";fi
}
schedule_check core-update timer''',ok=False)
        self.assertNotEqual(r.returncode,0)
        self.assertEqual(self.bin.read_bytes(),old)
        self.assertEqual((self.base/'events').read_text().count('restart skybyte-argo-node.service'),2)
