# Pre-3.2 systemd units can still depend on the old manager executable.
upgrade_guard(){
 local unit=${1:-/etc/systemd/system}/skybyte-users.service
 [[ -e $unit || -L $unit ]] || return 0
 if [[ ! -L $unit && -f $unit ]] && command -v systemctl >/dev/null &&
    [[ $(systemctl is-enabled "${unit##*/}" 2>/dev/null) == disabled ]] &&
    [[ $(systemctl is-active "${unit##*/}" 2>/dev/null) == inactive ]];then
  return 0
 fi
 err '旧版配额服务仍启用或状态不明。请先用旧版备份，确认可中断旧节点后停用 skybyte-users.service 并关闭自启。已保留原文件。'
 err 'Legacy quota service enabled or status unknown. Back up with the previous release, then stop and disable skybyte-users.service before upgrading. Existing files preserved.'
 return 1
}
