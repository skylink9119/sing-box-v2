"""Exercise the interactive updater without touching host services or GitHub."""
import hashlib
import json
import tarfile
import unittest

import test_manager as manager


class CoreTransferTests(unittest.TestCase):
    script = manager.ManagerTest.script
    shell = manager.ManagerTest.shell

    def setUp(self):
        manager.ManagerTest.setUp(self)
        self.bin.write_text('#!/bin/sh\necho "sing-box version 1.14.9"\n')
        self.old = self.bin.read_bytes()
        (self.config/'config.json').write_text('{"inbounds":[{"type":"vless"}]}')
        (self.base/'state.json').write_text('{}')
        self.payload = self.root/'new'
        self.payload.write_text('#!/bin/sh\necho "sing-box version 1.14.10"\n')
        name = 'sing-box-1.14.10-linux-amd64'
        archive = self.base/'core.tar.gz'
        with tarfile.open(archive, 'w:gz') as tar:
            tar.add(self.payload, arcname=name+'/sing-box')
        digest = hashlib.sha256(archive.read_bytes()).hexdigest()
        self.release = self.base/'release.json'
        self.release.write_text(json.dumps({
            'tag_name': 'v1.14.10', 'draft': False, 'prerelease': False,
            'assets': [{'name': name+'.tar.gz', 'digest': 'sha256:'+digest}],
        }))
        self.events = self.base/'events'
        self.scratch = self.base/'temp'
        self.scratch.mkdir()

    mocks = r'''
export TMPDIR="$BASE/temp"
uname(){ echo x86_64; }
systemctl(){ echo "service $*" >> "$BASE/events"; }
service_healthy(){ :; }
curl(){
 echo "$*" >> "$BASE/events"
 case "$*" in
  */releases/latest) cat "$BASE/release.json";;
  */releases/tags/*) return 22;;
  *.tar.gz*)
   local out=${@: -1}
   case "$outcome" in
    timeout) echo partial >"$out"; return 28;;
    retry) if [[ " $* " != *" -4 "* ]];then echo partial >"$out";return 28;fi;;
    forbidden) return 22;;
    corrupt) echo corrupted >"$out";return 0;;
   esac
   [[ ! -e $out ]] || return 23
   cp "$BASE/core.tar.gz" "$out";;
  *) return 1;;
 esac
}
'''

    def check_cleanup(self):
        self.assertFalse(list(self.scratch.iterdir()))
        self.assertFalse(list(self.root.glob('.skybyte-core.*')))

    def test_latest_reuses_manifest_retries_partial_transfer_then_switches(self):
        r = self.shell(self.mocks+'outcome=retry;core_versions 2', input='y\n')
        events = self.events.read_text()
        self.assertEqual(events.count('/releases/latest'), 1)
        self.assertNotIn('/releases/tags/', events)
        self.assertEqual(events.count('/releases/download/'), 2)
        self.assertEqual(events.count(' -4 '), 1)
        self.assertIn('--speed-limit 1024 --speed-time 15', events)
        self.assertIn('--max-time 180', events)
        self.assertIn('IPv4', r.stderr)
        self.assertIn('Verifying SHA-256', r.stderr)
        self.assertIn('Backing up', r.stdout)
        self.assertIn('service restart sing-box', events)
        self.assertEqual(self.bin.read_bytes(), self.payload.read_bytes())
        self.assertEqual(next(self.backups.glob('*/sing-box.bin')).read_bytes(), self.old)
        self.check_cleanup()

    def test_interrupted_or_corrupt_download_never_switches(self):
        for mode, attempts in [('timeout', 2), ('forbidden', 1), ('corrupt', 1)]:
            with self.subTest(mode=mode):
                self.events.write_text('')
                r = self.shell(self.mocks+'LANGUAGE_CHOICE=zh_CN;outcome='+mode+';core_versions 2',
                               input='y\n', ok=False)
                self.assertNotEqual(r.returncode, 0)
                self.assertIn('正在下载', r.stderr)
                self.assertIn('原内核和配置未更改', r.stderr)
                events = self.events.read_text()
                self.assertEqual(events.count('/releases/download/'), attempts)
                self.assertNotIn('service ', events)
                self.assertEqual(self.bin.read_bytes(), self.old)
                self.assertFalse(list(self.backups.iterdir()))
                self.check_cleanup()

    def test_stalled_config_check_aborts_before_backup(self):
        r = self.shell(self.mocks+'''timeout(){ echo "$*" >> "$BASE/events";return 124; }
outcome=success;core_versions 2''', input='y\n', ok=False)
        self.assertNotEqual(r.returncode, 0)
        self.assertIn('timed out (124)', r.stderr)
        self.assertIn('-k 5 30 ', self.events.read_text())
        self.assertNotIn('service ', self.events.read_text())
        self.assertEqual(self.bin.read_bytes(), self.old)
        self.assertFalse(list(self.backups.iterdir()))
        self.check_cleanup()

    def test_cancel_cleans_metadata_and_skips_download(self):
        self.shell(self.mocks+'outcome=success;core_versions 2', input='n\n')
        self.assertNotIn('/releases/download/', self.events.read_text())
        self.assertEqual(self.bin.read_bytes(), self.old)
        self.check_cleanup()
