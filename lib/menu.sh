manager_self_check(){
 python3 - "$SCRIPT_PATH" <<'PY_SELF_CHECK'
import pathlib,re,sys
s=pathlib.Path(sys.argv[1]).read_text()
for m in re.finditer(r"<<'(PY[^']*)'\n(.*?)\n\1(?:\n|$)",s,re.S):compile(m[2],m[1],'exec')
m=re.search(r'^MANAGER_VERSION=([0-9]+\.[0-9]+\.[0-9]+)$',s,re.M);assert m
assert '# SKYBYTE Manager V2.1 community manager;' in s
print(m[1])
PY_SELF_CHECK
}
action_failed(){ err "$(L '操作失败；请检查上面的输出' 'Operation failed; inspect the output above')"; }
sub_menu(){
 local group=$1 choice
 MAIN_ACTION=""
 MENU_BACK=0
 printf '%s\n----------------------------------------------\n' "$GREEN"
 case $group in
  1) say '【节点安装】' '[Install nodes]';;
  2) say '【节点与订阅】' '[Nodes and subscriptions]';;
  3) say '【运行状态与日志】' '[Status and logs]';;
  4) say '【服务器与网络】' '[Server and network]';;
  5) say '【更新与备份】' '[Updates and backups]';;
  6) say '【脚本设置与卸载】' '[Script settings and uninstall]';;
 esac
 case $group in
  1)
   say '【一键安装】' '[Guided installation]'
   say ' 1. 安装 Reality + Vision' ' 1. Install Reality + Vision'
   say ' 2. 安装 Hysteria2' ' 2. Install Hysteria2'
   say ' 3. 安装 XHTTP（自动部署；按需下载 Xray）' ' 3. Install XHTTP (guided; on-demand Xray)'
   say ' 4. 安装双协议（Reality + HY2）' ' 4. Install both protocols (Reality + HY2)'
   say ' 5. 安装 IPv6 Reality + Vision' ' 5. Install IPv6 Reality + Vision'
   printf '%s' "$YELLOW"
   say '1–5 选好协议后，y 安装，e 修改名称和选项。手动参数选 6。' '1–5: y installs, e edits the plan. Choose 6 for manual parameters.'
   printf '%s' "$GREEN"
   say '【高级安装】' '[Advanced installation]'
   say ' 6. 自定义安装（手动填写参数）' ' 6. Custom install (manual parameters)'
   say ' 7. 受限网络部署（Argo / IPv6 / NAT）' ' 7. Restricted networks (Argo / IPv6 / NAT)'
   printf '%s' "$YELLOW"
   say '节点与隧道管理请到主菜单 b；HY2 需放行 UDP 端口。' 'Manage nodes and tunnels in main menu b; allow the HY2 UDP port.'
   printf '%s' "$GREEN"
   ;;
  2)
   say ' 1. 查看节点与各客户端格式' ' 1. View nodes and client formats'
   say ' 2. 导出本地订阅' ' 2. Export local subscriptions'
   say ' 3. 自定义节点名称' ' 3. Customize node names'
   say ' 4. 小火箭节点二维码' ' 4. Shadowrocket node QR codes'
   say ' 6. 主节点 HTTPS 在线订阅' ' 6. Main node HTTPS subscriptions'
   say ' 7. 查看节点参数（注意保密）' ' 7. View node parameters (keep private)'
   say ' 8. 修改节点端口' ' 8. Change node ports'
   say ' 9. 节点参数与协议增删' ' 9. Node settings and protocol changes'
   say '10. Argo 临时 / 固定隧道管理' '10. Argo Quick / Named Tunnel controls'
   say '11. XHTTP 节点管理' '11. XHTTP node management'
   say '12. 端口连通性检测' '12. Port connectivity checks'
   ;;
  3)
   say ' 1. sing-box 状态与启停' ' 1. sing-box status and controls'
   say ' 2. 查看 sing-box 日志' ' 2. View sing-box logs'
   say ' 3. Argo 隧道状态' ' 3. Argo tunnel status'
   ;;
  4)
   say ' 1. 新服务器初始化' ' 1. Initialize new server'
   say ' 2. UFW 防火墙管理' ' 2. UFW controls'
   say ' 3. 检查防火墙规则' ' 3. Audit firewall rules'
   say ' 4. 启用 BBR + FQ' ' 4. Enable BBR + FQ'
   say ' 5. HY2 端口跳跃' ' 5. HY2 port hopping'
   say ' 6. VPS 流量统计（vnStat）' ' 6. VPS traffic (vnStat)'
   say ' 7. 进程、内存与负载' ' 7. Processes, memory and load'
   say ' 9. WARP 出站与分流' ' 9. WARP egress and routing'
   say '10. 住宅落地 / VPS 中转 / HTTP(S) 与 SOCKS5 代理' '10. Residential landing / VPS relay / HTTP(S) and SOCKS5 proxies'
   say '11. HAProxy TCP 透传' '11. HAProxy TCP passthrough'
   say '12. Reality 握手网站检测' '12. Reality handshake target checks'
   say '13. IPv6 备用入口' '13. IPv6 backup entry'
   say '14. 一键配置 BBR / 防火墙及检查离线二维码' '14. Set up BBR / firewall and check offline QR codes'
   say '15. 检查与修复 GRUB 引导配置（BIOS）' '15. Check and repair GRUB settings (BIOS)'
   ;;
  5)
   say ' 1. 手动更新 sing-box' ' 1. Update sing-box'
   say ' 2. 备份配置' ' 2. Back up configuration'
   say ' 3. 恢复配置' ' 3. Restore configuration'
   say ' 4. 检查 / 更新 SKYBYTE Manager 管理脚本' ' 4. Check / update SKYBYTE Manager script'
   say ' 5. HY2 证书检查与续签重载' ' 5. HY2 certificate checks and renewal reload'
   say ' 6. ACME 证书申请与续签' ' 6. ACME issuance and renewal'
   say ' 7. 备份管理与加密导出' ' 7. Backup management and encryption'
   say ' 8. Debian 安全更新（漏洞修复）' ' 8. Debian security updates'
   say ' 9. 定时检查管理脚本更新（仅提醒）' ' 9. Scheduled manager checks (notify only)'
   say '10. 定时更新 sing-box 内核' '10. Scheduled sing-box core upgrades'
   ;;
  6)
   say ' 1. 切换语言' ' 1. Change language'
   say ' 2. 法律与隐私声明' ' 2. Legal and privacy notice'
   say ' 3. 分项卸载脚本或服务' ' 3. Remove manager, services or both'
   say ' 4. 使用说明' ' 4. Usage guide'
   ;;
 esac
 say ' 0. 返回主菜单' ' 0. Back to main menu'
 printf -- '----------------------------------------------%s\n' "$RESET"
 prompt_read "$(L '请选择：' 'Select: ')" choice || return 1
 menu_action_for "$group" "$choice"
}
menu_action_for(){
 local group=$1 choice=$2
 MAIN_ACTION=""
 MENU_BACK=0
 case "$group:$choice" in
  1:1) MAIN_ACTION=install_reality;;
  1:2) MAIN_ACTION=install_hy2;;
  1:3) MAIN_ACTION=install_xhttp;;
  1:4) MAIN_ACTION=install_dual;;
  1:5) MAIN_ACTION=install_reality_ipv6;;
  1:6) MAIN_ACTION=manual_install;;
  1:7) MAIN_ACTION=rescue;;
  2:1) MAIN_ACTION=nodes;;
  2:2) MAIN_ACTION=subscription;;
  2:3) MAIN_ACTION=rename;;
  2:4) MAIN_ACTION=qr;;
  2:6) MAIN_ACTION=online;;
  2:7) MAIN_ACTION=node_parameters;;
  2:8) MAIN_ACTION=node_ports;;
  2:9) MAIN_ACTION=settings;;
  2:10) MAIN_ACTION=argo;;
  2:11) MAIN_ACTION=xhttp;;
  2:12) MAIN_ACTION=port_diagnostics;;
  3:1) MAIN_ACTION=service;;
  3:2) MAIN_ACTION=logs;;
  3:3) MAIN_ACTION=argo_status;;
  4:1) MAIN_ACTION=initialize;;
  4:2) MAIN_ACTION=firewall;;
  4:3) MAIN_ACTION=audit;;
  4:4) MAIN_ACTION=bbr;;
  4:5) MAIN_ACTION=hop;;
  4:6) MAIN_ACTION=traffic;;
  4:7) MAIN_ACTION=resources;;
  4:9) MAIN_ACTION=warp;;
  4:10) MAIN_ACTION=relay;;
  4:11) MAIN_ACTION=haproxy;;
  4:12) MAIN_ACTION=reality;;
  4:13) MAIN_ACTION=ipv6;;
  4:14) MAIN_ACTION=automatic_setup;;
  4:15) MAIN_ACTION=grub_repair;;
  5:1) MAIN_ACTION=update;;
  5:2) MAIN_ACTION=backup;;
  5:3) MAIN_ACTION=restore;;
  5:4) MAIN_ACTION=manager_update;;
  5:5) MAIN_ACTION=certificate;;
  5:6) MAIN_ACTION=acme;;
  5:7) MAIN_ACTION=backup_tools;;
  5:8) MAIN_ACTION=debian_security_update;;
  5:9) MAIN_ACTION=manager_schedule;;
  5:10) MAIN_ACTION=core_schedule;;
  6:1) MAIN_ACTION=language;;
  6:2) MAIN_ACTION=notice;;
  6:3) MAIN_ACTION=uninstall;;
  6:4) MAIN_ACTION=help;;
  *:0) MENU_BACK=1; return 0;; *) err "$(L '无效选项' 'Invalid choice')";;
 esac
}
dispatch_action(){
 local action=$1;shift
 case $action in
 install_reality) guided_install 1;; install_hy2) guided_install 2;; install_dual) guided_install 3;;
 install_reality_ipv6) guided_install 1 ipv6;;
 install_xhttp) xhttp_guided_select;;
 manual_install) manual_install;;
 install_ipv6) ipv6_install_menu "$@";;
 node_ports) change_node_ports;;
 port_diagnostics) port_diagnostics_menu "$@";;
 xhttp) xhttp_menu "$@";;
 argo) argo_manager "$@";; nodes) view_all_nodes;; node_parameters) report_output view_all_parameters;; subscription) subscription;; rename) rename_node;; qr) shadowrocket_qr "$@";;
 service) service_manager "$@";; logs) report_output journalctl -u sing-box -n 80 --no-pager;; argo_status) report_output argo_status;;
 automatic_setup) automatic_setup;;
 grub_repair) grub_maintenance repair;;
 initialize) initialize_server;; firewall) firewall "$@";; audit) report_output firewall_audit;; bbr) bbr;; hop) hop "$@";; traffic) traffic "$@";;
 media) media_check "$@";; warp) warp_menu "$@";; relay) relay_menu "$@";; haproxy) haproxy_menu "$@";;
 ipv6) ipv6_menu "$@";;
 reality) reality_menu "$@";;
 rescue) rescue_menu "$@";;
 manager_schedule|core_schedule) "$action" "$@";;
 debian_security_update) debian_security_update;;
 manager_update) manager_update;; certificate) certificate_menu "$@";; resources) report_output resource_info;;
 update) core_versions "$@";; settings) node_settings "$@";; online) online_menu "$@";; acme) acme_menu "$@";; backup_tools) backup_tools "$@";; help) usage_help;; backup) backup manual;; restore) restore;;
 language) select_language && startup_info;; notice) notice;; uninstall) uninstall_select;;
 *) return 2;;
 esac
}
run_menu_action(){
 # Only a selected operation owns the lock. Never hold it while a menu waits.
 MENU_ACTION_STATUS=1
 if ! flock -n 9;then err "$(L '其他管理任务正在运行，请稍后重试' 'Another management task is running; retry shortly')";return 0;fi
 set +e
 # Report once at the menu boundary, even if nested subshells failed.
 ( set -Eeuo pipefail; "$@" )
 MENU_ACTION_STATUS=$?
 set -e
 flock -u 9
 if (( MENU_ACTION_STATUS != 0 ));then action_failed;fi
 if [[ -n ${SKYBYTE_SESSION_FILE:-} && -s $SKYBYTE_SESSION_FILE ]];then IFS= read -r SKYBYTE_ASSET_DIR < "$SKYBYTE_SESSION_FILE";export SKYBYTE_ASSET_DIR;fi
 load_language
}
run_submenu(){
 local handler=$1 choice
 while :;do
  # Rendering/selection runs in the controller, outside the operation subshell.
  "$handler" --menu || { action_failed; return 0; }
  say '操作后留在此菜单；0 返回上一层。' 'Stay in this menu after each operation; 0 returns one level.'
  prompt_read '> ' choice || return 0
  [[ $choice != 0 ]] || return 0
  # Enter child menus before taking a lock, so nested idle menus also release it.
  case "$handler:$choice" in
   xhttp_menu:12) run_submenu xhttp_custom_menu; continue;;
   xhttp_menu:6) run_submenu xhttp_service_menu; continue;;
   xhttp_menu:7) run_submenu xhttp_edit_menu; continue;;
   rescue_menu:10) run_submenu ipv6_install_menu; continue;;
   warp_menu:6) run_submenu warp_rules_menu; continue;;
   warp_menu:8) run_submenu media_check; continue;;
  esac
  run_menu_action "$handler" "$choice"
 done
}
navigation_action(){
 case $1 in
  xhttp) run_submenu xhttp_menu;;
  port_diagnostics) run_submenu port_diagnostics_menu;;
  media) run_submenu media_check;;
  firewall) run_submenu firewall;; service) run_submenu service_manager;;
  traffic) run_submenu traffic;; argo) run_submenu argo_manager;;
  settings) run_submenu node_settings;; certificate) run_submenu certificate_menu;;
  acme) run_submenu acme_menu;; online) run_submenu online_menu;;
  rescue) run_submenu rescue_menu;; warp) run_submenu warp_menu;;
  relay) run_submenu relay_menu;; haproxy) run_submenu haproxy_menu;;
  ipv6) run_submenu ipv6_menu;;
  reality) run_submenu reality_menu;;
  install_ipv6) run_submenu ipv6_install_menu;;
  hop) run_submenu hop;; update) run_submenu core_versions;;
  manager_schedule|core_schedule) run_submenu "$1";;
  backup_tools) run_submenu backup_tools;;
  *) run_menu_action dispatch_action "$1";;
 esac
}
main() (
 need_root; require_cmd flock
 local group='' selected quick='' MENU_BACK=0 MENU_ACTION_STATUS=0 SKYBYTE_SESSION_FILE
 SKYBYTE_SESSION_FILE=$(mktemp "$BASE/.session.XXXXXX") || return 1
 trap 'rm -f -- "$SKYBYTE_SESSION_FILE"' EXIT
 retire_auto_update || return 1
 startup_info
 # An idle main menu must not hold off certificate renewal.
 flock -u 9
 while :; do
 if [[ -z $group ]];then
  printf '%s\n==============================================\n' "$CYAN"
  cat <<LOGO
   ███████╗██╗  ██╗██╗   ██╗██████╗ ██╗   ██╗████████╗███████╗
   ██╔════╝██║ ██╔╝╚██╗ ██╔╝██╔══██╗╚██╗ ██╔╝╚══██╔══╝██╔════╝
   ███████╗█████╔╝  ╚████╔╝ ██████╔╝ ╚████╔╝    ██║   █████╗
   ╚════██║██╔═██╗   ╚██╔╝  ██╔══██╗  ╚██╔╝     ██║   ██╔══╝
   ███████║██║  ██╗   ██║   ██████╔╝   ██║      ██║   ███████╗
   ╚══════╝╚═╝  ╚═╝   ╚═╝   ╚═════╝    ╚═╝      ╚═╝   ╚══════╝
                  SKYBYTE Manager v${MANAGER_VERSION}
                Reality · Hysteria2 · VPS
LOGO
  printf '==============================================%s\n' "$RESET"
  schedule_status manager-check banner
  schedule_status core-update banner
  printf '%s' "$GREEN"
  say '【节点管理】' '[Node management]'
  say ' a. 节点安装' ' a. Install nodes'
  say '    快捷搭建：a1 Reality · a2 HY2 · a3 XHTTP · a4 双协议 · a5 IPv6' '    Quick install: a1 Reality · a2 HY2 · a3 XHTTP · a4 Both · a5 IPv6'
  say ' b. 节点与订阅' ' b. Nodes and subscriptions'
  say '【服务器运维】' '[Server operations]'
  say ' d. 服务器与网络' ' d. Server and network'
  say ' e. 运行状态与日志' ' e. Status and logs'
  say '【维护设置】' '[Maintenance and settings]'
  say ' f. 更新与备份' ' f. Updates and backups'
  say ' g. 脚本设置与卸载' ' g. Script settings and uninstall'
  say ' q. 退出' ' q. Exit'
  printf '%s' "$RESET"
  printf '%sYouTube: %s%s\n' "$CYAN" "$YOUTUBE" "$RESET"
  printf '%s%s%s\n' "$CYAN" "$(L '如果这个脚本对你有帮助，欢迎订阅我的 YouTube 频道，支持 SKYBYTE 持续更新！' "If you find this script helpful, please subscribe to my YouTube channel and support SKYBYTE's continued development!")" "$RESET"
  prompt_read "$(L '输入菜单字母或快捷入口：' 'Menu letter or quick install: ')" selected || return 0
  # Keep established shortcuts stable for existing installations.
  case $selected in
   [aA][1-5]) group=1;quick=${selected:1};;
   a|A|1) group=1;; b|B|2) group=2;; d|D|4) group=4;;
   e|E|5) group=3;; f|F|6) group=5;; g|G|7) group=6;;
   q|Q|0) return 0;; *) err "$(L '无效选项' 'Invalid choice')";continue;;
  esac
 fi
  if [[ -n $quick ]];then
   menu_action_for 1 "$quick"
   quick='';group=''
  else
   sub_menu "$group" || return 0
  fi
  [[ $MENU_BACK != 1 ]] || { group='';continue; }
  [[ -n $MAIN_ACTION ]] || continue
  navigation_action "$MAIN_ACTION"
  if [[ $MAIN_ACTION == uninstall && $MENU_ACTION_STATUS == 0 && ! -e $META && ! -f $BASE/xhttp/state.json && ! -f $MANAGER_LIB && ! -f $MANAGER_BIN ]]; then return 0; fi
  if [[ $MAIN_ACTION == manager_update && $MENU_ACTION_STATUS == 0 && -f $MANAGER_LIB ]] && ! grep -Fxq "MANAGER_VERSION=$MANAGER_VERSION" "$MANAGER_LIB"; then rm -f -- "$SKYBYTE_SESSION_FILE";exec 9>&-; exec bash "$MANAGER_LIB"; fi
 done
)

bootstrap(){
 upgrade_guard "$SYSTEMD_DIR" || return 1
 need_root
 if ! command -v python3 >/dev/null || ! command -v flock >/dev/null;then apt_install python3 util-linux ca-certificates || return 1;fi
 require_cmd flock || return 1
 local directory
 for directory in "$BASE" "$REPORT" "$BACKUP";do
  [[ ! -L $directory && ( ! -e $directory || -d $directory ) ]] || { err "$(L '管理目录异常，拒绝写入' 'Unsafe manager directory; refusing writes')";return 1; }
 done
 [[ ! -L $LANG_FILE && ( ! -e $LANG_FILE || -f $LANG_FILE ) && ! -L $LOCK && ( ! -e $LOCK || -f $LOCK ) ]] || { err "$(L '语言或锁文件异常，拒绝写入' 'Language/lock file is unsafe; refusing writes')";return 1; }
 mkdir -p "$BASE" "$REPORT" "$BACKUP"; chmod 700 "$BASE" "$REPORT" "$BACKUP"
 exec 9>"$LOCK"; flock -n 9 || { err "$(L '其他管理任务正在运行' 'Another manager is running')"; return 1; }
 if [[ -z ${1:-} ]];then
  manager_shortcut_install || warn "$(L 'sb 快捷入口注册失败，已保留原有文件；可继续使用当前脚本。' 'Could not register sb shortcut; existing files retained. Current script remains usable.')"
 fi
 load_language
 if [[ -z $LANGUAGE_CHOICE ]]; then
  if [[ ${1:-} == --auto-update || ${1:-} == --certificate-check || ${1:-} == --certificate-reload || ${1:-} == --acme-renew || ${1:-} == --notice ]]; then LANGUAGE_CHOICE=en_US; else select_language || return 1; fi
 fi
 export LANGUAGE_CHOICE
}
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
 case ${1:-} in
  --help|-h) load_language;usage_help;exit 0;;
  --scheduled-manager-check|--scheduled-core-update) scheduled_entry "${1#--scheduled-}";exit $?;;
  --self-check) manager_self_check; exit $?;;
  --grub-check|--grub-repair)
    [[ $# == 1 ]] || exit 2
    load_language
    grub_maintenance "${1#--grub-}";exit $?;;
  --check-port) [[ $# == 3 ]] || { echo 'Usage: bash singbox-v2.sh --check-port HOST PORT' >&2;exit 2; }
    require_cmd python3 || exit 1
    load_language;LANGUAGE_CHOICE=${LANGUAGE_CHOICE:-zh_CN}
    port_check_tcp "$2" "$3";exit $?;;
  --subscription-serve) need_root;online_guard && online_engine serve;exit $?;;
  --subscription-export)
    [[ $# == 1 ]] || exit 2
    need_root; require_cmd flock || exit 1
    [[ ! -L $LOCK && ( ! -e $LOCK || -f $LOCK ) ]] || exit 1
    exec 9>"$LOCK"; flock -s -w 10 9 || exit 1
    load_language
    online_guard && exports >/dev/null; exit $?;;
  --argo-run) need_root; load_language; LANGUAGE_CHOICE=${LANGUAGE_CHOICE:-en_US}; argo_run; exit $?;;
  --argo-export) need_root; load_language; LANGUAGE_CHOICE=${LANGUAGE_CHOICE:-en_US}; exports; exit $?;;
  ''|--acme-renew|--auto-update|--certificate-check|--certificate-reload|--notice) ;;
  *) err 'Unknown option / 参数无效，请使用 --help';exit 2;;
 esac
 bootstrap "${1:-}" || exit 1
 case "${1:-}" in --acme-renew) acme_renew;; --auto-update) update_auto;; --certificate-check) certificate_check;; --certificate-reload) certificate_reload;; --notice) notice;; *) main;; esac
fi
