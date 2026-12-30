"""Exercise the Debian recovery path without accessing a real boot device."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
MOCKS = r"""
need_root(){ :; }
LANGUAGE_CHOICE=en_US
mock_state='install ok installed'
mock_target=''
mock_layout='sr0 rom
/dev/vda disk
/dev/vda1 part'
dpkg-query(){ echo "$mock_state"; }
debconf-show(){
 echo "  grub-pc/install_devices_failed_upgrade: true"
 echo "* grub-pc/install_devices: $mock_target"
 echo "  grub-pc/install_devices_disks_changed:"
}
lsblk(){
 case $2 in
 NAME,TYPE) echo "$mock_layout";;
 PTTYPE) echo "${table:-dos}";;
 START) echo "${mock_start:-2048}";;
 PKNAME) echo vda;;
 *) return 1;;
 esac
}
findmnt(){ echo /dev/vda1; }
systemd-detect-virt(){ return 1; }
readlink(){ case ${!#} in /dev/disk/by-id/test) echo /dev/vda;; *) echo "${!#}";; esac; }
grub-script-check(){ return "${syntax:-0}"; }
dpkg(){
 case "$*" in
 --audit) printf %s "${mock_audit:-}";;
 --print-architecture) echo amd64;;
 '--configure grub-pc') echo "WRITE configure"; mock_state='install ok installed';mock_target=/dev/vda;;
 *) return 23;;
 esac
}
dpkg-reconfigure(){ echo "WRITE $*";mock_target=${result-/dev/vda};return "${rc:-0}"; }
apt_transaction(){ echo "APT $*"; }
"""
class GrubTests(unittest.TestCase):
    def run_case(self, code, ok=True, tty=True):
        with tempfile.TemporaryDirectory() as directory:
            # Substitute only host device predicates in a disposable copy.
            script = (ROOT/'singbox-v2.sh').read_text()
            for key,value in [('-d /sys/firmware && ! -e /sys/firmware/efi','${efi:-0} == 0'),
                              ('! -d /sys/firmware/efi','${efi:-0} == 0'),
                              ('-b $root','-n $root'),('-b $disks','-n $disks'),
                              ('-s /boot/grub/grub.cfg','1 == 1')]:
                script=script.replace(key,value)
            if tty:
                script=script.replace('! -t 0 || ! -t 1','0 == 1')
            (Path(directory)/'manager.sh').write_text(script)
            r=subprocess.run([os.getenv('BASH_BIN','bash'),'-c','source ./manager.sh\n'+MOCKS+code],
                             cwd=directory,text=True,capture_output=True,input='/dev/vda\n',timeout=10)
            self.assertEqual(r.returncode==0,ok,r.stdout+r.stderr)
            return r.stdout+r.stderr

    def test_pending_stops_apt(self):
        out=self.run_case("mock_state='install ok half-configured';apt_install ufw",False)
        self.assertIn('d → 15',out)
        self.assertNotIn('WRITE',out)
        self.assertNotIn('APT install',out)

    def test_empty_warns_without_writing_to_boot_drive(self):
        out=self.run_case("apt_install ufw")
        self.assertIn('without a saved boot device',out)
        self.assertIn('APT install ufw',out)
        self.assertNotIn('WRITE',out)

    def test_check_never_repairs(self):
        self.assertNotIn('WRITE',self.run_case('grub_maintenance check',False))

    def test_pending_repair(self):
        out=self.run_case("mock_state='install ok half-configured';grub_maintenance repair")
        self.assertIn('WRITE configure',out)
        self.assertIn('Checks passed',out)

    def test_menu_routes_to_reconfigure(self):
        out=self.run_case('menu_action_for 4 15;dispatch_action "$MAIN_ACTION"')
        self.assertIn('WRITE -f dialog grub-pc',out)
        self.assertIn('Checks passed',out)

    def test_valid_target_is_noop(self):
        for mock_target in ('/dev/vda','/dev/disk/by-id/test'):
            out=self.run_case('mock_target='+mock_target+';grub_maintenance repair')
            self.assertNotIn('WRITE',out)
            self.assertIn('Boot not tested',out)

    def test_unsupported_or_ambiguous_devices(self):
        for code in ('efi=1','table=gpt','mock_start=63','mock_layout+=$\'\\n/dev/vdb disk\'',
                     'systemd-detect-virt(){ return 0; }','mock_target=/dev/vda1',
                     'mock_target=/dev/vdb','mock_target=/dev/vda,/dev/vdb','debconf-show(){ return 1; }',
                     'findmnt(){ echo /dev/mapper/root; }',"mock_state='install reinstreq half-installed'"):
            with self.subTest(code=code):
                self.assertNotIn('WRITE',self.run_case(code+';grub_maintenance repair',False))

    def test_noninteractive_refused(self):
        self.assertNotIn('WRITE',self.run_case('grub_maintenance repair',False,False))

    def test_cancel_or_partition_input(self):
        for text in ('','/dev/vda1'):
            self.assertNotIn('WRITE',self.run_case('grub_maintenance repair <<< "'+text+'"'))

    def test_changed_target_before_confirmation_stops_configuration(self):
        for change in ('mock_target=/dev/vda1','debconf-show(){ return 1; }'):
            out=self.run_case('prompt_read(){ answer=/dev/vda; '+change+'; };grub_maintenance repair',False)
            self.assertNotIn('WRITE',out)
            self.assertIn('Stopping.',out)

    def test_failed_verification(self):
        for setting in ("result=''","result=/dev/vda1","mock_audit=broken","syntax=1","rc=1"):
            with self.subTest(setting=setting):
                out=self.run_case(setting+';grub_maintenance repair',False)
                self.assertIn('WRITE',out)
                self.assertNotIn('Checks passed',out)
