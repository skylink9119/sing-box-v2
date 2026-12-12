"""Fault injection against private directories only. Never start system services."""
import hashlib
import json
from pathlib import Path
import shlex
import unittest

import test_manager as manager
import test_shortcut_packages as packages


class RecoveryTest(unittest.TestCase):
    setUp = manager.ManagerTest.setUp
    shell = manager.ManagerTest.shell
    script = manager.ManagerTest.script
    configure = manager.ManagerTest.configure
    prepare_uninstall = manager.ManagerTest.prepare_uninstall
    source_files = packages.ShortcutPackagesTest.source_files

    def test_bootstrap_digest_both_languages(self):
        digest = hashlib.sha256((manager.ROOT / 'bootstrap.sh').read_bytes()).hexdigest()
        for file in ('README.md', 'README_EN.md'):
            text = (manager.ROOT / file).read_text().split('<!-- SKYBYTE_INSTALL_COMMAND_START -->')[1].split('```bash')[1].split('```')[0]
            self.assertIn(digest, text)
            self.assertIn('/v' + manager.VERSION + '/bootstrap.sh', text)
            self.assertIn("--proto-redir '=https'", text)

    def test_apt_failed_refresh_or_install_restores_both_formats(self):
        legacy = 'deb https://deb.debian.org/debian bullseye main\n'
        stanza = 'Types: deb\nURIs: https://deb.debian.org/debian\nSuites: bullseye\nComponents: main\n'
        apt = self.source_files(legacy=legacy, deb822=stanza)
        for condition in ('return 100', '[[ $1 != install ]]'):
            result = self.shell('apt-get(){ '+condition+'; };apt_install curl', ok=False)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn('reverted', result.stdout)
            self.assertEqual((apt/'sources.list').read_text(), legacy)
            self.assertEqual((apt/'sources.list.d/debian.sources').read_text(), stanza)

    def test_apt_partial_conversion_rolls_back(self):
        legacy = 'deb https://deb.debian.org/debian bullseye main\n'
        apt = self.source_files(legacy=legacy)
        second = apt/'sources.list.d'/'second.list'
        second.write_text(legacy)
        r = self.shell('mv(){ if [[ ${*: -1} == */second.list && $3 != *rollback* ]];then return 1;fi;command mv "$@"; };apt_prepare_archive',ok=False)
        self.assertNotEqual(r.returncode, 0)
        self.assertEqual((apt/'sources.list').read_text(),legacy)
        self.assertEqual(second.read_text(),legacy)

    def test_remove_manager_without_nodes_and_with_dependency(self):
        self.shell('manager_shortcut_install')
        unit = self.root/'systemd/managed.service'
        unit.write_text('ExecStart=/bin/bash '+str(self.root/'manager-lib')+' --worker')
        result = self.shell('need_root(){ :; };uninstall_select',input='1\ny\n',ok=False)
        self.assertNotEqual(result.returncode,0)
        self.assertIn('managed.service', result.stderr)
        self.assertTrue((self.root/'manager-lib').is_file())
        unit.unlink()
        self.shell('need_root(){ :; };uninstall_select',input='1\ny\n')
        self.assertFalse((self.root/'manager-lib').exists())
        self.assertFalse((self.root/'sb-command').exists())

    def test_remove_services_keeps_manager_and_private_snapshot(self):
        self.prepare_uninstall()
        self.shell('manager_shortcut_install; need_root(){ :; }; systemctl(){ :; };uninstall_select',input='2\ny\n')
        self.assertFalse((self.base/'state.json').exists())
        self.assertTrue((self.root/'manager-lib').exists())
        self.assertTrue((self.root/'sb-command').exists())
        d = json.loads(next(self.backups.glob('*/backup-manifest.json')).read_text())
        self.assertEqual(d['kind'],'uninstall')
        self.assertEqual(d['manager_version'],manager.VERSION)

    def test_uninstall_late_error_restores_removed_files_and_service(self):
        self.prepare_uninstall()
        before = {p:p.read_bytes() for p in [self.bin,self.config/'config.json',self.base/'state.json',self.root/'systemd/sing-box.service']}
        r = self.shell('''need_root(){ :; }
systemctl(){ echo "$*" >> "$BASE/events"; }
remove_owned_manager(){ return 1; }
uninstall_select''',input='3\ny\n',ok=False)
        self.assertNotEqual(r.returncode,0)
        self.assertIn('interrupted at: manager',r.stderr)
        for f, content in before.items():
            self.assertEqual(f.read_bytes(),content)
        self.assertIn('start sing-box.service',(self.base/'events').read_text())
        self.assertFalse(list(self.base.glob('.uninstall.*')))

    def test_uninstall_failed_resume_preserves_private_journal(self):
        self.prepare_uninstall()
        r = self.shell('''need_root(){ :; }
systemctl(){ [[ $1 != start ]]; }
remove_owned_manager(){ return 1; }
uninstall_manager''',input='y\n',ok=False)
        self.assertNotEqual(r.returncode,0)
        self.assertIn('Rollback may be incomplete',r.stderr)
        journal = next(self.base.glob('.uninstall.*'))
        self.assertTrue((journal/'inventory.json').is_file())
        self.assertEqual(journal.stat().st_mode & 0o777,0o700)

    def test_failed_update_resume_reports_service_and_preserves_old_file(self):
        old = (manager.ROOT/'singbox-v2.sh').read_bytes()
        (self.root/'manager-lib').write_bytes(old)
        (self.base/'subscriptions.json').write_text('{}')
        r = self.shell('''online_guard(){ :; };users_guard(){ :; };argo_guard(){ :; }
systemctl(){ echo "$*" >> "$BASE/calls"; [[ $1 != start ]]; }
printf 'echo 9.0.0\\n' > "$BASE/candidate"
manager_update_apply "$BASE/candidate" 9.0.0 "$BASE/snap"''',ok=False)
        self.assertNotEqual(r.returncode,0)
        self.assertIn('rollback incomplete',r.stderr)
        self.assertIn('skybyte-subscriptions.service',r.stderr)
        self.assertEqual((self.root/'manager-lib').read_bytes(),old)
        self.assertEqual((self.base/'calls').read_text().count('start skybyte-subscriptions.service'),2)
        self.assertFalse((self.base/'snap/.skybyte-update.json').exists())

    def test_history_retention_skips_foreign_changed_incomplete_and_legacy(self):
        root = self.base/'manager-backups'
        root.mkdir()
        folders = [root/('20261212-123456-'+str(i)) for i in range(5)]
        for d in folders:
            d.mkdir()
            (d/'manager-lib').write_text('original')
        for d in folders[1:]:
            self.shell('manager_history complete '+shlex.quote(str(d)))
        (folders[1]/'foreign').touch()
        (folders[2]/'manager-lib').write_text('modified')
        self.shell('backup_tools 7',input='1\nn\n')
        self.assertTrue(folders[3].exists())
        self.shell('backup_tools 7',input='1\ny\n')
        self.assertEqual([d.exists() for d in folders],[True,True,True,False,True])
        self.assertEqual((root/'.keep').read_text(),'1')

    def test_backup_metadata_and_redacted_preview(self):
        self.configure('2')
        snap = Path(self.shell('backup manual').stdout.strip())
        self.shell('backup_engine reseal '+shlex.quote(str(snap)))
        self.assertIn('manual',self.shell('backup_tools 1').stdout)
        config = self.config/'config.json'
        parsed = json.loads(config.read_text())
        parsed['log'] = {'level':'private-marker'}
        config.write_text(json.dumps(parsed))
        out = self.shell('backup_engine summary '+shlex.quote(str(snap))).stdout
        self.assertIn('Changed: log',out)
        for secret in ('private-marker', self.password, self.uuid):
            self.assertNotIn(secret,out)
