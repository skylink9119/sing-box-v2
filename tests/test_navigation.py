"""Drive real menu input sequences without touching host packages or services."""
import unittest
import test_manager as manager


class NavigationTests(unittest.TestCase):
    setUp = manager.ManagerTest.setUp
    script = manager.ManagerTest.script
    shell = manager.ManagerTest.shell

    def mocks(self):
        return '''need_root(){ :; };startup_info(){ :; };retire_auto_update(){ :; };load_language(){ :; }
held=0
flock(){ case $1 in -n) held=1;; -u) held=0;; esac; }
original_prompt_read=$(declare -f prompt_read)
eval "${original_prompt_read/prompt_read/original_read}"
prompt_read(){
 if [[ $1 == '> ' ]]; then printf 'SELECT_LOCK=%s\\n' "$held"; fi
 original_read "$@"
}
apt_install(){ echo INSTALL_UFW; }
ufw(){ echo "UFW $*"; }
detect_ssh_ports(){ SSH_PORTS=22; }
firewall_allow_protocols(){ :; }
firewall_audit(){ echo AUDIT_PARENT; }
'''

    def test_install_enable_status_and_return_one_level_in_both_languages(self):
        for language in ('zh_CN', 'en_US'):
            result = self.shell(self.mocks()+'LANGUAGE_CHOICE='+language+';main',
                                input='D\n2\n1\ny\n2\n22\ny\n4\n0\n3\n0\nq\n')
            self.assertLess(result.stdout.index('INSTALL_UFW'), result.stdout.index('UFW --force enable'))
            self.assertLess(result.stdout.index('UFW --force enable'), result.stdout.index('UFW status verbose'))
            self.assertIn('AUDIT_PARENT', result.stdout)
            self.assertNotIn('SELECT_LOCK=1', result.stdout)
            self.assertEqual(result.stdout.count('SKYBYTE Manager v'), 2)
            self.assertIn('d. ', result.stdout)
            self.assertIn('q. ', result.stdout)

    def test_failure_invalid_choice_and_cancel_keep_current_menu(self):
        code = self.mocks()+'''apt_install(){ echo INSTALL_FAILED;false;echo MUST_NOT_RUN; }
main'''
        result = self.shell(code, input='d\n2\n999\n1\ny\n3\nn\n4\n0\n0\nQ\n')
        self.assertIn('INSTALL_FAILED', result.stdout)
        self.assertNotIn('MUST_NOT_RUN', result.stdout)
        self.assertIn('Operation failed', result.stderr)
        self.assertIn('UFW status verbose', result.stdout)
        self.assertNotIn('UFW --force disable', result.stdout)
        self.assertEqual(result.stdout.count('SKYBYTE Manager v'), 2)

    def test_nested_action_reports_failure_once_and_keeps_exit_code(self):
        code=self.mocks()+'''nested_check() ( ( exit 7 );echo MUST_NOT_RUN; )
run_menu_action nested_check
echo "STATUS=$MENU_ACTION_STATUS LOCK=$held"'''
        result=self.shell(code)
        self.assertIn('STATUS=7 LOCK=0',result.stdout)
        self.assertNotIn('MUST_NOT_RUN',result.stdout)
        self.assertEqual(result.stderr.count('Operation failed'),1)

    def test_category_stays_open_for_multiple_operations(self):
        result = self.shell(self.mocks()+'''resource_info(){ echo RESOURCES; }
main''', input='d\n7\n3\n7\n0\nq\n')
        self.assertEqual(result.stdout.count('RESOURCES'), 2)
        self.assertIn('AUDIT_PARENT', result.stdout)
        self.assertEqual(result.stdout.count('SKYBYTE Manager v'), 2)

    def test_failed_ssh_allow_rule_aborts_activation_and_reports_failure(self):
        code=self.mocks()+'''ufw(){ echo "UFW $*";[[ $1 != allow ]]; }
run_menu_action firewall 2
echo ACTION_STATUS=$MENU_ACTION_STATUS'''
        result=self.shell(code,input='22\ny\n')
        self.assertIn('ACTION_STATUS=1',result.stdout)
        self.assertNotIn('UFW --force enable',result.stdout)
        self.assertNotIn('UFW default',result.stdout)

    def test_nested_warp_rules_return_to_warp_without_idle_lock(self):
        code = self.mocks()+'''check_owned(){ :; };warp_guard(){ :; }
warp_engine(){ echo "ENGINE $*"; }
warp_verify(){ echo VERIFIED; };warp_loopback(){ :; }
warp_dualstack(){ echo DUALSTACK; }
run_submenu warp_menu'''
        result = self.shell(code, input='6\n999\n0\n7\n0\n')
        self.assertIn('DUALSTACK', result.stdout)
        self.assertNotIn('SELECT_LOCK=1', result.stdout)
        self.assertEqual(result.stdout.count('WARP Manager'), 3)

    def test_eof_in_each_menu_exits_without_spinning(self):
        for inputs in ('', 'd\n', 'd\n2\n', 'd\n2\n4\n'):
            result = self.shell(self.mocks()+'main', input=inputs)
            self.assertLess(len(result.stdout), 15000)
            self.assertFalse(list(self.base.glob('.session.*')))

    def test_reality_checks_stay_open_after_failure_and_accept_custom_sni(self):
        for language in ('zh_CN', 'en_US'):
            code = self.mocks()+'''reality_engine(){ printf 'REALITY %s\\n' "$*";return 1; }
LANGUAGE_CHOICE='''+language+''';main'''
            result = self.shell(code, input='d\n12\n1\n2\ntarget.example:8443\nsni.example\n2\n0\n0\n0\nq\n')
            self.assertIn('--project sing-box --language '+language+' --config ', result.stdout)
            self.assertIn('--target target.example:8443 --sni sni.example', result.stdout)
            self.assertEqual(result.stdout.count('REALITY '), 2)
            self.assertEqual(result.stdout.count('SKYBYTE Manager v'), 2)
            self.assertNotIn('SELECT_LOCK=1', result.stdout)

    def test_each_main_letter_selects_its_category_and_uppercase_works(self):
        for letter, choice, expected in [('a','1','install_reality'), ('B','1','nodes'),
                                         ('e','2','logs'), ('D','7','resources'),
                                         ('f','2','backup'), ('G','4','help'),
                                         ('5','2','logs'), ('6','2','backup'), ('7','4','help')]:
            code=self.mocks()+'dispatch_action(){ echo "ACTION=$1"; };main'
            result=self.shell(code,input=letter+'\n'+choice+'\n0\nq\n')
            self.assertIn('ACTION='+expected,result.stdout)
        for choice in ('c','C','3'):
            result=self.shell(self.mocks()+'main',input=choice+'\nq\n')
            self.assertIn('Invalid choice',result.stderr);self.assertNotIn('Users and quotas',result.stdout)

    def test_core_version_selection_reloads_current_version_before_execution(self):
        code=self.mocks()+'''check_owned(){ :; }
BIN=fixture_core
fixture_core(){ echo 'sing-box version 1.0.0'; }
apply_update(){ echo "UPDATE=$1"; }
run_submenu core_versions'''
        result=self.shell(code,input='1\ny\n0\n')
        self.assertIn('UPDATE=1.14.4',result.stdout)

    def test_professional_diagnostics_cancel_speed_and_compare_preserve_menu(self):
        code=self.mocks()+'''media_engine(){ echo "DIAGNOSTIC $*"; };quality_engine(){ echo "QUALITY $*"; }
warp_engine(){ echo 40000; };warp_loopback(){ :; };warp_verify(){ :; }
run_submenu media_check'''
        result=self.shell(code,input='4\n4\nn\n1\ny\n8\n0\n')
        self.assertIn('QUALITY quick',result.stdout)
        self.assertIn('DIAGNOSTIC compare',result.stdout)
        self.assertNotIn('QUALITY network',result.stdout)
        self.assertNotIn('SELECT_LOCK=1',result.stdout)

    def test_server_menu_removed_quality_entry(self):
        result=self.shell('LANGUAGE_CHOICE=en_US; sub_menu 4; echo ACTION=$MAIN_ACTION',input='8\n')
        self.assertNotIn('VPS quality (hardware', result.stdout)
        self.assertIn('Invalid choice', result.stdout + result.stderr)
        self.assertNotIn('ACTION=media', result.stdout)

    def test_node_port_editor_is_available_from_nodes_menu(self):
        result=self.shell(self.mocks()+'edit_node_ports(){ echo PORT_EDITOR; };main',input='b\n8\n0\nq\n')
        self.assertIn('PORT_EDITOR',result.stdout)

    def test_install_menu_has_unique_numbers_and_ipv6_guided_dispatch(self):
        import re
        actions=['install_reality','install_hy2','install_xhttp','install_dual',
                 'install_reality_ipv6','manual_install','rescue']
        for language in ('zh_CN','en_US'):
            for choice,action in enumerate(actions,1):
                result=self.shell('LANGUAGE_CHOICE='+language+';sub_menu 1;echo "ACTION=$MAIN_ACTION"',input=str(choice)+'\n')
                self.assertIn('ACTION='+action,result.stdout)
                self.assertEqual(re.findall(r'^\s*(\d+)\. ',result.stdout,re.M),[str(n) for n in range(1,8)]+['0'])
        result=self.shell('guided_install(){ echo "GUIDED=$*"; };dispatch_action install_reality_ipv6')
        self.assertIn('GUIDED=1 ipv6',result.stdout)

    def test_third_install_option_enters_xhttp_wizard_instead_of_management(self):
        code=self.mocks()+'''xhttp_guided_install(){ echo "AUTO=$1"; }
xhttp_menu(){ echo BAD_MANAGEMENT_MENU; }
main'''
        for language,choice,kind in [('zh_CN','','xhttp-reality'),('en_US','2','xhttp-tls')]:
            result=self.shell('LANGUAGE_CHOICE='+language+';'+code,input='a\n3\n'+choice+'\n0\nq\n')
            self.assertIn('AUTO='+kind,result.stdout)
            self.assertNotIn('BAD_MANAGEMENT_MENU',result.stdout)
            self.assertFalse((self.base/'xhttp-core').exists())
        result=self.shell(code,input='a\n3\n0\n0\nq\n')
        self.assertNotIn('AUTO=',result.stdout)
        result=self.shell(code,input='a\n3\n')
        self.assertNotIn('AUTO=',result.stdout)

    def test_quick_install_routes_share_plans_and_return_to_main(self):
        code=self.mocks()+'''notice(){ :; };installation_available(){ :; }
install_protocol(){ echo "PLAN=$1/$2/$WIZARD_NODE_NAME/$WIZARD_BBR/$WIZARD_FIREWALL/$WIZARD_QR"; }
xhttp_command(){ echo "XHTTP=$1/$XHTTP_NAME"; }
deployment_apply_selected(){ echo "APPLIED=$*"; }
main'''
        result=self.shell(code,input='a1\ny\nA2\ny\na3\n\ny\na4\ny\na5\ny\nq\n')
        for mode in ('1','2','3'):
            self.assertEqual(result.stdout.count('PLAN='+mode+'/guided/SKYBYTE/0/0/0'),1)
        self.assertIn('PLAN=1/guided-ipv6/SKYBYTE-IPv6/0/0/0',result.stdout)
        self.assertIn('XHTTP=guided/SKYBYTE',result.stdout)
        self.assertIn('APPLIED=0 0 0 xhttp',result.stdout)
        self.assertEqual(result.stdout.count('SKYBYTE Manager v'),6)

    def test_removed_shortcuts_cannot_dispatch(self):
        for language in ('en_US','zh_CN'):
            code=self.mocks()+'LANGUAGE_CHOICE='+language+';dispatch_action(){ echo LAUNCHED; };main'
            result=self.shell(code,input='c\nC\n3\nb\n5\n0\nq\n')
            for text in ('LAUNCHED','用户与配额','用户管理','Users and quotas','Account limits'):
                self.assertNotIn(text,result.stdout)
